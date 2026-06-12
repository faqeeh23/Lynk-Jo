import os
import firebase_admin
from firebase_admin import credentials, firestore

# Initialize Firebase Admim
cred_path = os.environ.get('GOOGLE_APPLICATION_CREDENTIALS', 'serviceAccountKey.json')
if not firebase_admin._apps:
    try:
        cred = credentials.Certificate(cred_path)
        app = firebase_admin.initialize_app(cred)
    except Exception as e:
        print(f"Error initializing auth: {e}")
        app = firebase_admin.initialize_app()

db = firestore.client()

def backfill():
    print("Starting chat messages backfill...")
    count = 0
    chats_ref = db.collection('chats').stream()
    
    for chat in chats_ref:
        messages_ref = chat.reference.collection('messages').stream()
        for msg in messages_ref:
            data = msg.to_dict()
            updates = {}
            if 'createdAt' in data and 'timestamp' not in data:
                updates['timestamp'] = data['createdAt']
            
            if updates:
                msg.reference.update(updates)
                count += 1
                
    print(f"Backfilled timestamp for {count} messages successfully.")

if __name__ == '__main__':
    backfill()
