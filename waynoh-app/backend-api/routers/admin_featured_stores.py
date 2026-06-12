# ═══════════════════════════════════════════════════════════════════════
# FEATURED STORES MANAGEMENT (Admin-only endpoints)
# ═══════════════════════════════════════════════════════════════════════

from fastapi import APIRouter, HTTPException, Depends, Body
from datetime import datetime, timedelta
from services.firebase import db, firestore
from services.redis_cache import delete_cache
from auth_middleware import require_admin

router_featured = APIRouter(
    prefix="/admin/stores",
    tags=["admin"],
    dependencies=[Depends(require_admin)]
)


@router_featured.post("/{store_id}/feature")
async def feature_store(
    store_id: str,
    subscription_days: int = Body(30, embed=True)  # Default 30-day subscription
):
    """
    Feature a store (paid promotion)
    
    Args:
        store_id: Store document ID
        subscription_days: Duration of featured status in days (default: 30)
    """
    try:
        store_ref = db.collection("stores").document(store_id)
        store_doc = store_ref.get()
        
        if not store_doc.exists:
            raise HTTPException(status_code=404, detail="Store not found")
        
        # Calculate expiry date
        now = datetime.now()
        expiry = now + timedelta(days=subscription_days)
        
        # Update store
        store_ref.update({
            "is_featured": True,
            "featured_since": firestore.SERVER_TIMESTAMP,
            "featured_expiry": expiry.isoformat()
        })
        
        # Invalidate cache
        delete_cache("stores:featured:*")
        
        return {
            "success": True,
            "message": f"Store featured until {expiry.strftime('%Y-%m-%d')}",
            "featured_until": expiry.isoformat()
        }
        
    except HTTPException:
        raise
    except Exception as e:
        print(f"[ERROR] Feature store: {e}")
        raise HTTPException(status_code=500, detail=str(e))


@router_featured.delete("/{store_id}/feature")
async def unfeature_store(store_id: str):
    """
    Remove featured status from a store
    """
    try:
        store_ref = db.collection("stores").document(store_id)
        store_doc = store_ref.get()
        
        if not store_doc.exists:
            raise HTTPException(status_code=404, detail="Store not found")
        
        # Update store
        store_ref.update({
            "is_featured": False,
            "featured_expiry": None
        })
        
        # Invalidate cache
        delete_cache("stores:featured:*")
        
        return {
            "success": True,
            "message": "Store unfeatured successfully"
        }
        
    except HTTPException:
        raise
    except Exception as e:
        print(f"[ERROR] Unfeature store: {e}")
        raise HTTPException(status_code=500, detail=str(e))


@router_featured.get("/featured")
async def list_all_featured_stores():
    """
    Get all featured stores (including expired) for admin management
    """
    try:
        stores_query = db.collection("stores")\
            .where("is_featured", "==", True)\
            .order_by("featured_since", direction=firestore.Query.DESCENDING)\
            .stream()
        
        featured_stores = []
        now = datetime.now()
        
        for doc in stores_query:
            s = doc.to_dict()
            s["id"] = doc.id
            
            # Check expiry status
            featured_expiry = s.get("featured_expiry")
            is_expired = False
            
            if featured_expiry:
                if hasattr(featured_expiry, 'timestamp'):
                    expiry_dt = datetime.fromtimestamp(featured_expiry.timestamp())
                else:
                    try:
                        expiry_dt = datetime.fromisoformat(str(featured_expiry))
                    except:
                        expiry_dt = now
                        
                is_expired = expiry_dt < now
            
            s["is_expired"] = is_expired
            featured_stores.append(s)
        
        return {
            "success": True,
            "stores": featured_stores,
            "count": len(featured_stores)
        }
        
    except Exception as e:
        print(f"[ERROR] List featured stores: {e}")
        raise HTTPException(status_code=500, detail=str(e))
