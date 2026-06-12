"""
Script to find and delete orphaned products from Firebase.
Orphaned = products whose store doesn't exist anymore.
"""
import sys
import os
sys.path.insert(0, os.path.dirname(__file__))

# Use the same Firebase init as the main app
from services.firebase import db

def find_orphans():
    print("=" * 60)
    print("🔍 Scanning for orphaned products...")
    print("=" * 60)
    
    # 1. Get all existing store IDs
    store_ids = set()
    for doc in db.collection("stores").stream():
        store_ids.add(doc.id)
    print(f"\n📦 Total stores in Firebase: {len(store_ids)}")
    
    # 2. Get all products
    all_products = []
    for doc in db.collection("products").stream():
        data = doc.to_dict()
        all_products.append({
            "id": doc.id,
            "name": data.get("name_ar", "N/A"),
            "shop_id": data.get("shop_id", ""),
            "isActive": data.get("isActive", True),
        })
    print(f"📦 Total products in Firebase: {len(all_products)}")
    
    # 3. Find orphans (store doesn't exist)
    orphans = []
    
    for p in all_products:
        reason = None
        
        if not p["shop_id"]:
            reason = "no_shop_id"
        elif p["shop_id"] not in store_ids:
            reason = "store_deleted"
        
        if reason:
            orphans.append({**p, "reason": reason})
    
    # 4. Print report
    no_shop = [o for o in orphans if o["reason"] == "no_shop_id"]
    deleted_store = [o for o in orphans if o["reason"] == "store_deleted"]
    
    print(f"\n{'=' * 60}")
    print(f"📊 ORPHAN REPORT")
    print(f"{'=' * 60}")
    print(f"  🔴 Store deleted (shop_id invalid): {len(deleted_store)}")
    print(f"  🟡 No shop_id at all:               {len(no_shop)}")
    print(f"  ━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━")
    print(f"  🗑️  Total orphans to delete:          {len(orphans)}")
    print()
    
    for o in orphans:
        print(f"  [{o['reason']:15}] {o['id']} | {o['name'][:35]} | shop: {o['shop_id'] or 'NONE'}")
    
    return orphans

def delete_orphans(orphans):
    if not orphans:
        print("\n✅ No orphans to delete!")
        return
    
    print(f"\n🗑️  Deleting {len(orphans)} orphaned products...")
    
    deleted = 0
    failed = 0
    for o in orphans:
        try:
            db.collection("products").document(o["id"]).delete()
            deleted += 1
            print(f"  ✅ Deleted: {o['id']} ({o['name'][:25]})")
        except Exception as e:
            failed += 1
            print(f"  ❌ Failed: {o['id']} - {e}")
    
    print(f"\n{'=' * 60}")
    print(f"🏁 CLEANUP COMPLETE")
    print(f"  ✅ Deleted: {deleted}")
    print(f"  ❌ Failed:  {failed}")
    print(f"{'=' * 60}")

if __name__ == "__main__":
    orphans = find_orphans()
    
    if orphans:
        print(f"\n⚠️  Found {len(orphans)} orphaned products.")
        confirm = input("Do you want to delete them? (yes/no): ").strip().lower()
        if confirm == "yes":
            delete_orphans(orphans)
        else:
            print("❌ Cancelled.")
    else:
        print("\n✅ No orphaned products found! Everything is clean.")
