import firebase_admin
from firebase_admin import credentials, firestore, auth, storage
import sys

# Setup
def init_firebase():
    if not firebase_admin._apps:
        cred = credentials.Certificate("service-account.json")
        firebase_admin.initialize_app(cred, {
            "storageBucket": "weynoh.firebasestorage.app"
        })
    return firestore.client(), storage.bucket()

def cleanup(dry_run=True):
    db, bucket = init_firebase()
    print(f"\n--- {'DRY RUN' if dry_run else 'EXECUTING CLEANUP'} ---\n")

    # 1. Identify Admins (CRITICAL)
    admins = []
    users_ref = db.collection("users").stream()
    users_to_delete = []
    
    print("Checking Users...")
    for user_doc in users_ref:
        data = user_doc.to_dict()
        uid = user_doc.id
        role = data.get("position")
        
        if role == "admin":
            admins.append({"uid": uid, "email": data.get("email")})
        else:
            users_to_delete.append(uid)

    if not admins:
        print("CRITICAL ERROR: No admin users found! Aborting cleanup to prevent lockout.")
        sys.exit(1)

    print(f"✅ Found {len(admins)} Admin(s) to PRESERVE: {[a['email'] for a in admins]}")
    print(f"⚠️ Found {len(users_to_delete)} User(s) to DELETE.")

    # 2. Collections to Wipe
    collections_to_wipe = ["products", "stores", "chats", "messages", "favorites", "analytics", "reviews", "followers", "logs", "banners", "reports"]
    stats = {c: 0 for c in collections_to_wipe}

    for col in collections_to_wipe:
        docs = list(db.collection(col).stream()) # List to count
        stats[col] = len(docs)
        if not dry_run:
            batch = db.batch()
            count = 0
            for doc in docs:
                batch.delete(doc.reference)
                count += 1
                if count % 400 == 0:
                    batch.commit()
                    batch = db.batch()
            if count > 0:
                batch.commit()
            print(f"Deleted {count} docs from {col}")
    
    if dry_run:
         print("\nFirestore Collections to be wiped:")
         for col, count in stats.items():
             print(f" - {col}: {count} documents")

    # 3. Auth Users Cleanup
    auth_users_to_delete = []
    page = auth.list_users()
    while page:
        for user in page.users:
            # Check if this user is in our admin list
            is_admin = False
            for admin in admins:
                if admin["uid"] == user.uid:
                    is_admin = True
                    break
            
            if not is_admin:
                auth_users_to_delete.append(user.uid)
        
        page = page.get_next_page()
    
    if dry_run:
        print(f"\nAuth Users to be deleted: {len(auth_users_to_delete)} (Admins are excluded)")
    else:
        # Delete in batches of 1000 (max allowed)
        chunk_size = 1000
        for i in range(0, len(auth_users_to_delete), chunk_size):
            chunk = auth_users_to_delete[i:i + chunk_size]
            auth.delete_users(chunk)
            print(f"Deleted {len(chunk)} Auth users")
        
        # Also clean up User Documents in Firestore
        batch = db.batch()
        count = 0
        for uid in users_to_delete:
            batch.delete(db.collection("users").document(uid))
            count += 1
            if count % 400 == 0:
                batch.commit()
                batch = db.batch()
        if count > 0:
            batch.commit()
        print(f"Deleted {count} User documents from Firestore")


    # 4. Storage Cleanup
    blobs_to_delete = []
    blobs = bucket.list_blobs()
    for blob in blobs:
        # Simple heuristic: delete everything in 'products/', 'stores/', 'users/'?
        # Assuming admin assets might be somewhere else or we just wipe all for this request except maybe system ones?
        # The prompt says: "Exclude any admin-related assets if present."
        # Assuming typical paths: products/*, stores/*
        if blob.name.startswith("products/") or blob.name.startswith("stores/"):
             blobs_to_delete.append(blob)
    
    if dry_run:
        print(f"\nStorage files to be deleted: {len(blobs_to_delete)}")
    else:
        # Batch delete is not directly supported on bucket object in same way, loop delete
        count = 0
        # If there are many, we might want to batch, but for now loop is okay for script
        if len(blobs_to_delete) > 0:
            bucket.delete_blobs(blobs_to_delete) # This actually supports batching internally
            print(f"Deleted {len(blobs_to_delete)} files from Storage")
        else:
            print("No storage files to delete.")

    print("\n--- Summary ---")
    if dry_run:
        print("This was a DRY RUN. No data was actually deleted.")
        print("Run with confirm to execute.")
    else:
        print("CLEANUP COMPLETED SUCCESSFULLY.")
        print(f"Preserved Admins: {len(admins)}")

if __name__ == "__main__":
    # Check if inquirer is installed, if not just prompt
    # Since we can't easily install packages in this environment, I'll use simple input
    
    print("Initializing Database Cleanup Tool...")
    
    # Run Dry Run First
    cleanup(dry_run=True)
    
    print("\n" + "="*50)
    confirm = input("WARNING: You are about to PERMANENTLY DELETE data.\nType 'DELETE' to confirm execution: ")
    
    if confirm == "DELETE":
        cleanup(dry_run=False)
    else:
        print("Operation Cancelled.")
