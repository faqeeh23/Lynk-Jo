from fastapi import APIRouter, HTTPException, Response, Depends, Request
from google.cloud.firestore import FieldFilter
from services.firebase import db, auth, _serialize, firestore
from pydantic import BaseModel
from typing import Optional
from auth_middleware import verify_firebase_token, get_current_user_id
from services.redis_cache import get_cached, set_cached, delete_cache
from limiter import limiter

router = APIRouter()

class UserUpdate(BaseModel):
    name: Optional[str] = None
    phone: Optional[str] = None
    password: Optional[str] = None
    city: Optional[str] = None

class CreateUserRequest(BaseModel):
    id: Optional[str] = None
    name: str
    email: str
    role: str = "user"

@router.post("/users/add")
async def add_sync_user(payload: CreateUserRequest):
    """Sync user from frontend to backend DB if missing"""
    uid = payload.id
    if not uid:
        try:
            # Try getting by email
            user_record = auth.get_user_by_email(payload.email)
            uid = user_record.uid
        except:
            # Create new if definitely missing
            # But usually this endpoint is called after login, so we expect UID
            return {"success": False, "error": "User ID missing"}

    data = {
        "uid": uid,
        "name": payload.name,
        "email": payload.email,
        "position": payload.role,
        "createdAt": firestore.SERVER_TIMESTAMP
    }
    db.collection("users").document(uid).set(data, merge=True)
    return {"success": True, "uid": uid}

# ═══════════════════════════════════════════════════════════════
# F15: REFERRAL SYSTEM  (must be above /users/{user_id} to avoid route shadowing)
# ═══════════════════════════════════════════════════════════════

import hashlib as _hashlib

def _generate_code(user_id: str) -> str:
    """Deterministic 8-char alphanumeric code from user UID."""
    h = _hashlib.sha256(user_id.encode()).hexdigest()
    return h[:8].upper()


@router.get("/users/me/referral-code")
@limiter.limit("20/minute")
async def get_referral_code(
    request: Request,
    user_id: str = Depends(get_current_user_id),
):
    """Return (or generate) the user's personal referral code, usage stats, and points."""
    try:
        user_ref = db.collection("users").document(user_id)
        user_doc = user_ref.get()
        if not user_doc.exists:
            raise HTTPException(status_code=404, detail="المستخدم غير موجود")

        user_data = user_doc.to_dict()
        code = user_data.get("referral_code")

        if not code:
            code = _generate_code(user_id)
            user_ref.update({"referral_code": code})

        used_by = (
            db.collection("users")
            .where("applied_referral_code", "==", code)
            .get()
        )

        return {
            "referral_code": code,
            "total_referrals": len(used_by),
            "referral_points": user_data.get("referral_points", 0),
        }

    except HTTPException:
        raise
    except Exception as e:
        print(f"[REFERRAL] Error: {e}")
        raise HTTPException(status_code=500, detail=str(e))


class ApplyReferralRequest(BaseModel):
    code: str


@router.post("/users/apply-referral")
@limiter.limit("5/minute")
async def apply_referral(
    payload: ApplyReferralRequest,
    request: Request,
    user_id: str = Depends(get_current_user_id),
):
    """Apply a referral code to the current user (one-time only). Awards 50 pts to referrer."""
    try:
        user_ref = db.collection("users").document(user_id)
        user_doc = user_ref.get()
        if not user_doc.exists:
            raise HTTPException(status_code=404, detail="المستخدم غير موجود")

        user_data = user_doc.to_dict()

        if user_data.get("applied_referral_code"):
            raise HTTPException(status_code=400, detail="لقد قمت بتطبيق كود إحالة من قبل")

        code = payload.code.strip().upper()

        matches = db.collection("users").where("referral_code", "==", code).get()
        if not matches:
            raise HTTPException(status_code=404, detail="الكود غير صحيح")

        referrer_doc = matches[0]
        if referrer_doc.id == user_id:
            raise HTTPException(status_code=400, detail="لا يمكنك استخدام كودك الخاص")

        # Save the applied code on the current user
        user_ref.update({"applied_referral_code": code, "referred_by": referrer_doc.id})

        # ✨ Award 50 points to the referrer
        db.collection("users").document(referrer_doc.id).update({
            "referral_points": firestore.Increment(50)
        })
        print(f"[REFERRAL] Awarded 50 pts to referrer {referrer_doc.id}")

        return {"success": True, "message": "تم تطبيق كود الإحالة بنجاح! انضم صديقك 50 نقطة إلى رصيده"}

    except HTTPException:
        raise
    except Exception as e:
        print(f"[REFERRAL] Apply error: {e}")
        raise HTTPException(status_code=500, detail=str(e))


# ── Redeem points for a coupon ──────────────────────────────────────────────
import string as _string, random as _random
from datetime import datetime as _dt, timezone as _tz, timedelta as _td

_POINTS_PER_COUPON = 300   # نقاط مطلوبة
_COUPON_DISCOUNT  = 5.0    # خصم ثابت بالدينار الأردني
_COUPON_VALIDITY_DAYS = 30 # صلاحية الكوبون بالأيام

def _random_coupon_code(length: int = 8) -> str:
    chars = _string.ascii_uppercase + _string.digits
    return "".join(_random.choices(chars, k=length))


@router.post("/users/me/redeem-points")
@limiter.limit("5/minute")
async def redeem_points(
    request: Request,
    user_id: str = Depends(get_current_user_id),
):
    """
    Redeem 100 referral points for a global 5% discount coupon.
    The coupon is valid at ANY store for 30 days.
    """
    try:
        user_ref = db.collection("users").document(user_id)
        user_doc = user_ref.get()
        if not user_doc.exists:
            raise HTTPException(status_code=404, detail="المستخدم غير موجود")

        user_data = user_doc.to_dict()
        current_points = user_data.get("referral_points", 0)

        if current_points < _POINTS_PER_COUPON:
            raise HTTPException(
                status_code=400,
                detail=f"تحتاج إلى على الأقل {_POINTS_PER_COUPON} نقطة. رصيدك الحالي: {current_points}"
            )

        # Generate a unique coupon code
        max_attempts = 5
        coupon_code = None
        for _ in range(max_attempts):
            candidate = _random_coupon_code()
            existing = (
                db.collection("coupons")
                .where("code", "==", candidate)
                .limit(1)
                .get()
            )
            if not existing:
                coupon_code = candidate
                break

        if not coupon_code:
            raise HTTPException(status_code=500, detail="فشل توليد كود فريد. حاول مرة أخرى.")

        expires_at = (_dt.now(_tz.utc) + _td(days=_COUPON_VALIDITY_DAYS)).isoformat()

        coupon_data = {
            "code": coupon_code,
            "store_id": "global",
            "type": "fixed",
            "value": _COUPON_DISCOUNT,
            "min_order": 0.0,
            "max_uses": 1,
            "used_count": 0,
            "active": True,
            "owner_uid": user_id,
            "expires_at": expires_at,
            "starts_at": None,
            "created_at": firestore.SERVER_TIMESTAMP,
            "source": "referral_points",
        }
        db.collection("coupons").add(coupon_data)

        # Deduct points atomically
        user_ref.update({"referral_points": firestore.Increment(-_POINTS_PER_COUPON)})

        print(f"[REFERRAL] {user_id} redeemed {_POINTS_PER_COUPON} pts -> coupon {coupon_code}")
        return {
            "success": True,
            "coupon_code": coupon_code,
            "discount_amount": _COUPON_DISCOUNT,
            "expires_at": expires_at,
            "remaining_points": current_points - _POINTS_PER_COUPON,
            "message": f"تم إنشاء كوبون خصم {_COUPON_DISCOUNT} دينار بنجاح!{chr(10)}كودك: {coupon_code}",
        }

    except HTTPException:
        raise
    except Exception as e:
        print(f"[REFERRAL] Redeem error: {e}")
        raise HTTPException(status_code=500, detail=str(e))



@router.get("/users/{user_id}")
async def get_user_profile(user_id: str):
    """Get user profile data with caching"""
    
    # Check cache first (TTL: 10 minutes)
    cache_key = f"user:{user_id}"
    cached = get_cached(cache_key)
    if cached:
        return {"success": True, "user": cached, "from_cache": True}
    
    # Cache miss - fetch from Firestore
    doc = db.collection("users").document(user_id).get()
    if not doc.exists:
        raise HTTPException(status_code=404, detail="User not found")
    
    user_data = _serialize({**doc.to_dict(), "id": doc.id})
    
    # Cache for 10 minutes
    set_cached(cache_key, user_data, ttl=600)
    
    return {"success": True, "user": user_data}

class SyncFirebaseRequest(BaseModel):
    uid: str
    email: str
    name: Optional[str] = None
    display_name: Optional[str] = None

@router.post("/users/sync-firebase")
async def sync_user_from_firebase(payload: SyncFirebaseRequest):
    uid = payload.uid
    email = payload.email
    name = payload.name
    display_name = payload.display_name
    """
    Sync user from Firebase Auth to Firestore
    Used by login/signup to ensure user document exists
    """
    cache_key = f"user:{uid}"
    
    # Skip cache check for sync-firebase to ensure latest role/position is captured
    # especially after manual admin promotions in Firestore
    
    # Check if user already exists
    user_ref = db.collection("users").document(uid)
    user_doc = user_ref.get()
    
    if user_doc.exists:
        # User exists, just return data
        user_data = {**user_doc.to_dict(), "id": uid}
        serialized = _serialize(user_data)
        
        # Cache for 10 minutes
        set_cached(cache_key, serialized, ttl=600)
        
        return {"success": True, "user": serialized, "exists": True}
    
    # User doesn't exist, create new document
    # Default position is 'user', but can be overridden if needed
    user_data = {
        "uid": uid,
        "email": email,
        "name": name or display_name or email.split('@')[0],
        "position": "user",
        "createdAt": firestore.SERVER_TIMESTAMP
    }
    
    user_ref.set(user_data)
    
    # Prepare response (without SERVER_TIMESTAMP for JSON serialization)
    response_data = {
        "uid": uid,
        "email": email,
        "name": user_data["name"],
        "position": "user",
        "id": uid
    }
    
    # Cache the new user
    set_cached(cache_key, response_data, ttl=600)
    
    return {"success": True, "user": response_data, "created": True}


@router.put("/users/{user_id}")
async def update_user(
    user_id: str, 
    update_data: UserUpdate,
    current_user: dict = Depends(verify_firebase_token)
):
    # Authorization Check
    if current_user['uid'] != user_id and current_user.get('position') != 'admin':
        raise HTTPException(status_code=403, detail="Unauthorized to update this profile")

    data = {k: v for k, v in update_data.dict().items() if v}
    if "password" in data:
        try:
            auth.update_user(user_id, password=data["password"])
        except Exception as e:
            print(f"Auth update error: {e}")
        del data["password"]
    
    if data:
        db.collection("users").document(user_id).update(data)
    return {"success": True}

class FCMTokenRequest(BaseModel):
    # Accept both `token` and `fcm_token` — frontend historically
    # sent `fcm_token` which caused 422 validation errors and the
    # user's FCM token never got persisted (so push notifications
    # never worked). Using an alias keeps both formats compatible.
    token: Optional[str] = None
    fcm_token: Optional[str] = None

    class Config:
        populate_by_name = True

@router.put("/users/{user_id}/fcm-token")
async def update_fcm_token(
    user_id: str,
    payload: FCMTokenRequest,
    current_user: dict = Depends(verify_firebase_token)
):
    # Firebase ID tokens expose role info via custom claims
    # (`admin`, `role`) — `position` is never populated on the token
    # so the old check silently denied admins. Rely on claims instead.
    is_admin = bool(current_user.get('admin')) or current_user.get('role') == 'admin'
    if current_user['uid'] != user_id and not is_admin:
        raise HTTPException(status_code=403, detail="Unauthorized")

    fcm_value = payload.token or payload.fcm_token
    if not fcm_value:
        raise HTTPException(status_code=400, detail="FCM token is required")

    db.collection("users").document(user_id).update({
        "fcm_token": fcm_value,
        "last_fcm_update": firestore.SERVER_TIMESTAMP
    })
    return {"success": True}

@router.get("/users/{user_id}/following")
async def get_user_following(user_id: str):
    if user_id == "undefined":
        return {"success": True, "following": []}
        
    # Unified: use 'followers' collection (same as stores.py)
    follows_ref = db.collection("followers").where(filter=FieldFilter("user_id", "==", user_id)).stream()
    store_ids = [d.to_dict().get("store_id") for d in follows_ref if d.to_dict().get("store_id")]
    
    if not store_ids:
        return {"success": True, "following": []}
    
    # Batch fetch stores using get_all() — single round-trip
    store_refs = [db.collection("stores").document(sid) for sid in store_ids]
    stores = []
    for s_doc in db.get_all(store_refs):
        if s_doc.exists:
            stores.append(_serialize({**s_doc.to_dict(), "id": s_doc.id}))
            
    return {"success": True, "following": stores}

class FollowStoreRequest(BaseModel):
    store_id: str
    store_name: Optional[str] = "متجر"

@router.post("/users/{user_id}/following")
async def follow_store(
    user_id: str,
    payload: FollowStoreRequest,
    authenticated_user_id: str = Depends(get_current_user_id),
):
    """Register a follow relationship (match frontend hook)"""
    # 🔒 SECURITY: Users can only follow stores on behalf of themselves
    if user_id != authenticated_user_id:
        raise HTTPException(status_code=403, detail="لا يمكنك تعديل بيانات مستخدم آخر")
    store_id = payload.store_id
    
    if store_id == "undefined" or user_id == "undefined":
        raise HTTPException(status_code=400, detail="Invalid ID")
        
    follow_ref = db.collection("followers").document(f"{user_id}_{store_id}")
    store_ref = db.collection("stores").document(store_id)
    
    # Check if already following
    if follow_ref.get().exists:
        return {"success": True, "message": "Already following"}
        
    # Transaction to update counter
    transaction = db.transaction()
    
    @firestore.transactional
    def follow_tx(transaction, store_ref, follow_ref):
        store_snap = store_ref.get(transaction=transaction)
        if not store_snap.exists:
            raise HTTPException(status_code=404, detail="Store not found")
            
        transaction.set(follow_ref, {
            "user_id": user_id,
            "store_id": store_id,
            "created_at": firestore.SERVER_TIMESTAMP
        })
        transaction.update(store_ref, {"followerCount": firestore.Increment(1)})
        return True
        
    follow_tx(transaction, store_ref, follow_ref)
    delete_cache("stores:*")
    return {"success": True, "message": "Followed successfully"}

@router.delete("/users/{user_id}/following/{store_id}")
async def unfollow_store(
    user_id: str,
    store_id: str,
    authenticated_user_id: str = Depends(get_current_user_id),
):
    """Remove a follow relationship (match frontend hook)"""
    # 🔒 SECURITY: Users can only unfollow stores on behalf of themselves
    if user_id != authenticated_user_id:
        raise HTTPException(status_code=403, detail="لا يمكنك تعديل بيانات مستخدم آخر")
    if store_id == "undefined" or user_id == "undefined":
        raise HTTPException(status_code=400, detail="Invalid ID")
        
    follow_ref = db.collection("followers").document(f"{user_id}_{store_id}")
    store_ref = db.collection("stores").document(store_id)
    
    if not follow_ref.get().exists:
        return {"success": True, "message": "Not following"}
        
    # Transaction to update counter
    transaction = db.transaction()
    
    @firestore.transactional
    def unfollow_tx(transaction, store_ref, follow_ref):
        store_snap = store_ref.get(transaction=transaction)
        
        transaction.delete(follow_ref)
        if store_snap.exists:
            transaction.update(store_ref, {"followerCount": firestore.Increment(-1)})
        return True
        
    unfollow_tx(transaction, store_ref, follow_ref)
    delete_cache("stores:*")
    return {"success": True, "message": "Unfollowed successfully"}

@router.delete("/users/{requested_user_id}/products")
@limiter.limit("10/minute")
async def delete_user_products(
    request: Request,
    requested_user_id: str,
    authenticated_user_id: str = Depends(get_current_user_id)  # ✅ Authenticated
):
    """
    Delete all products for a user
    
    Security: Only allows users to delete their own products
    """
    try:
        # 🔒 SECURITY: Verify user can only delete their own products
        if requested_user_id != authenticated_user_id:
            raise HTTPException(
                status_code=403,
                detail="You can only delete your own products"
            )
        
        user_id = authenticated_user_id
        if user_id == "undefined":
            raise HTTPException(status_code=400, detail="Invalid user ID")
        
        # Find and delete all products for this user (try both field names)
        products_ref = db.collection('products')
        deleted_count = 0
        
        for doc in products_ref.where('shop_id', '==', user_id).stream():
            doc.reference.delete()
            deleted_count += 1
        
        for doc in products_ref.where('shopId', '==', user_id).stream():
            doc.reference.delete()
            deleted_count += 1
        
        return {
            "success": True,
            "deleted_count": deleted_count,
            "message": f"تم حذف {deleted_count} منتج"
        }
    
    except Exception as e:
        print(f"Error deleting user products: {str(e)}")
        raise HTTPException(status_code=500, detail=f"فشل في حذف المنتجات: {str(e)}")

@router.delete("/users/{user_id}/favorites")
@limiter.limit("10/minute")
async def delete_user_favorites(
    request: Request,
    user_id: str,
    authenticated_user_id: str = Depends(get_current_user_id),
):
    # 🔒 SECURITY: Users can only delete their own favorites
    if user_id != authenticated_user_id:
        raise HTTPException(status_code=403, detail="لا يمكنك حذف مفضلة مستخدم آخر")
    """
    Delete all favorites for a user
    
    Replaces client-side:
    const q = query(collection(db, 'favorites'), where('userId', '==', userId));
    const snapshot = await getDocs(q);
    const deletePromises = snapshot.docs.map(doc => deleteDoc(doc.ref));
    await Promise.all(deletePromises);
    """
    try:
        if user_id == "undefined":
            raise HTTPException(status_code=400, detail="Invalid user ID")
        
        # Find and delete all favorites for this user (try both field names)
        favorites_ref = db.collection('favorites')
        deleted_count = 0
        
        for doc in favorites_ref.where('user_id', '==', user_id).stream():
            doc.reference.delete()
            deleted_count += 1
        
        for doc in favorites_ref.where('userId', '==', user_id).stream():
            doc.reference.delete()
            deleted_count += 1
        
        return {
            "success": True,
            "deleted_count": deleted_count,
            "message": f"تم حذف {deleted_count} من المفضلة"
        }
    
    except Exception as e:
        print(f"Error deleting user favorites: {str(e)}")
        raise HTTPException(status_code=500, detail=f"فشل في حذف المفضلة: {str(e)}")


@router.delete("/users/{user_id}/account")
@limiter.limit("3/minute")
async def delete_user_account(
    request: Request,
    user_id: str,
    authenticated_user_id: str = Depends(get_current_user_id),
):
    """
    Permanently delete a user's account and all associated data.
    
    Cleans up: favorites, followers, notifications, products, store, orders, chats.
    Then deletes the Firestore user doc and Firebase Auth account.
    """
    # 🔒 SECURITY: Only the user themselves can delete their account
    if user_id != authenticated_user_id:
        raise HTTPException(status_code=403, detail="يمكنك حذف حسابك فقط")

    try:
        # 1. Delete favorites
        for doc in db.collection("favorites").where("user_id", "==", user_id).stream():
            doc.reference.delete()
        for doc in db.collection("favorites").where("userId", "==", user_id).stream():
            doc.reference.delete()

        # 2. Delete store follows and decrement store counters
        for doc in db.collection("followers").where("user_id", "==", user_id).stream():
            store_id = doc.to_dict().get("store_id")
            doc.reference.delete()
            if store_id:
                try:
                    db.collection("stores").document(store_id).update({
                        "followerCount": firestore.Increment(-1)
                    })
                except Exception as e:
                    print(f"Failed to decrement follower count for store {store_id}: {e}")

        # 3. Delete notifications
        for doc in db.collection("notifications").where("userId", "==", user_id).stream():
            doc.reference.delete()

        # 4. Delete products (if store owner)
        for doc in db.collection("products").where("shop_id", "==", user_id).stream():
            doc.reference.delete()
        for doc in db.collection("products").where("shopId", "==", user_id).stream():
            doc.reference.delete()

        # 5. Delete store document (if exists)
        store_doc = db.collection("stores").document(user_id).get()
        if store_doc.exists:
            db.collection("stores").document(user_id).delete()

        # 6. Delete orders
        for doc in db.collection("orders").where("userId", "==", user_id).stream():
            doc.reference.delete()
        for doc in db.collection("orders").where("buyerId", "==", user_id).stream():
            doc.reference.delete()

        # 7. Delete chat messages
        for doc in db.collection("chats").where("senderId", "==", user_id).stream():
            doc.reference.delete()

        # 8. Delete user document from Firestore
        db.collection("users").document(user_id).delete()

        # 9. Delete Firebase Auth account
        try:
            auth.delete_user(user_id)
        except Exception as e:
            print(f"[DELETE ACCOUNT] Firebase Auth delete failed: {e}")

        # 10. Clear cache
        delete_cache(f"user:{user_id}")
        delete_cache("stores:*")

        print(f"[DELETE ACCOUNT] Successfully deleted account: {user_id}")
        return {"success": True, "message": "تم حذف الحساب بنجاح"}

    except HTTPException:
        raise
    except Exception as e:
        print(f"[DELETE ACCOUNT] Error: {e}")
        raise HTTPException(status_code=500, detail=f"فشل في حذف الحساب: {str(e)}")


