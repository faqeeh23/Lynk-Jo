import requests
import json

# 1. Get a product ID from the list
r = requests.get('http://localhost:8080/products', params={'limit': 1})
data = r.json()
products = data.get('products', [])
if not products:
    print("No products found in list!")
    exit()

pid = products[0]['id']
name = products[0].get('name_ar', products[0].get('name', '?'))
print(f"Found product: {pid} - {name}")

# 2. Try to get it by ID
r2 = requests.get(f'http://localhost:8080/products/{pid}')
print(f"Status: {r2.status_code}")
resp = r2.json()
print(f"Keys: {list(resp.keys())}")

if 'product' in resp:
    p = resp['product']
    print(f"\nProduct fields:")
    for k, v in p.items():
        vstr = str(v)[:80]
        print(f"  {k}: {vstr}")
else:
    print(f"Full response: {json.dumps(resp, ensure_ascii=False, indent=2)[:500]}")
