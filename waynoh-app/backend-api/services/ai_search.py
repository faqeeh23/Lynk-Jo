"""
services/ai_search.py  — Lynk AI Search Engine
================================================
Architecture decisions:
- NO threading.Lock → each Gunicorn worker owns its own model copy in RAM.
  Concurrent requests across workers are handled by the process model, not Python locks.
- FAISS persisted to disk and loaded on startup (no cold-start per-request).
- Dynamic per-category score thresholds for higher precision.
- Async inference via ThreadPoolExecutor (keeps event loop unblocked).
"""

import os
import pickle
import io
import asyncio
import json
import time
import threading
import re
from concurrent.futures import ThreadPoolExecutor
import numpy as np
import torch
import open_clip
import faiss
from uuid import uuid4
from PIL import Image
from ultralytics import YOLO
from services.firebase import db
from google.cloud.firestore import FieldFilter
from config import settings

# ─── Configuration ────────────────────────────────────────────────────────────
DEVICE       = settings.CLIP_DEVICE
CLIP_MODEL   = settings.CLIP_MODEL_NAME
YOLO_MODEL   = settings.YOLO_MODEL_NAME
INDEX_PATH   = "faiss_data/"
LOG_FILE     = "ai_analytics.jsonl"

if not os.path.exists(INDEX_PATH):
    os.makedirs(INDEX_PATH)

# ─── Per-worker model state (no shared Lock needed) ───────────────────────────
model, preprocess = None, None
yolo_model        = None
faiss_indexes     = {}   # {category: faiss.Index}
id_maps           = {}   # {category: {flat_idx: product_id}}
product_categories = {}  # {product_id: category_ai}
text_features     = None
ai_labels         = []

# Thread pool for off-event-loop inference
executor = ThreadPoolExecutor(max_workers=4)

# ─── Dynamic score thresholds per category ────────────────────────────────────
# Cosine similarity range: 0 = orthogonal, 1 = identical.
# Fine-grained items (watches, rings) tolerate lower scores.
CATEGORY_THRESHOLDS: dict[str, float] = {
    "ملابس_T-Shirt":       0.50,
    "ملابس_Pants":         0.50,
    "ملابس_Hoodie":        0.52,
    "ملابس_Jacket":        0.50,
    "ملابس_Shirt":         0.50,
    "ملابس_Shorts":        0.48,
    "ملابس_Dress":         0.50,
    "ملابس_Coat":          0.50,
    "ملابس_Sweater":       0.50,
    "ملابس_Abaya":         0.48,
    "ملابس_بدلة":          0.50,
    "ملابس_بليزر":         0.50,
    "أحذية_حذاء رياضي":   0.52,
    "أحذية_حذاء كلاسيكي":  0.50,
    "أحذية_شبشب":          0.45,
    "أحذية_حذاء عالي":     0.50,
    "أحذية_حذاء بدون كعب": 0.48,
    "عطور_رجالي":          0.45,
    "عطور_نسائي":          0.45,
    "عطور_عطر مختلط":      0.42,
    "اكسسوارات_حقيبة":     0.48,
    "اكسسوارات_ساعة":      0.45,
    "اكسسوارات_نظارة":     0.45,
    "اكسسوارات_حزام":      0.45,
    "اكسسوارات_خاتم":      0.40,
}
DEFAULT_THRESHOLD = 0.40   # fallback for unknowns


def get_threshold(category: str | None) -> float:
    """Return the min_score threshold for a given category_ai string."""
    if not category:
        return DEFAULT_THRESHOLD
    return CATEGORY_THRESHOLDS.get(category, DEFAULT_THRESHOLD)


def normalize_arabic(text: str) -> str:
    """Normalize Arabic letters for text comparison (أ/ا, ة/ه, ى/ي)."""
    if not text:
        return ""
    text = re.sub("[أإآ]", "ا", text)
    text = re.sub("ة", "ه", text)
    text = re.sub("ى", "ي", text)
    return text.strip()


# ─────────────────────────────────────────────────────────────────────────────
# MODEL LOADING
# ─────────────────────────────────────────────────────────────────────────────

def load_ai_models(force_refresh: bool = False):
    """
    Load CLIP + YOLO + FAISS into this worker's memory.
    Called once at startup (lifespan). No Lock — each Gunicorn worker
    runs this independently in its own OS process (no shared GIL state).
    """
    global model, preprocess, yolo_model, faiss_indexes, id_maps
    global product_categories, text_features, ai_labels

    # ── 1. CLIP ──────────────────────────────────────────────────────────────
    if model is None:
        print("[LOADING] CLIP Model...")
        model, _, preprocess = open_clip.create_model_and_transforms(
            CLIP_MODEL, pretrained="openai", device=DEVICE
        )
        model.eval()

        # Prompt Ensemble: multiple varied prompts → averaged → robust matching
        label_prompts = {
            "ملابس_T-Shirt": [
                "a photo of a t-shirt or jersey",
                "a casual short sleeve tee shirt or sports jersey",
                "a short sleeve cotton t-shirt or football soccer jersey",
                "a polo shirt or athletic jersey top",
                "a crew neck t-shirt or sport team jersey",
            ],
            "ملابس_Pants": [
                "a photo of pants",
                "a pair of trousers or jeans",
                "long pants clothing for legs",
            ],
            "ملابس_Hoodie": [
                "a photo of a hoodie with a hood attached",
                "a hooded sweatshirt pullover with drawstring hood",
                "a casual hoodie with hood over the head and kangaroo pocket",
                "a thick cotton hooded sweatshirt with visible hood",
                "a long sleeve hoodie showing the hood clearly",
            ],
            "ملابس_Jacket": [
                "a photo of a jacket",
                "an outerwear jacket or bomber",
                "a zippered or buttoned jacket coat",
            ],
            "ملابس_Shirt": [
                "a photo of a button-up shirt",
                "a formal dress shirt with collar",
                "a long sleeve button down shirt",
            ],
            "ملابس_Shorts": [
                "a photo of shorts",
                "short pants above the knee",
                "casual summer shorts",
            ],
            "ملابس_Dress": [
                "a photo of a dress",
                "a women's dress or gown",
                "a one-piece dress for women",
            ],
            "ملابس_Coat": [
                "a photo of a long coat",
                "a winter overcoat or trench coat",
                "a heavy long outerwear coat",
            ],
            "ملابس_Sweater": [
                "a photo of a sweater",
                "a knitted pullover sweater",
                "a warm wool or cotton sweater",
            ],
            "ملابس_Abaya": [
                "a photo of an abaya",
                "a long flowing black abaya robe",
                "a modest full-length abaya garment",
            ],
            "ملابس_بدلة": [
                "a photo of a formal suit",
                "a men's business suit with blazer",
                "a two-piece suit jacket and trousers",
            ],
            "ملابس_بليزر": [
                "a photo of a blazer",
                "a smart casual blazer jacket",
                "a tailored blazer sport coat",
            ],
            "أحذية_حذاء رياضي": [
                "a photo of sneakers",
                "athletic running shoes or trainers",
                "casual sport sneakers shoes",
            ],
            "أحذية_حذاء كلاسيكي": [
                "a photo of classic leather shoes",
                "formal dress shoes or oxford shoes",
                "men's leather dress shoes loafers",
            ],
            "أحذية_شبشب": [
                "a photo of flip flops or sandals",
                "casual open toe sandals slippers",
                "summer flip flop slides",
            ],
            "أحذية_حذاء عالي": [
                "a photo of high heel shoes",
                "women's stiletto or high heeled shoes",
                "elegant high heel pumps",
            ],
            "أحذية_حذاء بدون كعب": [
                "a photo of flat loafer shoes",
                "slip-on flat casual shoes",
                "comfortable loafer moccasin shoes",
            ],
            "عطور_رجالي": [
                "a photo of men's cologne perfume bottle",
                "a masculine fragrance perfume",
                "a men's perfume or eau de toilette bottle",
            ],
            "عطور_نسائي": [
                "a photo of women's perfume bottle",
                "a feminine fragrance perfume",
                "a women's perfume or eau de parfum bottle",
            ],
            "عطور_عطر مختلط": [
                "a photo of a unisex perfume bottle",
                "a fragrance perfume bottle",
                "a perfume or cologne bottle",
            ],
            "اكسسوارات_حقيبة": [
                "a photo of a handbag or purse",
                "a shoulder bag or backpack",
                "a fashion bag or tote bag",
            ],
            "اكسسوارات_ساعة": [
                "a photo of a wristwatch",
                "a luxury watch timepiece",
                "a wrist watch accessory",
            ],
            "اكسسوارات_نظارة": [
                "a photo of sunglasses",
                "fashion sunglasses or eyewear",
                "stylish sun glasses",
            ],
            "اكسسوارات_حزام": [
                "a photo of a leather belt",
                "a fashion waist belt",
                "a buckle belt accessory",
            ],
            "اكسسوارات_خاتم": [
                "a photo of a ring",
                "a jewelry finger ring",
                "a gold or silver ring accessory",
            ],
        }

        ai_labels = list(label_prompts.keys())

        with torch.no_grad():
            tokenizer = open_clip.get_tokenizer(CLIP_MODEL)
            ensemble_features = []
            for cat_label in ai_labels:
                prompts = label_prompts[cat_label]
                tokens = tokenizer(prompts).to(DEVICE)
                feats = model.encode_text(tokens)
                feats /= feats.norm(dim=-1, keepdim=True)
                avg_feat = feats.mean(dim=0)
                avg_feat /= avg_feat.norm()
                ensemble_features.append(avg_feat)
            text_features = torch.stack(ensemble_features)

        print(f"[OK] CLIP Ensemble ready ({len(ai_labels)} categories, multi-prompt)")

    # ── 2. YOLO ──────────────────────────────────────────────────────────────
    if yolo_model is None:
        yolo_model = YOLO(YOLO_MODEL)
        print("[OK] YOLOv8 ready")

    # ── 3. FAISS indexes ─────────────────────────────────────────────────────
    categories_to_load = ["global", "ملابس", "أحذية", "عطور", "اكسسوارات"]
    for cat in categories_to_load:
        idx_file = f"{INDEX_PATH}{cat}.index"
        map_file = f"{INDEX_PATH}{cat}.pkl"
        if not force_refresh and os.path.exists(idx_file):
            faiss_indexes[cat] = faiss.read_index(idx_file)
            with open(map_file, "rb") as f:
                id_maps[cat] = pickle.load(f)
            print(f"[CACHE] Loaded {cat} index ({faiss_indexes[cat].ntotal} items)")
        else:
            build_category_index(cat)

    # ── 4. Product category map ───────────────────────────────────────────────
    pc_file = f"{INDEX_PATH}product_categories.pkl"
    if os.path.exists(pc_file):
        with open(pc_file, "rb") as f:
            product_categories = pickle.load(f)
        print(f"[CACHE] Loaded {len(product_categories)} product-category mappings")


# ─────────────────────────────────────────────────────────────────────────────
# INDEX BUILDING
# ─────────────────────────────────────────────────────────────────────────────

def build_category_index(category: str):
    """Build FAISS HNSW index from Firestore for one category or 'global'."""
    print(f"[BUILDING] Index for: {category}...")
    d = 512
    index = faiss.IndexHNSWFlat(d, 32, faiss.METRIC_INNER_PRODUCT)

    query = db.collection("products")
    if category != "global":
        query = query.where(filter=FieldFilter("category", "==", category))

    vectors, pids = [], []
    for doc in query.stream():
        data   = doc.to_dict()
        vec    = data.get("vector_embedding")
        pcat   = data.get("category")
        pcat_ai = data.get("category_ai")
        ptype  = data.get("clothing_type")

        if vec and isinstance(vec, list):
            if not pcat_ai and pcat and ptype:
                pcat_ai = f"{pcat}_{ptype}"
            product_categories[doc.id] = pcat_ai if pcat_ai else pcat

            v    = np.array(vec, dtype="float32")
            norm = np.linalg.norm(v)
            if norm > 1e-6:
                vectors.append(v / norm)
                pids.append(doc.id)

    if vectors:
        index.add(np.vstack(vectors))
        faiss.write_index(index, f"{INDEX_PATH}{category}.index")
        with open(f"{INDEX_PATH}{category}.pkl", "wb") as f:
            pickle.dump({i: pid for i, pid in enumerate(pids)}, f)

    faiss_indexes[category] = index
    id_maps[category]       = {i: pid for i, pid in enumerate(pids)}
    print(f"[OK] {category} index built — {len(pids)} items")


# ─────────────────────────────────────────────────────────────────────────────
# INFERENCE FUNCTIONS  (async wrappers around sync code via ThreadPoolExecutor)
# ─────────────────────────────────────────────────────────────────────────────

async def classify_image(image_bytes: bytes) -> tuple[str, float]:
    """Zero-shot category classification using CLIP + prompt ensemble."""
    def _sync():
        img = Image.open(io.BytesIO(image_bytes)).convert("RGB")
        img = img.resize((336, 336))
        image_input = preprocess(img).unsqueeze(0).to(DEVICE)
        with torch.no_grad():
            image_features = model.encode_image(image_input)
            image_features /= image_features.norm(dim=-1, keepdim=True)
            similarity = (100.0 * image_features @ text_features.T).softmax(dim=-1)
            values, indices = similarity[0].topk(3)
        for i in range(min(3, len(values))):
            print(f"  [CLIP] #{i+1}: {ai_labels[indices[i]]} ({float(values[i]):.2f})")
        return ai_labels[indices[0]], float(values[0])

    return await asyncio.get_running_loop().run_in_executor(executor, _sync)


async def generate_embedding(image_bytes: bytes) -> np.ndarray:
    """Generate normalized 512-D image embedding via CLIP."""
    def _sync():
        img = Image.open(io.BytesIO(image_bytes)).convert("RGB").resize((224, 224))
        tensor = preprocess(img).unsqueeze(0).to(DEVICE)
        with torch.no_grad():
            emb = model.encode_image(tensor)
            emb /= emb.norm(dim=-1, keepdim=True)
        return emb.cpu().numpy().astype("float32")[0]

    return await asyncio.get_running_loop().run_in_executor(executor, _sync)


async def generate_text_embedding(text: str) -> np.ndarray:
    """Generate normalized 512-D text embedding for semantic search."""
    def _sync():
        tokenizer = open_clip.get_tokenizer(CLIP_MODEL)
        tokens = tokenizer([text]).to(DEVICE)
        with torch.no_grad():
            text_emb = model.encode_text(tokens)
            text_emb /= text_emb.norm(dim=-1, keepdim=True)
        return text_emb.cpu().numpy().astype("float32")[0]

    return await asyncio.get_running_loop().run_in_executor(executor, _sync)


# ─────────────────────────────────────────────────────────────────────────────
# SEARCH
# ─────────────────────────────────────────────────────────────────────────────

def search_similar(
    embedding: np.ndarray,
    top_k: int = 20,
    min_score: float | None = None,
    category: str | None = None,
) -> list[dict]:
    """
    Vector similarity search in FAISS.
    min_score defaults to the per-category dynamic threshold if not provided.
    Falls back to 'global' index when the category index is empty.
    """
    effective_min = min_score if min_score is not None else get_threshold(category)
    target = category if category in faiss_indexes and faiss_indexes[category].ntotal > 0 else "global"

    index  = faiss_indexes.get(target)
    id_map = id_maps.get(target)
    if not index or index.ntotal == 0:
        return []

    scores, indices = index.search(embedding.reshape(1, -1), top_k)
    results = []
    for idx, score in zip(indices[0], scores[0]):
        if idx != -1 and score >= effective_min:
            pid = id_map.get(idx)
            results.append({
                "product_id":  pid,
                "score":       round(float(score), 4),
                "quality":     "excellent" if score > 0.85 else "good" if score > 0.65 else "fair",
                "detected_in": target,
            })
    return results


def get_best_match_category(embedding: np.ndarray) -> tuple[str | None, float]:
    """Find the nearest product in the global index and return its category."""
    index  = faiss_indexes.get("global")
    id_map = id_maps.get("global")
    if index is None or index.ntotal == 0:
        return None, 0.0
    scores, indices = index.search(embedding.reshape(1, -1), 1)
    idx   = indices[0][0]
    score = float(scores[0][0])
    if idx == -1 or idx not in id_map:
        return None, 0.0
    pid = id_map[idx]
    return product_categories.get(pid), score


# ─────────────────────────────────────────────────────────────────────────────
# YOLO HELPERS
# ─────────────────────────────────────────────────────────────────────────────

async def get_main_object_crop(image_bytes: bytes) -> bytes:
    """Detect the largest object in the image (YOLO) and return its crop."""
    def _sync():
        img = Image.open(io.BytesIO(image_bytes)).convert("RGB")
        results = yolo_model(img, verbose=False)
        best_box, max_area = None, 0
        for r in results:
            for box in r.boxes:
                if float(box.conf[0]) > 0.45:
                    coords = box.xyxy[0].cpu().numpy()
                    area   = (coords[2] - coords[0]) * (coords[3] - coords[1])
                    if area > max_area:
                        max_area, best_box = area, coords
        if best_box is not None:
            w   = best_box[2] - best_box[0]
            h   = best_box[3] - best_box[1]
            box = (
                max(0, best_box[0] - w * 0.05),
                max(0, best_box[1] - h * 0.05),
                min(img.width,  best_box[2] + w * 0.05),
                min(img.height, best_box[3] + h * 0.05),
            )
            buf = io.BytesIO()
            img.crop(box).save(buf, format="WEBP", quality=90)
            return buf.getvalue()
        return image_bytes

    return await asyncio.get_running_loop().run_in_executor(executor, _sync)


async def detect_and_crop(image_bytes: bytes) -> list[dict]:
    """Detect all objects (YOLO) and return raw crops with label + confidence."""
    def _sync():
        img     = Image.open(io.BytesIO(image_bytes)).convert("RGB")
        results = yolo_model(img, verbose=False)
        crops   = []
        for r in results:
            for box in r.boxes:
                conf = float(box.conf[0])
                if conf > 0.45:
                    coords = box.xyxy[0].cpu().numpy()
                    buf    = io.BytesIO()
                    img.crop(coords).save(buf, format="WEBP", quality=85)
                    crops.append({
                        "id":          str(uuid4()),
                        "label":       yolo_model.names[int(box.cls[0])],
                        "confidence":  conf,
                        "image_bytes": buf.getvalue(),
                    })
        return crops

    return await asyncio.get_running_loop().run_in_executor(executor, _sync)


async def outfit_search(image_bytes: bytes) -> list[dict]:
    """
    Full outfit pipeline — single request, multiple search groups:
    1. YOLO detects all items in the image (shirt, pants, shoes, …)
    2. Each crop is embedded (CLIP) + classified in parallel
    3. Returns grouped results: [{label, items: [...]}, ...]
    """
    crops = await detect_and_crop(image_bytes)

    if not crops:
        # Fallback: treat the whole image as one item
        emb, (cat, conf) = await asyncio.gather(
            generate_embedding(image_bytes),
            classify_image(image_bytes),
        )
        hits = search_similar(emb, top_k=10, category=cat)
        return [{"label": cat or "منتج", "confidence": conf, "results": hits}]

    async def process_crop(crop: dict) -> dict:
        emb, (cat, conf) = await asyncio.gather(
            generate_embedding(crop["image_bytes"]),
            classify_image(crop["image_bytes"]),
        )
        hits = search_similar(emb, top_k=8, category=cat)
        return {
            "label":      crop["label"],
            "category":   cat,
            "confidence": round(conf, 3),
            "results":    hits,
        }

    groups = await asyncio.gather(*[process_crop(c) for c in crops])
    # De-duplicate by label (keep highest confidence)
    seen: dict[str, dict] = {}
    for g in groups:
        lbl = g["label"]
        if lbl not in seen or g["confidence"] > seen[lbl]["confidence"]:
            seen[lbl] = g
    return list(seen.values())


# ─────────────────────────────────────────────────────────────────────────────
# BACKGROUND JOB — generate missing embeddings
# ─────────────────────────────────────────────────────────────────────────────

async def backfill_missing_embeddings(batch_size: int = 20) -> dict:
    """
    Scan Firestore for products without vector_embedding and generate them.
    Designed to be called periodically (e.g. via APScheduler or admin endpoint).
    Returns stats: {processed, skipped, errors}
    """
    import httpx

    stats = {"processed": 0, "skipped": 0, "errors": 0}
    docs  = list(db.collection("products").stream())
    needs = [d for d in docs if not d.to_dict().get("vector_embedding")]
    print(f"[BACKFILL] {len(needs)} products missing embeddings")

    for doc in needs[:batch_size]:
        data = doc.to_dict()
        image_url = (
            (data.get("images") or [None])[0]
            or data.get("image_url")
            or data.get("thumbnail_url")
        )
        if not image_url or "placehold" in image_url:
            stats["skipped"] += 1
            continue
        try:
            async with httpx.AsyncClient(timeout=15) as client:
                resp = await client.get(image_url)
            if resp.status_code != 200:
                stats["skipped"] += 1
                continue
            img_bytes = resp.content
            vec = await generate_embedding(img_bytes)
            vec = vec / np.linalg.norm(vec)
            db.collection("products").document(doc.id).update({
                "vector_embedding": vec.tolist(),
            })
            # Add to in-memory indexes
            cat = data.get("category_ai") or data.get("category")
            update_product_memory(doc.id, data.get("category"), data.get("category_ai"))
            for idx_key in ["global", cat]:
                if idx_key and idx_key in faiss_indexes:
                    faiss_indexes[idx_key].add(np.array([vec], dtype="float32"))
                    n = faiss_indexes[idx_key].ntotal
                    id_maps[idx_key][n - 1] = doc.id
            stats["processed"] += 1
            print(f"[BACKFILL] ✓ {doc.id}")
        except Exception as e:
            print(f"[BACKFILL] ✗ {doc.id}: {e}")
            stats["errors"] += 1

    return stats


# ─────────────────────────────────────────────────────────────────────────────
# PERSISTENCE & STATUS
# ─────────────────────────────────────────────────────────────────────────────

def save_partitioned_indexes():
    """Persist all in-memory FAISS indexes to disk."""
    for cat, index in faiss_indexes.items():
        if index and index.ntotal > 0:
            faiss.write_index(index, f"{INDEX_PATH}{cat}.index")
            with open(f"{INDEX_PATH}{cat}.pkl", "wb") as f:
                pickle.dump(id_maps.get(cat, {}), f)
            print(f"[SAVE] {cat}: {index.ntotal} items")
    with open(f"{INDEX_PATH}product_categories.pkl", "wb") as f:
        pickle.dump(product_categories, f)
    print("[SAVE] product_categories map saved")


def update_product_memory(product_id: str, category: str, category_ai: str | None = None):
    """Update category map in memory when a product is added/edited."""
    product_categories[product_id] = category_ai if category_ai else category


def get_total_indexed() -> int:
    return faiss_indexes["global"].ntotal if "global" in faiss_indexes else 0


def get_status() -> dict:
    return {
        "total_categories":       len(faiss_indexes),
        "total_products_global":  get_total_indexed(),
        "device":                 DEVICE,
        "thresholds":             CATEGORY_THRESHOLDS,
    }


def shutdown_executor():
    executor.shutdown(wait=True)