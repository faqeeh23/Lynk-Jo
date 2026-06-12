import requests

r = requests.get('http://localhost:8080/products?limit=50')
data = r.json()
products = data['products']

print(f"Total products: {len(products)}")
print()

for p in products:
    list_fields = {k: v for k, v in p.items() if isinstance(v, list)}
    if list_fields:
        print(f"Product {p['id']}:")
        for k, v in list_fields.items():
            print(f"  {k}: {type(v).__name__} = {str(v)[:120]}")
        print()
