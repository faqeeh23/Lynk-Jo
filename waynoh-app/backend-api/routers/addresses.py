# lib/core/routers/addresses.py
from fastapi import APIRouter, HTTPException, Depends, Request
from pydantic import BaseModel
from typing import List, Optional
from services.firebase import db, firestore, _serialize
from auth_middleware import require_authenticated
from limiter import limiter

router = APIRouter(tags=["Addresses"])

class SavedAddressCreate(BaseModel):
    label: str  # "منزل", "عمل", "أخرى"
    full_name: str
    phone_number: str
    governorate: str
    city: str
    detailed_address: str
    building_number: Optional[str] = None
    floor: Optional[str] = None
    special_directions: Optional[str] = None
    is_default: bool = False

class SavedAddressUpdate(BaseModel):
    label: Optional[str] = None
    full_name: Optional[str] = None
    phone_number: Optional[str] = None
    governorate: Optional[str] = None
    city: Optional[str] = None
    detailed_address: Optional[str] = None
    building_number: Optional[str] = None
    floor: Optional[str] = None
    special_directions: Optional[str] = None

@router.get("/addresses/my")
async def get_my_addresses(user_id: str = Depends(require_authenticated)):
    """Get all saved addresses for the authenticated user"""
    if not user_id:
        raise HTTPException(status_code=401, detail="Authentication required")
    
    try:
        addresses_ref = db.collection("addresses").where("user_id", "==", user_id).stream()
        addresses = []
        for doc in addresses_ref:
            addresses.append(_serialize({**doc.to_dict(), "id": doc.id}))
        
        # Sort by default first, then by created_at
        addresses.sort(key=lambda x: (not x.get('is_default', False), x.get('created_at', '')))
        
        return {"success": True, "addresses": addresses}
    except Exception as e:
        print(f"[ERROR] Get addresses failed: {e}")
        raise HTTPException(status_code=500, detail=str(e))

@router.post("/addresses")
@limiter.limit("10/minute")
async def create_address(
    request: Request,
    payload: SavedAddressCreate,
    user_id: str = Depends(require_authenticated)
):
    """Create a new saved address"""
    if not user_id:
        raise HTTPException(status_code=401, detail="Authentication required")
    
    try:
        # If this is set as default, unset other defaults
        if payload.is_default:
            existing_addresses = db.collection("addresses").where("user_id", "==", user_id).where("is_default", "==", True).stream()
            for addr in existing_addresses:
                db.collection("addresses").document(addr.id).update({"is_default": False})
        
        address_data = {
            "user_id": user_id,
            "label": payload.label,
            "full_name": payload.full_name,
            "phone_number": payload.phone_number,
            "governorate": payload.governorate,
            "city": payload.city,
            "detailed_address": payload.detailed_address,
            "building_number": payload.building_number,
            "floor": payload.floor,
            "special_directions": payload.special_directions,
            "is_default": payload.is_default,
            "created_at": firestore.SERVER_TIMESTAMP,
            "updated_at": firestore.SERVER_TIMESTAMP
        }
        
        _, doc_ref = db.collection("addresses").add(address_data)
        return {"success": True, "address_id": doc_ref.id}
    except Exception as e:
        print(f"[ERROR] Create address failed: {e}")
        raise HTTPException(status_code=500, detail=str(e))

@router.put("/addresses/{address_id}")
async def update_address(
    address_id: str,
    payload: SavedAddressUpdate,
    user_id: str = Depends(require_authenticated)
):
    """Update an existing address"""
    if not user_id:
        raise HTTPException(status_code=401, detail="Authentication required")
    
    try:
        # Verify ownership
        address_doc = db.collection("addresses").document(address_id).get()
        if not address_doc.exists:
            raise HTTPException(status_code=404, detail="العنوان غير موجود")
        
        address_data = address_doc.to_dict()
        if address_data.get("user_id") != user_id:
            raise HTTPException(status_code=403, detail="غير مصرح لك بتعديل هذا العنوان")
        
        # Build update dict with only provided fields
        update_data = {k: v for k, v in payload.dict(exclude_unset=True).items()}
        if update_data:
            update_data["updated_at"] = firestore.SERVER_TIMESTAMP
            db.collection("addresses").document(address_id).update(update_data)
        
        return {"success": True, "message": "تم تحديث العنوان بنجاح"}
    except HTTPException:
        raise
    except Exception as e:
        print(f"[ERROR] Update address failed: {e}")
        raise HTTPException(status_code=500, detail=str(e))

@router.delete("/addresses/{address_id}")
async def delete_address(
    address_id: str,
    user_id: str = Depends(require_authenticated)
):
    """Delete a saved address"""
    if not user_id:
        raise HTTPException(status_code=401, detail="Authentication required")
    
    try:
        # Verify ownership
        address_doc = db.collection("addresses").document(address_id).get()
        if not address_doc.exists:
            raise HTTPException(status_code=404, detail="العنوان غير موجود")
        
        address_data = address_doc.to_dict()
        if address_data.get("user_id") != user_id:
            raise HTTPException(status_code=403, detail="غير مصرح لك بحذف هذا العنوان")
        
        db.collection("addresses").document(address_id).delete()
        return {"success": True, "message": "تم حذف العنوان بنجاح"}
    except HTTPException:
        raise
    except Exception as e:
        print(f"[ERROR] Delete address failed: {e}")
        raise HTTPException(status_code=500, detail=str(e))

@router.put("/addresses/{address_id}/default")
async def set_default_address(
    address_id: str,
    user_id: str = Depends(require_authenticated)
):
    """Set an address as the default using batch write to prevent conflicts"""
    if not user_id:
        raise HTTPException(status_code=401, detail="Authentication required")
    
    try:
        # Verify ownership
        address_doc = db.collection("addresses").document(address_id).get()
        if not address_doc.exists:
            raise HTTPException(status_code=404, detail="العنوان غير موجود")
        
        address_data = address_doc.to_dict()
        if address_data.get("user_id") != user_id:
            raise HTTPException(status_code=403, detail="غير مصرح لك بتعديل هذا العنوان")
        
        # Use batch write for atomicity
        batch = db.batch()
        
        # 1. Unset all other defaults for this user (prevents multiple defaults)
        old_defaults = db.collection("addresses")\
            .where("user_id", "==", user_id)\
            .where("is_default", "==", True)\
            .stream()
        
        for doc in old_defaults:
            if doc.id != address_id:  # Don't unset the one we're setting
                batch.update(doc.reference, {"is_default": False})
        
        # 2. Set this address as default
        new_default_ref = db.collection("addresses").document(address_id)
        batch.update(new_default_ref, {
            "is_default": True,
            "updated_at": firestore.SERVER_TIMESTAMP
        })
        
        # Commit all changes atomically
        batch.commit()
        
        return {"success": True, "message": "تم تعيين العنوان كافتراضي"}
    except HTTPException:
        raise
    except Exception as e:
        print(f"[ERROR] Set default address failed: {e}")
        raise HTTPException(status_code=500, detail=str(e))
