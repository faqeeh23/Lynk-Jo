"""
Admin Notifications Router — Send targeted push notifications via FCM
"""
from fastapi import APIRouter, HTTPException, Depends, Request
from pydantic import BaseModel
from typing import Optional, List
from services.firebase import db, firestore, _serialize
from services.notification_service import send_multicast_notification
from services.push_service import send_push_to_user
from auth_middleware import require_authenticated
from limiter import limiter
from datetime import datetime

router = APIRouter(prefix="/api/admin", tags=["Admin Notifications"])


# ══════════════════════════════════════════════════════════════
# Models
# ══════════════════════════════════════════════════════════════

class SendNotificationRequest(BaseModel):
    title: str
    body: str
    target: str  # "all" | "stores" | "buyers" | "user"
    user_id: Optional[str] = None  # required when target == "user"
    image_url: Optional[str] = None
    action_type: Optional[str] = None  # "product" | "store" | "promo" | None
    action_id: Optional[str] = None


# ══════════════════════════════════════════════════════════════
# Helpers
# ══════════════════════════════════════════════════════════════

def _require_admin(user_id: str):
    """Verify the user is an admin."""
    user_doc = db.collection("users").document(user_id).get()
    if not user_doc.exists:
        raise HTTPException(status_code=403, detail="User not found")
    user_data = user_doc.to_dict()
    if user_data.get("position") != "admin":
        raise HTTPException(status_code=403, detail="Admin access required")
    return user_data


def _get_targeted_users(target: str, specific_user_id: str = None):
    """
    Fetch users based on targeting criteria.
    Returns list of dicts with 'id' and 'fcm_token'.
    """
    users = []

    if target == "user":
        if not specific_user_id:
            raise HTTPException(status_code=400, detail="user_id is required for single-user target")
        doc = db.collection("users").document(specific_user_id).get()
        if doc.exists:
            data = doc.to_dict()
            if data.get("fcm_token"):
                users.append({"id": doc.id, "fcm_token": data["fcm_token"]})
        return users

    # Fetch all users
    all_users = db.collection("users").stream()
    seen_tokens = set()

    for doc in all_users:
        data = doc.to_dict()
        fcm_token = data.get("fcm_token")
        if not fcm_token:
            continue

        position = data.get("position", "buyer")

        if target == "all":
            users.append({"id": doc.id, "fcm_token": fcm_token})
            seen_tokens.add(fcm_token)
        elif target == "stores" and position == "store":
            users.append({"id": doc.id, "fcm_token": fcm_token})
            seen_tokens.add(fcm_token)
        elif target == "buyers" and position in ("buyer", "user", ""):
            users.append({"id": doc.id, "fcm_token": fcm_token})
            seen_tokens.add(fcm_token)

    # For "all" target: also include guest device tokens (users who never logged in)
    if target == "all":
        try:
            device_tokens_docs = db.collection("device_tokens").stream()
            for doc in device_tokens_docs:
                data = doc.to_dict()
                token = data.get("token") or doc.id
                if token and token not in seen_tokens:
                    users.append({"id": f"guest_{doc.id[:8]}", "fcm_token": token})
                    seen_tokens.add(token)
        except Exception as e:
            print(f"[ADMIN NOTIF] Warning: Could not fetch device_tokens: {e}")

    return users


# ══════════════════════════════════════════════════════════════
# Endpoints
# ══════════════════════════════════════════════════════════════

@router.post("/notifications/send")
@limiter.limit("10/minute")
async def send_admin_notification(
    request: Request,
    payload: SendNotificationRequest,
    user_id: str = Depends(require_authenticated),
):
    """Send a push notification to targeted users (admin only)."""
    _require_admin(user_id)

    if not payload.title.strip() or not payload.body.strip():
        raise HTTPException(status_code=400, detail="Title and body are required")

    if payload.target not in ("all", "stores", "buyers", "user"):
        raise HTTPException(status_code=400, detail="Invalid target. Must be: all, stores, buyers, or user")

    try:
        # 1. Get targeted users
        targeted_users = _get_targeted_users(payload.target, payload.user_id)

        if not targeted_users:
            return {
                "success": False,
                "message": "No users found with FCM tokens for the selected target",
                "sent_count": 0,
                "total_targeted": 0,
            }

        # 2. Build FCM data payload
        fcm_data = {"type": "admin_notification"}
        if payload.action_type:
            fcm_data["action_type"] = payload.action_type
        if payload.action_id:
            fcm_data["action_id"] = payload.action_id
        if payload.image_url:
            fcm_data["image_url"] = payload.image_url

        # 3. Send push notifications in batches of 500 (FCM limit)
        tokens = [u["fcm_token"] for u in targeted_users]
        success_count = 0
        fail_count = 0

        BATCH_SIZE = 500
        for i in range(0, len(tokens), BATCH_SIZE):
            batch_tokens = tokens[i : i + BATCH_SIZE]
            result = send_multicast_notification(
                tokens=batch_tokens,
                title=payload.title,
                body=payload.body,
                data=fcm_data,
            )
            if result:
                success_count += len(batch_tokens)
            else:
                fail_count += len(batch_tokens)

        # 4. Create in-app notification
        target_label = {
            "all": "جميع المستخدمين",
            "stores": "أصحاب المتاجر",
            "buyers": "المشترين",
            "user": f"مستخدم: {payload.user_id}",
        }.get(payload.target, payload.target)

        if payload.target == "user":
            # Single user → write to personal notifications
            try:
                db.collection("notifications").add({
                    "userId": payload.user_id,
                    "type": "promo",
                    "message": payload.body,
                    "senderName": "إدارة Lynk",
                    "storeName": "",
                    "isRead": False,
                    "timestamp": firestore.SERVER_TIMESTAMP,
                })
            except Exception as e:
                print(f"[ADMIN NOTIF] Failed to create notification for {payload.user_id}: {e}")
        else:
            # Broadcast → single document in global_notifications (saves thousands of writes)
            db.collection("global_notifications").add({
                "title": payload.title,
                "body": payload.body,
                "type": "promo",
                "target": payload.target,  # "all" | "stores" | "buyers"
                "senderName": "إدارة Lynk",
                "action_type": payload.action_type,
                "action_id": payload.action_id,
                "image_url": payload.image_url,
                "timestamp": firestore.SERVER_TIMESTAMP,
            })

        # 5. Save to admin notification history
        db.collection("admin_notifications").add({
            "title": payload.title,
            "body": payload.body,
            "target": payload.target,
            "target_label": target_label,
            "user_id": payload.user_id,
            "image_url": payload.image_url,
            "action_type": payload.action_type,
            "action_id": payload.action_id,
            "sent_by": user_id,
            "sent_count": success_count,
            "fail_count": fail_count,
            "total_targeted": len(targeted_users),
            "created_at": firestore.SERVER_TIMESTAMP,
        })

        print(f"[ADMIN NOTIF] ✅ Sent to {success_count}/{len(targeted_users)} users (target={payload.target})")

        return {
            "success": True,
            "message": f"تم إرسال الإشعار إلى {success_count} مستخدم",
            "sent_count": success_count,
            "fail_count": fail_count,
            "total_targeted": len(targeted_users),
        }

    except HTTPException:
        raise
    except Exception as e:
        print(f"[ADMIN NOTIF] ❌ Error: {e}")
        raise HTTPException(status_code=500, detail=f"Failed to send notification: {str(e)}")


@router.get("/notifications/history")
@limiter.limit("30/minute")
async def get_notification_history(
    request: Request,
    limit: int = 20,
    user_id: str = Depends(require_authenticated),
):
    """Get admin notification send history."""
    _require_admin(user_id)

    try:
        docs = (
            db.collection("admin_notifications")
            .limit(200)
            .stream()
        )

        results = []
        for doc in docs:
            data = _serialize(doc.to_dict())
            data["id"] = doc.id
            results.append(data)

        # Sort by created_at descending
        results.sort(key=lambda x: x.get("created_at", ""), reverse=True)
        results = results[:limit]

        return {"success": True, "notifications": results, "count": len(results)}

    except HTTPException:
        raise
    except Exception as e:
        print(f"[ADMIN NOTIF] ❌ History error: {e}")
        raise HTTPException(status_code=500, detail=str(e))
