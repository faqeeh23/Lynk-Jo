import requests

# Test stores endpoint
response = requests.get('http://127.0.0.1:8000/stores')
data = response.json()

print(f"Total stores: {len(data['stores'])}\n")

# Print first 3 stores
for store in data['stores'][:3]:
    print(f"Store: {store.get('name', 'No name')}")
    print(f"ID: {store.get('id')}")
    print(f"Owner UID: {store.get('owner_uid', 'MISSING')}")
    print(f"Email: {store.get('email', 'MISSING')}")
    print("-" * 50)
