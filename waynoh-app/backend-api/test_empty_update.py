from services.firebase import db, firestore

def test_empty_update():
    try:
        pid = "iCxYXMxe1lnQacyFMA3B"
        ref = db.collection("products").document(pid)
        print(f"Testing empty update for {pid}...")
        ref.update({})
        print("Success (Empty update allowed)")
    except Exception as e:
        print(f"Caught expected/unexpected error: {type(e).__name__}: {e}")

if __name__ == "__main__":
    test_empty_update()
