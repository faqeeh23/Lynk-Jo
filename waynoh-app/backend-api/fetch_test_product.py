from services.firebase import db
import json

def fetch_product(pid):
    try:
        doc = db.collection("products").document(pid).get()
        if doc.exists:
            print(f"Product Data for {pid}:")
            print(json.dumps(doc.to_dict(), indent=2, default=str))
        else:
            print(f"Product {pid} not found")
    except Exception as e:
        print(f"Error: {e}")

if __name__ == "__main__":
    fetch_product("BLOWTmTzlTbVG603tr6g")
