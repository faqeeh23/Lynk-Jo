# routers/recommended_stores.py
# Recommended Stores Management API

from fastapi import APIRouter, HTTPException, Depends, Request
from firebase_admin import firestore
from typing import List, Optional
from auth_middleware import verify_firebase_token, verify_admin_user
from services.firebase import db
from limiter import limiter

router = APIRouter(prefix="/api", tags=["Recommended Stores"])

# ═══════════════════════════════════════════════════════════════════════
# GET RECOMMENDED STORES (PUBLIC)
# ═══════════════════════════════════════════════════════════════════════

@router.get("/recommended-stores")
async def get_recommended_stores():
    """Get all recommended stores with their logos and names"""
    try:
        # Get recommended list
        recommended_ref = db.collection('recommended_stores').order_by('order').stream()
        
        recommended_ids = []
        id_to_order = {}
        for doc in recommended_ref:
            store_id = doc.id
            recommended_ids.append(store_id)
            id_to_order[store_id] = doc.to_dict().get('order', 0)
        
        print(f"[DEBUG] Recommended IDs: {recommended_ids}")
        print(f"[DEBUG] ID to Order: {id_to_order}")
        
        if not recommended_ids:
            return {"success": True, "stores": []}
            
        # Bulk fetch store details (Firestore "in" query limited to 30 items)
        # We probably won't have more than 30 recommended stores
        stores = []
        for i in range(0, len(recommended_ids), 30):
            batch_ids = recommended_ids[i:i+30]
            stores_ref = db.collection('stores').where(firestore.FieldPath.document_id(), 'in', batch_ids).stream()
            for doc in stores_ref:
                s_data = doc.to_dict()
                s_data['id'] = doc.id
                stores.append({
                    "id": s_data['id'],
                    "name": s_data.get('name', ''),
                    "name_ar": s_data.get('name_ar', ''),
                    "logo": s_data.get('logoUrl', s_data.get('logo', '')),
                    "order": id_to_order.get(s_data['id'], 0)
                })
        
        print(f"[DEBUG] Stores fetched: {len(stores)}")
        
        # Sort by the specified order
        stores.sort(key=lambda x: x['order'])
        
        return {
            "success": True,
            "stores": stores
        }
    except Exception as e:
        print(f"[ERROR] Get recommended stores failed: {e}")
        import traceback
        traceback.print_exc()
        return {"success": False, "error": str(e), "stores": []}

# ═══════════════════════════════════════════════════════════════════════
# ADD RECOMMENDED STORE (ADMIN)
# ═══════════════════════════════════════════════════════════════════════

@router.post("/admin/recommended-stores")
@limiter.limit("100/minute")
async def add_recommended_store(
    request: Request,
    store_id: str,
    current_user: dict = Depends(verify_admin_user)
):
    """Add a store to recommended list (Admin only)"""
        
    try:
        # Check if store exists
        store_doc = db.collection('stores').document(store_id).get()
        if not store_doc.exists:
            raise HTTPException(status_code=404, detail="المتجر غير موجود")
            
        # Get current count for ordering
        current_docs = db.collection('recommended_stores').get()
        order = len(current_docs)
        
        # Add to recommended
        db.collection('recommended_stores').document(store_id).set({
            'order': order,
            'added_at': firestore.SERVER_TIMESTAMP
        })
        
        return {"success": True, "message": "تم إضافة المتجر للقائمة الموصى بها"}
    except Exception as e:
        print(f"[ERROR] Add recommended store failed: {e}")
        raise HTTPException(status_code=500, detail=str(e))

# ═══════════════════════════════════════════════════════════════════════
# REMOVE RECOMMENDED STORE (ADMIN)
# ═══════════════════════════════════════════════════════════════════════

@router.delete("/admin/recommended-stores/{store_id}")
async def remove_recommended_store(
    store_id: str,
    current_user: dict = Depends(verify_admin_user)
):
    """Remove a store from recommended list (Admin only)"""
        
    try:
        db.collection('recommended_stores').document(store_id).delete()
        return {"success": True, "message": "تم إزالة المتجر من القائمة الموصى بها"}
    except Exception as e:
        print(f"[ERROR] Remove recommended store failed: {e}")
        raise HTTPException(status_code=500, detail=str(e))

# ═══════════════════════════════════════════════════════════════════════
# REORDER RECOMMENDED STORES (ADMIN)
# ═══════════════════════════════════════════════════════════════════════

@router.put("/admin/recommended-stores/reorder")
async def reorder_recommended_stores(
    store_ids: List[str],
    current_user: dict = Depends(verify_admin_user)
):
    """Update order of recommended stores (Admin only)"""
        
    try:
        batch = db.batch()
        for idx, s_id in enumerate(store_ids):
            doc_ref = db.collection('recommended_stores').document(s_id)
            batch.update(doc_ref, {'order': idx})
        
        batch.commit()
        return {"success": True, "message": "تم تحديث الترتيب بنجاح"}
    except Exception as e:
        print(f"[ERROR] Reorder recommended stores failed: {e}")
        raise HTTPException(status_code=500, detail=str(e))
