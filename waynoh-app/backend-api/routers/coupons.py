from fastapi import APIRouter, HTTPException, Depends, Request
from pydantic import BaseModel
from typing import Optional
from services.firebase import db, firestore, _serialize
from auth_middleware import require_authenticated, verify_admin_user
from limiter import limiter
from datetime import datetime

router = APIRouter(tags=["Coupons"])


class CreateCouponRequest(BaseModel):
    code: str
    type: str  # "percentage" or "fixed"
    value: float  # discount percentage (e.g. 10) or fixed amount (e.g. 2.0)
    min_order: float = 0.0
    max_uses: int = 0  # 0 = unlimited
    expires_at: Optional[str] = None  # ISO date string
    starts_at: Optional[str] = None   # ISO date string — coupon not valid before this
    ends_at: Optional[str] = None     # alias for expires_at for clarity; takes precedence


class ValidateCouponRequest(BaseModel):
    code: str
    store_id: str
    order_total: float


@router.post("/coupons")
@limiter.limit("10/minute")
async def create_coupon(
    request: Request,
    payload: CreateCouponRequest,
    user_id: str = Depends(require_authenticated),
):
    """Create a coupon (merchant only)"""
    if not user_id:
        raise HTTPException(status_code=401, detail="Authentication required")

    if payload.type not in ("percentage", "fixed"):
        raise HTTPException(
            status_code=400, detail="Type must be 'percentage' or 'fixed'"
        )

    if payload.value <= 0:
        raise HTTPException(status_code=400, detail="Value must be positive")

    if payload.type == "percentage" and payload.value > 100:
        raise HTTPException(
            status_code=400, detail="Percentage cannot exceed 100"
        )

    try:
        # Find the store owned by this user
        stores_query = (
            db.collection("stores").where("owner_id", "==", user_id).limit(1).get()
        )
        if not stores_query:
            raise HTTPException(status_code=403, detail="You don't own a store")

        store_id = stores_query[0].id

        # Check code uniqueness for this store
        existing = (
            db.collection("coupons")
            .where("store_id", "==", store_id)
            .where("code", "==", payload.code.strip().upper())
            .limit(1)
            .get()
        )
        if len(existing) > 0:
            raise HTTPException(
                status_code=400, detail="كود الكوبون مستخدم بالفعل"
            )

        coupon_data = {
            "code": payload.code.strip().upper(),
            "store_id": store_id,
            "type": payload.type,
            "value": payload.value,
            "min_order": payload.min_order,
            "max_uses": payload.max_uses,
            "used_count": 0,
            "active": True,
            "created_at": firestore.SERVER_TIMESTAMP,
            "expires_at": payload.ends_at or payload.expires_at,
            "starts_at": payload.starts_at,
        }

        ref = db.collection("coupons").add(coupon_data)
        return {"id": ref[1].id, "message": "تم إنشاء الكوبون بنجاح"}

    except HTTPException:
        raise
    except Exception as e:
        print(f"[COUPON] Error creating coupon: {e}")
        raise HTTPException(status_code=500, detail=str(e))


@router.get("/coupons/store/{store_id}")
@limiter.limit("30/minute")
async def get_store_coupons(
    request: Request,
    store_id: str,
    user_id: str = Depends(require_authenticated),
):
    """Get coupons for a store (merchant only)"""
    try:
        coupons = (
            db.collection("coupons")
            .where("store_id", "==", store_id)
            .get()
        )

        results = []
        for c in coupons:
            data = _serialize(c.to_dict())
            data["id"] = c.id
            results.append(data)

        # Sort by created_at descending in Python (avoids composite index)
        results.sort(key=lambda x: x.get("created_at", ""), reverse=True)

        return {"coupons": results}
    except Exception as e:
        print(f"[COUPON] Error fetching store coupons: {e}")
        raise HTTPException(status_code=500, detail=str(e))


@router.post("/coupons/validate")
@limiter.limit("20/minute")
async def validate_coupon(
    request: Request,
    payload: ValidateCouponRequest,
    user_id: str = Depends(require_authenticated),
):
    """Validate a coupon and return the discount amount"""
    if not user_id:
        raise HTTPException(status_code=401, detail="Authentication required")

    try:
        code = payload.code.strip().upper()

        # Find coupon — check store-specific first, then global
        coupons = (
            db.collection("coupons")
            .where("store_id", "==", payload.store_id)
            .where("code", "==", code)
            .limit(1)
            .get()
        )

        if not coupons:
            # Try global coupons (from referral point redemption)
            coupons = (
                db.collection("coupons")
                .where("store_id", "==", "global")
                .where("code", "==", code)
                .limit(1)
                .get()
            )

        if not coupons:
            return {
                "valid": False,
                "message": "كود الكوبون غير صالح",
            }

        coupon = coupons[0].to_dict()
        coupon_id = coupons[0].id

        # Check ownership for global (referral) coupons — only the owner can use them
        if coupon.get("store_id") == "global":
            owner_uid = coupon.get("owner_uid")
            if owner_uid and owner_uid != user_id:
                return {
                    "valid": False,
                    "message": "هذا الكوبون خاص بحساب آخر ولا يمكنك استخدامه",
                }

        # Check active
        if not coupon.get("active", True):
            return {"valid": False, "message": "هذا الكوبون غير نشط"}

        # Check start date (scheduled coupon)
        starts_at = coupon.get("starts_at")
        if starts_at:
            try:
                start_date = datetime.fromisoformat(
                    starts_at.replace("Z", "+00:00")
                )
                if datetime.now(start_date.tzinfo) < start_date:
                    return {"valid": False, "message": "هذا الكوبون لم يبدأ بعد"}
            except Exception:
                pass

        # Check expiry
        expires_at = coupon.get("expires_at")
        if expires_at:
            try:
                expiry_date = datetime.fromisoformat(
                    expires_at.replace("Z", "+00:00")
                )
                if datetime.now(expiry_date.tzinfo) > expiry_date:
                    return {"valid": False, "message": "انتهت صلاحية الكوبون"}
            except Exception:
                pass

        # Check max uses
        max_uses = coupon.get("max_uses", 0)
        used_count = coupon.get("used_count", 0)
        if max_uses > 0 and used_count >= max_uses:
            return {
                "valid": False,
                "message": "تم استنفاد عدد الاستخدامات المتاحة",
            }

        # Check min order
        min_order = coupon.get("min_order", 0)
        if payload.order_total < min_order:
            return {
                "valid": False,
                "message": f"الحد الأدنى للطلب {min_order} دينار",
            }

        # Calculate discount
        coupon_type = coupon.get("type", "percentage")
        value = coupon.get("value", 0)

        if coupon_type == "percentage":
            discount = round(payload.order_total * value / 100, 2)
        else:
            discount = min(value, payload.order_total)

        return {
            "valid": True,
            "coupon_id": coupon_id,
            "code": code,
            "type": coupon_type,
            "value": value,
            "discount": discount,
            "message": f"تم تطبيق خصم {discount} دينار",
        }

    except Exception as e:
        print(f"[COUPON] Error validating coupon: {e}")
        raise HTTPException(status_code=500, detail=str(e))


class UseCouponRequest(BaseModel):
    store_id: Optional[str] = None
    store_name: Optional[str] = None
    discount_amount: Optional[float] = None
    order_total: Optional[float] = None


@router.post("/coupons/{coupon_id}/use")
@limiter.limit("10/minute")
async def use_coupon(
    request: Request,
    coupon_id: str,
    user_id: str = Depends(require_authenticated),
):
    """Increment the used_count of a coupon after order placement.
    Note: compensation logging happens on delivery (update_order_status).
    """
    try:
        coupon_ref = db.collection("coupons").document(coupon_id)
        coupon_ref.update({"used_count": firestore.Increment(1)})
        return {"success": True}
    except Exception as e:
        print(f"[COUPON] Error using coupon: {e}")
        raise HTTPException(status_code=500, detail=str(e))


@router.delete("/coupons/{coupon_id}")
@limiter.limit("10/minute")
async def delete_coupon(
    request: Request,
    coupon_id: str,
    user_id: str = Depends(require_authenticated),
):
    """Delete a coupon (merchant only)"""
    try:
        coupon_ref = db.collection("coupons").document(coupon_id)
        coupon_doc = coupon_ref.get()
        if not coupon_doc.exists:
            raise HTTPException(status_code=404, detail="Coupon not found")

        # Verify ownership
        coupon_data = coupon_doc.to_dict()
        stores_query = (
            db.collection("stores").where("owner_id", "==", user_id).limit(1).get()
        )
        if not stores_query or stores_query[0].id != coupon_data.get("store_id"):
            raise HTTPException(status_code=403, detail="Not your coupon")

        coupon_ref.delete()
        return {"success": True, "message": "تم حذف الكوبون"}

    except HTTPException:
        raise
    except Exception as e:
        print(f"[COUPON] Error deleting coupon: {e}")
        raise HTTPException(status_code=500, detail=str(e))


@router.patch("/coupons/{coupon_id}/toggle")
@limiter.limit("10/minute")
async def toggle_coupon(
    request: Request,
    coupon_id: str,
    user_id: str = Depends(require_authenticated),
):
    """Toggle coupon active status"""
    try:
        coupon_ref = db.collection("coupons").document(coupon_id)
        coupon_doc = coupon_ref.get()
        if not coupon_doc.exists:
            raise HTTPException(status_code=404, detail="Coupon not found")

        coupon_data = coupon_doc.to_dict()
        new_status = not coupon_data.get("active", True)
        coupon_ref.update({"active": new_status})

        return {
            "success": True,
            "active": new_status,
            "message": "تم تفعيل الكوبون" if new_status else "تم تعطيل الكوبون",
        }

    except HTTPException:
        raise
    except Exception as e:
        print(f"[COUPON] Error toggling coupon: {e}")
        raise HTTPException(status_code=500, detail=str(e))


# ═══════════════════════════════════════════════════════════════
# ADMIN: Global Coupon Compensation Report
# ═══════════════════════════════════════════════════════════════

@router.get("/admin/coupon-compensation")
@limiter.limit("30/minute")
async def get_coupon_compensation(
    request: Request,
    token: dict = Depends(verify_admin_user),  # 🔒 Admin only
    include_compensated: bool = False,
):
    user_id = token.get("uid")
    """
    Admin endpoint — returns stores grouped with total discount amounts owed.
    Only returns uncompensated records by default.
    """
    try:
        query = db.collection("global_coupon_usage")
        if not include_compensated:
            query = query.where("compensated", "==", False)

        records = query.get()

        # Group by store_id
        store_map: dict = {}
        for doc in records:
            data = doc.to_dict()
            sid = data.get("store_id", "unknown")
            if sid not in store_map:
                store_map[sid] = {
                    "store_id": sid,
                    "store_name": data.get("store_name", ""),
                    "total_discount": 0.0,
                    "usage_count": 0,
                    "records": [],
                }
            store_map[sid]["total_discount"] = round(
                store_map[sid]["total_discount"] + (data.get("discount_amount") or 0.0), 2
            )
            store_map[sid]["usage_count"] += 1
            store_map[sid]["records"].append({
                "id": doc.id,
                "coupon_code": data.get("coupon_code", ""),
                "discount_amount": data.get("discount_amount", 0.0),
                "order_total": data.get("order_total", 0.0),
                "used_at": data["used_at"].isoformat() if hasattr(data.get("used_at"), "isoformat") else str(data.get("used_at", "")),
                "compensated": data.get("compensated", False),
            })

        stores = sorted(store_map.values(), key=lambda x: x["total_discount"], reverse=True)
        total_owed = round(sum(s["total_discount"] for s in stores), 2)

        return {
            "stores": stores,
            "total_owed": total_owed,
            "include_compensated": include_compensated,
        }

    except Exception as e:
        print(f"[COUPON ADMIN] Error: {e}")
        raise HTTPException(status_code=500, detail=str(e))


@router.patch("/admin/coupon-compensation/{store_id}/mark-compensated")
@limiter.limit("10/minute")
async def mark_store_compensated(
    request: Request,
    store_id: str,
    token: dict = Depends(verify_admin_user),  # 🔒 Admin only
):
    user_id = token.get("uid")
    """Mark all pending compensation records for a store as paid."""
    try:
        records = (
            db.collection("global_coupon_usage")
            .where("store_id", "==", store_id)
            .where("compensated", "==", False)
            .get()
        )
        count = 0
        for doc in records:
            doc.reference.update({"compensated": True, "compensated_by": user_id})
            count += 1

        return {"success": True, "marked_count": count, "store_id": store_id}

    except Exception as e:
        print(f"[COUPON ADMIN] Mark compensated error: {e}")
        raise HTTPException(status_code=500, detail=str(e))
