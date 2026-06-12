from services.firebase import db

def set_qty(pid, qty):
    try:
        db.collection("products").document(pid).update({"quantity": qty})
        print(f"Set quantity to {qty} for {pid}")
    except Exception as e:
        print(f"Error: {e}")

if __name__ == "__main__":
    set_qty("iCxYXMxe1lnQacyFMA3B", 10)
