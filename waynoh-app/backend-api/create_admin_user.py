# create_admin_user.py
# Script to create admin user in Firebase

from firebase_admin import auth, firestore, credentials, initialize_app
import os

# Initialize Firebase (if not already initialized)
try:
    cred = credentials.Certificate("service-account.json")
    initialize_app(cred)
    print("✓ Firebase initialized")
except Exception as e:
    print(f"Firebase already initialized or error: {e}")

db = firestore.client()

# Admin credentials — set via environment variables (never commit real values)
ADMIN_EMAIL = os.getenv("ADMIN_EMAIL", "")
ADMIN_PASSWORD = os.getenv("ADMIN_PASSWORD", "")

if not ADMIN_EMAIL or not ADMIN_PASSWORD:
    raise SystemExit(
        "Set ADMIN_EMAIL and ADMIN_PASSWORD environment variables before running this script."
    )

def create_admin_user():
    """Create admin user in Firebase Auth and Firestore"""
    try:
        # Step 1: Create user in Firebase Auth
        print(f"\n🔐 Creating user: {ADMIN_EMAIL}")
        
        try:
            # Check if user already exists
            existing_user = auth.get_user_by_email(ADMIN_EMAIL)
            print(f"⚠️  User already exists with UID: {existing_user.uid}")
            user_uid = existing_user.uid
            
            # Update password
            auth.update_user(
                user_uid,
                password=ADMIN_PASSWORD
            )
            print(f"✓ Password updated for existing user")
            
        except auth.UserNotFoundError:
            # Create new user
            user = auth.create_user(
                email=ADMIN_EMAIL,
                password=ADMIN_PASSWORD,
                display_name="Admin",
                email_verified=True
            )
            user_uid = user.uid
            print(f"✓ New user created with UID: {user_uid}")
        
        # Step 2: Create/Update user document in Firestore with admin role
        print(f"\n📝 Setting admin role in Firestore...")
        
        user_doc_ref = db.collection('users').document(user_uid)
        user_doc_ref.set({
            'uid': user_uid,
            'email': ADMIN_EMAIL,
            'name': 'Admin',
            'admin': True,  # Admin flag
            'role': 'admin',
            'created_at': firestore.SERVER_TIMESTAMP,
            'email_verified': True,
        }, merge=True)
        
        print(f"✓ Admin role set in Firestore")
        
        # Step 3: Set custom claims for admin
        print(f"\n🔑 Setting custom claims...")
        auth.set_custom_user_claims(user_uid, {'admin': True})
        print(f"✓ Custom claims set")
        
        print("\n" + "="*50)
        print("✅ ADMIN USER CREATED SUCCESSFULLY!")
        print("="*50)
        print(f"Email: {ADMIN_EMAIL}")
        print(f"Password: {ADMIN_PASSWORD}")
        print(f"UID: {user_uid}")
        print(f"Admin: True")
        print("="*50)
        
        return user_uid
        
    except Exception as e:
        print(f"\n❌ Error creating admin user: {e}")
        import traceback
        traceback.print_exc()
        return None

if __name__ == "__main__":
    create_admin_user()
