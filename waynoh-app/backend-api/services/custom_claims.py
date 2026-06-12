# services/custom_claims.py
# Syncs Firebase Custom Claims from Firestore user profiles.
# Must be run once for existing users, then called on role changes.

from firebase_admin import auth as firebase_auth
from services.firebase import db


def sync_user_claims(uid: str) -> dict:
    """
    Read user's Firestore profile and set matching Custom Claims.
    Returns the claims that were set.
    """
    user_doc = db.collection("users").document(uid).get()
    if not user_doc.exists:
        print(f"[CLAIMS] User {uid} not found in Firestore")
        return {}

    user_data = user_doc.to_dict()
    position = user_data.get("position") or user_data.get("role", "user")

    claims = {}

    if position == "admin":
        claims["admin"] = True
        claims["role"] = "admin"
    elif position == "store":
        claims["role"] = "store"
        # Find the store owned by this user
        stores = (
            db.collection("stores")
            .where("owner_uid", "==", uid)
            .limit(1)
            .get()
        )
        if stores:
            claims["store_id"] = stores[0].id
    else:
        claims["role"] = "user"

    firebase_auth.set_custom_user_claims(uid, claims)
    print(f"[CLAIMS] Set claims for {uid}: {claims}")
    return claims


def sync_all_user_claims() -> int:
    """
    Batch sync Custom Claims for ALL users in Firestore.
    Run this once to migrate existing users.
    Returns number of users synced.
    """
    users = db.collection("users").stream()
    count = 0
    for user_doc in users:
        try:
            uid = user_doc.id
            sync_user_claims(uid)
            count += 1
        except Exception as e:
            print(f"[CLAIMS] Error syncing {user_doc.id}: {e}")
    print(f"[CLAIMS] Synced {count} users")
    return count
