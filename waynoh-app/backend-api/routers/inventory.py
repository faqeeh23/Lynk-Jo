from fastapi import APIRouter, HTTPException, Request
from typing import Optional
from google.cloud.firestore import FieldFilter
from services.firebase import db, _serialize
from services.redis_cache import delete_cache

router = APIRouter()

# ═══════════════════════════════════════════════════════════════════════
# INVENTORY MANAGEMENT ENDPOINTS
# ═══════════════════════════════════════════════════════════════════════

@router.put("/api/products/{product_id}/inventory")
async def update_product_inventory(product_id: str, request: Request):
    """
    Update product stock quantity.
    Supports three actions: set, add, subtract
    
    Body:
    {
        "quantity": int,
        "action": "set" | "add" | "subtract",
        "track_inventory": bool (optional)
    }
    """
    try:
        product_ref = db.collection("products").document(product_id)
        product_doc = product_ref.get()
        
        if not product_doc.exists:
            raise HTTPException(status_code=404, detail="المنتج غير موجود")
        
        body = await request.json()
        new_quantity = body.get("quantity")
        action = body.get("action", "set")  # default: set
        track_inventory = body.get("track_inventory")
        
        if new_quantity is None:
            raise HTTPException(status_code=400, detail="الكمية مطلوبة")
        
        if not isinstance(new_quantity, int) or new_quantity < 0:
            raise HTTPException(status_code=400, detail="الكمية يجب أن تكون رقم صحيح وأكبر من أو يساوي الصفر")
        
        # Get current data
        current_data = product_doc.to_dict()
        current_stock = current_data.get("stock_quantity", 0)
        
        # Calculate new stock based on action
        if action == "set":
            final_stock = new_quantity
        elif action == "add":
            final_stock = current_stock + new_quantity
        elif action == "subtract":
            final_stock = max(0, current_stock - new_quantity)  # Don't go below 0
        else:
            raise HTTPException(status_code=400, detail="الإجراء غير صحيح. استخدم: set, add, أو subtract")
        
        # Prepare update
        update_data = {
            "stock_quantity": final_stock,
            "low_stock_threshold": current_data.get("low_stock_threshold", 5),  # Set default if not exists
        }
        
        # Update track_inventory if provided
        if track_inventory is not None:
            update_data["track_inventory"] = track_inventory
        
        product_ref.update(update_data)
        
        # Invalidate caches
        delete_cache(f"product:single:{product_id}")
        delete_cache("products:list:*")
        
        return {
            "success": True,
            "message": "تم تحديث الكمية بنجاح",
            "stock_quantity": final_stock,
            "previous_quantity": current_stock,
            "action_performed": action
        }
        
    except HTTPException:
        raise
    except Exception as e:
        print(f"[ERROR] Inventory update failed: {e}")
        raise HTTPException(status_code=500, detail=f"خطأ في تحديث الكمية: {str(e)}")


@router.get("/api/products/low-stock")
async def get_low_stock_products(
    store_id: Optional[str] = None,
    threshold: int = 5
):
    """
    Get products with stock below threshold.
    Useful for merchant dashboard alerts.
    """
    try:
        query = db.collection("products")
        
        if store_id:
            query = query.where(filter=FieldFilter("shop_id", "==", store_id))
        
        # Get all products and filter in Python (Firestore doesn't support <= on non-indexed fields)
        all_products = list(query.stream())
        low_stock_products = []
        
        for doc in all_products:
            data = doc.to_dict()
            
            # Only include products that track inventory
            if not data.get("track_inventory", False):
                continue
            
            stock_qty = data.get("stock_quantity", 0)
            product_threshold = data.get("low_stock_threshold", threshold)
            
            if stock_qty <= product_threshold:
                product_data = _serialize({**data, "id": doc.id})
                low_stock_products.append(product_data)
        
        # Sort by stock quantity (lowest first)
        low_stock_products.sort(key=lambda x: x.get("stock_quantity", 0))
        
        return {
            "success": True,
            "products": low_stock_products,
            "count": len(low_stock_products),
            "threshold": threshold
        }
        
    except Exception as e:
        print(f"[ERROR] Low stock query failed: {e}")
        raise HTTPException(status_code=500, detail=str(e))
