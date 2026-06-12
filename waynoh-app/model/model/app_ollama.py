import os
import json
import pickle
import hashlib
import numpy as np
from collections import Counter
import shutil
import tempfile

import torch
import clip
import faiss
import requests
from PIL import Image

# =========================
# PATHS
# =========================
BASE_DIR = os.path.dirname(os.path.abspath(__file__))
FAISS_INDEX_FILE = os.path.join(BASE_DIR, "faiss.index")
METADATA_FILE = os.path.join(BASE_DIR, "metadata.pkl")

# =========================
# SAFE FAISS LOAD (Windows + Arabic paths)
# =========================
def load_faiss_safe(path):
    try:
        return faiss.read_index(path)
    except Exception:
        print("⚠️ FAISS read failed (non-ASCII path). Using temp fallback...")
        with tempfile.TemporaryDirectory() as tmp:
            tmp_path = os.path.join(tmp, "faiss.index")
            shutil.copy(path, tmp_path)
            return faiss.read_index(tmp_path)

index = load_faiss_safe(FAISS_INDEX_FILE)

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
# FAISS PREDICTION
# =========================
def predict_info_from_embedding(query_emb, k=5, threshold=75):
    similarities, indices = index.search(query_emb, k)
    sims = similarities[0] * 100
    best = float(np.max(sims))

    if best < threshold:
        return {"known": False}

    results = [metadata[i] for i in indices[0]]

    return {
        "known": True,
        "store": Counter(r["store"] for r in results).most_common(1)[0][0],
        "category": Counter(r["category"] for r in results).most_common(1)[0][0],
        "confidence": round(best, 2)
    }

# =========================
# OLLAMA (Vision)
# =========================
def analyze_with_ollama(image_path):
    prompt = """
حلّل صورة المنتج بدقة.

أعد النتيجة بصيغة JSON فقط بدون أي نص إضافي.
إذا لم تكن متأكدًا ضع "unknown".

{
  "product_name": "",
  "product_name_arabic": "",
  "color": "",
  "search_keywords": []
}
"""
    payload = {
        "model": "llava",
        "prompt": f"<image:{image_path}> {prompt}",
        "stream": False
    }

    try:
        r = requests.post(
            "http://localhost:11434/api/generate",
            json=payload,
            timeout=120
        )
        text = r.json().get("response", "")
        start = text.find("{")
        end = text.rfind("}") + 1
        return json.loads(text[start:end])
    except Exception:
        return {}

# =========================
# FALLBACK RULES (NO UNKNOWN)
# =========================
COLOR_MAP = {
    "black": ["black", "dark"],
    "white": ["white"],
    "khaki": ["khaki", "beige"],
    "blue": ["blue", "navy"],
    "brown": ["brown"],
    "gray": ["gray", "grey"],
    "green": ["green"]
}

def infer_color(image_path, ollama_color):
    if ollama_color and ollama_color != "unknown":
        return ollama_color.lower()

    path = image_path.lower()
    for color, keys in COLOR_MAP.items():
        if any(k in path for k in keys):
            return color
    return "unknown"

def infer_product_name(faiss_result, ollama_result):
    name = ollama_result.get("product_name")
    if name and name != "unknown":
        return name
    return f"{faiss_result['store']} {faiss_result['category']}"

AR_CATEGORY_MAP = {
    "pants": "بنطال",
    "shirt": "قميص",
    "t-shirt": "تيشيرت",
    "jacket": "جاكيت",
    "tracksuit": "بدلة رياضية",
    "sweater": "كنزة"
}

def infer_product_name_ar(category, store):
    ar_cat = AR_CATEGORY_MAP.get(category.lower(), "قطعة ملابس")
    return f"{ar_cat} {store}"

def build_keywords(category, color, store):
    keys = [category, store]
    if color != "unknown":
        keys.append(f"{color} {category}")
    return list(set(keys))

# =========================
# RUN
# =========================
if __name__ == "__main__":
    image_file = os.path.join(BASE_DIR, "test.jpg")

    query_emb = image_to_embedding(image_file)
    faiss_result = predict_info_from_embedding(query_emb)

    if not faiss_result["known"]:
        print("❌ Unknown item")
        exit()

    ollama_result = analyze_with_ollama(image_file)

    color = infer_color(image_file, ollama_result.get("color"))
    product_name = infer_product_name(faiss_result, ollama_result)
    product_name_ar = infer_product_name_ar(
        faiss_result["category"],
        faiss_result["store"]
    )

    final_output = {
        "faiss_result": faiss_result,
        "gemini_result": {
            "product_name": product_name,
            "product_name_arabic": product_name_ar,
            "category": faiss_result["category"],
            "category_arabic": product_name_ar,
            "color": color,
            "brand": faiss_result["store"],
            "search_keywords": build_keywords(
                faiss_result["category"],
                color,
                faiss_result["store"]
            )
        }
    }

    print(json.dumps(final_output, indent=4, ensure_ascii=False))
