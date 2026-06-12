"""
services/ai_client.py
======================
HTTP client for the AI microservice. Provides the same async interface
as the old ai_search.py so existing router code needs minimal changes.

If AI_SERVICE_URL is not configured the client degrades gracefully:
  - search/embed calls return empty results
  - status shows loaded=False

Usage (drop-in replacement):
    from services import ai_client as ai_search
"""

import base64
import os
import numpy as np
import httpx
from typing import Optional

AI_SERVICE_URL = os.getenv("AI_SERVICE_URL", "http://localhost:8001").rstrip("/")
_TIMEOUT = httpx.Timeout(30.0, connect=5.0)


# ─── low-level helper ─────────────────────────────────────────────────────────

async def _post(path: str, payload: dict) -> dict:
    """POST to the AI service; returns {} on any connection error."""
    try:
        async with httpx.AsyncClient(timeout=_TIMEOUT) as client:
            resp = await client.post(f"{AI_SERVICE_URL}{path}", json=payload)
            resp.raise_for_status()
            return resp.json()
    except Exception as e:
        print(f"[AI_CLIENT] {path} failed: {e}")
        return {}


async def _get(path: str) -> dict:
    try:
        async with httpx.AsyncClient(timeout=_TIMEOUT) as client:
            resp = await client.get(f"{AI_SERVICE_URL}{path}")
            resp.raise_for_status()
            return resp.json()
    except Exception as e:
        print(f"[AI_CLIENT] GET {path} failed: {e}")
        return {}


def _to_b64(image_bytes: bytes) -> str:
    return base64.b64encode(image_bytes).decode()


# ─── status / loading ─────────────────────────────────────────────────────────

async def get_status() -> dict:
    return await _get("/status")


async def is_loaded() -> bool:
    s = await _get("/status")
    return s.get("loaded", False)


async def get_total_indexed() -> int:
    s = await _get("/status")
    return s.get("total_indexed", 0)


async def load_ai_models(force_refresh: bool = False) -> None:
    """Trigger a model reload on the AI service."""
    await _post("/index/reload", {"force": force_refresh})


async def save_partitioned_indexes() -> None:
    await _post("/index/save", {})


# ─── embedding ────────────────────────────────────────────────────────────────

async def generate_embedding(image_bytes: bytes) -> np.ndarray:
    data = await _post("/embed/image", {"image_b64": _to_b64(image_bytes)})
    vec = data.get("embedding")
    if vec:
        return np.array(vec, dtype="float32")
    return np.zeros(512, dtype="float32")


async def generate_text_embedding(text: str) -> np.ndarray:
    data = await _post("/embed/text", {"text": text})
    vec = data.get("embedding")
    if vec:
        return np.array(vec, dtype="float32")
    return np.zeros(512, dtype="float32")


# ─── classification ───────────────────────────────────────────────────────────

async def classify_image(image_bytes: bytes) -> tuple[str, float]:
    data = await _post("/classify", {"image_b64": _to_b64(image_bytes)})
    return data.get("category", ""), data.get("confidence", 0.0)


# ─── FAISS search ─────────────────────────────────────────────────────────────

def search_similar(
    embedding: np.ndarray,
    top_k: int = 20,
    min_score: float | None = None,
    category: str | None = None,
) -> list[dict]:
    """
    Sync wrapper — runs a synchronous HTTP call.
    Use search_similar_async for async contexts.
    """
    import asyncio
    try:
        loop = asyncio.get_event_loop()
        if loop.is_running():
            # inside async context — caller should await search_similar_async
            return []
        return loop.run_until_complete(search_similar_async(embedding, top_k, min_score, category))
    except Exception:
        return []


async def search_similar_async(
    embedding: np.ndarray,
    top_k: int = 20,
    min_score: float | None = None,
    category: str | None = None,
) -> list[dict]:
    payload = {
        "embedding": embedding.tolist(),
        "top_k": top_k,
        "category": category,
    }
    if min_score is not None:
        payload["min_score"] = min_score
    data = await _post("/search/similar", payload)
    return data.get("results", [])


# ─── visual / outfit search ───────────────────────────────────────────────────

async def visual_search(image_bytes: bytes, top_k: int = 20) -> dict:
    data = await _post("/search/visual", {"image_b64": _to_b64(image_bytes), "top_k": top_k})
    return data  # {results, category, confidence}


async def outfit_search(image_bytes: bytes) -> list[dict]:
    data = await _post("/search/outfit", {"image_b64": _to_b64(image_bytes)})
    if isinstance(data, list):
        return data
    return data.get("results", [])


async def detect_and_crop(image_bytes: bytes) -> list[dict]:
    """
    Return YOLO-detected object crops.
    Each item: {id, label, confidence, image_bytes}
    (products.py later converts image_bytes → base64 for the response)
    """
    data = await _post("/detect", {"image_b64": _to_b64(image_bytes)})
    detections = data.get("detections", []) if isinstance(data, dict) else []
    # convert image_base64 → image_bytes to match legacy caller signature
    out = []
    for det in detections:
        b64 = det.pop("image_base64", "")
        try:
            det["image_bytes"] = base64.b64decode(b64) if b64 else b""
        except Exception:
            det["image_bytes"] = b""
        out.append(det)
    return out


# ─── index management ─────────────────────────────────────────────────────────

async def add_to_index(
    product_id: str,
    embedding: np.ndarray,
    category: str,
    category_ai: Optional[str] = None,
) -> None:
    await _post("/index/add", {
        "product_id": product_id,
        "embedding": embedding.tolist(),
        "category": category,
        "category_ai": category_ai,
    })


async def update_product_memory(
    product_id: str,
    category: str,
    category_ai: Optional[str] = None,
) -> None:
    """Alias of add_to_index without embedding (just category map update)."""
    await _post("/index/add", {
        "product_id": product_id,
        "embedding": [0.0] * 512,
        "category": category or "",
        "category_ai": category_ai,
    })


async def backfill_missing_embeddings(batch_size: int = 20) -> dict:
    data = await _post("/index/backfill", {"batch_size": batch_size})
    return data


# ─── status helpers ──────────────────────────────────────────────────────────
# Replaces the old `if ai_search.faiss_indexes:` pattern — callers should now
# use `if await ai_search.indexes_ready():` instead. Using `__bool__` on an
# async proxy is unsafe (always returns truthy), so no proxy is provided.

async def indexes_ready() -> bool:
    s = await _get("/status")
    return s.get("total_indexed", 0) > 0
