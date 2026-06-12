from fastapi import APIRouter, HTTPException, Form, BackgroundTasks, Response, Request
from pydantic import BaseModel
from typing import Optional
from google.cloud.firestore import FieldFilter
from services.firebase import db, auth, _serialize, firestore
from services.email_service import send_welcome_email, send_verification_code_email
from limiter import limiter

router = APIRouter()

# Data Models
class SessionRequest(BaseModel):
    token: str

class CreateUserRequest(BaseModel):
    name: str
    email: str
    password: str
    role: str = "user"

class SendVerificationCodeRequest(BaseModel):
    email: str

class VerifyEmailCodeRequest(BaseModel):
    email: str
    code: str

@router.post("/auth/create-user")
@limiter.limit("5/minute")
async def create_user(payload: CreateUserRequest, background_tasks: BackgroundTasks, request: Request):
    name = payload.name.strip()
    email = payload.email.strip().lower()
    password = payload.password.strip()
    requested_role = payload.role.strip().lower()
    
    if not name or not email or not password:
        raise HTTPException(status_code=400, detail="Invalid input data")
    
    # 🔒 SECURITY: Enforce minimum password length
    if len(password) < 8:
        raise HTTPException(status_code=400, detail="Password must be at least 8 characters")
    
    # 🔒 SECURITY: Basic email format validation
    if "@" not in email or "." not in email:
        raise HTTPException(status_code=400, detail="Invalid email format")
    
    # Check if requester is admin
    auth_header = request.headers.get("Authorization")
    is_admin_request = False
    
    if auth_header and auth_header.startswith("Bearer "):
        try:
            token = auth_header.split("Bearer ")[1]
            decoded_token = auth.verify_id_token(token)
            requester_uid = decoded_token.get('uid')
            
            # Check if requester is admin
            requester_doc = db.collection("users").document(requester_uid).get()
            if requester_doc.exists:
                requester_data = requester_doc.to_dict()
                requester_position = requester_data.get("position", "user")
                is_admin_request = (requester_position == "admin")
        except:
            pass  # Not authenticated or invalid token
    
    # Set role: allow admin/user only if requester is admin, otherwise force "user"
    if is_admin_request and requested_role in ["admin", "user"]:
        role = requested_role
    else:
        role = "user"
    
    user = auth.create_user(email=email, password=password, display_name=name)
    db.collection("users").document(user.uid).set({
        "uid": user.uid, 
        "name": name, 
        "email": email, 
        "position": role, 
        "createdAt": firestore.SERVER_TIMESTAMP
    }, merge=True)
    
    # Send Welcome Email via Background Task
    background_tasks.add_task(send_welcome_email, email, name)
    
    return {"ok": True, "success": True, "uid": user.uid, "role": role}

@router.post("/auth/google")
@limiter.limit("10/minute")  # 🔒 SECURITY: Rate limit to prevent abuse
async def google_auth_sync(request: Request, background_tasks: BackgroundTasks):
    """endpoint to sync google data from frontend"""
    try:
        body = await request.json()
        email = body.get("email")
        name = body.get("name")
        
        if email:
            # Send welcome email in background
            print(f"[AUTH] Google signup sync for {email}, triggering email.")
            background_tasks.add_task(send_welcome_email, email, name or "User")

        return {"success": True, "message": "Synced successfully"}
    except Exception as e:
        print(f"[WARN] Google sync error: {e}")
        return {"success": False, "error": str(e)}

@router.post("/auth/session")
async def create_session_cookie(request: SessionRequest, response: Response):
    try:
        # Create the session cookie. This will also verify the ID token.
        # expiration time: 5 days
        expires_in = datetime.timedelta(days=5)
        
        session_cookie = auth.create_session_cookie(
            request.token, expires_in=expires_in
        )
        
        # Set cookie options for cross-site usage (Frontend on Vercel, Backend on Railway)
        response.set_cookie(
            key="session",
            value=session_cookie,
            httponly=True,
            secure=True,  # Required for SameSite=None
            samesite="none",  # Required for cross-site
            max_age=int(expires_in.total_seconds())
        )
        
        return {"status": "success"}
    except Exception as e:
        print(f"[ERROR] Session creation failed: {e}")
        raise HTTPException(status_code=401, detail="Failed to create session")

@router.post("/auth/logout")
async def logout(response: Response):
    response.delete_cookie("session")
    return {"status": "success"}

# ==========================================
# Password Reset Flow (6-Digit Code)
# ==========================================

import secrets
import datetime
from services.email_service import send_reset_code_email

class ForgotPasswordRequest(BaseModel):
    email: str

class VerifyCodeRequest(BaseModel):
    email: str
    code: str

class ResetPasswordRequest(BaseModel):
    email: str
    code: str
    new_password: str

@router.post("/auth/forgot-password")
@limiter.limit("3/minute")
async def forgot_password(payload: ForgotPasswordRequest, request: Request, background_tasks: BackgroundTasks):
    email = payload.email.strip().lower()
    
    # Check if user exists (optional security choice: don't reveal existence)
    # But for UX, we usually check. 
    try:
        user = auth.get_user_by_email(email)
    except:
        # User not found
        # Return success anyway to prevent enumeration, or specific error depending on policy
        # returning success to be safe, but not sending email
        return {"success": True, "message": "If account exists, code sent"}

    # Generate 6-digit code
    code = secrets.token_hex(3).upper() # 6 chars hex? No, token_hex(3) is 6 chars. 
    # Better to use numbers for easier entry?
    # Let's use 6 digits numbers
    code = ''.join(secrets.choice("0123456789") for i in range(6))
    
    # Expiration: 15 minutes
    expires_at = datetime.datetime.now() + datetime.timedelta(minutes=15)
    
    # Save to Firestore (reset_codes collection)
    # Using email as ID for simplicity (one active code per email)
    db.collection("reset_codes").document(email).set({
        "code": code,
        "expires_at": expires_at,
        "attempts": 0
    })
    
    # Send Email
    background_tasks.add_task(send_reset_code_email, email, code)
    
    return {"success": True, "message": "Code sent"}

@router.post("/auth/verify-code")
@limiter.limit("10/minute")
async def verify_code(payload: VerifyCodeRequest, request: Request):
    email = payload.email.strip().lower()
    code = payload.code.strip()
    
    doc = db.collection("reset_codes").document(email).get()
    
    if not doc.exists:
        raise HTTPException(status_code=400, detail="Invalid or expired code")
        
    data = doc.to_dict()
    
    # Check Expiration (naive check, timezone naive/aware issues possible, but usually okay if both local)
    # Firestore timestamps are timezone aware (UTC). datetime.now() is local.
    # Safe to use datetime.now(datetime.timezone.utc)
    now = datetime.datetime.now(datetime.timezone.utc)
    
    # Datetime stored in firestore comes back as datetime with tzinfo
    expires_at = data.get("expires_at")
    
    # Ensure expires_at is aware
    if expires_at.tzinfo is None:
        expires_at = expires_at.replace(tzinfo=datetime.timezone.utc)

    if now > expires_at:
        raise HTTPException(status_code=400, detail="Code expired")
        
    if data.get("code") != code:
        # Increment attempts
        db.collection("reset_codes").document(email).update({
            "attempts": firestore.Increment(1)
        })
        if data.get("attempts", 0) > 5:
             db.collection("reset_codes").document(email).delete()
        raise HTTPException(status_code=400, detail="Invalid code")
        
    return {"success": True, "valid": True}

@router.post("/auth/reset-password")
@limiter.limit("5/minute")
async def reset_password(payload: ResetPasswordRequest, request: Request):
    email = payload.email.strip().lower()
    code = payload.code.strip()
    new_password = payload.new_password.strip()
    
    if len(new_password) < 6:
        raise HTTPException(status_code=400, detail="Password too short")

    # verify code again
    doc = db.collection("reset_codes").document(email).get()
    if not doc.exists:
        raise HTTPException(status_code=400, detail="Invalid request")
        
    data = doc.to_dict()
    if data.get("code") != code:
        raise HTTPException(status_code=400, detail="Invalid code")
        
    try:
        user = auth.get_user_by_email(email)
        auth.update_user(user.uid, password=new_password)
        
        # Delete code used
        db.collection("reset_codes").document(email).delete()
        
        return {"success": True, "message": "Password updated"}
    except Exception as e:
        print(f"Reset Error: {e}")
        raise HTTPException(status_code=500, detail="Failed to update password")

# ==========================================
# Email Verification for Signup
# ==========================================

import secrets
import datetime

@router.post("/auth/send-verification-code")
@limiter.limit("5/minute")
def send_verification_code(payload: SendVerificationCodeRequest, request: Request, background_tasks: BackgroundTasks):
    email = payload.email.strip().lower()
    
    # Check if email is already registered
    try:
        auth.get_user_by_email(email)
        # User exists
        raise HTTPException(status_code=400, detail="Email already registered")
    except HTTPException:
        raise
    except:
        pass  # User not found, good — proceed
    
    # Generate 6-digit code
    code = ''.join(secrets.choice("0123456789") for _ in range(6))
    expires_at = datetime.datetime.now(datetime.timezone.utc) + datetime.timedelta(minutes=15)
    
    db.collection("verification_codes").document(email).set({
        "code": code,
        "expires_at": expires_at,
        "attempts": 0
    })
    
    background_tasks.add_task(send_verification_code_email, email, code)
    
    return {"success": True, "message": "Verification code sent"}

@router.post("/auth/verify-email-code")
@limiter.limit("10/minute")
def verify_email_code(payload: VerifyEmailCodeRequest, request: Request):
    email = payload.email.strip().lower()
    code = payload.code.strip()
    
    doc = db.collection("verification_codes").document(email).get()
    
    if not doc.exists:
        raise HTTPException(status_code=400, detail="Invalid or expired code")
    
    data = doc.to_dict()
    now = datetime.datetime.now(datetime.timezone.utc)
    expires_at = data.get("expires_at")
    if expires_at.tzinfo is None:
        expires_at = expires_at.replace(tzinfo=datetime.timezone.utc)
    
    if now > expires_at:
        raise HTTPException(status_code=400, detail="Code expired")
    
    if data.get("code") != code:
        db.collection("verification_codes").document(email).update({
            "attempts": firestore.Increment(1)
        })
        if data.get("attempts", 0) > 5:
            db.collection("verification_codes").document(email).delete()
        raise HTTPException(status_code=400, detail="Invalid code")
    
    # Clean up after successful verification
    db.collection("verification_codes").document(email).delete()
    
    return {"success": True, "valid": True}

@router.get("/auth/me")
async def get_current_user(request: Request):
    """
    Get current user details from Firebase ID token.
    This is used to sync the frontend state with the backend.
    """
    auth_header = request.headers.get("Authorization")
    if not auth_header or not auth_header.startswith("Bearer "):
         raise HTTPException(status_code=401, detail="Missing or invalid Authorization header")
    
    token = auth_header.split("Bearer ")[1]
    
    try:
        # Verify the ID token
        decoded_token = auth.verify_id_token(token)
        uid = decoded_token['uid']
        
        # Get user from Firestore to ensure we have latest data
        user_doc = db.collection("users").document(uid).get()
        if not user_doc.exists:
             # Basic info from token if not in DB yet (edge case)
             return {
                 "id": uid,
                 "uid": uid,
                 "email": decoded_token.get('email'),
                 "name": decoded_token.get('name', 'User'),
                 "role": "user"
             }
             
        user_data = user_doc.to_dict()
        user_data['id'] = uid # Ensure ID is present

        # Self-heal: ensure Firebase custom claims match the user's
        # Firestore role. Required so merchants get `store_id` claim,
        # otherwise Firestore security rules block them from reading
        # chats/notifications that target their store document id.
        try:
            position = user_data.get("position") or user_data.get("role") or "user"
            current_store_claim = decoded_token.get("store_id")
            current_role_claim = decoded_token.get("role")
            current_admin_claim = decoded_token.get("admin", False)

            needs_sync = False
            if position == "store" and not current_store_claim:
                needs_sync = True
            elif position == "admin" and not current_admin_claim:
                needs_sync = True
            elif position and current_role_claim != (position if position in ("store", "admin") else "user"):
                needs_sync = True

            if needs_sync:
                from services.custom_claims import sync_user_claims
                new_claims = sync_user_claims(uid) or {}
                # Force Firebase to invalidate cached ID tokens so the
                # very next `getIdToken(true)` on the client returns a
                # token carrying the new claims. Without this, Firestore
                # security rules would keep seeing the old claims for
                # up to 1 hour.
                try:
                    auth.revoke_refresh_tokens(uid)
                except Exception as _rev_err:
                    print(f"[AUTH] revoke_refresh_tokens failed for {uid}: {_rev_err}")
                # Tell the client it must refresh its ID token.
                user_data["_claims_updated"] = True
                user_data["_claims"] = new_claims
        except Exception as claim_err:
            print(f"[AUTH] /auth/me custom-claim sync failed for {uid}: {claim_err}")

        return user_data
        
    except Exception as e:
        print(f"[AUTH] /auth/me error: {e}")
        raise HTTPException(status_code=401, detail="Invalid token")
