from services.firebase import db
import json

def list_recent_products():
    try:
        # Fetch last 5 products
        docs = db.collection("products").limit(10).stream()
        print("Recent Products:")
        for doc in docs:
            data = doc.to_dict()
            print(f"- ID: {doc.id}, Name: {data.get('name_ar') or data.get('name')}")
    except Exception as e:
        print(f"Error: {e}")

if __name__ == "__main__":
    list_recent_products()
