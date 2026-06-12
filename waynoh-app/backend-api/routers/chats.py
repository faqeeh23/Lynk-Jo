from fastapi import APIRouter, HTTPException, Request, Depends, BackgroundTasks
from fastapi.responses import JSONResponse
from pydantic import BaseModel
from typing import Optional
from services.firebase import db, firestore, _serialize
from services.redis_cache import get_cache, set_cache, delete_cache
from auth_middleware import (
    get_current_user_id,
    get_current_user_optional,
    verify_firebase_token,
)
from limiter import limiter
import asyncio
import re

router = APIRouter(prefix="/api/chats", tags=["chats"])

# Constants
MAX_MESSAGE_LENGTH = 1000
# Above this message count, delete runs after HTTP response (avoids proxy timeouts).
MESSAGE_COUNT_ASYNC_THRESHOLD = 2500
SUSPICIOUS_PATTERNS = [
    r'<script',
    r'javascript:',
    r'onerror=',
    r'onclick=',
    r'<iframe'
]

# ==========================================
# Pydantic Models
# ==========================================

class SendMessageRequest(BaseModel):
    sender_id: str
    receiver_id: str
    text: Optional[str] = ""
    type: str = "text"
    product_data: Optional[dict] = None
    image_url: Optional[str] = None

class NotificationRequest(BaseModel):
    user_id: str
    sender_id: str
    sender_name: Optional[str] = None
    type: str
    message: str
    chat_id: Optional[str] = None
    store_name: Optional[str] = None
    store_id: Optional[str] = None

# ==========================================
# Validation & Sanitization
# ==========================================

def sanitize_message(text: Optional[str]) -> str:
    """Remove HTML tags and dangerous content"""
    if not isinstance(text, str):
        return ""
    
    # Remove HTML tags
    sanitized = re.sub(r'<script\b[^<]*(?:(?!</script>)<[^<]*)*</script>', '', text, flags=re.IGNORECASE)
    sanitized = re.sub(r'<iframe\b[^<]*(?:(?!</iframe>)<[^<]*)*</iframe>', '', sanitized, flags=re.IGNORECASE)
    sanitized = re.sub(r'<object\b[^<]*(?:(?!</object>)<[^<]*)*</object>', '', sanitized, flags=re.IGNORECASE)
    sanitized = re.sub(r'<embed\b[^<]*(?:(?!</embed>)<[^<]*)*</embed>', '', sanitized, flags=re.IGNORECASE)
    sanitized = re.sub(r'<[^>]+>', '', sanitized)
    
    # Remove dangerous protocols
    sanitized = re.sub(r'javascript:', '', sanitized, flags=re.IGNORECASE)
    sanitized = re.sub(r'data:text/html', '', sanitized, flags=re.IGNORECASE)
    
    return sanitized.strip()

def validate_message(text: Optional[str]) -> dict:
    """Validate message text"""
    if not text or not isinstance(text, str):
        return {"valid": False, "error": "الرسالة فارغة"}
    
    trimmed = text.strip()
    
    if len(trimmed) == 0:
        return {"valid": False, "error": "لا يمكن إرسال رسالة فارغة"}
    
    if len(trimmed) > MAX_MESSAGE_LENGTH:
        return {"valid": False, "error": f"الرسالة طويلة جداً (الحد الأقصى {MAX_MESSAGE_LENGTH} حرف)"}
    
    # Check for suspicious patterns
    for pattern in SUSPICIOUS_PATTERNS:
        if re.search(pattern, text, re.IGNORECASE):
            return {"valid": False, "error": "الرسالة تحتوي على محتوى غير مسموح به"}
    
    return {"valid": True, "error": None}


def _user_can_delete_chat(
    uid: str,
    participants: list,
    token_store_id: Optional[str] = None,
) -> bool:
    """Direct participant, token store_id in participants, or store owner for a store id."""
    if not uid or not participants:
        return False
    uid_s = str(uid)
    pset = {str(p) for p in participants}
    if uid_s in pset:
        return True
    if token_store_id and str(token_store_id) in pset:
        return True
    for pid in participants:
        pid_s = str(pid)
        if pid_s == uid_s:
            continue
        try:
            store_doc = db.collection("stores").document(pid_s).get()
            if not store_doc.exists:
                continue
            sd = store_doc.to_dict() or {}
            owner = (
                sd.get("owner_uid")
                or sd.get("ownerId")
                or sd.get("owner_id")
                or sd.get("userId")
            )
            if owner is not None and str(owner) == uid_s:
                return True
        except Exception as err:
            print(f"[CHAT] delete auth store check: {err}")
            continue
    return False


def _invalidate_chat_between_cache(participants: list) -> None:
    if not participants or len(participants) < 2:
        return
    unique = sorted(set(str(p) for p in participants))
    if len(unique) == 2:
        delete_cache(f"chat:between:{unique[0]}:{unique[1]}")
        return
    from itertools import combinations

    for a, b in combinations(unique, 2):
        delete_cache(f"chat:between:{a}:{b}")


def _delete_all_messages_admin(chat_ref) -> None:
    """Delete messages in batches (Firestore batch limit 500)."""
    messages_ref = chat_ref.collection("messages")
    batch_size = 450
    while True:
        docs = list(messages_ref.limit(batch_size).stream())
        if not docs:
            break
        batch = db.batch()
        for doc in docs:
            batch.delete(doc.reference)
        batch.commit()


def _purge_chat_document(chat_ref, participants: list) -> None:
    """Delete all messages, chat doc, and invalidate between-cache."""
    _delete_all_messages_admin(chat_ref)
    chat_ref.delete()
    _invalidate_chat_between_cache(participants)


def _delete_chat_background_job(chat_id: str, participants: list) -> None:
    """Blocking Firestore work; run via asyncio.to_thread from background task."""
    try:
        chat_ref = db.collection("chats").document(chat_id)
        if not chat_ref.get().exists:
            return
        _purge_chat_document(chat_ref, participants)
    except Exception as e:
        print(f"[CHAT] background delete failed for {chat_id}: {e}")


async def _delete_chat_background_runner(chat_id: str, participants: list) -> None:
    """Non-blocking wrapper so sync Firestore batches do not block the event loop."""
    await asyncio.to_thread(_delete_chat_background_job, chat_id, participants)


# ==========================================
# Chat Endpoints
# ==========================================

@router.get("/between")
@limiter.limit("60/minute")
async def get_or_create_chat(
    request: Request,
    user2_id: str,
    user1_id: str = None,
    authenticated_user_id: Optional[str] = Depends(get_current_user_optional)
):
    """
    Find existing chat or create new one between two users
    """
    try:
        # Use authenticated user ID, fallback to query param
        effective_user1_id = authenticated_user_id or user1_id
        
        print(f"[CHAT] get_or_create_chat called: user1={effective_user1_id}, user2={user2_id}")
        
        # Validate IDs
        if not effective_user1_id or not user2_id:
            raise HTTPException(status_code=400, detail="معرفات المستخدمين مطلوبة")
        
        if effective_user1_id == user2_id:
            raise HTTPException(status_code=400, detail="لا يمكنك إنشاء محادثة مع نفسك")
        
        # Try cache first
        cache_key = f"chat:between:{min(effective_user1_id, user2_id)}:{max(effective_user1_id, user2_id)}"
        cached = get_cache(cache_key)
        if cached:
            print(f"[CHAT] Returning cached chat: {cached.get('id', 'unknown')}")
            return cached
        
        print(f"[CHAT] No cache found, querying Firestore...")
        
        # Query chats with user1 as participant
        chats_ref = db.collection('chats')
        chat_query = chats_ref.where('participants', 'array_contains', effective_user1_id)
        docs = chat_query.stream()
        
        # Find chat that includes both users
        existing_chat = None
        for doc in docs:
            data = doc.to_dict()
            if user2_id in data.get('participants', []):
                existing_chat = {
                    "id": doc.id,
                    **_serialize(data)
                }
                break
        
        # If exists, cache and return
        if existing_chat:
            set_cache(cache_key, existing_chat, ttl=600)  # 10 minutes
            return existing_chat
        
        # Create new chat
        new_chat_data = {
            'participants': [effective_user1_id, user2_id],
            'createdAt': firestore.SERVER_TIMESTAMP,
            'updatedAt': firestore.SERVER_TIMESTAMP,
            'lastMessage': ''
        }
        
        _, doc_ref = db.collection('chats').add(new_chat_data)
        
        # Read back the created document to get actual timestamps
        created_doc = doc_ref.get()
        if created_doc.exists:
            result = {
                "id": doc_ref.id,
                **_serialize(created_doc.to_dict())
            }
        else:
            # Fallback - use current time for response
            from datetime import datetime
            now = datetime.utcnow().isoformat()
            result = {
                "id": doc_ref.id,
                "participants": [effective_user1_id, user2_id],
                "created_at": now,
                "updated_at": now,
                "last_message": ""
            }
        
        # Cache the new chat
        set_cache(cache_key, result, ttl=600)
        
        return result
    
    except HTTPException:
        raise
    except Exception as e:
        import traceback
        traceback.print_exc()
        print(f"Error in get_or_create_chat: {str(e)}")
        raise HTTPException(status_code=500, detail=f"فشل في بدء المحادثة: {str(e)}")


@router.post("/{chat_id}/messages")
@limiter.limit("10/minute")
async def send_message(
    request: Request,
    chat_id: str,
    payload: SendMessageRequest,
    authenticated_user_id: Optional[str] = Depends(get_current_user_optional)
):
    """
    Send a message in a chat
    """
    try:
        # Require authentication
        if not authenticated_user_id:
            raise HTTPException(
                status_code=403,
                detail="يرجى تسجيل الدخول لإرسال رسائل"
            )

        # Validate IDs
        if not chat_id or not payload.sender_id or not payload.receiver_id:
            raise HTTPException(status_code=400, detail="البيانات المطلوبة ناقصة")

        # Authorization: sender_id must match the authenticated uid directly,
        # OR be a store document owned by that uid (merchant sending as store).
        if payload.sender_id != authenticated_user_id:
            try:
                store_doc = db.collection('stores').document(payload.sender_id).get()
                if not store_doc.exists:
                    raise HTTPException(status_code=403, detail="غير مصرح: معرّف المرسل غير صالح")
                _sd = store_doc.to_dict() or {}
                store_owner = (
                    _sd.get('owner_uid') or
                    _sd.get('ownerId') or
                    _sd.get('owner_id') or
                    _sd.get('userId')
                )
                if store_owner != authenticated_user_id:
                    raise HTTPException(status_code=403, detail="غير مصرح: لا تملك صلاحية الإرسال بهذا المعرّف")
            except HTTPException:
                raise
            except Exception as auth_err:
                print(f"[AUTH] store ownership check failed: {auth_err}")
                raise HTTPException(status_code=403, detail="فشل التحقق من صلاحية الإرسال")
        
        # Validate message for text type
        if payload.type == 'text':
            validation = validate_message(payload.text)
            if not validation["valid"]:
                raise HTTPException(status_code=400, detail=validation["error"])
        
        # Sanitize text
        if payload.text:
            sanitized_text = sanitize_message(payload.text)
        elif payload.type == 'product':
            sanitized_text = 'يشاركك منتج'
        else:
            sanitized_text = ''
        
        # Get sender name
        sender_name = None
        try:
            user_doc = db.collection('users').document(payload.sender_id).get()
            if user_doc.exists:
                user_data = user_doc.to_dict()
                sender_name = user_data.get('name') or user_data.get('displayName') or user_data.get('email')
            else:
                # Try stores
                store_doc = db.collection('stores').document(payload.sender_id).get()
                if store_doc.exists:
                    sender_name = store_doc.to_dict().get('name')
        except Exception as err:
            print(f"Could not fetch sender name: {err}")
        
        # 1. Add message to sub-collection
        message_data = {
            'senderId': payload.sender_id,
            'text': sanitized_text,
            'type': payload.type,
            'productData': payload.product_data,
            'imageUrl': payload.image_url,
            'timestamp': firestore.SERVER_TIMESTAMP
        }
        
        db.collection('chats').document(chat_id).collection('messages').add(message_data)
        
        # 2. Update main chat document
        db.collection('chats').document(chat_id).update({
            'lastMessage': sanitized_text[:100],  # Limit preview
            'updatedAt': firestore.SERVER_TIMESTAMP,
            f'unreadCount.{payload.receiver_id}': firestore.Increment(1)
        })
        
        # 3. Determine notification receiver (handle stores)
        notification_receiver_id = payload.receiver_id
        try:
            store_doc = db.collection('stores').document(payload.receiver_id).get()
            if store_doc.exists:
                store_data = store_doc.to_dict() or {}
                owner_id = (
                    store_data.get('owner_uid') or
                    store_data.get('ownerId') or
                    store_data.get('owner_id') or
                    store_data.get('userId')
                )
                if owner_id:
                    notification_receiver_id = owner_id
                else:
                    print(f"[CHAT] WARNING: store {payload.receiver_id} has no owner_uid field; notification may not reach merchant")
        except Exception as err:
            print(f"Could not check if receiver is store: {err}")
        
        # 4. Create notification
        notification_data = {
            'userId': notification_receiver_id,
            'senderId': payload.sender_id,
            'senderName': sender_name,
            'type': 'message',
            'message': f"رسالة جديدة: {sanitized_text[:30]}{'...' if len(sanitized_text) > 30 else ''}",
            'isRead': False,
            'timestamp': firestore.SERVER_TIMESTAMP,
            'chatId': chat_id
        }
        
        # Add store info if product message
        prd = payload.product_data
        if prd is not None:
            if prd.get('store_name'):
                notification_data['storeName'] = prd['store_name']
            if prd.get('shop_id') or prd.get('store_id'):
                notification_data['storeId'] = prd.get('shop_id') or prd.get('store_id')
        
        db.collection('notifications').add(notification_data)

        # 5. Send Push Notification via FCM
        try:
            # Get receiver's FCM token
            receiver_doc = db.collection('users').document(notification_receiver_id).get()
            if receiver_doc.exists:
                receiver_data = receiver_doc.to_dict()
                fcm_token = receiver_data.get('fcm_token')
                
                if fcm_token:
                    from services.notification_service import send_push_notification
                    
                    title = sender_name or "رسالة جديدة"
                    body = sanitized_text[:100] if payload.type == 'text' else "sent a product"
                    
                    # FCM data payload values must all be strings
                    send_push_notification(
                        token=fcm_token,
                        title=title,
                        body=body,
                        data={
                            "type": "chat_message",
                            "chatId": str(chat_id),
                            "senderId": str(payload.sender_id),
                        }
                    )
        except Exception as e:
            print(f"[WARNING] Failed to send push notification: {e}")
        
        # Invalidate caches
        delete_cache(f"chat:between:*")
        
        return {
            "success": True,
            "message": "تم إرسال الرسالة بنجاح"
        }
    
    except HTTPException:
        raise
    except Exception as e:
        print(f"Error sending message: {str(e)}")
        raise HTTPException(status_code=500, detail=f"فشل في إرسال الرسالة: {str(e)}")


@router.post("/notifications")
@limiter.limit("30/minute")
async def create_notification(
    request: Request,
    payload: NotificationRequest
):
    """
    Create a notification
    
    Replaces client-side:
    await addDoc(collection(db, 'notifications'), {...});
    """
    try:
        notification_data = {
            'userId': payload.user_id,
            'senderId': payload.sender_id,
            'type': payload.type,
            'message': payload.message,
            'isRead': False,
            'timestamp': firestore.SERVER_TIMESTAMP
        }
        
        # Add optional fields
        if payload.sender_name:
            notification_data['senderName'] = payload.sender_name
        if payload.chat_id:
            notification_data['chatId'] = payload.chat_id
        if payload.store_name:
            notification_data['storeName'] = payload.store_name
        if payload.store_id:
            notification_data['storeId'] = payload.store_id
        
        _, doc_ref = db.collection('notifications').add(notification_data)
        
        return {
            "success": True,
            "notification_id": doc_ref.id
        }
    
    except Exception as e:
        print(f"Error creating notification: {str(e)}")
        raise HTTPException(status_code=500, detail=f"فشل في إنشاء الإشعار: {str(e)}")


@router.delete("/{chat_id}")
@limiter.limit("20/minute")
async def delete_chat(
    request: Request,
    chat_id: str,
    background_tasks: BackgroundTasks,
    token: dict = Depends(verify_firebase_token),
):
    """
    Delete a chat and all messages (Admin SDK).
    Caller must be a participant, token store_id in participants, or own a store in participants.
    Large message counts (> MESSAGE_COUNT_ASYNC_THRESHOLD) are purged in a background task (202).
    """
    try:
        uid = token.get("uid")
        if not uid:
            raise HTTPException(status_code=401, detail="معرف المستخدم غير متوفر")

        if not chat_id:
            raise HTTPException(status_code=400, detail="معرف المحادثة مطلوب")

        chat_ref = db.collection("chats").document(chat_id)
        chat_doc = chat_ref.get()
        if not chat_doc.exists:
            raise HTTPException(status_code=404, detail="المحادثة غير موجودة")

        chat_data = chat_doc.to_dict() or {}
        participants = chat_data.get("participants") or []
        if not isinstance(participants, list):
            participants = []

        token_store_id = token.get("store_id")
        if not _user_can_delete_chat(uid, participants, token_store_id=token_store_id):
            raise HTTPException(status_code=403, detail="غير مصرح بحذف هذه المحادثة")

        participants_copy = list(participants)
        msg_count = 0
        try:
            msg_count = chat_ref.collection("messages").count().get()[0][0].value
        except Exception as count_err:
            print(f"[CHAT] message count failed, sync delete: {count_err}")

        if msg_count > MESSAGE_COUNT_ASYNC_THRESHOLD:
            background_tasks.add_task(
                _delete_chat_background_runner, chat_id, participants_copy
            )
            return JSONResponse(
                status_code=202,
                content={
                    "success": True,
                    "message": "جاري حذف المحادثة في الخلفية بسبب عدد الرسائل الكبير",
                    "processing": True,
                },
            )

        _purge_chat_document(chat_ref, participants_copy)
        return {
            "success": True,
            "message": "تم حذف المحادثة",
            "processing": False,
        }

    except HTTPException:
        raise
    except Exception as e:
        print(f"[CHAT] Error deleting chat: {e}")
        raise HTTPException(status_code=500, detail=f"فشل في حذف المحادثة: {str(e)}")


# ═══════════════════════════════════════════════════════════════
# F14: CHAT + ORDER LINK
# ═══════════════════════════════════════════════════════════════

@router.get("/{chat_id}/order")
@limiter.limit("30/minute")
async def get_chat_order(
    chat_id: str,
    request: Request,
    user_id: str = Depends(get_current_user_id),
):
    """
    Returns the order linked to a chat (if any).
    The chat document may contain an 'order_id' field set at creation.
    """
    try:
        chat_doc = db.collection("chats").document(chat_id).get()
        if not chat_doc.exists:
            raise HTTPException(status_code=404, detail="المحادثة غير موجودة")

        chat_data = chat_doc.to_dict()

        # Security: must be a participant
        if user_id not in chat_data.get("participants", []):
            raise HTTPException(status_code=403, detail="غير مصرح")

        order_id = chat_data.get("order_id")
        if not order_id:
            return {"order": None}

        order_doc = db.collection("orders").document(order_id).get()
        if not order_doc.exists:
            return {"order": None}

        order_data = _serialize(order_doc.to_dict())
        order_data["id"] = order_doc.id

        # Return a concise summary for the banner in chat
        summary = {
            "id": order_data.get("id", ""),
            "status": order_data.get("status", ""),
            "total_price": order_data.get("total_price", 0),
            "currency": order_data.get("currency", "JOD"),
            "store_name": order_data.get("store_name", ""),
            "items_count": len(order_data.get("items", [])),
        }
        return {"order": summary}

    except HTTPException:
        raise
    except Exception as e:
        print(f"[CHAT] Error fetching linked order: {e}")
        raise HTTPException(status_code=500, detail=str(e))


@router.post("/start-with-order")
@limiter.limit("10/minute")
async def start_chat_with_order(
    request: Request,
    user2_id: str,
    order_id: str,
    user_id: str = Depends(get_current_user_id),
):
    """
    Find or create a chat between user and merchant then link an order to it.
    Returns the chat_id for navigation.
    """
    try:
        if user_id == user2_id:
            raise HTTPException(status_code=400, detail="لا يمكنك إنشاء محادثة مع نفسك")

        # Check for existing chat
        cache_key = f"chat:between:{min(user_id, user2_id)}:{max(user_id, user2_id)}"
        chats_ref = db.collection("chats")
        docs = chats_ref.where("participants", "array_contains", user_id).stream()

        existing_chat_id = None
        for doc in docs:
            data = doc.to_dict()
            if user2_id in data.get("participants", []):
                existing_chat_id = doc.id
                break

        if existing_chat_id:
            # Update order_id on existing chat
            db.collection("chats").document(existing_chat_id).update(
                {"order_id": order_id, "updatedAt": firestore.SERVER_TIMESTAMP}
            )
            return {"chat_id": existing_chat_id}

        # Create new chat with order_id
        new_chat_data = {
            "participants": [user_id, user2_id],
            "order_id": order_id,
            "createdAt": firestore.SERVER_TIMESTAMP,
            "updatedAt": firestore.SERVER_TIMESTAMP,
            "lastMessage": "",
        }
        _, doc_ref = db.collection("chats").add(new_chat_data)
        return {"chat_id": doc_ref.id}

    except HTTPException:
        raise
    except Exception as e:
        print(f"[CHAT] Error starting chat with order: {e}")
        raise HTTPException(status_code=500, detail=str(e))
