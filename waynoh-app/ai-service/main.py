"""
AI Microservice — CLIP + YOLO + FAISS
======================================
Standalone service that handles all heavy AI inference so the main
backend can scale horizontally without carrying ML model weight.

Endpoints:
  POST /embed/image       – generate 512-D image embedding
  POST /embed/text        – generate 512-D text embedding
  POST /classify          – classify image into a fashion category
  POST /search/similar    – FAISS vector similarity search
  POST /search/visual     – full visual search pipeline (embed+classify+search)
  POST /search/outfit     – multi-item outfit search (YOLO + CLIP)
  POST /index/add         – add a product vector to the in-memory FAISS index
  POST /index/reload      – rebuild FAISS indexes from Firestore
  POST /index/save        – persist FAISS indexes to disk
  POST /index/backfill    – generate embeddings for products missing them
  GET  /status            – health + stats
"""

import os
import io
import base64
import asyncio
import pickle
import json
import re
from contextlib import asynccontextmanager
from concurrent.futures import ThreadPoolExecutor
from typing import Optional

import numpy as np
import torch
import open_clip
import faiss
from PIL import Image
from ultralytics import YOLO
from fastapi import FastAPI, HTTPException
from pydantic import BaseModel
from pydantic_settings import BaseSettings

os.environ["KMP_DUPLICATE_LIB_OK"] = "TRUE"

# ─── Config ───────────────────────────────────────────────────────────────────
class Settings(BaseSettings):
    clip_model_name: str = "ViT-B-32"
    clip_device: str = "cpu"
    yolo_model_name: str = "yolov8n.pt"
    firebase_credentials_path: str = ""
    firebase_storage_bucket: str = ""

    model_config = {"env_file": ".env", "extra": "ignore"}

settings = Settings()
DEVICE     = settings.clip_device
CLIP_MODEL = settings.clip_model_name
YOLO_MODEL = settings.yolo_model_name
INDEX_PATH = "faiss_data/"

os.makedirs(INDEX_PATH, exist_ok=True)

# ─── Global model state (single worker process) ───────────────────────────────
model, preprocess = None, None
yolo_model        = None
faiss_indexes: dict = {}
id_maps: dict       = {}
product_categories: dict = {}
text_features     = None
ai_labels: list   = []

executor = ThreadPoolExecutor(max_workers=4)

# ─── Category thresholds ──────────────────────────────────────────────────────
CATEGORY_THRESHOLDS = {
    "ملابس_T-Shirt": 0.50, "ملابس_Pants": 0.50, "ملابس_Hoodie": 0.52,
    "ملابس_Jacket": 0.50, "ملابس_Shirt": 0.50, "ملابس_Shorts": 0.48,
    "ملابس_Dress": 0.50, "ملابس_Coat": 0.50, "ملابس_Sweater": 0.50,
    "ملابس_Abaya": 0.48, "ملابس_بدلة": 0.50, "ملابس_بليزر": 0.50,
    "أحذية_حذاء رياضي": 0.52, "أحذية_حذاء كلاسيكي": 0.50, "أحذية_شبشب": 0.45,
    "أحذية_حذاء عالي": 0.50, "أحذية_حذاء بدون كعب": 0.48,
    "عطور_رجالي": 0.45, "عطور_نسائي": 0.45, "عطور_عطر مختلط": 0.42,
    "اكسسوارات_حقيبة": 0.48, "اكسسوارات_ساعة": 0.45, "اكسسوارات_نظارة": 0.45,
    "اكسسوارات_حزام": 0.45, "اكسسوارات_خاتم": 0.40,
}
DEFAULT_THRESHOLD = 0.40

LABEL_PROMPTS = {
    "ملابس_T-Shirt": ["a photo of a t-shirt or jersey", "a casual short sleeve tee shirt", "a short sleeve cotton t-shirt"],
    "ملابس_Pants": ["a photo of pants", "a pair of trousers or jeans", "long pants clothing for legs"],
    "ملابس_Hoodie": ["a photo of a hoodie with a hood attached", "a hooded sweatshirt pullover", "a casual hoodie"],
    "ملابس_Jacket": ["a photo of a jacket", "an outerwear jacket or bomber", "a zippered jacket coat"],
    "ملابس_Shirt": ["a photo of a button-up shirt", "a formal dress shirt with collar", "a long sleeve button down shirt"],
    "ملابس_Shorts": ["a photo of shorts", "short pants above the knee", "casual summer shorts"],
    "ملابس_Dress": ["a photo of a dress", "a women's dress or gown", "a one-piece dress for women"],
    "ملابس_Coat": ["a photo of a long coat", "a winter overcoat or trench coat", "a heavy long coat"],
    "ملابس_Sweater": ["a photo of a sweater", "a knitted pullover sweater", "a warm wool sweater"],
    "ملابس_Abaya": ["a photo of an abaya", "a long flowing black abaya robe", "a modest full-length abaya"],
    "ملابس_بدلة": ["a photo of a formal suit", "a men's business suit with blazer", "a two-piece suit"],
    "ملابس_بليزر": ["a photo of a blazer", "a smart casual blazer jacket", "a tailored blazer sport coat"],
    "أحذية_حذاء رياضي": ["a photo of sneakers", "athletic running shoes", "casual sport sneakers"],
    "أحذية_حذاء كلاسيكي": ["a photo of classic leather shoes", "formal dress shoes", "men's leather dress shoes"],
    "أحذية_شبشب": ["a photo of flip flops or sandals", "casual open toe sandals", "summer flip flop slides"],
    "أحذية_حذاء عالي": ["a photo of high heel shoes", "women's stiletto shoes", "elegant high heel pumps"],
    "أحذية_حذاء بدون كعب": ["a photo of flat loafer shoes", "slip-on flat casual shoes", "comfortable loafer moccasin"],
    "عطور_رجالي": ["a photo of men's cologne perfume bottle", "a masculine fragrance", "a men's perfume bottle"],
    "عطور_نسائي": ["a photo of women's perfume bottle", "a feminine fragrance", "a women's perfume bottle"],
    "عطور_عطر مختلط": ["a photo of a unisex perfume bottle", "a fragrance perfume bottle", "a perfume bottle"],
    "اكسسوارات_حقيبة": ["a photo of a handbag or purse", "a shoulder bag or backpack", "a fashion bag"],
    "اكسسوارات_ساعة": ["a photo of a wristwatch", "a luxury watch timepiece", "a wrist watch accessory"],
    "اكسسوارات_نظارة": ["a photo of sunglasses", "fashion sunglasses or eyewear", "stylish sun glasses"],
    "اكسسوارات_حزام": ["a photo of a leather belt", "a fashion waist belt", "a buckle belt accessory"],
    "اكسسوارات_خاتم": ["a photo of a ring", "a jewelry finger ring", "a gold or silver ring"],
}


def _get_threshold(category: str | None) -> float:
    if not category:
        return DEFAULT_THRESHOLD
    return CATEGORY_THRESHOLDS.get(category, DEFAULT_THRESHOLD)


# ─── Model loading ────────────────────────────────────────────────────────────
def _load_models(force_refresh: bool = False):
    global model, preprocess, yolo_model, faiss_indexes, id_maps
    global product_categories, text_features, ai_labels

    if model is None:
        print("[LOADING] CLIP Model...")
        model, _, preprocess = open_clip.create_model_and_transforms(
            CLIP_MODEL, pretrained="openai", device=DEVICE
        )
        model.eval()
        ai_labels = list(LABEL_PROMPTS.keys())
        with torch.no_grad():
            tokenizer = open_clip.get_tokenizer(CLIP_MODEL)
            ensemble_features = []
            for cat_label in ai_labels:
                prompts = LABEL_PROMPTS[cat_label]
                tokens = tokenizer(prompts).to(DEVICE)
                feats = model.encode_text(tokens)
                feats /= feats.norm(dim=-1, keepdim=True)
                avg_feat = feats.mean(dim=0)
                avg_feat /= avg_feat.norm()
                ensemble_features.append(avg_feat)
            text_features = torch.stack(ensemble_features)
        print(f"[OK] CLIP ready ({len(ai_labels)} categories)")

    if yolo_model is None:
        yolo_model = YOLO(YOLO_MODEL)
        print("[OK] YOLO ready")

    for cat in ["global", "ملابس", "أحذية", "عطور", "اكسسوارات"]:
        idx_file = f"{INDEX_PATH}{cat}.index"
        map_file = f"{INDEX_PATH}{cat}.pkl"
        if not force_refresh and os.path.exists(idx_file):
            faiss_indexes[cat] = faiss.read_index(idx_file)
            with open(map_file, "rb") as f:
                id_maps[cat] = pickle.load(f)
            print(f"[CACHE] {cat}: {faiss_indexes[cat].ntotal} items")
        else:
            _build_index_from_firestore(cat)

    pc_file = f"{INDEX_PATH}product_categories.pkl"
    if os.path.exists(pc_file):
        with open(pc_file, "rb") as f:
            product_categories = pickle.load(f)


def _build_index_from_firestore(category: str):
    """Requires firebase-admin to be initialized."""
    try:
        import firebase_admin
        from firebase_admin import firestore as fs
        from google.cloud.firestore import FieldFilter

        db = fs.client()
        print(f"[BUILDING] Index for: {category}...")
        d = 512
        index = faiss.IndexHNSWFlat(d, 32, faiss.METRIC_INNER_PRODUCT)
        query = db.collection("products")
        if category != "global":
            query = query.where(filter=FieldFilter("category", "==", category))
        vectors, pids = [], []
        for doc in query.stream():
            data = doc.to_dict()
            vec = data.get("vector_embedding")
            if vec and isinstance(vec, list):
                v = np.array(vec, dtype="float32")
                norm = np.linalg.norm(v)
                if norm > 1e-6:
                    vectors.append(v / norm)
                    pids.append(doc.id)
                    cat_ai = data.get("category_ai") or data.get("category")
                    product_categories[doc.id] = cat_ai
        if vectors:
            index.add(np.vstack(vectors))
            faiss.write_index(index, f"{INDEX_PATH}{category}.index")
            with open(f"{INDEX_PATH}{category}.pkl", "wb") as f:
                pickle.dump({i: pid for i, pid in enumerate(pids)}, f)
        faiss_indexes[category] = index
        id_maps[category] = {i: pid for i, pid in enumerate(pids)}
        print(f"[OK] {category}: {len(pids)} items")
    except Exception as e:
        print(f"[WARN] Could not build index for {category}: {e}")
        d = 512
        faiss_indexes[category] = faiss.IndexHNSWFlat(d, 32, faiss.METRIC_INNER_PRODUCT)
        id_maps[category] = {}


# ─── Lifespan ─────────────────────────────────────────────────────────────────
@asynccontextmanager
async def lifespan(app: FastAPI):
    import threading
    if settings.firebase_credentials_path and os.path.exists(settings.firebase_credentials_path):
        try:
            import firebase_admin
            from firebase_admin import credentials
            if not firebase_admin._apps:
                cred = credentials.Certificate(settings.firebase_credentials_path)
                firebase_admin.initialize_app(cred, {"storageBucket": settings.firebase_storage_bucket})
                print("[OK] Firebase initialized in AI service")
        except Exception as e:
            print(f"[WARN] Firebase init failed: {e}")

    threading.Thread(target=_load_models, daemon=True).start()
    yield
    executor.shutdown(wait=False)


app = FastAPI(title="AI Service", lifespan=lifespan)


# ─── Request/Response models ──────────────────────────────────────────────────
class EmbedImageRequest(BaseModel):
    image_b64: str

class EmbedTextRequest(BaseModel):
    text: str

class ClassifyRequest(BaseModel):
    image_b64: str

class SearchSimilarRequest(BaseModel):
    embedding: list[float]
    top_k: int = 20
    min_score: Optional[float] = None
    category: Optional[str] = None

class VisualSearchRequest(BaseModel):
    image_b64: str
    top_k: int = 20

class OutfitSearchRequest(BaseModel):
    image_b64: str

class AddToIndexRequest(BaseModel):
    product_id: str
    embedding: list[float]
    category: str
    category_ai: Optional[str] = None

class BackfillRequest(BaseModel):
    batch_size: int = 20

class ReloadRequest(BaseModel):
    force: bool = False


# ─── Helpers ──────────────────────────────────────────────────────────────────
def _require_model():
    if model is None:
        raise HTTPException(status_code=503, detail="AI models not loaded yet. Try again in a moment.")


def _b64_to_bytes(b64: str) -> bytes:
    try:
        return base64.b64decode(b64)
    except Exception:
        raise HTTPException(status_code=400, detail="Invalid base64 image data.")


def _embed_image_sync(image_bytes: bytes) -> np.ndarray:
    img = Image.open(io.BytesIO(image_bytes)).convert("RGB").resize((224, 224))
    tensor = preprocess(img).unsqueeze(0).to(DEVICE)
    with torch.no_grad():
        emb = model.encode_image(tensor)
        emb /= emb.norm(dim=-1, keepdim=True)
    return emb.cpu().numpy().astype("float32")[0]


def _classify_sync(image_bytes: bytes) -> tuple[str, float]:
    img = Image.open(io.BytesIO(image_bytes)).convert("RGB").resize((336, 336))
    image_input = preprocess(img).unsqueeze(0).to(DEVICE)
    with torch.no_grad():
        image_features = model.encode_image(image_input)
        image_features /= image_features.norm(dim=-1, keepdim=True)
        similarity = (100.0 * image_features @ text_features.T).softmax(dim=-1)
        values, indices = similarity[0].topk(3)
    return ai_labels[indices[0]], float(values[0])


def _search_similar(embedding: np.ndarray, top_k: int, min_score: float | None, category: str | None) -> list[dict]:
    effective_min = min_score if min_score is not None else _get_threshold(category)
    target = category if category in faiss_indexes and faiss_indexes[category].ntotal > 0 else "global"
    index = faiss_indexes.get(target)
    id_map = id_maps.get(target)
    if not index or index.ntotal == 0:
        return []
    scores, indices = index.search(embedding.reshape(1, -1), top_k)
    results = []
    for idx, score in zip(indices[0], scores[0]):
        if idx != -1 and score >= effective_min:
            pid = id_map.get(idx)
            results.append({
                "product_id": pid,
                "score": round(float(score), 4),
                "quality": "excellent" if score > 0.85 else "good" if score > 0.65 else "fair",
                "detected_in": target,
            })
    return results


# ─── Endpoints ────────────────────────────────────────────────────────────────
@app.get("/status")
async def status():
    return {
        "loaded": model is not None,
        "yolo_loaded": yolo_model is not None,
        "total_indexed": faiss_indexes["global"].ntotal if "global" in faiss_indexes else 0,
        "categories": {cat: idx.ntotal for cat, idx in faiss_indexes.items()},
        "device": DEVICE,
    }


@app.post("/embed/image")
async def embed_image(req: EmbedImageRequest):
    _require_model()
    image_bytes = _b64_to_bytes(req.image_b64)
    loop = asyncio.get_running_loop()
    vec = await loop.run_in_executor(executor, _embed_image_sync, image_bytes)
    return {"embedding": vec.tolist()}


@app.post("/embed/text")
async def embed_text(req: EmbedTextRequest):
    _require_model()
    def _sync():
        tokenizer = open_clip.get_tokenizer(CLIP_MODEL)
        tokens = tokenizer([req.text]).to(DEVICE)
        with torch.no_grad():
            emb = model.encode_text(tokens)
            emb /= emb.norm(dim=-1, keepdim=True)
        return emb.cpu().numpy().astype("float32")[0]
    loop = asyncio.get_running_loop()
    vec = await loop.run_in_executor(executor, _sync)
    return {"embedding": vec.tolist()}


@app.post("/classify")
async def classify(req: ClassifyRequest):
    _require_model()
    image_bytes = _b64_to_bytes(req.image_b64)
    loop = asyncio.get_running_loop()
    category, confidence = await loop.run_in_executor(executor, _classify_sync, image_bytes)
    return {"category": category, "confidence": confidence}


@app.post("/search/similar")
async def search_similar(req: SearchSimilarRequest):
    if not faiss_indexes:
        return {"results": []}
    embedding = np.array(req.embedding, dtype="float32")
    results = _search_similar(embedding, req.top_k, req.min_score, req.category)
    return {"results": results}


@app.post("/search/visual")
async def visual_search(req: VisualSearchRequest):
    _require_model()
    image_bytes = _b64_to_bytes(req.image_b64)
    loop = asyncio.get_running_loop()

    vec, (category, confidence) = await asyncio.gather(
        loop.run_in_executor(executor, _embed_image_sync, image_bytes),
        loop.run_in_executor(executor, _classify_sync, image_bytes),
    )
    results = _search_similar(vec, req.top_k, None, category)
    return {"results": results, "category": category, "confidence": confidence}


@app.post("/detect")
async def detect(req: OutfitSearchRequest):
    """YOLO object detection — returns crops as base64 strings."""
    _require_model()
    image_bytes = _b64_to_bytes(req.image_b64)

    def _sync():
        from uuid import uuid4
        img = Image.open(io.BytesIO(image_bytes)).convert("RGB")
        results = yolo_model(img, verbose=False)
        crops = []
        for r in results:
            for box in r.boxes:
                conf = float(box.conf[0])
                if conf > 0.45:
                    coords = box.xyxy[0].cpu().numpy()
                    buf = io.BytesIO()
                    img.crop(coords).save(buf, format="WEBP", quality=85)
                    crops.append({
                        "id": str(uuid4()),
                        "label": yolo_model.names[int(box.cls[0])],
                        "confidence": conf,
                        "image_base64": base64.b64encode(buf.getvalue()).decode(),
                    })
        return crops

    loop = asyncio.get_running_loop()
    crops = await loop.run_in_executor(executor, _sync)
    return {"detections": crops}


@app.post("/search/outfit")
async def outfit_search(req: OutfitSearchRequest):
    _require_model()
    image_bytes = _b64_to_bytes(req.image_b64)
    loop = asyncio.get_running_loop()

    def _detect_sync():
        from uuid import uuid4
        img = Image.open(io.BytesIO(image_bytes)).convert("RGB")
        results = yolo_model(img, verbose=False)
        crops = []
        for r in results:
            for box in r.boxes:
                conf = float(box.conf[0])
                if conf > 0.45:
                    coords = box.xyxy[0].cpu().numpy()
                    buf = io.BytesIO()
                    img.crop(coords).save(buf, format="WEBP", quality=85)
                    crops.append({"id": str(uuid4()), "label": yolo_model.names[int(box.cls[0])], "confidence": conf, "image_bytes": buf.getvalue()})
        return crops

    crops = await loop.run_in_executor(executor, _detect_sync)

    if not crops:
        vec, (cat, conf) = await asyncio.gather(
            loop.run_in_executor(executor, _embed_image_sync, image_bytes),
            loop.run_in_executor(executor, _classify_sync, image_bytes),
        )
        hits = _search_similar(vec, 10, None, cat)
        return [{"label": cat or "منتج", "confidence": conf, "results": hits}]

    async def process_crop(crop: dict) -> dict:
        vec, (cat, conf) = await asyncio.gather(
            loop.run_in_executor(executor, _embed_image_sync, crop["image_bytes"]),
            loop.run_in_executor(executor, _classify_sync, crop["image_bytes"]),
        )
        hits = _search_similar(vec, 8, None, cat)
        return {"label": crop["label"], "category": cat, "confidence": round(conf, 3), "results": hits}

    groups = await asyncio.gather(*[process_crop(c) for c in crops])
    seen: dict[str, dict] = {}
    for g in groups:
        lbl = g["label"]
        if lbl not in seen or g["confidence"] > seen[lbl]["confidence"]:
            seen[lbl] = g
    return list(seen.values())


@app.post("/index/add")
async def add_to_index(req: AddToIndexRequest):
    vec = np.array(req.embedding, dtype="float32")
    norm = np.linalg.norm(vec)
    if norm > 1e-6:
        vec = vec / norm

    product_categories[req.product_id] = req.category_ai or req.category

    for cat_key in ["global", req.category]:
        if cat_key and cat_key in faiss_indexes:
            faiss_indexes[cat_key].add(np.array([vec], dtype="float32"))
            n = faiss_indexes[cat_key].ntotal
            id_maps[cat_key][n - 1] = req.product_id

    return {"ok": True, "total_indexed": faiss_indexes.get("global", {}).ntotal if "global" in faiss_indexes else 0}


@app.post("/index/reload")
async def reload_index(req: ReloadRequest):
    _require_model()
    import threading
    threading.Thread(target=lambda: _load_models(force_refresh=req.force), daemon=True).start()
    return {"ok": True, "message": "Index reload started in background"}


@app.post("/index/save")
async def save_index():
    saved = []
    for cat, index in faiss_indexes.items():
        if index and index.ntotal > 0:
            faiss.write_index(index, f"{INDEX_PATH}{cat}.index")
            with open(f"{INDEX_PATH}{cat}.pkl", "wb") as f:
                pickle.dump(id_maps.get(cat, {}), f)
            saved.append(cat)
    with open(f"{INDEX_PATH}product_categories.pkl", "wb") as f:
        pickle.dump(product_categories, f)
    return {"ok": True, "saved": saved}


@app.post("/index/backfill")
async def backfill(req: BackfillRequest):
    _require_model()
    try:
        import firebase_admin
        from firebase_admin import firestore as fs
        import httpx as _httpx
        db = fs.client()
        stats = {"processed": 0, "skipped": 0, "errors": 0}
        docs = list(db.collection("products").stream())
        needs = [d for d in docs if not d.to_dict().get("vector_embedding")]
        for doc in needs[:req.batch_size]:
            data = doc.to_dict()
            image_url = (data.get("images") or [None])[0] or data.get("image_url") or data.get("thumbnail_url")
            if not image_url or "placehold" in (image_url or ""):
                stats["skipped"] += 1
                continue
            try:
                async with _httpx.AsyncClient(timeout=15) as client:
                    resp = await client.get(image_url)
                if resp.status_code != 200:
                    stats["skipped"] += 1
                    continue
                loop = asyncio.get_running_loop()
                vec = await loop.run_in_executor(executor, _embed_image_sync, resp.content)
                vec = vec / np.linalg.norm(vec)
                db.collection("products").document(doc.id).update({"vector_embedding": vec.tolist()})
                product_categories[doc.id] = data.get("category_ai") or data.get("category")
                for cat_key in ["global", data.get("category")]:
                    if cat_key and cat_key in faiss_indexes:
                        faiss_indexes[cat_key].add(np.array([vec], dtype="float32"))
                        n = faiss_indexes[cat_key].ntotal
                        id_maps[cat_key][n - 1] = doc.id
                stats["processed"] += 1
            except Exception as e:
                print(f"[BACKFILL] {doc.id}: {e}")
                stats["errors"] += 1
        return {"ok": True, **stats}
    except Exception as e:
        raise HTTPException(status_code=500, detail=str(e))


if __name__ == "__main__":
    import uvicorn
    uvicorn.run(app, host="0.0.0.0", port=8001)
