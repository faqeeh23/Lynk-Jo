# routers/discounts.py
# Discounts & Sales Page – Products grouped by store

from fastapi import APIRouter, HTTPException, Request
from services.firebase import db
from limiter import limiter

router = APIRouter(prefix="/api", tags=["Discounts"])


# ═══════════════════════════════════════════════════════════════════════
# GET DISCOUNTS GROUPED BY STORE
# ═══════════════════════════════════════════════════════════════════════

@router.get("/discounts/by-store")
@limiter.limit("60/minute")
async def get_discounts_by_store(request: Request):
    """
    Returns all products that have an active discount (discount_percent > 0),
    grouped by store. Each group contains the store info and up to 20 products.
    Sorted by highest store max discount first.
    """
    try:
        # ── 1. Load all active stores (name, logo, banner) ──────────────
        stores_snap = db.collection("stores").stream()
        store_info: dict[str, dict] = {}
        for s_doc in stores_snap:
            s = s_doc.to_dict()
            if s.get("is_active") is False:
                continue
            store_info[s_doc.id] = {
                "id": s_doc.id,
                "name": s.get("name_ar") or s.get("name", ""),
                "logo": s.get("logoUrl") or s.get("logo", ""),
                "banner": s.get("bannerUrl") or s.get("banner", ""),
            }

        if not store_info:
            return {"success": True, "stores": []}

        # ── 2. Fetch all active products with discount ───────────────────
        products_snap = db.collection("products").stream()

        # Group by store_id
        grouped: dict[str, list] = {}

        for doc in products_snap:
            p = doc.to_dict()

            # Skip inactive
            if p.get("isActive") is False:
                continue

            # Must have discount
            try:
                disc = float(p.get("discount_percent", 0) or 0)
            except (ValueError, TypeError):
                disc = 0.0
            if disc <= 0:
                continue

            shop_id = p.get("shop_id", "")
            if not shop_id or shop_id not in store_info:
                continue

            # Build lightweight product dict
            price = 0.0
            try:
                price = float(p.get("price", 0) or 0)
            except (ValueError, TypeError):
                pass

            product = {
                "id": doc.id,
                "name": p.get("name_ar") or p.get("name", ""),
                "price": price,
                "discount_percent": disc,
                "discounted_price": round(price * (1 - disc / 100), 2),
                "image": (p.get("images") or [""])[0] if isinstance(p.get("images"), list) else p.get("imageUrl", ""),
                "shop_id": shop_id,
                "store_name": store_info[shop_id]["name"],
                "store_logo": store_info[shop_id]["logo"],
            }

            if shop_id not in grouped:
                grouped[shop_id] = []
            grouped[shop_id].append(product)

        # ── 3. Build result: sort each store's products by discount desc ──
        result_stores = []
        for shop_id, products in grouped.items():
            products.sort(key=lambda x: x["discount_percent"], reverse=True)
            max_disc = products[0]["discount_percent"]
            result_stores.append({
                **store_info[shop_id],
                "max_discount": max_disc,
                "products": products[:20],
                "total_offers": len(products),
            })

        # Sort stores by highest max discount
        result_stores.sort(key=lambda x: x["max_discount"], reverse=True)

        return {
            "success": True,
            "stores": result_stores,
            "total_stores": len(result_stores),
        }

    except Exception as e:
        print(f"[ERROR] get_discounts_by_store: {e}")
        raise HTTPException(status_code=500, detail="حدث خطأ في تحميل التخفيضات")
