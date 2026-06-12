"""
Push Notification Service — sends FCM push notifications via firebase_admin
"""
from firebase_admin import messaging
from services.firebase import db


def send_push_to_user(user_id: str, title: str, body: str, data: dict = None):
    """
    Send a push notification to a specific user.
    Looks up their FCM token from Firestore, then sends via FCM.
    Returns True on success, False on failure (graceful).
    """
    try:
        user_doc = db.collection("users").document(user_id).get()
        if not user_doc.exists:
            print(f"[PUSH] User {user_id} not found")
            return False

        user_data = user_doc.to_dict()
        fcm_token = user_data.get("fcm_token")

        if not fcm_token:
            print(f"[PUSH] No FCM token for user {user_id}")
            return False

        message = messaging.Message(
            notification=messaging.Notification(
                title=title,
                body=body,
            ),
            data={k: str(v) for k, v in (data or {}).items()},
            token=fcm_token,
            android=messaging.AndroidConfig(
                priority="high",
                notification=messaging.AndroidNotification(
                    channel_id="high_importance_channel",
                    priority="max",
                    sound="default",
                ),
            ),
            apns=messaging.APNSConfig(
                payload=messaging.APNSPayload(
                    aps=messaging.Aps(
                        sound="default",
                        badge=1,
                    ),
                ),
            ),
        )

        response = messaging.send(message)
        print(f"[PUSH] ✅ Sent to {user_id}: {response}")
        return True

    except messaging.UnregisteredError:
        # Token is invalid, remove it
        print(f"[PUSH] Token expired for {user_id}, removing")
        try:
            db.collection("users").document(user_id).update({"fcm_token": None})
        except Exception:
            pass
        return False

    except Exception as e:
        print(f"[PUSH] ❌ Failed to send to {user_id}: {e}")
        return False


# ─── Status-specific notification helpers ───────────────────────────

STATUS_MESSAGES = {
    "confirmed": ("✅ تم تأكيد طلبك", "طلبك #{order_id} تم تأكيده من المتجر"),
    "processing": ("📦 جاري تحضير طلبك", "طلبك #{order_id} قيد التحضير"),
    "shipped": ("🚚 طلبك في الطريق", "طلبك #{order_id} تم شحنه وفي الطريق إليك"),
    "delivered": ("📦 هل استلمت طلبك؟", "طلبك #{order_id} تم توصيله! اضغط لتأكيد الاستلام وتقييم المتجر ⭐"),
    "cancelled": ("❌ تم إلغاء الطلب", "طلبك #{order_id} تم إلغاؤه"),
}


def notify_order_status_change(order_id: str, buyer_id: str, new_status: str):
    """Send push notification to buyer when order status changes"""
    messages = STATUS_MESSAGES.get(new_status)
    if not messages:
        return False

    title, body_template = messages
    body = body_template.replace("{order_id}", order_id[:8])

    # For delivered: use rating_request type so app navigates to review screen
    notif_type = "rating_request" if new_status == "delivered" else "order_status"

    return send_push_to_user(
        user_id=buyer_id,
        title=title,
        body=body,
        data={"type": notif_type, "order_id": order_id, "status": new_status},
    )


def notify_new_order(order_id: str, owner_id: str, buyer_name: str, total: float, items_count: int):
    """Send push notification to store owner when a new order is placed"""
    title = "🛒 طلب جديد!"
    body = f"{buyer_name} طلب {items_count} {'منتج' if items_count == 1 else 'منتجات'} - {total:.2f} د.أ"

    return send_push_to_user(
        user_id=owner_id,
        title=title,
        body=body,
        data={"type": "new_order", "order_id": order_id},
    )
