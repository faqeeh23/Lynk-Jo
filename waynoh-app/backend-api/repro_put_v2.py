import requests

BASE_URL = "http://localhost:8000"
PID = "iCxYXMxe1lnQacyFMA3B"

def sim_update():
    url = f"{BASE_URL}/products/{PID}"
    # Send simple data that should trigger update_dict
    data = {
        'name_ar': 'حذاء اير فورس المحدث',
        'category': 'أحذية',
        'price': '15.5'
    }
    
    print(f"Sending PUT to {url}...")
    try:
        # Standard requests data= dict sends application/x-www-form-urlencoded
        # which request.form() should handle.
        response = requests.put(url, data=data)
        print(f"Status: {response.status_code}")
        print(f"Body: {response.text}")
        
    except Exception as e:
        print(f"Request failed: {e}")

if __name__ == "__main__":
    sim_update()
