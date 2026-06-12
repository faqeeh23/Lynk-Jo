import firebase_admin
from firebase_admin import credentials, firestore, storage, auth
import os

from config import settings

db = None
bucket = None
_firebase_initialized = False

def init_firebase():
    """Initialize Firebase with graceful error handling"""
    global db, bucket, _firebase_initialized
    
    if _firebase_initialized:
        return True
    
    if firebase_admin._apps:
        db = firestore.client()
        bucket = storage.bucket()
        _firebase_initialized = True
        return True
    
    try:
        # Check if service account file exists
        config_path = settings.FIREBASE_CONFIG_PATH
        if not os.path.exists(config_path):
            # Try environment variable for Railway
            firebase_json = os.environ.get("FIREBASE_SERVICE_ACCOUNT_JSON")
            if firebase_json:
                import json
                import tempfile
                cred_dict = json.loads(firebase_json)
                cred = credentials.Certificate(cred_dict)
            else:
                print(f"[WARNING] Firebase config not found at {config_path}")
                print("[WARNING] Set FIREBASE_SERVICE_ACCOUNT_JSON env var for production")
                return False
        else:
            cred = credentials.Certificate(config_path)
        
        firebase_admin.initialize_app(cred, {
            "storageBucket": settings.FIREBASE_STORAGE_BUCKET
        })
        
        db = firestore.client()
        bucket = storage.bucket()
        _firebase_initialized = True
        print("[OK] Firebase initialized successfully")
        return True
        
    except Exception as e:
        print(f"[ERROR] Firebase Init: {e}")
        return False

# Try to initialize on module load (but don't crash if it fails)
init_firebase()

def _serialize(data):
    """Convert data to JSON-serializable format"""
    if data is None:
        return None
    if isinstance(data, dict):
        return {k: _serialize(v) for k, v in data.items()}
    if isinstance(data, list):
        return [_serialize(v) for v in data]
    if hasattr(data, "isoformat"):
        return data.isoformat()
    if isinstance(data, bytes):
        return data.decode('utf-8', errors='replace')
    # Handle Firestore sentinel objects (e.g., SERVER_TIMESTAMP)
    if hasattr(data, '_document_path') or type(data).__name__ == 'Sentinel':
        return None
    # Handle any other non-serializable types
    try:
        import json
        json.dumps(data)
        return data
    except (TypeError, ValueError):
        return str(data)
