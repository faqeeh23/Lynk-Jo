import requests
import json

BASE_URL = "http://localhost:8000"

def test_api():
    print("Fetching stores...")
    try:
        stores_res = requests.get(f"{BASE_URL}/stores")
        stores_data = stores_res.json()
        if not stores_data.get("success"):
            print("Failed to fetch stores")
            return
        
        stores = stores_data.get("stores", [])
        if not stores:
            print("No stores found")
            return
        
        test_store = stores[0]
        store_id = test_store['id']
        print(f"Testing store: {test_store['name']} ({store_id})")
        
        print(f"Fetching products for store {store_id}...")
        products_res = requests.get(f"{BASE_URL}/products?shop_id={store_id}")
        products_data = products_res.json()
        
        products = products_data.get("products", [])
        print(f"Found {len(products)} products")
        
        for p in products:
            print(f"- {p.get('name_ar')} (Shop ID: {p.get('shop_id')})")
            
    except Exception as e:
        print(f"Error: {e}")

if __name__ == "__main__":
    test_api()
