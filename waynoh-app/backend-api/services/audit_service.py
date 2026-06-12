"""
Audit Service — logs important admin actions to Firestore.
Collection: audit_logs
"""
from services.firebase import db, firestore
from datetime import datetime


def log_action(
    admin_id: str,
    action: str,
    target_id: str = "",
    details: dict = None,
):
    """
    Write a structured audit log entry.

    Args:
        admin_id:  UID of the admin performing the action.
        action:    Short action key, e.g. "approve_store", "delete_product".
        target_id: ID of the affected document (store, product, etc.).
        details:   Optional extra payload to store alongside the log.
    """
    try:
        db.collection("audit_logs").add({
            "admin_id": admin_id,
            "action": action,
            "target_id": target_id,
            "details": details or {},
            "created_at": firestore.SERVER_TIMESTAMP,
            # Human-readable fallback for display
            "created_at_iso": datetime.utcnow().isoformat(),
        })
    except Exception as exc:
        # Never crash main logic because of a logging failure
        print(f"[AUDIT] Failed to log action '{action}': {exc}")
