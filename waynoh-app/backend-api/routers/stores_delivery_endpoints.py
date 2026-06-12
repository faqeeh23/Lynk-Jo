from fastapi import APIRouter, HTTPException, File, UploadFile, Form, Request, Depends, Header
from typing import Optional
import json
import uuid
import io
from datetime import datetime
from PIL import Image
from google.cloud.firestore import FieldFilter
from services.firebase import db, bucket, auth, _serialize, firestore
from auth_middleware import get_current_user_optional
from models.shop_delivery_fees import ShopDeliveryFees, UpdateDeliveryFeesRequest

router = APIRouter()

# ... [keeping all existing endpoints] ...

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
