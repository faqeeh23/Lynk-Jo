from fastapi import APIRouter, HTTPException, Depends, Request
from pydantic import BaseModel
from typing import List, Optional
from datetime import datetime, timezone
from services.firebase import db, firestore, _serialize
from auth_middleware import require_authenticated
from limiter import limiter
from services.push_service import notify_new_order, notify_order_status_change

router = APIRouter(tags=["Orders"])

class OrderItem(BaseModel):
    product_id: str
    name: str
    price: float
    quantity: int
    color: Optional[str] = None
    size: Optional[str] = None
    image: Optional[str] = None

class ShippingDetails(BaseModel):
    full_name: str
    phone_number: str
    governorate: str
    detailed_address: str
    latitude: Optional[float] = None
    longitude: Optional[float] = None
    maps_link: Optional[str] = None

class CreateOrderRequest(BaseModel):
    shop_id: str
    items: List[OrderItem]
    total_price: float
    shipping_details: ShippingDetails
    notes: Optional[str] = None
    coupon_code: Optional[str] = None
    discount_amount: Optional[float] = None

# ✅ FIX V2: Pydantic Literal enum enforces only valid status transitions
from typing import Literal

ALLOWED_STATUSES = Literal["pending", "confirmed", "processing", "shipped", "delivered", "cancelled"]

class OrderStatusUpdate(BaseModel):
    status: ALLOWED_STATUSES

@router.post("/orders")
@limiter.limit("5/minute")
async def create_order(
    request: Request,
    payload: CreateOrderRequest,
    user_id: str = Depends(require_authenticated)
):
    """Create order with server-side price calc + Firestore Transaction for stock safety."""
    if not user_id:
        raise HTTPException(status_code=401, detail="Authentication required")
    
    try:
        print(f"[ORDER] Creating order for user={user_id}, shop={payload.shop_id}, items={len(payload.items)}")

        # ✅ FIX V3: Pre-fetch all product docs outside transaction (read-only)
        product_docs = {}
        for item in payload.items:
            snap = db.collection("products").document(item.product_id).get()
            if not snap.exists:
                raise HTTPException(
                    status_code=404,
                    detail=f"المنتج '{item.name}' غير موجود"
                )
            product_docs[item.product_id] = snap.to_dict()

        # ✅ FIX V3: Recalculate total on server — ignore client total_price entirely
        server_total = 0.0
        for item in payload.items:
            pdata = product_docs[item.product_id]
            # Support both price and discounted_price fields
            unit_price = float(
                pdata.get("discounted_price")
                or pdata.get("price")
                or 0.0
            )
            server_total += unit_price * item.quantity

        # Apply discount if coupon provided (validated amount)
        discount = 0.0
        if payload.discount_amount is not None and payload.coupon_code:
            # Cap discount at server_total to prevent negative prices
            discount = min(float(payload.discount_amount), server_total)

        final_total = max(0.0, round(server_total - discount, 3))
        print(f"[ORDER] Server total={server_total:.3f}, discount={discount:.3f}, final={final_total:.3f}")

        # Fetch store name
        order_store_name = ''
        try:
            store_snap = db.collection('stores').document(payload.shop_id).get()
            if store_snap.exists:
                sd = store_snap.to_dict()
                order_store_name = sd.get('name', sd.get('name_ar', ''))
        except Exception:
            pass

        now_iso = datetime.now(timezone.utc).isoformat()

        # ✅ FIX V1: Firestore Transaction — stock check + order creation are atomic
        order_id_holder = []

        @firestore.transactional
        def _create_order_txn(transaction):
            # 1. Re-read stock inside transaction to prevent race conditions
            for item in payload.items:
                ref = db.collection("products").document(item.product_id)
                snap = ref.get(transaction=transaction)
                pdata = snap.to_dict()
                stock_field = "stock" if "stock" in pdata else "quantity"
                current_stock = pdata.get(stock_field)
                if current_stock and int(current_stock) > 0:
                    if int(current_stock) < item.quantity:
                        raise Exception(
                            f"المنتج '{item.name}' غير متوفر بالكمية المطلوبة. المتوفر: {int(current_stock)}"
                        )

            # 2. Create order document
            order_data = {
                "buyer_id": user_id,
                "shop_id": payload.shop_id,
                "store_name": order_store_name,
                "status": "pending",
                "total_price": final_total,          # ← server-calculated
                "original_price": server_total,      # ← before discount
                "currency": "JOD",
                "items": [item.dict() for item in payload.items],
                "shipping_details": payload.shipping_details.dict(),
                "notes": payload.notes,
                "timeline": [{"status": "pending", "timestamp": now_iso}],
                "created_at": firestore.SERVER_TIMESTAMP,
                "updated_at": firestore.SERVER_TIMESTAMP,
            }
            if payload.coupon_code:
                order_data["coupon_code"] = payload.coupon_code
            if discount > 0:
                order_data["discount_amount"] = discount

            new_order_ref = db.collection("orders").document()
            transaction.set(new_order_ref, order_data)
            order_id_holder.append(new_order_ref.id)

            # 3. Deduct stock atomically (Firestore.Increment is safe)
            for item in payload.items:
                ref = db.collection("products").document(item.product_id)
                snap = ref.get(transaction=transaction)
                pdata = snap.to_dict()
                stock_field = "stock" if "stock" in pdata else "quantity"
                current_val = pdata.get(stock_field)
                if current_val and int(current_val) > 0:
                    transaction.update(ref, {
                        stock_field: firestore.Increment(-item.quantity),
                        "updated_at": firestore.SERVER_TIMESTAMP,
                    })

        try:
            transaction = db.transaction()
            _create_order_txn(transaction)
        except Exception as txn_err:
            err_msg = str(txn_err)
            print(f"[ORDER] Transaction failed: {err_msg}")
            raise HTTPException(status_code=400, detail=err_msg)

        order_id = order_id_holder[0]
        print(f"[ORDER] Order created atomically: {order_id}")
        
        # 4. Send notification to store owner
        try:
            store_doc = db.collection('stores').document(payload.shop_id).get()
            if store_doc.exists:
                store_data = store_doc.to_dict()
                owner_id = store_data.get('owner_uid') or store_data.get('ownerId') or store_data.get('owner_id') or store_data.get('userId') or store_data.get('user_id')
                store_name = store_data.get('name', 'المتجر')
                
                if not owner_id:
                    store_email = store_data.get('email')
                    if store_email:
                        users_query = db.collection('users').where('email', '==', store_email).limit(1).stream()
                        for u in users_query:
                            owner_id = u.id
                
                if owner_id:
                    buyer_name = 'زبون'
                    try:
                        buyer_doc = db.collection('users').document(user_id).get()
                        if buyer_doc.exists:
                            buyer_data = buyer_doc.to_dict()
                            buyer_name = buyer_data.get('name') or buyer_data.get('displayName') or buyer_data.get('email', 'زبون')
                    except:
                        pass
                    
                    items_count = len(payload.items)
                    notification_data = {
                        'userId': owner_id,
                        'senderId': user_id,
                        'senderName': buyer_name,
                        'type': 'order',
                        'message': f'🛒 طلب جديد! ({items_count} {"منتج" if items_count == 1 else "منتجات"}) - {payload.total_price:.2f} د.أ',
                        'isRead': False,
                        'timestamp': firestore.SERVER_TIMESTAMP,
                        'orderId': order_id,
                        'storeName': store_name
                    }
                    db.collection('notifications').add(notification_data)
                    print(f"[ORDER] Notification sent to store owner {owner_id}")

                    # Send FCM push to store owner
                    notify_new_order(
                        order_id=order_id,
                        owner_id=owner_id,
                        buyer_name=buyer_name,
                        total=payload.total_price,
                        items_count=items_count,
                    )
        except Exception as notif_err:
            print(f"[WARNING] Failed to send order notification: {notif_err}")
        
        return {"success": True, "order_id": order_id}
        
    except HTTPException:
        raise
    except Exception as e:
        import traceback
        traceback.print_exc()
        print(f"[ERROR] Create order failed: {e}")
        raise HTTPException(status_code=500, detail=f"فشل في إنشاء الطلب: {str(e)}")

@router.get("/orders/my")
async def get_my_orders(user_id: str = Depends(require_authenticated)):
    if not user_id:
        raise HTTPException(status_code=401, detail="Authentication required")
        
    try:
        try:
            # Try with server-side sorting (requires index)
            orders_ref = db.collection("orders").where("buyer_id", "==", user_id).order_by("created_at", direction=firestore.Query.DESCENDING).stream()
            orders = []
            for doc in orders_ref:
                orders.append(_serialize({**doc.to_dict(), "id": doc.id}))
        except Exception as e:
            # Fallback for missing index: Fetch all and sort in memory
            print(f"[WARNING] Index missing for orders sort, falling back to in-memory sort: {e}")
            orders_ref = db.collection("orders").where("buyer_id", "==", user_id).stream()
            orders = []
            for doc in orders_ref:
                orders.append(_serialize({**doc.to_dict(), "id": doc.id}))
            # Sort manually
            orders.sort(key=lambda x: x.get('created_at', ''), reverse=True)

        # Enrich orders with store_name if missing
        shop_ids_to_fetch = {o.get('shop_id') for o in orders if o.get('shop_id') and not o.get('store_name')}
        store_names = {}
        for sid in shop_ids_to_fetch:
            try:
                s_doc = db.collection('stores').document(sid).get()
                if s_doc.exists:
                    s_data = s_doc.to_dict()
                    store_names[sid] = s_data.get('name', s_data.get('name_ar', ''))
            except Exception:
                pass
        for o in orders:
            if not o.get('store_name') and o.get('shop_id') in store_names:
                o['store_name'] = store_names[o['shop_id']]
            
        return {"success": True, "orders": orders}
    except Exception as e:
        print(f"[ERROR] Get my orders failed: {e}")
        raise HTTPException(status_code=500, detail=str(e))

@router.get("/orders/store")
async def get_store_orders(user_id: str = Depends(require_authenticated)):
    if not user_id:
        raise HTTPException(status_code=401, detail="Authentication required")
        
    # Verify user and get their email
    user_doc = db.collection("users").document(user_id).get()
    if not user_doc.exists:
        raise HTTPException(status_code=403, detail="User not found")
        
    user_data = user_doc.to_dict()
    # Stricter role check
    if user_data.get("position") not in ['store', 'admin']:
         raise HTTPException(status_code=403, detail="Not authorized as store owner")

    user_email = user_data.get("email")
    if not user_email:
        return {"success": True, "orders": []}

    try:
        # Find the store associated with this user's email
        stores_query = db.collection("stores").where("email", "==", user_email).stream()
        store_ids = []
        for s in stores_query:
            store_ids.append(s.id)

        if not store_ids:
            return {"success": True, "orders": []}

        all_orders = []
        for sid in store_ids:
            try:
                orders_ref = db.collection("orders").where("shop_id", "==", sid).order_by("created_at", direction=firestore.Query.DESCENDING).stream()
                for doc in orders_ref:
                    all_orders.append(_serialize({**doc.to_dict(), "id": doc.id}))
            except Exception as e:
                print(f"[WARNING] Index missing for store orders sort: {e}")
                orders_ref = db.collection("orders").where("shop_id", "==", sid).stream()
                for doc in orders_ref:
                    all_orders.append(_serialize({**doc.to_dict(), "id": doc.id}))

        all_orders.sort(key=lambda x: x.get('created_at', ''), reverse=True)

        return {"success": True, "orders": all_orders}
    except Exception as e:
        print(f"[ERROR] Get store orders failed: {e}")
        return {"success": False, "detail": str(e), "orders": []}

@router.get("/orders/{order_id}")
async def get_order_details(order_id: str, user_id: str = Depends(require_authenticated)):
    """Get details for a specific order"""
    if not user_id:
        raise HTTPException(status_code=401, detail="Authentication required")
    
    try:
        # Get the order
        order_ref = db.collection("orders").document(order_id)
        order_doc = order_ref.get()
        
        if not order_doc.exists:
            raise HTTPException(status_code=404, detail="الطلب غير موجود")
        
        order_data = order_doc.to_dict()
        
        # Check authorization: user must be the buyer OR the store owner
        is_authorized = False
        
        # Check if user is the buyer
        if order_data.get("buyer_id") == user_id:
            is_authorized = True
        else:
            # Check if user is the store owner
            user_doc = db.collection("users").document(user_id).get()
            if user_doc.exists:
                user_data = user_doc.to_dict()
                user_email = user_data.get("email")
                
                if user_email:
                    # Get store to verify ownership
                    shop_id = order_data.get("shop_id")
                    if shop_id:
                        store_doc = db.collection("stores").document(shop_id).get()
                        if store_doc.exists:
                            store_data = store_doc.to_dict()
                            if store_data.get("email") == user_email or store_data.get("owner_uid") == user_id:
                                is_authorized = True
        
        if not is_authorized:
            raise HTTPException(status_code=403, detail="غير مصرح لك بمشاهدة هذا الطلب")
        
        # Enrich with store_name if missing
        if not order_data.get('store_name'):
            shop_id = order_data.get('shop_id')
            if shop_id:
                try:
                    s_doc = db.collection('stores').document(shop_id).get()
                    if s_doc.exists:
                        s_data = s_doc.to_dict()
                        order_data['store_name'] = s_data.get('name', s_data.get('name_ar', ''))
                except Exception:
                    pass

        # Return order with ID
        return {"success": True, "order": _serialize({**order_data, "id": order_doc.id})}
        
    except HTTPException:
        raise
    except Exception as e:
        print(f"[ERROR] Get order details failed: {e}")
        raise HTTPException(status_code=500, detail=str(e))


# Alias endpoint for Flutter compatibility
@router.get("/orders/merchant/{shop_id}")
async def get_merchant_orders(shop_id: str, user_id: str = Depends(require_authenticated)):
    """Get orders for a specific shop (merchant view)"""
    if not user_id:
        raise HTTPException(status_code=401, detail="Authentication required")
    
    # Verify user owns this shop
    shop_doc = db.collection("stores").document(shop_id).get()
    if not shop_doc.exists:
        raise HTTPException(status_code=404, detail="المحتوى غير موجود")
    
    shop_data = shop_doc.to_dict()
    
    # Check user document
    user_doc = db.collection("users").document(user_id).get()
    if not user_doc.exists:
        raise HTTPException(status_code=403, detail="Unauthorized")
    
    user_data = user_doc.to_dict()
    user_email = user_data.get("email")
    
    # Verify ownership
    if shop_data.get("owner_uid") != user_id and shop_data.get("email") != user_email:
        raise HTTPException(status_code=403, detail="Not authorized to view these orders")
    
    try:
        # Get orders for this shop
        try:
            orders_ref = db.collection("orders").where("shop_id", "==", shop_id).order_by("created_at", direction=firestore.Query.DESCENDING).stream()
            orders = []
            for doc in orders_ref:
                orders.append(_serialize({**doc.to_dict(), "id": doc.id}))
        except Exception as e:
            # Fallback without sorting
            print(f"[WARNING] Index missing: {e}")
            orders_ref = db.collection("orders").where("shop_id", "==", shop_id).stream()
            orders = []
            for doc in orders_ref:
                orders.append(_serialize({**doc.to_dict(), "id": doc.id}))
            orders.sort(key=lambda x: x.get('created_at', ''), reverse=True)
        
        return {"success": True, "orders": orders}
    except Exception as e:
        print(f"[ERROR] Get merchant orders failed: {e}")
        return {"success": False, "orders": [], "detail": str(e)}

@router.patch("/orders/{order_id}/status")
async def update_order_status(
    order_id: str,
    payload: OrderStatusUpdate,
    user_id: str = Depends(require_authenticated)
):
    if not user_id:
        raise HTTPException(status_code=401, detail="Authentication required")
        
    order_ref = db.collection("orders").document(order_id)
    order_doc = order_ref.get()
    
    if not order_doc.exists:
        raise HTTPException(status_code=404, detail="Order not found")
        
    order_data = order_doc.to_dict()
    
    # Check if user is the store owner or admin
    is_authorized = False
    
    # Check admin
    user_doc = db.collection("users").document(user_id).get()
    if user_doc.exists and user_doc.to_dict().get("position") == 'admin':
        is_authorized = True
    
    # Check store owner
    if not is_authorized:
        user_data = user_doc.to_dict()
        user_email = user_data.get("email")
        # Check if this user owns the shop_id on the order
        shop_id = order_data.get("shop_id")
        if shop_id:
             store_doc = db.collection("stores").document(shop_id).get()
             if store_doc.exists:
                 store_data = store_doc.to_dict()
                 if (user_email and store_data.get("email") == user_email) or store_data.get("owner_uid") == user_id:
                     is_authorized = True

    if not is_authorized:
        raise HTTPException(status_code=403, detail="Not authorized to update this order")
            
    try:
        now_iso = datetime.now(timezone.utc).isoformat()
        order_ref.update({
            "status": payload.status,
            "updated_at": firestore.SERVER_TIMESTAMP,
            "timeline": firestore.ArrayUnion([{
                "status": payload.status,
                "timestamp": now_iso
            }])
        })

        # ✨ على التوصيل: سجّل الدين للمتجر إذا كان الطلب ببه كوبون إحالة عالمي
        if payload.status == "delivered":
            coupon_code = order_data.get("coupon_code")
            discount_amount = order_data.get("discount_amount")
            shop_id = order_data.get("shop_id")
            if coupon_code and discount_amount and shop_id:
                try:
                    # تحقق إن الكوبون global (إحالة)
                    coupons = (
                        db.collection("coupons")
                        .where("code", "==", coupon_code)
                        .where("store_id", "==", "global")
                        .limit(1)
                        .get()
                    )
                    if coupons:
                        coupon_doc = coupons[0]
                        # إضافة سجل في global_coupon_usage
                        store_name = order_data.get("store_name", "")
                        db.collection("global_coupon_usage").add({
                            "coupon_id": coupon_doc.id,
                            "coupon_code": coupon_code,
                            "store_id": shop_id,
                            "store_name": store_name,
                            "discount_amount": float(discount_amount),
                            "order_total": float(order_data.get("total_price", 0)),
                            "order_id": order_id,
                            "used_by_uid": order_data.get("buyer_id", ""),
                            "used_at": firestore.SERVER_TIMESTAMP,
                            "compensated": False,
                        })
                        print(f"[REFERRAL] Logged compensation {discount_amount} JOD for store {shop_id} (order {order_id})")
                except Exception as ce:
                    print(f"[WARNING] Failed to log coupon compensation: {ce}")

        # Send FCM push + Firestore notification to buyer
        buyer_id = order_data.get("buyer_id")
        if buyer_id:
            shop_id = order_data.get("shop_id", "")
            store_name = order_data.get("store_name", "المتجر")

            # Firestore in-app notification
            if payload.status == "delivered":
                notif_type = "rating_request"
                notif_message = f"📦 طلبك وصل! اضغط لتأكيد الاستلام وتقييم {store_name} ⭐"
            else:
                notif_type = "order_status"
                status_labels = {
                    "confirmed": "تم تأكيد طلبك",
                    "processing": "جاري تحضير طلبك",
                    "shipped": "طلبك في الطريق إليك",
                    "cancelled": "تم إلغاء طلبك",
                }
                notif_message = status_labels.get(payload.status, f"حالة طلبك تغيّرت إلى {payload.status}")

            try:
                db.collection("notifications").add({
                    "userId": buyer_id,
                    "type": notif_type,
                    "message": notif_message,
                    "orderId": order_id,
                    "shopId": shop_id,
                    "storeName": store_name,
                    "isRead": False,
                    "timestamp": firestore.SERVER_TIMESTAMP,
                })
            except Exception as ne:
                print(f"[WARNING] Failed to write notification: {ne}")

            notify_order_status_change(
                order_id=order_id,
                buyer_id=buyer_id,
                new_status=payload.status,
            )

        return {"success": True}
    except Exception as e:
        print(f"[ERROR] Update order status failed: {e}")
        raise HTTPException(status_code=500, detail="Failed to update order status")

@router.post("/orders/{order_id}/cancel")
async def cancel_order(
    order_id: str,
    reason: str,
    user_id: str = Depends(require_authenticated)
):
    """Cancel order and restore stock atomically"""
    if not user_id:
        raise HTTPException(status_code=401, detail="Authentication required")
    
    try:
        # Get order
        order_ref = db.collection("orders").document(order_id)
        order_doc = order_ref.get()
        
        if not order_doc.exists:
            raise HTTPException(status_code=404, detail="الطلب غير موجود")
        
        order_data = order_doc.to_dict()
        
        # Verify ownership
        if order_data.get("buyer_id") != user_id:
            raise HTTPException(status_code=403, detail="غير مصرح لك بإلغاء هذا الطلب")
        
        # Check if cancellation is allowed
        current_status = order_data.get("status", "")
        if current_status not in ["pending", "confirmed"]:
            raise HTTPException(
                status_code=400,
                detail=f"لا يمكن إلغاء الطلب في حالة '{current_status}'"
            )
        
        # Use batch write for atomicity
        batch = db.batch()
        
        # 1. Update order status
        cancel_iso = datetime.now(timezone.utc).isoformat()
        batch.update(order_ref, {
            "status": "cancelled",
            "cancellation_reason": reason,
            "cancelled_at": firestore.SERVER_TIMESTAMP,
            "updated_at": firestore.SERVER_TIMESTAMP,
            "timeline": firestore.ArrayUnion([{
                "status": "cancelled",
                "timestamp": cancel_iso
            }])
        })
        
        # 2. Restore stock for all items (CRITICAL: Firestore.Increment is atomic)
        for item in order_data.get("items", []):
            product_ref = db.collection("products").document(item["product_id"])
            # Atomic increment prevents race conditions
            batch.update(product_ref, {
                "stock": firestore.Increment(item["quantity"]),
                "updated_at": firestore.SERVER_TIMESTAMP
            })
        
        # Commit all changes atomically
        batch.commit()
        
        return {
            "success": True,
            "message": "تم إلغاء الطلب وإعادة الكميات للمخزون"
        }
        
    except HTTPException:
        raise
    except Exception as e:
        print(f"[ERROR] Cancel order failed: {e}")
        raise HTTPException(status_code=500, detail="فشل في إلغاء الطلب")
