"""
Subscription Scheduler — Daily cron job to check store subscription expiry.

Checks 3 conditions:
1. 3 days before expiry → Send pre-expiry FCM notification
2. On expiry date → Send grace period FCM, set status to 'grace_period'
3. 2 days after expiry → Set is_active=False, status='inactive', send final FCM
"""

from datetime import datetime, timedelta
from services.firebase import db
from services.push_service import send_push_to_user


def check_subscriptions():
    """
    Daily job: iterate all stores with subscription_end set,
    compare against today, and take action based on remaining days.
    """
    print("[SUBSCRIPTION] ⏰ Running daily subscription check...")
    now = datetime.utcnow()
    today = now.replace(hour=0, minute=0, second=0, microsecond=0)

    stores = db.collection("stores").stream()
    checked = 0
    notified = 0

    for doc in stores:
        store = doc.to_dict()
        store_id = doc.id
        sub_end = store.get("subscription_end")
        
        if sub_end is None:
            # Grandfathered store — no subscription set
            continue

        # Convert Firestore timestamp to datetime
        if hasattr(sub_end, 'timestamp'):
            # google.cloud.firestore DatetimeWithNanoseconds
            sub_end = sub_end.replace(tzinfo=None)

        checked += 1
        owner_uid = store.get("owner_uid")
        store_name = store.get("name", "متجرك")
        current_status = store.get("subscription_status", "active")
        last_notif = store.get("last_notification_type")
        days_remaining = (sub_end - today).days

        # ── Case 1: 3 days before expiry ──
        if days_remaining == 3 and last_notif != "pre_expiry":
            print(f"[SUBSCRIPTION] ⚠️ Store {store_id} ({store_name}) expires in 3 days")
            if owner_uid:
                send_push_to_user(
                    user_id=owner_uid,
                    title="⚠️ اشتراكك يقارب الانتهاء",
                    body=f"تبقى 3 أيام على انتهاء اشتراك {store_name}. قم بالتجديد لتجنب إخفاء متجرك.",
                    data={"type": "subscription_warning", "store_id": store_id, "days_remaining": "3"}
                )
            db.collection("stores").document(store_id).update({
                "last_notification_type": "pre_expiry"
            })
            notified += 1

        # ── Case 2: Expiry date reached (0 days remaining) ──
        elif days_remaining <= 0 and days_remaining > -2 and current_status == "active":
            print(f"[SUBSCRIPTION] 🔴 Store {store_id} ({store_name}) subscription expired! Grace period started.")
            update = {
                "subscription_status": "grace_period",
                "last_notification_type": "expired"
            }
            db.collection("stores").document(store_id).update(update)
            if owner_uid:
                send_push_to_user(
                    user_id=owner_uid,
                    title="🔴 انتهى اشتراكك",
                    body=f"انتهى اشتراك {store_name}. سيتم إخفاء متجرك خلال يومين في حال عدم التجديد.",
                    data={"type": "subscription_expired", "store_id": store_id}
                )
            notified += 1

        # ── Case 3: 2 days after expiry — auto-hide ──
        elif days_remaining <= -2 and current_status in ("active", "grace_period"):
            print(f"[SUBSCRIPTION] ❌ Store {store_id} ({store_name}) grace period over. Hiding store.")
            db.collection("stores").document(store_id).update({
                "subscription_status": "inactive",
                "is_active": False,
                "last_notification_type": "hidden"
            })

            # ── Remove store's products from Meilisearch search index ──
            try:
                from services import meilisearch_service
                from services.redis_cache import delete_cache
                import hashlib

                products_query = db.collection("products").where("shop_id", "==", store_id).stream()
                removed_count = 0
                for p_doc in products_query:
                    meilisearch_service.remove_product(p_doc.id)
                    removed_count += 1

                print(f"[SUBSCRIPTION] 🗑️ Removed {removed_count} products from Meilisearch for store {store_id}")

                # Clear product & store caches so changes reflect immediately
                delete_cache(f"store:single:{store_id}")
                delete_cache("stores:list:*")
                delete_cache("stores:trending:*")
                delete_cache("stores:featured:*")
                delete_cache("products:list:*")
                delete_cache("products:trending:*")
                delete_cache("products:new:*")
                print(f"[SUBSCRIPTION] 🗑️ Cleared caches for store {store_id}")
            except Exception as cache_err:
                print(f"[SUBSCRIPTION] ⚠️ Failed to clear Meilisearch/cache for {store_id}: {cache_err}")

            if owner_uid:
                send_push_to_user(
                    user_id=owner_uid,
                    title="❌ تم إخفاء متجرك",
                    body=f"تم إخفاء {store_name} من التطبيق لانتهاء الاشتراك. تواصل مع الإدارة للتجديد.",
                    data={"type": "subscription_hidden", "store_id": store_id}
                )
            notified += 1


    print(f"[SUBSCRIPTION] ✅ Check complete: {checked} stores checked, {notified} actions taken")


_scheduler_instance = None


def start_subscription_scheduler():
    """Start the APScheduler background scheduler with a daily job."""
    global _scheduler_instance
    try:
        from apscheduler.schedulers.background import BackgroundScheduler
        from apscheduler.triggers.cron import CronTrigger
        
        scheduler = BackgroundScheduler()
        # Run daily at 03:00 UTC
        scheduler.add_job(
            check_subscriptions,
            CronTrigger(hour=3, minute=0),
            id="subscription_check",
            replace_existing=True
        )
        scheduler.start()
        _scheduler_instance = scheduler
        print("[SUBSCRIPTION] 🟢 Scheduler started — daily check at 03:00 UTC")
        return scheduler
    except ImportError:
        print("[SUBSCRIPTION] ⚠️ apscheduler not installed. Subscription checks disabled.")
        print("[SUBSCRIPTION]   Install with: pip install apscheduler")
        return None
    except Exception as e:
        print(f"[SUBSCRIPTION] ❌ Failed to start scheduler: {e}")
        return None
