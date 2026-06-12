import requests
import json

BASE_URL = "http://localhost:8000"
PID = "iCxYXMxe1lnQacyFMA3B"

def sim_update():
    url = f"{BASE_URL}/products/{PID}"
    # Simulate what ShowcaseManager sends
    data = {
        'shop_id': 'h2lFZKkB888bOMmr4Hwo',
        'name_ar': 'حذاء اير فورس ',
        'category': 'أحذية',
        'clothing_type': 'حذاء رياضي',
        'category_ai': 'أحذية_حذاء رياضي',
        'price': '14',
        'price_type': 'fixed',
        'isActive': 'true'
    }
    
    print(f"Sending PUT to {url}...")
    try:
        # ShowcaseManager sends FormData, but let's try JSON first or both
        # Actually ShowcaseManager sends FormData. Let's match it.
        from requests_toolbelt.multipart.encoder import MultipartEncoder
        
        # Simple dict to multipart
        files = {k: str(v) for k, v in data.items()}
        
        response = requests.put(url, data=files)
        print(f"Status: {response.status_code}")
        print(f"Body: {response.text}")
        
    except Exception as e:
        print(f"Request failed: {e}")

if __name__ == "__main__":
    sim_update()
