import firebase_admin
from firebase_admin import credentials, firestore
import clip
import torch
from PIL import Image
import requests
import io
import numpy as np

# ======================= CONFIG =======================
SERVICE_ACCOUNT = "service-account.json"
DEVICE = "cpu"
MODEL_NAME = "ViT-B/32"
EMBEDDING_DIM = 512

# هل نعيد توليد embedding حتى لو موجود؟
FORCE_REGENERATE = True   # غيّرها True لو بدك تعيد الكل

# ======================= INIT =======================
cred = credentials.Certificate(SERVICE_ACCOUNT)
if not firebase_admin._apps:
    firebase_admin.initialize_app(cred)

db = firestore.client()

print("⏳ Loading CLIP model...")
model, preprocess = clip.load(MODEL_NAME, device=DEVICE)
model.eval()
print("✅ CLIP loaded")

# ======================= EMBEDDING =======================
def get_embedding_from_url(url):
    try:
        resp = requests.get(url, timeout=8)
        resp.raise_for_status()

        image = Image.open(io.BytesIO(resp.content)).convert("RGB")
        image_input = preprocess(image).unsqueeze(0).to(DEVICE)

        with torch.no_grad():
            emb = model.encode_image(image_input)

        # 🔥 Normalize (CRITICAL)
        emb = emb / emb.norm(dim=-1, keepdim=True)

        vec = emb.cpu().numpy()[0].astype("float32")

        # 🔒 تحقق إضافي
        if vec.shape[0] != EMBEDDING_DIM:
            print("⚠️ Invalid embedding dimension")
            return None

        return vec.tolist()

    except Exception as e:
        print(f"❌ Image error: {url} | {e}")
        return None

# ======================= FIX PRODUCTS =======================
def fix_products():
    print("🔍 Scanning products...")
    products = db.collection("products").stream()

    scanned = 0
    fixed = 0
    skipped = 0

    for doc in products:
        scanned += 1
        data = doc.to_dict()
        pid = doc.id

        vector = data.get("vector_embedding")
        image_url = data.get("image_url")

        # قرر هل نحتاج إعادة توليد
        needs_fix = (
            FORCE_REGENERATE or
            vector is None or
            not isinstance(vector, list) or
            len(vector) != EMBEDDING_DIM
        )

        if not needs_fix:
            skipped += 1
            continue

        if not image_url:
            print(f"⚠️ [{pid}] No image_url – skipped")
            skipped += 1
            continue

        print(f"🔧 Generating embedding for: {data.get('name_ar', pid)}")

        new_vector = get_embedding_from_url(image_url)
        if not new_vector:
            print(f"❌ Failed for {pid}")
            skipped += 1
            continue

        db.collection("products").document(pid).update({
            "vector_embedding": new_vector,
            "embedding_model": MODEL_NAME,
            "embedding_updated_at": firestore.SERVER_TIMESTAMP
        })

        fixed += 1
        print(f"✅ Updated {pid}")

    print("\n🏁 DONE")
    print(f"Scanned : {scanned}")
    print(f"Fixed   : {fixed}")
    print(f"Skipped : {skipped}")

# ======================= RUN =======================
if __name__ == "__main__":
    fix_products()
