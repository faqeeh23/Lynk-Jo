import os
import json
import pickle
import time
import hashlib
import numpy as np
from collections import Counter
import shutil
import tempfile

import torch
import clip
import faiss
from PIL import Image

from google import genai
from google.genai import types

# =========================
# JSON SAFE
# =========================
def to_json_safe(obj):
    if isinstance(obj, np.generic):
        return obj.item()
    if isinstance(obj, dict):
        return {k: to_json_safe(v) for k, v in obj.items()}
    if isinstance(obj, list):
        return [to_json_safe(v) for v in obj]
    return obj

# =========================
# Load FAISS + metadata
# =========================
BASE_DIR = os.path.dirname(os.path.abspath(__file__))
FAISS_INDEX_FILE = os.path.join(BASE_DIR, "faiss.index")
METADATA_FILE = os.path.join(BASE_DIR, "metadata.pkl")

try:
    index = faiss.read_index(FAISS_INDEX_FILE)
except RuntimeError:
    print("⚠️  FAISS read failed (likely due to non-ASCII path). Attempting fallback...")
    fd, temp_path = tempfile.mkstemp(suffix=".index")
    os.close(fd)
    shutil.copyfile(FAISS_INDEX_FILE, temp_path)
    try:
        index = faiss.read_index(temp_path)
    finally:
        os.remove(temp_path)

with open(METADATA_FILE, "rb") as f:
    metadata = pickle.load(f)

print(f"📦 FAISS loaded ({index.ntotal} images)")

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
    return emb

# =========================
# Gemini setup + graceful fallback
# =========================
GOOGLE_API_KEY = os.getenv("GOOGLE_API_KEY")
if not GOOGLE_API_KEY:
    raise RuntimeError("❌ GOOGLE_API_KEY is not set")

client = genai.Client(api_key=GOOGLE_API_KEY)

GEMINI_CACHE_FILE = "gemini_cache.json"
gemini_cache = {}

if os.path.exists(GEMINI_CACHE_FILE):
    with open(GEMINI_CACHE_FILE, "r", encoding="utf-8") as f:
        gemini_cache = json.load(f)

# 🔒 Gemini cooldown
GEMINI_DISABLED_UNTIL = 0
GEMINI_COOLDOWN_SECONDS = 1800  # 30 دقيقة

def analyze_product_image(image_path):
    global GEMINI_DISABLED_UNTIL

    now = time.time()

    # 🚫 Gemini معطّل مؤقتًا
    if now < GEMINI_DISABLED_UNTIL:
        return {
            "skipped": True,
            "reason": "Gemini temporarily unavailable (quota)"
        }

    # hash الصورة
    with open(image_path, "rb") as f:
        image_hash = hashlib.md5(f.read()).hexdigest()

    # من الكاش
    if image_hash in gemini_cache:
        return gemini_cache[image_hash]

    img = Image.open(image_path)

    prompt = """
أعد النتيجة بصيغة JSON فقط:

{
  "product_name": "",
  "product_name_arabic": "",
  "category": "",
  "category_arabic": "",
  "color": "",
  "brand": "",
  "search_keywords": []
}
"""

    try:
        response = client.models.generate_content(
            model="gemini-flash-latest",
            contents=[prompt, img],
            config=types.GenerateContentConfig(
                response_mime_type="application/json"
            )
        )

        result = json.loads(response.text)

        gemini_cache[image_hash] = result
        with open(GEMINI_CACHE_FILE, "w", encoding="utf-8") as f:
            json.dump(gemini_cache, f, ensure_ascii=False, indent=2)

        return result

    except Exception:
        # 🔒 عطّل Gemini مؤقتًا بدون Loop
        GEMINI_DISABLED_UNTIL = now + GEMINI_COOLDOWN_SECONDS
        print("🚫 Gemini quota exceeded → skipping Gemini")

        return {
            "skipped": True,
            "reason": "Gemini quota exceeded"
        }

# =========================
# FAISS prediction (embedding مرة وحدة)
# =========================
def predict_info_from_embedding(query_emb, k=5, threshold=75):
    similarities, indices = index.search(query_emb, k)

    sims = similarities[0] * 100
    best = float(np.max(sims))

    if best < threshold:
        return {"known": False, "best_similarity": round(best, 2)}

    results = [metadata[i] for i in indices[0]]

    store = Counter([r["store"] for r in results]).most_common(1)[0][0]
    location = Counter([r["location"] for r in results]).most_common(1)[0][0]
    category = Counter([r["category"] for r in results]).most_common(1)[0][0]

    return {
        "known": True,
        "store": store,
        "location": location,
        "category": category,
        "confidence": round(best, 2)
    }

# =========================
# Get UNIQUE folder names
# =========================
def get_similar_folders_from_embedding(query_emb, confidence):
    similarity_threshold = 88 if confidence > 85 else 92
    search_k = min(200, index.ntotal)

    similarities, indices = index.search(query_emb, search_k)

    folders = set()
    for sim, idx in zip(similarities[0], indices[0]):
        score = sim * 100
        if score >= similarity_threshold:
            img_path = metadata[idx]["image"]
            folder = os.path.basename(os.path.dirname(img_path))
            folders.add(folder)

    return list(folders)

# =========================
# Run
# =========================
if __name__ == "__main__":
    image_file = "test.jpg"

    if not os.path.exists(image_file):
        raise FileNotFoundError("❌ test.jpg not found")

    # embedding مرة وحدة
    query_emb = image_to_embedding(image_file)

    faiss_result = predict_info_from_embedding(query_emb)

    if not faiss_result["known"]:
        print("❌ Unknown item", faiss_result)
        exit()

    gemini_result = analyze_product_image(image_file)

    matching_folders = get_similar_folders_from_embedding(
        query_emb,
        faiss_result["confidence"]
    )

    output = {
        "faiss_result": faiss_result,
        "gemini_result": gemini_result,
        "matching_folders": matching_folders
    }

    output = to_json_safe(output)
    print(json.dumps(output, indent=4, ensure_ascii=False))
