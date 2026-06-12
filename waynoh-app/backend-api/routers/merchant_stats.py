"""
Merchant Stats/Reports API — analytics for store owners
"""
from fastapi import APIRouter, HTTPException, Depends
from services.firebase import db, _serialize
from auth_middleware import require_authenticated
from google.cloud.firestore import FieldFilter
from datetime import datetime, timedelta

router = APIRouter(tags=["Merchant Stats"])


@router.get("/merchant/stats/{store_id}")
async def get_merchant_stats(
    store_id: str,
    user_id: str = Depends(require_authenticated),
):
    """
    Get comprehensive stats for a store.
    Returns: total orders, revenue, products, pending orders, monthly breakdown.
    """
    try:
        # Verify store ownership
        store_doc = db.collection("stores").document(store_id).get()
        if not store_doc.exists:
            raise HTTPException(status_code=404, detail="المتجر غير موجود")

        store_data = store_doc.to_dict()
        owner_id = (
            store_data.get("ownerId")
            or store_data.get("owner_id")
            or store_data.get("owner_uid")
        )
        store_email = store_data.get("email")

        # Also check by email
        is_owner = owner_id == user_id
        if not is_owner and store_email:
            user_doc = db.collection("users").document(user_id).get()
            if user_doc.exists and user_doc.to_dict().get("email") == store_email:
                is_owner = True

        if not is_owner:
            raise HTTPException(status_code=403, detail="غير مصرح")

        # Count products
        products_ref = db.collection("products").where(
            filter=FieldFilter("shop_id", "==", store_id)
        )
        products = list(products_ref.stream())
        total_products = len(products)

        # Fetch all orders for this store
        orders_ref = db.collection("orders").where(
            filter=FieldFilter("shop_id", "==", store_id)
        )
        orders = list(orders_ref.stream())

        total_orders = len(orders)
        total_revenue = 0.0
        pending_count = 0
        confirmed_count = 0
        delivered_count = 0
        cancelled_count = 0

        # Monthly revenue (last 6 months)
        now = datetime.utcnow()
        monthly = {}
        for i in range(6):
            month_date = now - timedelta(days=30 * i)
            key = month_date.strftime("%Y-%m")
            monthly[key] = {"orders": 0, "revenue": 0.0}

        for order_doc in orders:
            order = order_doc.to_dict()
            status = order.get("status", "")
            price = float(order.get("total_price", 0))

            if status == "pending":
                pending_count += 1
            elif status in ("confirmed", "processing"):
                confirmed_count += 1
            elif status == "delivered":
                delivered_count += 1
                total_revenue += price
            elif status == "cancelled":
                cancelled_count += 1

            # Monthly breakdown
            created_at = order.get("created_at")
            if created_at:
                try:
                    if hasattr(created_at, "timestamp"):
                        order_date = created_at
                    else:
                        order_date = datetime.fromisoformat(str(created_at))
                    month_key = order_date.strftime("%Y-%m")
                    if month_key in monthly:
                        monthly[month_key]["orders"] += 1
                        if status == "delivered":
                            monthly[month_key]["revenue"] += price
                except Exception:
                    pass

        # Follower count (unified: 'followers' collection)
        followers_ref = db.collection("followers").where(
            filter=FieldFilter("store_id", "==", store_id)
        )
        follower_count = len(list(followers_ref.stream()))

        return {
            "success": True,
            "stats": {
                "total_products": total_products,
                "total_orders": total_orders,
                "total_revenue": round(total_revenue, 2),
                "pending_orders": pending_count,
                "confirmed_orders": confirmed_count,
                "delivered_orders": delivered_count,
                "cancelled_orders": cancelled_count,
                "followers": follower_count,
                "monthly": monthly,
                "store_name": store_data.get("name", ""),
            },
        }

    except HTTPException:
        raise
    except Exception as e:
        print(f"[ERROR] Merchant stats: {e}")
        raise HTTPException(status_code=500, detail=str(e))
