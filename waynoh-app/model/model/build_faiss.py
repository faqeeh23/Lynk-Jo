import os
import pickle
import numpy as np
import torch
import clip
import faiss
from PIL import Image
import shutil
import tempfile

# =========================
# PATHS
# =========================
BASE_DIR = os.path.dirname(os.path.abspath(__file__))
DATA_DIR = os.path.join(BASE_DIR, "data")

FAISS_INDEX_FILE = os.path.join(BASE_DIR, "faiss.index")
METADATA_FILE = os.path.join(BASE_DIR, "metadata.pkl")

print(f"📂 Looking for data in: {DATA_DIR}")

if not os.path.exists(DATA_DIR):
    raise FileNotFoundError(f"❌ Data directory not found: {DATA_DIR}")

# =========================
# CLIP
# =========================
device = "cuda" if torch.cuda.is_available() else "cpu"
model, preprocess = clip.load("ViT-B/32", device=device)
model.eval()

def image_to_embedding(img_path):
    image = preprocess(Image.open(img_path).convert("RGB")) \
        .unsqueeze(0).to(device)
    with torch.no_grad():
        emb = model.encode_image(image)
    emb = emb.cpu().numpy()
    emb = emb / np.linalg.norm(emb, axis=1, keepdims=True)
    return emb[0]   # ✅ مهم

# =========================
# BUILD INDEX
# =========================
embeddings = []
metadata = []

for brand in os.listdir(DATA_DIR):
    brand_path = os.path.join(DATA_DIR, brand)
    if not os.path.isdir(brand_path):
        continue

    for category in os.listdir(brand_path):
        category_path = os.path.join(brand_path, category)
        if not os.path.isdir(category_path):
            continue

        for img_name in os.listdir(category_path):
            if not img_name.lower().endswith((".jpg", ".jpeg", ".png")):
                continue

            img_path = os.path.join(category_path, img_name)

            try:
                emb = image_to_embedding(img_path)
                embeddings.append(emb)

                metadata.append({
                    "store": brand,
                    "location": "unknown",
                    "category": category,
                    "image": img_path
                })

                print(f"✔ Indexed: {img_path}")

            except Exception as e:
                print(f"❌ Failed: {img_path} → {e}")

# =========================
# SAVE
# =========================
if not embeddings:
    raise RuntimeError("❌ No valid images found. Check your data folder structure.")

embeddings = np.array(embeddings).astype("float32")

index = faiss.IndexFlatIP(embeddings.shape[1])
index.add(embeddings)

try:
    faiss.write_index(index, FAISS_INDEX_FILE)
except RuntimeError:
    print("⚠️  FAISS write failed (likely due to non-ASCII path). Attempting fallback...")
    fd, temp_path = tempfile.mkstemp(suffix=".index")
    os.close(fd)
    os.remove(temp_path)
    faiss.write_index(index, temp_path)
    if os.path.exists(FAISS_INDEX_FILE):
        os.remove(FAISS_INDEX_FILE)
    shutil.move(temp_path, FAISS_INDEX_FILE)

with open(METADATA_FILE, "wb") as f:
    pickle.dump(metadata, f)

print("\n✅ BUILD COMPLETED")
print(f"📦 Images indexed: {len(embeddings)}")
print(f"💾 Saved index   : {FAISS_INDEX_FILE}")
print(f"💾 Saved metadata: {METADATA_FILE}")
