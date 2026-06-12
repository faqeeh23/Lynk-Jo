from services.firebase import db
import json

def check_product(pid):
    try:
        doc = db.collection("products").document(pid).get()
        if doc.exists:
            print(f"Product {pid} EXISTS")
            print(json.dumps(doc.to_dict(), indent=2, default=str))
        else:
            print(f"Product {pid} NOT FOUND")
    except Exception as e:
        print(f"Error checking product: {e}")

if __name__ == "__main__":
    check_product("iCxYXMxe1lnQacyFMA3B")
