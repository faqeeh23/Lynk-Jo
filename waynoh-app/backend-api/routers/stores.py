import firebase_admin
from fastapi import APIRouter, HTTPException, File, UploadFile, Form, Request, Depends, Header
from typing import Optional
import json
import uuid
import io
import hashlib
from datetime import datetime, timedelta
from dateutil.relativedelta import relativedelta
from PIL import Image
from google.cloud.firestore import FieldFilter
from services.firebase import db, bucket, auth, _serialize, firestore
from services.redis_cache import get_cache, set_cache, delete_cache
from services import meilisearch_service
from auth_middleware import get_current_user_optional
from models.shop_delivery_fees import ShopDeliveryFees, UpdateDeliveryFeesRequest
from pydantic import BaseModel
from limiter import limiter

class FollowRequest(BaseModel):
    user_id: str
    action: Optional[str] = None  # "follow" or "unfollow" — if None, falls back to toggle

class ReviewRequest(BaseModel):
    user_id: str
    rating: float
    comment: Optional[str] = None

router = APIRouter()

@router.get("/stores")
@limiter.limit("60/minute")
async def get_stores(
    request: Request,
    admin_mode: bool = False,
    city: Optional[str] = None,
    store_type: Optional[str] = None,
    q: Optional[str] = None,
    limit: Optional[int] = None,
    offset: int = 0
):
    # Check cache (TTL: 10 minutes)
    cache_params = f"{admin_mode}:{city}:{store_type}:{q}:{limit}:{offset}"
    cache_key = f"stores:list:{hashlib.md5(cache_params.encode()).hexdigest()}"
    cached = get_cache(cache_key)
    if cached is not None:
        return cached

    stores_list: list = []

    # Meilisearch-first when searching by text (consumer mode only)
    if q and not admin_mode:
        raw_q = q.strip()
        if raw_q:
            q_search = meilisearch_service._normalize_arabic_text(raw_q) or raw_q
            gov = city.lower().strip() if city else None
            stype = store_type.lower().strip() if store_type else None
            lim = limit if limit is not None else 50
            meili_result = meilisearch_service.search_stores(
                q_search,
                governorate=gov,
                store_type=stype,
                limit=min(max(lim, 1), 200),
                offset=max(offset, 0),
            )
            if meili_result and meili_result.get("hits"):
                store_ids = [h["id"] for h in meili_result["hits"] if h.get("id")]
                if store_ids:
                    refs = [db.collection("stores").document(sid) for sid in store_ids]
                    by_id: dict = {}
                    for doc in db.get_all(refs):
                        if not doc.exists:
                            continue
                        sdata = {**doc.to_dict(), "id": doc.id}
                        if sdata.get("is_active", True) is False:
                            continue
                        by_id[doc.id] = _serialize(sdata)
                    for sid in store_ids:
                        if sid in by_id:
                            stores_list.append(by_id[sid])

                    for store in stores_list:
                        best_rating = store.get("averageRating") or store.get("rating") or 0.0
                        store["rating"] = best_rating
                        store["averageRating"] = best_rating
                        best_followers = store.get("followerCount") or store.get("followersCount") or 0
                        store["followerCount"] = best_followers
                        store["followersCount"] = best_followers
                        if "reviewsCount" not in store:
                            store["reviewsCount"] = 0
                        visits = store.get("daily_visits", 0) or 0
                        review_count = store.get("reviewsCount", 0)
                        store["interactionScore"] = visits + (review_count * 5)

                    subscription_priority = {
                        "premium": 3,
                        "pro": 2,
                        "standard": 1,
                    }
                    order_map = {sid: i for i, sid in enumerate(store_ids)}
                    stores_list.sort(
                        key=lambda s: (
                            order_map.get(s.get("id"), 10_000),
                            -subscription_priority.get(
                                s.get("package", "standard").lower(), 0
                            ),
                        ),
                    )
                    if stores_list:
                        result = {"success": True, "stores": stores_list}
                        set_cache(cache_key, result, ttl=600)
                        return result

    stores_list = []
    ref = db.collection("stores")

    for doc in ref.stream():
        store_data = {**doc.to_dict(), "id": doc.id}
        
        if not admin_mode:
            is_active = store_data.get("is_active", True)
            if is_active is False:
                continue

        if q:
            raw_q = q.strip()
            query_norm = meilisearch_service._normalize_arabic_text(raw_q).lower()
            display_name = " ".join(
                [
                    str(store_data.get("name") or ""),
                    str(store_data.get("name_ar") or ""),
                    str(store_data.get("name_en") or ""),
                ]
            )
            name_norm = meilisearch_service._normalize_arabic_text(display_name).lower()
            if query_norm not in name_norm:
                continue
        
        if city:
            c_norm = city.lower().strip()
            loc_norm = store_data.get("location", "").lower().strip()
            gov_norm = store_data.get("governorate", "").lower().strip()
            if c_norm != loc_norm and c_norm != gov_norm:
                continue
                
        if store_type:
            s_type_norm = store_type.lower().strip()
            store_type_val = store_data.get("store_type", "").lower().strip()
            if s_type_norm != store_type_val:
                continue

        stores_list.append(_serialize(store_data))
    
    if offset > 0:
        stores_list = stores_list[offset:]
    if limit:
        stores_list = stores_list[:limit]
        
    for store in stores_list:
        # Always sync rating fields — averageRating is the computed source of truth
        best_rating = store.get("averageRating") or store.get("rating") or 0.0
        store["rating"] = best_rating
        store["averageRating"] = best_rating
        # Always sync follower fields
        best_followers = store.get("followerCount") or store.get("followersCount") or 0
        store["followerCount"] = best_followers
        store["followersCount"] = best_followers
        if "reviewsCount" not in store: store["reviewsCount"] = 0
        
        visits = store.get("daily_visits", 0) or 0
        review_count = store.get("reviewsCount", 0)
        interaction_score = visits + (review_count * 5)
        store["interactionScore"] = interaction_score
    
    # ✅ Sort by subscription plan: Premium > Pro > Standard
    subscription_priority = {
        "premium": 3,
        "pro": 2,
        "standard": 1
    }
    
    stores_list.sort(
        key=lambda s: subscription_priority.get(s.get("package", "standard").lower(), 0),
        reverse=True
    )
    
    result = {"success": True, "stores": stores_list}
    set_cache(cache_key, result, ttl=600)  # 10 minutes
    return result


@router.get("/stores/suggestions")
@limiter.limit("120/minute")
async def get_store_suggestions(
    request: Request,
    q: str = "",
    limit: int = 5,
):
    """Meilisearch-backed store name typeahead (must stay above /stores/{store_id})."""
    query = (q or "").strip()
    if len(query) < 2:
        return {"success": True, "suggestions": []}
    safe_limit = max(1, min(limit, 10))
    suggestions = meilisearch_service.search_store_suggestions(
        query, limit=safe_limit
    )
    return {"success": True, "suggestions": suggestions}


@router.get("/stores/owner/{owner_uid}")
@limiter.limit("60/minute")
async def get_store_by_owner(owner_uid: str, request: Request):
    """
    Get store by owner UID
    Used by StoreDashboard to fetch the authenticated user's store
    """
    try:
        # Query stores where owner_uid matches
        stores_ref = db.collection("stores").where("owner_uid", "==", owner_uid).limit(1).stream()
        
        stores = []
        for doc in stores_ref:
            store_data = doc.to_dict()
            store_data["id"] = doc.id
            stores.append(store_data)
        
        if not stores:
            raise HTTPException(status_code=404, detail="Store not found for this owner")
        
        return stores[0]  # Return the first (and should be only) store
    except HTTPException:
        raise
    except Exception as e:
        print(f"[ERROR] Failed to get store by owner: {e}")
        raise HTTPException(status_code=500, detail=str(e))

@router.get("/stores/trending")
@limiter.limit("60/minute")
async def get_trending_stores(request: Request, limit: int = 10):
    """Get top active stores today"""
    try:
        # Check cache (TTL: 15 minutes - trending doesn't change frequently)
        cache_key = f"stores:trending:{limit}"
        cached = get_cache(cache_key)
        if cached is not None:
            return cached
        
        stores_query = db.collection("stores")\
            .order_by("daily_visits", direction=firestore.Query.DESCENDING)\
            .limit(limit)\
            .stream()
            
        trending_stores = []
        for doc in stores_query:
            s = doc.to_dict()
            s["id"] = doc.id
            
            best_rating = s.get("averageRating") or s.get("rating") or 0.0
            s["rating"] = best_rating
            s["averageRating"] = best_rating
            best_followers = s.get("followerCount") or s.get("followersCount") or 0
            s["followerCount"] = best_followers
            if "reviewsCount" not in s: s["reviewsCount"] = 0
            
            if "vector_embedding" in s: del s["vector_embedding"]
            trending_stores.append(s)
        
        result = {"success": True, "stores": trending_stores}
        set_cache(cache_key, result, ttl=900)  # 15 minutes
        return result
    except Exception as e:
        print(f"[ERROR] Trending: {e}")
        raise HTTPException(status_code=500, detail=str(e))

@router.get("/stores/featured")
@limiter.limit("60/minute")
async def get_featured_stores(
    request: Request,
    limit: int = 10,
    lat: Optional[float] = None,
    lng: Optional[float] = None
):
    """
    Get featured stores (paid promotion)
    Returns stores where is_featured == true and not expired
    
    If lat/lng provided, sorts by distance (nearest first)
    """
    try:
        # Cache key includes location for proximity sorting
        cache_key = f"stores:featured:{limit}:{lat}:{lng}"
        cached = get_cache(cache_key)
        if cached is not None:
            return cached
        
        # Query featured stores
        stores_query = db.collection("stores")\
            .where("is_featured", "==", True)\
            .order_by("featured_since", direction=firestore.Query.DESCENDING)\
            .limit(limit * 2)\
            .stream()  # Get more than needed to filter expired ones
        
        featured_stores = []
        now = datetime.now()
        
        for doc in stores_query:
            s = doc.to_dict()
            s["id"] = doc.id
            
            # Check if featured subscription expired
            featured_expiry = s.get("featured_expiry")
            if featured_expiry:
                # Convert Firestore timestamp to datetime if needed
                if hasattr(featured_expiry, 'timestamp'):
                    expiry_dt = datetime.fromtimestamp(featured_expiry.timestamp())
                else:
                    try:
                        expiry_dt = datetime.fromisoformat(str(featured_expiry))
                    except:
                        expiry_dt = now  # Invalid date, treat as expired
                
                # Skip expired stores
                if expiry_dt < now:
                    continue
            
            # Calculate distance if user location provided
            if lat is not None and lng is not None:
                store_lat = s.get("latitude") or s.get("lat")
                store_lng = s.get("longitude") or s.get("lng")
                
                if store_lat and store_lng:
                    # Haversine formula for distance calculation
                    from math import radians, sin, cos, sqrt, atan2
                    
                    R = 6371  # Earth's radius in km
                    
                    lat1, lng1 = radians(lat), radians(lng)
                    lat2, lng2 = radians(float(store_lat)), radians(float(store_lng))
                    
                    dlat = lat2 - lat1
                    dlng = lng2 - lng1
                    
                    a = sin(dlat/2)**2 + cos(lat1) * cos(lat2) * sin(dlng/2)**2
                    c = 2 * atan2(sqrt(a), sqrt(1-a))
                    
                    distance_km = R * c
                    s["distance_km"] = round(distance_km, 2)
                else:
                    s["distance_km"] = 9999  # No location data - sort last
            else:
                s["distance_km"] = None
            
            # Normalize fields — averageRating is source of truth
            best_rating = s.get("averageRating") or s.get("rating") or 0.0
            s["rating"] = best_rating
            s["averageRating"] = best_rating
            best_followers = s.get("followerCount") or s.get("followersCount") or 0
            s["followerCount"] = best_followers
            if "reviewsCount" not in s: s["reviewsCount"] = 0
            
            # Remove large fields
            if "vector_embedding" in s: del s["vector_embedding"]
            
            featured_stores.append(_serialize(s))
            
            # Stop when we have enough
            if len(featured_stores) >= limit * 2:  # Get extra for sorting
                break
        
        # Sort by distance if location provided
        if lat is not None and lng is not None:
            featured_stores.sort(key=lambda x: x.get("distance_km", 9999))
        
        # Limit results after sorting
        featured_stores = featured_stores[:limit]
        
        result = {"success": True, "stores": featured_stores, "count": len(featured_stores)}
        set_cache(cache_key, result, ttl=300)  # 5 minutes
        return result
        
    except Exception as e:
        print(f"[ERROR] Featured stores: {e}")
        raise HTTPException(status_code=500, detail=str(e))

@router.get("/stores/my-store")
@limiter.limit("60/minute")
async def get_my_store(request: Request, authorization: Optional[str] = Header(None)):
    """
    Get the current authenticated user's store.
    Used by MerchantSettingsScreen to load store data for editing.
    """
    user_uid = await get_current_user_optional(authorization=authorization)
    if not user_uid:
        raise HTTPException(status_code=401, detail="Authentication required")
    
    # Query stores where owner_uid matches the authenticated user
    stores_ref = db.collection("stores").where("owner_uid", "==", user_uid).limit(1).stream()
    
    store = None
    for doc in stores_ref:
        store = {**doc.to_dict(), "id": doc.id}
        break
    
    if not store:
        raise HTTPException(status_code=404, detail="Store not found for this user")
    
    # Normalize fields
    best_rating = store.get("averageRating") or store.get("rating") or 0.0
    store["rating"] = best_rating
    store["averageRating"] = best_rating
    best_followers = store.get("followerCount") or store.get("followersCount") or 0
    store["followerCount"] = best_followers
    
    # Map field names for frontend compatibility
    store["logo_url"] = store.get("logoUrl") or store.get("logo_url")
    store["banner_url"] = store.get("bannerUrl") or store.get("banner_url")
    
    return {"success": True, "store": _serialize(store)}

@router.get("/stores/{store_id}")
@limiter.limit("60/minute")
async def get_store(
    store_id: str,
    request: Request,
    authorization: Optional[str] = Header(None)
):
    if store_id == "undefined":
        raise HTTPException(status_code=400, detail="Invalid store ID")
    
    # Check cache (TTL: 10 minutes)
    cache_key = f"store:single:{store_id}"
    cached = get_cache(cache_key)
    if cached is not None:
        return cached
        
    doc = db.collection("stores").document(store_id).get()
    if not doc.exists:
        raise HTTPException(status_code=404, detail="Store not found")
        
    store_data = doc.to_dict()
    is_active = store_data.get("is_active", True)
    
    # If store is hidden, restrict access
    if not is_active:
        user = await get_current_user_optional(authorization=authorization)
        
        # Allow if admin or owner
        is_admin = user and user.get("position") == "admin"
        is_owner = user and user.get("uid") == store_data.get("owner_uid")
        
        if not (is_admin or is_owner):
             raise HTTPException(status_code=404, detail="Store not found")

    store_all = {**store_data, "id": doc.id}
    # Ensure consistency — averageRating is the computed source of truth
    best_rating = store_all.get("averageRating") or store_all.get("rating") or 0.0
    store_all["rating"] = best_rating
    store_all["averageRating"] = best_rating
    best_followers = store_all.get("followerCount") or store_all.get("followersCount") or 0
    store_all["followerCount"] = best_followers

    result = {"success": True, "store": _serialize(store_all)}
    set_cache(cache_key, result, ttl=600)  # 10 minutes
    return result

@router.put("/stores/{store_id}")
@limiter.limit("10/minute")
async def update_store(
    store_id: str,
    request: Request,
    name: Optional[str] = Form(None),
    name_ar: Optional[str] = Form(None),
    description: Optional[str] = Form(None),
    category: Optional[str] = Form(None),
    phone: Optional[str] = Form(None),
    whatsapp_phone: Optional[str] = Form(None),
    instagram_link: Optional[str] = Form(None),
    facebook_link: Optional[str] = Form(None),
    location_url: Optional[str] = Form(None),
    governorate: Optional[str] = Form(None),
    area: Optional[str] = Form(None),
    working_hours: Optional[str] = Form(None),
    opening_time: Optional[str] = Form(None),
    closing_time: Optional[str] = Form(None),
    logo: Optional[UploadFile] = File(None),
    banner: Optional[UploadFile] = File(None),
    package: Optional[str] = Form(None),
    store_type: Optional[str] = Form(None),
    delivery_cities: Optional[str] = Form(None),
    subscription_months: Optional[int] = Form(None),
    authorization: Optional[str] = Header(None)
):
    print(f"[UPDATE STORE] store_id={store_id}")
    print(f"[UPDATE STORE] Received: name={name}, name_ar={name_ar}, description={description is not None}, phone={phone}, whatsapp={whatsapp_phone}, governorate={governorate}, store_type={store_type}, package={package}, category={category}")
    print(f"[UPDATE STORE] Logo={logo is not None}, Banner={banner is not None}")
    
    # ✅ التحقق من الصلاحيات - فقط مالك المتجر أو الأدمن
    user_uid = await get_current_user_optional(authorization=authorization)
    if user_uid:
        store_doc = db.collection("stores").document(store_id).get()
        if store_doc.exists:
            store_owner = store_doc.to_dict().get("owner_uid", "")
            # Check if admin
            user_doc = db.collection("users").document(user_uid).get()
            is_admin = user_doc.exists and user_doc.to_dict().get("position") == "admin"
            is_owner = user_uid == store_owner
            if not is_admin and not is_owner:
                raise HTTPException(status_code=403, detail="ليس لديك صلاحية تعديل هذا المتجر")
    
    update_data = {}
    
    if name is not None: update_data["name"] = name
    if name_ar is not None: update_data["name_ar"] = name_ar
    if description is not None: update_data["description"] = description
    if category is not None: update_data["category"] = category
    if phone is not None: update_data["phone"] = phone
    if whatsapp_phone is not None: update_data["whatsapp_phone"] = whatsapp_phone
    if instagram_link is not None: update_data["instagram_link"] = instagram_link
    if facebook_link is not None: update_data["facebook_link"] = facebook_link
    if location_url is not None: update_data["location_url"] = location_url
    if package is not None: update_data["package"] = package.lower()
    if governorate is not None:
        update_data["governorate"] = governorate.lower().strip()
        update_data["location"] = governorate  # keep display field in sync
    if area is not None: update_data["area"] = area
    if store_type is not None: update_data["store_type"] = store_type
    
    if working_hours:
        update_data["working_hours"] = json.loads(working_hours)
    if opening_time:
        update_data["opening_time"] = opening_time
    if closing_time:
        update_data["closing_time"] = closing_time
    if delivery_cities:
        try:
            update_data["delivery_cities"] = json.loads(delivery_cities)
        except:
            update_data["delivery_cities"] = []

    if logo:
        from services.images import image_processor
        logo_bytes = await logo.read()
        logo_img = Image.open(io.BytesIO(logo_bytes)).convert("RGB")
        logo_img.thumbnail((300, 300))
        logo_buf = io.BytesIO()
        logo_img.save(logo_buf, format="WEBP", quality=85)
        logo_url = image_processor.upload_to_cloudinary(logo_buf.getvalue(), f"{store_id}_logo", folder="waynoh/stores", overwrite=True)
        update_data["logoUrl"] = logo_url

    if banner:
        from services.images import image_processor
        banner_bytes = await banner.read()
        banner_img = Image.open(io.BytesIO(banner_bytes)).convert("RGB")
        banner_img.thumbnail((1200, 500))
        banner_buf = io.BytesIO()
        banner_img.save(banner_buf, format="WEBP", quality=85)
        banner_url = image_processor.upload_to_cloudinary(banner_buf.getvalue(), f"{store_id}_banner", folder="waynoh/stores", overwrite=True)
        update_data["bannerUrl"] = banner_url

    # Handle subscription extension (before the main update)
    if subscription_months is not None and subscription_months > 0:
        now = datetime.utcnow()
        update_data["subscription_duration_months"] = subscription_months
        update_data["subscription_start"] = now
        update_data["subscription_end"] = now + relativedelta(months=subscription_months)
        update_data["subscription_status"] = "active"
        update_data["is_active"] = True
        update_data["last_notification_type"] = None
        print(f"[UPDATE STORE] Subscription extended by {subscription_months} months")

    print(f"[UPDATE STORE] Final update_data keys: {list(update_data.keys())}")
    
    if update_data:
        db.collection("stores").document(store_id).update(update_data)
        print(f"[UPDATE STORE] ✅ Updated {store_id} with {len(update_data)} fields")
        # ✅ مسح كاش المتاجر عشان التغييرات تظهر فوراً
        delete_cache(f"store:single:{store_id}")
        delete_cache("stores:*")
        # Re-index in Meilisearch
        updated = db.collection("stores").document(store_id).get().to_dict()
        if updated:
            meilisearch_service.index_store(store_id, updated)
        print(f"[UPDATE STORE] 🗑️ Cleared stores cache")
    else:
        print(f"[UPDATE STORE] ⚠️ No data to update for {store_id}")
        
    return {"success": True, "message": "Store updated successfully"}


# ── Subscription Endpoints ──────────────────────────────────────────

@router.get("/stores/{store_id}/subscription")
@limiter.limit("60/minute")
async def get_subscription_status(store_id: str, request: Request):
    """Return subscription details for a store (used by merchant subscription page)."""
    doc = db.collection("stores").document(store_id).get()
    if not doc.exists:
        raise HTTPException(status_code=404, detail="Store not found")

    store = doc.to_dict()
    sub_end = store.get("subscription_end")

    # Grandfathered stores (no subscription set)
    if sub_end is None:
        return {
            "store_id": store_id,
            "subscription_status": "active",
            "package": store.get("package", "standard"),
            "subscription_start": None,
            "subscription_end": None,
            "days_remaining": None,
            "subscription_duration_months": None,
            "is_lifetime": True
        }

    # Convert Firestore timestamp
    if hasattr(sub_end, 'timestamp'):
        sub_end_dt = sub_end.replace(tzinfo=None)
    else:
        sub_end_dt = sub_end

    sub_start = store.get("subscription_start")
    if sub_start and hasattr(sub_start, 'timestamp'):
        sub_start = sub_start.isoformat()

    days_remaining = (sub_end_dt - datetime.utcnow()).days
    if days_remaining < 0:
        days_remaining = 0

    return {
        "store_id": store_id,
        "subscription_status": store.get("subscription_status", "active"),
        "package": store.get("package", "standard"),
        "subscription_start": str(sub_start) if sub_start else None,
        "subscription_end": sub_end_dt.isoformat(),
        "days_remaining": days_remaining,
        "subscription_duration_months": store.get("subscription_duration_months"),
        "is_lifetime": False
    }


@router.post("/stores/{store_id}/renew")
@limiter.limit("5/minute")
async def request_renewal(store_id: str, request: Request, authorization: Optional[str] = Header(None)):
    """Store owner requests a subscription renewal. Creates a renewal request for admin."""
    user_uid = await get_current_user_optional(authorization=authorization)
    if not user_uid:
        raise HTTPException(status_code=401, detail="Authentication required")
        
    doc = db.collection("stores").document(store_id).get()
    if not doc.exists:
        raise HTTPException(status_code=404, detail="Store not found")

    store = doc.to_dict()
    
    # Ownership Check
    store_owner = store.get("owner_uid")
    if user_uid != store_owner:
        user_doc = db.collection("users").document(user_uid).get()
        is_admin = user_doc.exists and user_doc.to_dict().get("position") == "admin"
        if not is_admin:
            raise HTTPException(status_code=403, detail="ليس لديك صلاحية إرسال طلب تجديد لهذا المتجر")

    # Create renewal request document
    renewal_data = {
        "store_id": store_id,
        "store_name": store.get("name", ""),
        "current_package": store.get("package", "standard"),
        "current_status": store.get("subscription_status", "active"),
        "requested_at": datetime.utcnow(),
        "status": "pending",  # pending / approved / rejected
        "owner_uid": store.get("owner_uid")
    }
    db.collection("renewal_requests").add(renewal_data)

    # Send notification to admin (store this in Firestore notifications collection too)
    db.collection("notifications").add({
        "type": "renewal_request",
        "title": "طلب تجديد اشتراك",
        "body": f"المتجر '{store.get('name', '')}' يطلب تجديد الاشتراك",
        "store_id": store_id,
        "created_at": datetime.utcnow(),
        "read": False
    })

    return {"success": True, "message": "تم إرسال طلب التجديد بنجاح"}

@router.put("/stores/{store_id}/toggle-visibility")
@limiter.limit("20/minute")
async def toggle_store_visibility(store_id: str, request: Request, authorization: Optional[str] = Header(None)):
    try:
        # ✅ فقط الأدمن يقدر يغيّر الظهور
        user = await get_current_user_optional(authorization=authorization)
        if not user or user.get("position") != "admin":
            raise HTTPException(status_code=403, detail="فقط المسؤول يمكنه تعديل حالة المتجر")
        
        store_ref = db.collection("stores").document(store_id)
        store = store_ref.get()
        if not store.exists:
            raise HTTPException(status_code=404, detail="Store not found")
        
        current_status = store.to_dict().get("is_active", True)
        store_ref.update({"is_active": not current_status})
        # ✅ مسح الكاش
        delete_cache(f"store:single:{store_id}")
        delete_cache("stores:*")
        
        return {"success": True, "is_active": not current_status}
    except Exception as e:
        raise HTTPException(status_code=500, detail=str(e))

@router.put("/stores/{store_id}/toggle-verification")
@limiter.limit("20/minute")
async def toggle_store_verification(store_id: str, request: Request, authorization: Optional[str] = Header(None)):
    try:
        # ✅ فقط الأدمن يقدر يغيّر التوثيق
        user = await get_current_user_optional(authorization=authorization)
        if not user or user.get("position") != "admin":
            raise HTTPException(status_code=403, detail="فقط المسؤول يمكنه تعديل توثيق المتجر")
        
        store_ref = db.collection("stores").document(store_id)
        store = store_ref.get()
        if not store.exists:
            raise HTTPException(status_code=404, detail="Store not found")
        
        current_status = store.to_dict().get("isVerified", False)
        store_ref.update({"isVerified": not current_status})
        # ✅ مسح الكاش
        delete_cache(f"store:single:{store_id}")
        delete_cache("stores:*")
        
        return {"success": True, "isVerified": not current_status}
    except Exception as e:
        raise HTTPException(status_code=500, detail=str(e))

@router.delete("/stores/{store_id}")
@limiter.limit("5/minute")
async def delete_store(store_id: str, request: Request, authorization: Optional[str] = Header(None)):
    if store_id == "undefined":
        raise HTTPException(status_code=400, detail="Invalid store ID")
    
    # ✅ التحقق من الصلاحيات - فقط الأدمن يقدر يحذف
    user = await get_current_user_optional(authorization=authorization)
    if not user or user.get("position") != "admin":
        raise HTTPException(status_code=403, detail="فقط المسؤول يمكنه حذف المتاجر")
    
    doc = db.collection("stores").document(store_id).get()
    if not doc.exists:
        raise HTTPException(status_code=404, detail="Store not found")
    
    store_data = doc.to_dict()
    owner_uid = store_data.get("owner_uid")
    
    from services.images import image_processor
    
    deleted_images_count = 0
    deleted_products_count = 0
    
    # ──────────────────────────────────────────────
    # 1. Delete all products + their Cloudinary images
    # ──────────────────────────────────────────────
    try:
        products_query = db.collection("products").where("shop_id", "==", store_id).stream()
        for product_doc in products_query:
            p_data = product_doc.to_dict()
            
            # Delete product images from Cloudinary
            product_images = p_data.get("images", [])
            if isinstance(product_images, list):
                for img_url in product_images:
                    if img_url and "cloudinary" in str(img_url):
                        image_processor.delete_from_cloudinary(img_url)
                        deleted_images_count += 1
            
            # Delete thumbnail from Cloudinary
            thumb_url = p_data.get("thumbnail_url")
            if thumb_url and "cloudinary" in str(thumb_url):
                image_processor.delete_from_cloudinary(thumb_url)
                deleted_images_count += 1
            
            # Delete the product document
            db.collection("products").document(product_doc.id).delete()
            deleted_products_count += 1
        
        print(f"[DELETE STORE] Deleted {deleted_products_count} products, {deleted_images_count} product images")
    except Exception as e:
        print(f"[DELETE STORE] Error deleting products: {e}")
    
    # ──────────────────────────────────────────────
    # 2. Delete store images from Cloudinary (logo + banner)
    # ──────────────────────────────────────────────
    try:
        logo_url = store_data.get("logoUrl")
        banner_url = store_data.get("bannerUrl")
        
        if logo_url and "cloudinary" in str(logo_url):
            image_processor.delete_from_cloudinary(logo_url)
            print(f"[DELETE STORE] Deleted logo from Cloudinary")
        
        if banner_url and "cloudinary" in str(banner_url):
            image_processor.delete_from_cloudinary(banner_url)
            print(f"[DELETE STORE] Deleted banner from Cloudinary")
    except Exception as e:
        print(f"[DELETE STORE] Error deleting store images: {e}")
    
    # ──────────────────────────────────────────────
    # 3. Delete reviews for this store
    # ──────────────────────────────────────────────
    try:
        reviews_query = db.collection("reviews").where("store_id", "==", store_id).stream()
        reviews_deleted = 0
        for review_doc in reviews_query:
            db.collection("reviews").document(review_doc.id).delete()
            reviews_deleted += 1
        print(f"[DELETE STORE] Deleted {reviews_deleted} reviews")
    except Exception as e:
        print(f"[DELETE STORE] Error deleting reviews: {e}")
    
    # ──────────────────────────────────────────────
    # 4. Delete followers for this store
    # ──────────────────────────────────────────────
    try:
        followers_query = db.collection("followers").where("store_id", "==", store_id).stream()
        followers_deleted = 0
        for follower_doc in followers_query:
            db.collection("followers").document(follower_doc.id).delete()
            followers_deleted += 1
        print(f"[DELETE STORE] Deleted {followers_deleted} followers")
    except Exception as e:
        print(f"[DELETE STORE] Error deleting followers: {e}")
    
    # ──────────────────────────────────────────────
    # 5. Delete the store document itself
    # ──────────────────────────────────────────────
    db.collection("stores").document(store_id).delete()
    print(f"[DELETE STORE] Deleted store document: {store_id}")
    
    # ──────────────────────────────────────────────
    # 6. Delete the owner user (auth + firestore)
    # ──────────────────────────────────────────────
    if owner_uid:
        try:
            auth.delete_user(owner_uid)
            db.collection("users").document(owner_uid).delete()
            print(f"[DELETE STORE] Deleted owner user: {owner_uid}")
        except Exception as e:
            print(f"[DELETE STORE] Error deleting owner: {e}")
    
    # ──────────────────────────────────────────────
    # 7. Invalidate caches
    # ──────────────────────────────────────────────
    try:
        delete_cache(f"store:single:{store_id}")
        delete_cache("stores:list:*")
        delete_cache("stores:trending:*")
        delete_cache("stores:featured:*")
        delete_cache("products:list:*")
    except Exception as e:
        print(f"[DELETE STORE] Error clearing cache: {e}")
    
    # ──────────────────────────────────────────────
    # 8. Remove from Meilisearch
    # ──────────────────────────────────────────────
    meilisearch_service.remove_store(store_id)
    
    print(f"[DELETE STORE] ✅ Complete cleanup done for store {store_id}")
    return {
        "success": True, 
        "message": "تم حذف المتجر بالكامل",
        "details": {
            "products_deleted": deleted_products_count,
            "images_deleted": deleted_images_count
        }
    }

@router.post("/stores")
@limiter.limit("3/minute")
async def create_store(request: Request, name: str = Form(...), name_ar: Optional[str] = Form(None), phone: Optional[str] = Form(None), whatsapp_phone: Optional[str] = Form(None), instagram_link: Optional[str] = Form(None), facebook_link: Optional[str] = Form(None), location_url: Optional[str] = Form(None), store_type: str = Form(...), working_hours: Optional[str] = Form("{}"), delivery_cities: Optional[str] = Form("[]"), category: str = Form(...), location: str = Form(...), description: str = Form(...), email: str = Form(...), password: str = Form(...), image: UploadFile = File(...), banner: Optional[UploadFile] = File(None), package: str = Form("standard"), subscription_months: int = Form(1)):
    from services.images import image_processor

    # Read image bytes first
    logo_bytes_raw = await image.read()
    banner_bytes_raw = await banner.read() if banner else None
    print(f"[STORE] Logo bytes: {len(logo_bytes_raw)}, Banner bytes: {len(banner_bytes_raw) if banner_bytes_raw else 0}")

    # 1. Create user
    try:
        user = auth.create_user(email=email, password=password, display_name=name)
        db.collection("users").document(user.uid).set({"uid": user.uid, "name": name, "email": email, "position": "store", "store_id": None, "createdAt": firestore.SERVER_TIMESTAMP}, merge=True)
    except firebase_admin._auth_utils.EmailAlreadyExistsError:
        user = auth.get_user_by_email(email)
        db.collection("users").document(user.uid).set({"position": "store"}, merge=True)
    except Exception as e:
         raise HTTPException(status_code=400, detail=f"Error creating user: {str(e)}")

    # 2. Create store document first (without images)
    gov_val = location.lower().strip()
    store_data = {
        "name": name, 
        "name_ar": name_ar, 
        "phone": phone, 
        "whatsapp_phone": whatsapp_phone, 
        "instagram_link": instagram_link, 
        "facebook_link": facebook_link, 
        "location_url": location_url, 
        "store_type": store_type, 
        "working_hours": json.loads(working_hours or "{}"), 
        "delivery_cities": json.loads(delivery_cities or "[]"),
        "category": category, 
        "location": location, 
        "governorate": gov_val,
        "description": description, 
        "email": email, 
        "logoUrl": "", 
        "bannerUrl": None, 
        "owner_uid": user.uid, 
        "created_at": firestore.SERVER_TIMESTAMP, 
        "isVerified": False, 
        "is_active": True,
        "package": package.lower(),
        "subscription_duration_months": subscription_months,
        "subscription_start": datetime.utcnow(),
        "subscription_end": datetime.utcnow() + relativedelta(months=subscription_months),
        "subscription_status": "active",
        "last_notification_type": None
    }
    _, ref = db.collection("stores").add(store_data)
    store_id = ref.id
    print(f"[STORE] Created store doc: {store_id}")

    # 3. Upload images using store_id as fixed public_id (overwrite if exists)
    try:
        logo_img = Image.open(io.BytesIO(logo_bytes_raw)).convert("RGB")
        logo_img.thumbnail((300, 300))
        logo_buf = io.BytesIO()
        logo_img.save(logo_buf, format="WEBP", quality=85)
        print(f"[STORE] Uploading logo to Cloudinary...")
        logo_url = image_processor.upload_to_cloudinary(logo_buf.getvalue(), f"{store_id}_logo", folder="waynoh/stores", overwrite=True)
        print(f"[STORE] Logo uploaded: {logo_url}")
    except Exception as e:
        print(f"[STORE ERROR] Logo upload failed: {e}")
        logo_url = ""

    banner_url = None
    if banner_bytes_raw:
        try:
            banner_img = Image.open(io.BytesIO(banner_bytes_raw)).convert("RGB")
            banner_img.thumbnail((1200, 500))
            banner_buf = io.BytesIO()
            banner_img.save(banner_buf, format="WEBP", quality=85)
            print(f"[STORE] Uploading banner to Cloudinary...")
            banner_url = image_processor.upload_to_cloudinary(banner_buf.getvalue(), f"{store_id}_banner", folder="waynoh/stores", overwrite=True)
            print(f"[STORE] Banner uploaded: {banner_url}")
        except Exception as e:
            print(f"[STORE ERROR] Banner upload failed: {e}")

    # 4. Update store with image URLs
    ref.update({"logoUrl": logo_url, "bannerUrl": banner_url})
    print(f"[STORE] Updated store {store_id} with images. Logo: {logo_url}, Banner: {banner_url}")
    
    db.collection("users").document(user.uid).update({"store_id": store_id})

    # Sync Firebase Custom Claims so the merchant's ID token carries
    # `role=store` and `store_id=<id>`. This is REQUIRED for:
    #   - Firestore security rules to let them read chats where
    #     the store_id appears in `participants` (customer → store).
    #   - Firestore rules to let them read notifications addressed
    #     to their store_id.
    try:
        from services.custom_claims import sync_user_claims
        sync_user_claims(user.uid)
        # Force token revocation so the next getIdToken(true) on the client
        # picks up the fresh claims immediately instead of waiting up to 1h.
        try:
            auth.revoke_refresh_tokens(user.uid)
        except Exception as _rev_err:
            print(f"[STORE] Could not revoke refresh tokens for {user.uid}: {_rev_err}")
    except Exception as claim_err:
        print(f"[STORE] WARNING: failed to sync custom claims for {user.uid}: {claim_err}")

    # ✅ مسح كاش المتاجر عشان المتجر الجديد يظهر فوراً
    delete_cache("stores:*")
    
    # Index in Meilisearch
    store_data["id"] = store_id
    meilisearch_service.index_store(store_id, store_data)
    
    return {"success": True, "store_id": store_id}

# ── Subscription Endpoints ──────────────────────────────────────────────────

@router.get("/stores/{store_id}/subscription")
async def get_store_subscription(store_id: str):
    """Get subscription details for a store."""
    doc = db.collection("stores").document(store_id).get()
    if not doc.exists:
        raise HTTPException(status_code=404, detail="Store not found")
    store = doc.to_dict()
    sub_end = store.get("subscription_end")
    days_remaining = None
    is_lifetime = sub_end is None and store.get("subscription_status") != "inactive"
    if sub_end:
        if hasattr(sub_end, 'isoformat'):
            days_remaining = (sub_end - datetime.utcnow()).days
            sub_end = sub_end.isoformat()
        else:
            try:
                end_dt = datetime.fromisoformat(str(sub_end))
                days_remaining = (end_dt - datetime.utcnow()).days
                sub_end = end_dt.isoformat()
            except:
                pass
    sub_start = store.get("subscription_start")
    if sub_start and hasattr(sub_start, 'isoformat'):
        sub_start = sub_start.isoformat()
    return {
        "subscription_status": store.get("subscription_status", "active"),
        "subscription_end": sub_end,
        "subscription_start": str(sub_start) if sub_start else None,
        "subscription_duration_months": store.get("subscription_duration_months"),
        "days_remaining": days_remaining,
        "is_lifetime": is_lifetime,
        "package": store.get("package", "standard"),
    }

@router.post("/stores/{store_id}/renew")
async def request_renewal(store_id: str):
    """Store owner requests a subscription renewal (admin reviews)."""
    doc = db.collection("stores").document(store_id).get()
    if not doc.exists:
        raise HTTPException(status_code=404, detail="Store not found")
    store = doc.to_dict()
    # Create a renewal request document
    db.collection("subscription_renewals").add({
        "store_id": store_id,
        "store_name": store.get("name", ""),
        "requested_at": firestore.SERVER_TIMESTAMP,
        "status": "pending",
    })
    # Notify admins
    admin_docs = db.collection("users").where(filter=FieldFilter("position", "==", "admin")).stream()
    for admin_doc in admin_docs:
        admin = admin_doc.to_dict()
        db.collection("notifications").add({
            "userId": admin_doc.id,
            "title": "طلب تجديد اشتراك",
            "body": f"المتجر '{store.get('name', '')}' يطلب تجديد اشتراكه",
            "type": "subscription_renewal",
            "storeId": store_id,
            "read": False,
            "createdAt": firestore.SERVER_TIMESTAMP,
        })
    return {"success": True, "message": "Renewal request submitted"}

@router.post("/stores/{store_id}/follow")
@limiter.limit("30/minute")
async def toggle_follow(store_id: str, request: Request, body: FollowRequest):
    user_id = body.user_id
    action = body.action  # "follow", "unfollow", or None (toggle)
    print(f"[TOGGLE FOLLOW] user_id={user_id}, store_id={store_id}, action={action}")
    if store_id == "undefined" or user_id == "undefined":
        raise HTTPException(status_code=400, detail="Invalid ID")

    store_ref = db.collection("stores").document(store_id)
    follow_ref = db.collection("followers").document(f"{user_id}_{store_id}")
    
    transaction = db.transaction()
    
    @firestore.transactional
    def update_follow_in_transaction(transaction, store_ref, follow_ref):
        store_snap = store_ref.get(transaction=transaction)
        follow_snap = follow_ref.get(transaction=transaction)
        
        if not store_snap.exists:
            raise KeyError("Store not found")
            
        current_count = store_snap.to_dict().get("followerCount", 0)
        is_currently_following = follow_snap.exists
        print(f"[TOGGLE FOLLOW] currently_following={is_currently_following}, current_count={current_count}")
        
        # Determine what to do based on action
        if action == "follow":
            should_follow = True
        elif action == "unfollow":
            should_follow = False
        else:
            # Legacy toggle behavior
            should_follow = not is_currently_following
        
        # No-op if already in desired state
        if should_follow and is_currently_following:
            print(f"[TOGGLE FOLLOW] No-op: already following")
            return {"following": True, "count": current_count}
        if not should_follow and not is_currently_following:
            print(f"[TOGGLE FOLLOW] No-op: already not following")
            return {"following": False, "count": current_count}
        
        if should_follow:
            transaction.set(follow_ref, {
                "user_id": user_id, 
                "store_id": store_id, 
                "created_at": firestore.SERVER_TIMESTAMP
            })
            new_count = current_count + 1
            transaction.update(store_ref, {"followerCount": new_count})
            print(f"[TOGGLE FOLLOW] ✅ FOLLOWED — new_count={new_count}")
            return {"following": True, "count": new_count}
        else:
            transaction.delete(follow_ref)
            new_count = max(0, current_count - 1)
            transaction.update(store_ref, {"followerCount": new_count})
            print(f"[TOGGLE FOLLOW] ❌ UNFOLLOWED — new_count={new_count}")
            return {"following": False, "count": new_count}

    try:
        result = update_follow_in_transaction(transaction, store_ref, follow_ref)
        print(f"[TOGGLE FOLLOW] Result: {result}")
        return {"success": True, **result}
    except KeyError as e:
        raise HTTPException(status_code=404, detail=str(e))
    except Exception as e:
        print(f"[ERROR] Follow toggle: {e}")
        raise HTTPException(status_code=500, detail=str(e))

@router.get("/stores/{store_id}/is-following")
@router.get("/stores/{store_id}/follow/check")
async def check_is_following(
    store_id: str, 
    user_id: Optional[str] = Depends(get_current_user_optional)
):
    print(f"[CHECK FOLLOW] user_id={user_id}, store_id={store_id}")
    if store_id == "undefined":
        raise HTTPException(status_code=400, detail="Invalid Store ID")
    
    if not user_id or user_id == "undefined":
        return {"success": True, "is_following": False}
        
    try:
        follow_ref = db.collection("followers").document(f"{user_id}_{store_id}")
        doc = follow_ref.get()
        print(f"[CHECK FOLLOW] Exists: {doc.exists}")
        return {"success": True, "is_following": doc.exists}
    except Exception as e:
        print(f"[ERROR] Check follow: {e}")
        return {"success": False, "is_following": False}

@router.post("/stores/{store_id}/reviews")
async def add_review(
    store_id: str, 
    request: ReviewRequest
):
    user_id = request.user_id
    rating = request.rating
    comment = request.comment
    if store_id == "undefined": raise HTTPException(status_code=400)
    
    store_ref = db.collection("stores").document(store_id)
    review_ref = db.collection("reviews").document() 
    
    transaction = db.transaction()
    
    @firestore.transactional
    def add_review_tx(transaction, store_ref, review_ref):
        store_snap = store_ref.get(transaction=transaction)
        if not store_snap.exists: raise KeyError("Store not found")
        
        data = store_snap.to_dict()
        current_count = data.get("reviewsCount", 0)
        current_rating = data.get("averageRating", 0.0)
        
        transaction.set(review_ref, {
            "store_id": store_id,
            "user_id": user_id,
            "rating": rating,
            "comment": comment,
            "created_at": firestore.SERVER_TIMESTAMP
        })
        
        new_count = current_count + 1
        new_avg = ((current_rating * current_count) + rating) / new_count
        
        transaction.update(store_ref, {
            "reviewsCount": new_count,
            "averageRating": round(new_avg, 1)
        })
        
        return {"id": review_ref.id, "new_avg": round(new_avg, 1), "new_count": new_count}
        
    try:
        res = add_review_tx(transaction, store_ref, review_ref)
        # Clear store caches so cards show updated rating
        delete_cache("stores:*")
        delete_cache(f"store:{store_id}")
        return {"success": True, "review": res}
    except KeyError:
        raise HTTPException(status_code=404, detail="Store not found")
    except Exception as e:
        raise HTTPException(status_code=500, detail=str(e))

@router.get("/stores/{store_id}/reviews")
async def get_store_reviews(
    store_id: str,
    limit: int = 20,
    offset: int = 0
):
    """
    Get all reviews for a store
    
    Replaces client-side:
    const reviewsQuery = query(collection(db, 'reviews'), where('store_id', '==', storeId));
    const reviewsSnap = await getDocs(reviewsQuery);
    """
    try:
        if store_id == "undefined":
            raise HTTPException(status_code=400, detail="Invalid store ID")
        
        # Query reviews
        reviews_ref =db.collection('reviews')
        query = reviews_ref.where('store_id', '==', store_id)\
            .order_by('created_at', direction=firestore.Query.DESCENDING)\
            .limit(limit)\
            .offset(offset)
        
        docs = query.stream()
        
        reviews = []
        for doc in docs:
            review_data = _serialize(doc.to_dict())
            review_data['id'] = doc.id
            reviews.append(review_data)
        
        return {
            "success": True,
            "reviews": reviews,
            "count": len(reviews)
        }
    
    except Exception as e:
        print(f"Error getting reviews: {str(e)}")
        raise HTTPException(status_code=500, detail=f"فشل في جلب التقييمات: {str(e)}")

@router.get("/reviews/check")
async def check_user_review(
    user_id: str,
    store_id: str
):
    """
    Check if user has already reviewed a store
    
    Useful for preventing duplicate reviews
    """
    try:
        reviews_ref = db.collection('reviews')
        query = reviews_ref.where('user_id', '==', user_id).where('store_id', '==', store_id)
        
        docs = list(query.limit(1).stream())
        
        if docs:
            review_data = _serialize(docs[0].to_dict())
            review_data['id'] = docs[0].id
            return {
                "has_reviewed": True,
                "review": review_data
            }
        
        return {"has_reviewed": False, "review": None}
    
    except Exception as e:
        print(f"Error checking review: {str(e)}")
        raise HTTPException(status_code=500, detail=str(e))

@router.put("/reviews/{review_id}")
async def update_review(
    review_id: str,
    rating: Optional[float] = Form(None),
    comment: Optional[str] = Form(None)
):
    """
    Update an existing review
    
    Replaces client-side:
    await updateDoc(doc(db, 'reviews', reviewId), {...});
    """
    try:
        review_ref = db.collection('reviews').document(review_id)
        review_doc = review_ref.get()
        
        if not review_doc.exists:
            raise HTTPException(status_code=404, detail="Review not found")
        
        update_data = {}
        old_review = review_doc.to_dict()
        old_rating = old_review.get('rating')
        store_id = old_review.get('store_id')
        
        if rating is not None and rating != old_rating:
            update_data['rating'] = rating
            
            # Update store's average rating
            if store_id:
                store_ref = db.collection('stores').document(store_id)
                store_doc = store_ref.get()
                if store_doc.exists:
                    store_data = store_doc.to_dict()
                    current_avg = store_data.get('averageRating', 0.0)
                    review_count = store_data.get('reviewsCount', 0)
                    
                    if review_count > 0:
                        # Recalculate average: remove old rating, add new one
                        new_avg = ((current_avg * review_count) - old_rating + rating) / review_count
                        store_ref.update({'averageRating': round(new_avg, 1)})
        
        if comment is not None:
            update_data['comment'] = comment
        
        if update_data:
            review_ref.update(update_data)
        
        # Clear store caches so cards show updated rating
        if store_id:
            delete_cache("stores:*")
            delete_cache(f"store:{store_id}")
        
        return {"success": True, "message": "تم تحديث التقييم بنجاح"}
    
    except HTTPException:
        raise
    except Exception as e:
        print(f"Error updating review: {str(e)}")
        raise HTTPException(status_code=500, detail=f"فشل في تحديث التقييم: {str(e)}")

@router.post("/analytics/track-visit/{store_id}")
async def track_store_visit(store_id: str):
    if store_id == "undefined":
        raise HTTPException(status_code=400, detail="Invalid store ID")
    
    store_ref = db.collection("stores").document(store_id)
    store_doc = store_ref.get()
    if not store_doc.exists:
        raise HTTPException(status_code=404, detail="Store not found")
    
    data = store_doc.to_dict()
    current_visits = data.get("page_visits", 0)
    daily_visits = data.get("daily_visits", 0)
    last_reset = data.get("last_visit_reset", "") 
    
    today_str = datetime.now().strftime("%Y-%m-%d")
    
    update_data = {
        "page_visits": current_visits + 1,
        "last_visit_at": datetime.now().isoformat()
    }
    
    if last_reset != today_str:
        update_data["daily_visits"] = 1
        update_data["last_visit_reset"] = today_str
    else:
        update_data["daily_visits"] = daily_visits + 1
        
    store_ref.update(update_data)
    
    return {"success": True, "page_visits": current_visits + 1, "daily_visits": update_data.get("daily_visits", daily_visits + 1)}

@router.post("/analytics/search")
async def log_search(data: dict):
    query = data.get("query", "").strip()
    if not query or len(query) < 2:
        return {"success": False, "message": "Query too short"}
        
    log_entry = {
        "query": query,
        "filters": data.get("filters", {}),
        "results_count": data.get("results_count", 0),
        "timestamp": datetime.now().isoformat(),
        "created_at": firestore.SERVER_TIMESTAMP
    }
    
    db.collection("search_logs").add(log_entry)
    return {"success": True}

@router.post("/analytics/track-contact/{store_id}")
async def track_contact_click(store_id: str, contact_type: str = Form("whatsapp")):
    if store_id == "undefined":
        raise HTTPException(status_code=400, detail="Invalid store ID")
    
    store_ref = db.collection("stores").document(store_id)
    store = store_ref.get()
    if not store.exists:
        raise HTTPException(status_code=404, detail="Store not found")
    
    current_clicks = store.to_dict().get("contact_clicks", 0)
    store_ref.update({"contact_clicks": current_clicks + 1})
    
    return {"success": True, "contact_clicks": current_clicks + 1}

@router.post("/analytics/track-product-view/{product_id}")
async def track_product_view(product_id: str):
    if product_id == "undefined":
        raise HTTPException(status_code=400, detail="Invalid product ID")
    
    product_ref = db.collection("products").document(product_id)
    product_snap = product_ref.get()
    if not product_snap.exists:
        raise HTTPException(status_code=404, detail="Product not found")
    
    current_views = product_snap.to_dict().get("views", 0)
    product_ref.update({"views": current_views + 1})
    
    return {"success": True, "views": current_views + 1}

@router.get("/analytics/store/{store_id}")
async def get_store_analytics(store_id: str):
    if store_id == "undefined":
        raise HTTPException(status_code=400, detail="Invalid store ID")
    
    store = db.collection("stores").document(store_id).get()
    if not store.exists:
        raise HTTPException(status_code=404, detail="Store not found")
    
    data = store.to_dict()
    
    # COUNT products for this store
    products_query = db.collection("products").where(filter=FieldFilter("shop_id", "==", store_id)).stream()
    total_products = sum(1 for _ in products_query)
    
    return {
        "success": True,
        "analytics": {
            "page_visits": data.get("page_visits", 0),
            "contact_clicks": data.get("contact_clicks", 0),
            "total_products": total_products,
            "followers": data.get("followerCount", 0),
            "rating": data.get("averageRating") or data.get("rating") or 0.0,
        }
    }


@router.get("/stores/{store_id}/delivery-fees")
async def get_delivery_fees(store_id: str):
    """Get delivery fees for a store"""
    try:
        fees_doc = db.collection("stores").document(store_id).collection("settings").document("delivery_fees").get()
        
        if not fees_doc.exists:
            # Return default fees for all governorates
            default_fees = ShopDeliveryFees(
                shop_id=store_id,
                fees={},
                default_fee=3.0
            )
            return {"success": True, "delivery_fees": default_fees.to_dict()}
        
        fees_data = fees_doc.to_dict()
        delivery_fees = ShopDeliveryFees.from_dict(fees_data)
        
        return {"success": True, "delivery_fees": delivery_fees.to_dict()}
    
    except Exception as e:
        print(f"[ERROR] Get delivery fees: {e}")
        raise HTTPException(status_code=500, detail=str(e))


@router.put("/stores/{store_id}/delivery-fees")
async def update_delivery_fees(
    store_id: str,
    request: UpdateDeliveryFeesRequest
):
    """Update delivery fees for a store (Merchant/Admin only)"""
    try:
        # Validate that all fees are non-negative
        for gov, fee in request.fees.items():
            if fee < 0:
                raise HTTPException(status_code=400, detail=f"Fee for {gov} must be non-negative")
        
        if request.default_fee < 0:
            raise HTTPException(status_code=400, detail="Default fee must be non-negative")
        
        # Create/update delivery fees document
        delivery_fees = ShopDeliveryFees(
            shop_id=store_id,
            fees=request.fees,
            default_fee=request.default_fee
        )
        
        db.collection("stores").document(store_id).collection("settings").document("delivery_fees").set(
            delivery_fees.to_dict()
        )
        
        return {"success": True, "message": "Delivery fees updated successfully"}
    
    except HTTPException:
        raise
    except Exception as e:
        print(f"[ERROR] Update delivery fees: {e}")
        raise HTTPException(status_code=500, detail=str(e))
