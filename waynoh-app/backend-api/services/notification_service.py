from firebase_admin import messaging
from services.firebase import db
import logging

logger = logging.getLogger(__name__)

def send_push_notification(token: str, title: str, body: str, data: dict = None):
    """
    Send a push notification to a specific device token.
    """
    if not token:
        return False
        
    try:
        message = messaging.Message(
            notification=messaging.Notification(
                title=title,
                body=body,
            ),
            data=data or {},
            token=token,
        )
        
        response = messaging.send(message)
        logger.info(f"Successfully sent message: {response}")
        return True
    except Exception as e:
        logger.error(f"Error sending push notification: {e}")
        return False

def send_multicast_notification(tokens: list, title: str, body: str, data: dict = None):
    """
    Send a push notification to multiple device tokens.
    """
    if not tokens:
        return False
        
    try:
        message = messaging.MulticastMessage(
            notification=messaging.Notification(
                title=title,
                body=body,
            ),
            data=data or {},
            tokens=tokens,
        )
        
        response = messaging.send_multicast(message)
        logger.info(f"{response.success_count} messages were sent successfully")
        return True
    except Exception as e:
        logger.error(f"Error sending multicast notification: {e}")
        return False
