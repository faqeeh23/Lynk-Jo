from fastapi import APIRouter, HTTPException, Request, Depends
from google.cloud.firestore_v1.base_query import FieldFilter
from auth_middleware import verify_admin_user
from services.firebase import db
from services.redis_cache import get_cache, set_cache
from datetime import datetime, timedelta

router = APIRouter()

# ═══════════════════════════════════════════════════════════════════════
# ADMIN: GET STORE STATISTICS  
# ═══════════════════════════════════════════════════════════════════════

@router.get("/api/admin/stores/stats")
async def get_store_statistics(
    request: Request,
    current_user: dict = Depends(verify_admin_user)
):
    """
    Get comprehensive statistics for all stores (admin only).
    Includes: products count, orders count, success rate, etc.
    Cache TTL: 5 minutes
    """
    try:
        # Admin access already verified by verify_admin_user dependency
        
        # Check cache first
        cache_key = "admin:stores:stats"
        cached_stats = get_cache(cache_key)
        if cached_stats:
            return {"success": True, "stats": cached_stats, "cached": True}
        
        # Fetch all stores
        stores_query = db.collection('stores').stream()
        stats_list = []
        
        for store_doc in stores_query:
            store_data = store_doc.to_dict()
            store_id = store_doc.id
            
            # Count products for this store
            try:
                products_count = db.collection('products').where(filter=FieldFilter('shop_id', '==', store_id)).count().get()[0][0].value
            except:
                products_count = 0
            
            # Count total orders
            try:
                total_orders = db.collection('orders').where(filter=FieldFilter('store_id', '==', store_id)).count().get()[0][0].value
            except:
                total_orders = 0
            
            # Successful orders
            try:
                successful_orders = db.collection('orders').where(filter=FieldFilter('store_id', '==', store_id)).where(filter=FieldFilter('status', '==', 'success')).count().get()[0][0].value
            except:
                successful_orders = 0
            
            # Failed orders
            try:
                failed_orders_query = db.collection('orders').where(filter=FieldFilter('store_id', '==', store_id)).where(filter=FieldFilter('status', 'in', ['failed', 'cancelled'])).stream()
                failed_orders = sum(1 for _ in failed_orders_query)
            except:
                failed_orders = 0
            
            # Calculate success rate
            success_rate = (successful_orders / total_orders * 100) if total_orders > 0 else 0.0
            
            # Add to stats list
            stats_list.append({
                "store_id": store_id,
                "store_name": store_data.get("name_ar") or store_data.get("name") or "متجر بدون اسم",
                "store_logo": store_data.get("logoUrl") or store_data.get("logo"),
                "total_products": products_count,
                "total_orders": total_orders,
                "successful_orders": successful_orders,
                "failed_orders": failed_orders,
                "success_rate": round(success_rate, 2),
                "is_active": store_data.get("is_active", True),
                "package": store_data.get("package", "standard"),
            })
        
        # Sort by total orders (descending)
        stats_list.sort(key=lambda x: x['total_orders'], reverse=True)
        
        # Cache for 5 minutes
        set_cache(cache_key, stats_list, ttl=300)
        
        return {"success": True, "stats": stats_list, "total_stores": len(stats_list), "cached": False}
        
    except HTTPException:
        raise
    except Exception as e:
        print(f"[ERROR] Failed to get store statistics: {e}")
        raise HTTPException(status_code=500, detail=f"خطأ في تحميل الإحصائيات: {str(e)}")


# ═══════════════════════════════════════════════════════════════════════
# ADMIN: PLATFORM KPI DASHBOARD
# ═══════════════════════════════════════════════════════════════════════

@router.get("/api/admin/kpi")
async def get_platform_kpi(
    request: Request,
    current_user: dict = Depends(verify_admin_user)
):
    """
    Get platform-wide KPI stats for the admin dashboard.
    Returns: total_orders, total_users, total_stores, stores_count, total_products,
    banners_count, total_revenue, pending_orders
    Cache TTL: 5 minutes
    """
    try:
        cache_key = "admin:platform:kpi:v2"
        cached = get_cache(cache_key)
        if cached:
            return {"success": True, "kpi": cached, "cached": True}

        # Total orders
        try:
            total_orders = db.collection('orders').count().get()[0][0].value
        except Exception:
            total_orders = 0

        # Total users
        try:
            total_users = db.collection('users').count().get()[0][0].value
        except Exception:
            total_users = 0

        # Total stores
        try:
            total_stores = db.collection('stores').count().get()[0][0].value
        except Exception:
            total_stores = 0

        # Total products
        try:
            total_products = db.collection('products').count().get()[0][0].value
        except Exception:
            total_products = 0

        # Total revenue (sum of order totals for delivered/success)
        total_revenue = 0.0
        try:
            delivered_orders = db.collection('orders').where(
                filter=FieldFilter('status', 'in', ['delivered', 'success'])
            ).stream()
            for order_doc in delivered_orders:
                order_data = order_doc.to_dict()
                total_revenue += float(order_data.get('total', 0) or 0)
        except Exception as e:
            print(f"[KPI] Revenue calculation error: {e}")

        # Pending orders count
        try:
            pending_orders = db.collection('orders').where(
                filter=FieldFilter('status', '==', 'pending')
            ).count().get()[0][0].value
        except Exception:
            pending_orders = 0

        # Banners (Flutter admin "نظرة سريعة" expects banners_count)
        try:
            banners_count = db.collection('banners').count().get()[0][0].value
        except Exception:
            banners_count = 0

        kpi = {
            "total_orders": total_orders,
            "total_users": total_users,
            "total_stores": total_stores,
            "total_products": total_products,
            "total_revenue": round(total_revenue, 2),
            "pending_orders": pending_orders,
            "banners_count": banners_count,
            "stores_count": total_stores,
        }

        set_cache(cache_key, kpi, ttl=300)

        return {"success": True, "kpi": kpi, "cached": False}

    except HTTPException:
        raise
    except Exception as e:
        print(f"[ERROR] Failed to get platform KPI: {e}")
        raise HTTPException(status_code=500, detail=f"خطأ في تحميل المؤشرات: {str(e)}")


# ═══════════════════════════════════════════════════════════════════════
# F9: DAILY REVENUE CHART
# ═══════════════════════════════════════════════════════════════════════

@router.get("/api/admin/stats/revenue")
async def get_revenue_chart(
    request: Request,
    days: int = 30,
    current_user: dict = Depends(verify_admin_user),
):
    """
    Returns daily revenue for the last `days` days (default 30).
    Response: { dates: [...], amounts: [...] }
    Cache TTL: 10 minutes
    """
    if days < 1 or days > 365:
        raise HTTPException(status_code=400, detail="days must be between 1 and 365")

    cache_key = f"admin:stats:revenue:{days}"
    cached = get_cache(cache_key)
    if cached:
        return {"success": True, **cached, "cached": True}

    cutoff = datetime.utcnow() - timedelta(days=days)
    daily: dict[str, float] = {}

    # Build an empty date map so days with zero revenue appear
    for i in range(days):
        day = (cutoff + timedelta(days=i + 1)).strftime("%Y-%m-%d")
        daily[day] = 0.0

    try:
        for order_doc in db.collection("orders").stream():
            data = order_doc.to_dict()
            status = (data.get("status") or "").lower()
            if status not in ("delivered", "success", "completed"):
                continue
            created = data.get("created_at") or data.get("createdAt")
            if created is None:
                continue
            if hasattr(created, "isoformat"):
                created_dt = created
            else:
                try:
                    created_dt = datetime.fromisoformat(str(created))
                except Exception:
                    continue
            if created_dt < cutoff:
                continue
            day_key = created_dt.strftime("%Y-%m-%d")
            if day_key in daily:
                daily[day_key] += float(data.get("total") or 0)
    except Exception as e:
        print(f"[REVENUE] Error: {e}")

    sorted_days = sorted(daily.keys())
    result = {
        "dates": sorted_days,
        "amounts": [round(daily[d], 2) for d in sorted_days],
    }
    set_cache(cache_key, result, ttl=600)
    return {"success": True, **result, "cached": False}


# ═══════════════════════════════════════════════════════════════════════
# F9: TOP SELLING PRODUCTS
# ═══════════════════════════════════════════════════════════════════════

@router.get("/api/admin/stats/top-products")
async def get_top_products(
    request: Request,
    limit: int = 10,
    current_user: dict = Depends(verify_admin_user),
):
    """
    Returns the top `limit` products by number of times they appear in orders.
    Cache TTL: 10 minutes
    """
    cache_key = f"admin:stats:top-products:{limit}"
    cached = get_cache(cache_key)
    if cached:
        return {"success": True, "products": cached, "cached": True}

    counts: dict[str, dict] = {}
    try:
        for order_doc in db.collection("orders").stream():
            data = order_doc.to_dict()
            items = data.get("items") or []
            for item in items:
                pid = str(item.get("product_id") or item.get("id") or "")
                if not pid:
                    continue
                if pid not in counts:
                    counts[pid] = {
                        "product_id": pid,
                        "name": item.get("name_ar") or item.get("name") or pid,
                        "image_url": item.get("image_url") or item.get("thumbnail_url") or "",
                        "total_sold": 0,
                    }
                counts[pid]["total_sold"] += int(item.get("quantity") or 1)
    except Exception as e:
        print(f"[TOP-PRODUCTS] Error: {e}")

    sorted_products = sorted(counts.values(), key=lambda x: x["total_sold"], reverse=True)[:limit]
    set_cache(cache_key, sorted_products, ttl=600)
    return {"success": True, "products": sorted_products, "cached": False}


# ═══════════════════════════════════════════════════════════════════════
# F9: ORDER STATUS DISTRIBUTION
# ═══════════════════════════════════════════════════════════════════════

@router.get("/api/admin/stats/order-status-distribution")
async def get_order_status_distribution(
    request: Request,
    current_user: dict = Depends(verify_admin_user),
):
    """
    Returns count of orders grouped by status.
    Cache TTL: 10 minutes
    """
    cache_key = "admin:stats:order-status-dist"
    cached = get_cache(cache_key)
    if cached:
        return {"success": True, "distribution": cached, "cached": True}

    dist: dict[str, int] = {}
    try:
        for order_doc in db.collection("orders").stream():
            status = (order_doc.to_dict().get("status") or "unknown").lower()
            dist[status] = dist.get(status, 0) + 1
    except Exception as e:
        print(f"[ORDER-DIST] Error: {e}")

    result = [{"status": k, "count": v} for k, v in dist.items()]
    set_cache(cache_key, result, ttl=600)
    return {"success": True, "distribution": result, "cached": False}
