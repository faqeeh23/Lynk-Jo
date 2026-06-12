"""
Firebase Authentication Middleware for FastAPI
Verifies Firebase ID tokens to ensure authenticated requests
"""

from fastapi import Header, HTTPException, Depends
from firebase_admin import auth as firebase_auth
from typing import Optional
from config import settings


async def verify_firebase_token(authorization: Optional[str] = Header(None)) -> dict:
    """
    Verify Firebase ID token from Authorization header.
    
    Args:
        authorization: Bearer token from request header
        
    Returns:
        Decoded token containing uid, email, etc.
        
    Raises:
        HTTPException 401: If token is missing or invalid
    """
    
    # ═══════════════════════════════════════════════════════════════
    # DEV_MODE BYPASS — HARDENED
    # Only works when BOTH DEV_MODE=True AND ENVIRONMENT=development
    # ═══════════════════════════════════════════════════════════════
    if settings.DEV_MODE:
        if settings.ENVIRONMENT == "production":
            raise RuntimeError(
                "FATAL: DEV_MODE=True in production! "
                "Set DEV_MODE=False in .env immediately."
            )
        if settings.ENVIRONMENT == "development":
            print("[WARNING] DEV_MODE enabled - Auth bypass active! (dev only)")
            return {
                "uid": "dev-user-id",
                "email": "dev@example.com",
                "name": "Dev User"
            }
    
    # Check if Authorization header is present
    if not authorization:
        raise HTTPException(
            status_code=401,
            detail="Missing authorization header. Please provide Bearer token."
        )
    
    # Extract token from "Bearer <token>" format
    try:
        if not authorization.startswith("Bearer "):
            raise HTTPException(
                status_code=401,
                detail="Invalid authorization format. Expected 'Bearer <token>'"
            )
        
        token = authorization.split("Bearer ")[1].strip()
        
        if not token:
            raise HTTPException(
                status_code=401,
                detail="Empty token provided"
            )
        
    except IndexError:
        raise HTTPException(
            status_code=401,
            detail="Invalid authorization format. Expected 'Bearer <token>'"
        )
    
    # Verify token with Firebase (clock_skew_seconds handles minor clock drift)
    try:
        decoded_token = firebase_auth.verify_id_token(token, clock_skew_seconds=10)
        return decoded_token
        
    except firebase_auth.InvalidIdTokenError as e:
        print(f"[WARNING] Invalid ID Token: {e}")
        raise HTTPException(
            status_code=401,
            detail="Invalid Firebase token"
        )
    except firebase_auth.ExpiredIdTokenError as e:
        print(f"[WARNING] Expired ID Token: {e}")
        raise HTTPException(
            status_code=401,
            detail="Token has expired. Please refresh and try again."
        )
    except firebase_auth.RevokedIdTokenError as e:
        print(f"[WARNING] Revoked ID Token: {e}")
        raise HTTPException(
            status_code=401,
            detail="Token has been revoked"
        )
    except Exception as e:
        print(f"[ERROR] Token verification failed: {str(e)}")
        raise HTTPException(
            status_code=401,
            detail="Authentication failed"
        )


async def get_current_user_id(token: dict = Depends(verify_firebase_token)) -> str:
    """
    Extract user ID from verified Firebase token.
    
    This is a convenience function that can be used directly in endpoints
    when you only need the user ID.
    
    Args:
        token: Decoded token from verify_firebase_token
        
    Returns:
        User ID (uid) from the token
    """
    return token.get('uid')


async def get_current_user(token: dict = Depends(verify_firebase_token)) -> dict:
    """
    Get full user info from verified Firebase token.
    
    Returns the complete decoded token which includes:
    - uid: User ID
    - email: User email
    - name: Display name (if set)
    - email_verified: Email verification status
    - etc.
    
    Args:
        token: Decoded token from verify_firebase_token
        
    Returns:
        Complete decoded token dictionary
    """
    return token


# Optional: Admin-only verification
async def verify_admin_user(token: dict = Depends(verify_firebase_token)) -> dict:
    """
    Verify that the user is an admin.
    
    Checks custom claims for admin role.
    
    Args:
        token: Decoded token from verify_firebase_token
        
    Returns:
        Token if user is admin
        
    Raises:
        HTTPException 403: If user is not an admin
    """
    # Check custom claims for admin role
    if token.get('admin', False):
        return token
        
    # Fallback: Check Firestore document
    try:
        from services.firebase import db
        uid = token.get('uid')
        if not uid:
            raise HTTPException(status_code=403, detail="User ID not found in token")
            
        user_doc = db.collection("users").document(uid).get()
        if not user_doc.exists:
             raise HTTPException(status_code=403, detail="User profile not found")
             
        user_data = user_doc.to_dict()
        user_position = user_data.get("position") or user_data.get("role")
        if user_position != "admin":
             raise HTTPException(status_code=403, detail="Admin access required (role mismatch)")
             
        return token
        
    except Exception as e:
        print(f"Admin verification error: {e}")
        raise HTTPException(
            status_code=403,
            detail="Admin verification failed"
        )


async def get_current_user_optional(authorization: Optional[str] = Header(None)) -> Optional[str]:
    """
    Get current user ID if authenticated, None otherwise.
    
    Used for endpoints that work with or without authentication.
    Does not raise exceptions.
    
    Args:
        authorization: Optional Bearer token from header
        
    Returns:
        User ID if authenticated, None otherwise
    """
    try:
        if not authorization:
            return None
            
        token = await verify_firebase_token(authorization)
        return token.get('uid')
    except HTTPException:
        return None
    except Exception as e:
        print(f"[AUTH] Optional auth failed: {e}")
        return None


# ============================================
# Merchant / Store Owner Verification
# ============================================
async def verify_merchant_user(token: dict = Depends(verify_firebase_token)) -> dict:
    """
    Verify that the user is a store owner (merchant).
    Checks Firestore for a store document belonging to this user.

    Raises:
        HTTPException 403: If user does not own any store
    """
    uid = token.get("uid")
    if not uid:
        raise HTTPException(status_code=403, detail="User ID not found in token")

    try:
        from services.firebase import db

        # Stores historically used several different owner-id field
        # names (owner_uid, ownerId, owner_id). Check them all so
        # merchants created via any code path can pass verification.
        stores_query = []
        for field in ("owner_uid", "ownerId", "owner_id"):
            stores_query = (
                db.collection("stores")
                .where(field, "==", uid)
                .limit(1)
                .get()
            )
            if stores_query:
                break

        if not stores_query:
            raise HTTPException(
                status_code=403,
                detail="Access denied: you do not own a store"
            )
        # Attach store_id to token for downstream use
        token["store_id"] = stores_query[0].id
        return token
    except HTTPException:
        raise
    except Exception as e:
        print(f"[AUTH] Merchant verification error: {e}")
        raise HTTPException(status_code=403, detail="Merchant verification failed")


# ============================================
# Backward Compatibility Aliases
# ============================================
# These aliases ensure compatibility with existing router files
# that were written for the old auth_middleware.py

require_admin = verify_admin_user
require_authenticated = get_current_user_id
require_store = verify_merchant_user   # ✅ Fixed: now checks store ownership
get_current_user = get_current_user_id  # Returns just uid for now
