"""
Meilisearch Service — fast, typo-tolerant, Arabic-aware search
Replaces Firestore full-scan for text queries on products & stores.
"""

import os
import re
try:
    import meilisearch
except ImportError:
    meilisearch = None
    print("[WARNING] meilisearch package not found. Install with: pip install meilisearch")
from services.firebase import db, _serialize
from config import settings

# ═══════════════════════════════════════════════════════════════════
# Configuration
# ═══════════════════════════════════════════════════════════════════

MEILI_URL = settings.MEILISEARCH_URL
MEILI_KEY = settings.MEILISEARCH_API_KEY

if meilisearch is not None:
    client: meilisearch.Client | None = None
else:
    client = None


def _normalize_arabic_text(text: str) -> str:
    """Normalize Arabic variants for robust typo-tolerant matching."""
    if not text:
        return ""
    text = text.strip().lower()
    text = re.sub(r"[أإآٱ]", "ا", text)
    text = re.sub(r"ة", "ه", text)
    text = re.sub(r"ى", "ي", text)
    # remove tatweel + common punctuation noise
    text = re.sub(r"[ـ]", "", text)
    text = re.sub(r"[^\w\s\u0600-\u06FF-]", " ", text)
    text = re.sub(r"\s+", " ", text).strip()
    return text


def init_meilisearch():
    """Connect to Meilisearch and configure indexes."""
    global client
    if meilisearch is None:
        print("[WARNING] Meilisearch SDK not installed. Search will use Firestore fallback.")
        return
    try:
        client = meilisearch.Client(MEILI_URL, MEILI_KEY)
        # Health check
        client.health()
        print(f"[OK] Meilisearch connected at {MEILI_URL}")
    except Exception as e:
        print(f"[WARNING] Meilisearch unavailable ({e}). Text search falls back to Firestore.")
        client = None
        return

    # ── Configure indexes (non-fatal if it fails) ───────────────────
    try:
        products_idx = client.index("products")
        products_idx.update_settings({
            "searchableAttributes": [
                "name_ar",
                "description",
                "product_code",
                "category",
                "category_name",
                "store_name",
                "name_ar_norm",
                "description_norm",
                "category_norm",
                "category_name_norm",
                "store_name_norm",
                "product_code_norm",
            ],
            "filterableAttributes": [
                "category",
                "shop_id",
                "city",
                "store_type",
                "clothing_type",
                "audience",
                "isActive",
                "price",
                "discount_percent",
            ],
            "sortableAttributes": [
                "price",
                "created_at_ts",
                "view_count",
                "discount_percent",
            ],
            "rankingRules": [
                "words",
                "typo",
                "proximity",
                "attribute",
                "sort",
                "exactness",
            ],
            "typoTolerance": {
                "enabled": True,
                "minWordSizeForTypos": {"oneTypo": 3, "twoTypos": 7},
            },
            "synonyms": {
                "ثوب": ["فستان", "دريس", "دريسات"],
                "فستان": ["ثوب", "دريس", "دريسات"],
                "عبايه": ["عباية"],
                "احذيه": ["أحذية", "جزمه", "حذاء"],
                "اكسسوارات": ["إكسسوارات", "اكسسوار"],
                "بنطرون": ["بنطلون"],
                "تيشرت": ["تيشيرت", "t-shirt"],
                "هودي": ["سويتر", "hoodie"],
            },
        })

        stores_idx = client.index("stores")
        stores_idx.update_settings({
            "searchableAttributes": [
                "name_ar",
                "name",
                "description",
                "governorate",
            ],
            "filterableAttributes": [
                "governorate",
                "store_type",
                "is_active",
                "package",
            ],
            "sortableAttributes": [
                "created_at_ts",
                "followers_count",
            ],
        })

        print("[OK] Meilisearch indexes configured")
    except Exception as e:
        print(f"[WARNING] Failed to configure Meilisearch indexes ({e}). Indexes may use defaults.")


# ═══════════════════════════════════════════════════════════════════
# Product Operations
# ═══════════════════════════════════════════════════════════════════

def _product_to_meili_doc(product_id: str, data: dict) -> dict:
    """Convert a Firestore product dict to a Meilisearch document."""
    # Parse created_at to timestamp for sorting
    created_at_ts = 0
    created_at = data.get("created_at")
    if created_at:
        if hasattr(created_at, "timestamp"):
            created_at_ts = int(created_at.timestamp())
        elif isinstance(created_at, str):
            try:
                from datetime import datetime
                created_at_ts = int(
                    datetime.fromisoformat(created_at.replace("Z", "+00:00")).timestamp()
                )
            except Exception:
                pass

    price = 0
    try:
        price = float(data.get("price", 0) or 0)
    except (ValueError, TypeError):
        pass

    discount = 0
    try:
        discount = float(data.get("discount_percent", 0) or 0)
    except (ValueError, TypeError):
        pass

    return {
        "id": product_id,
        "name_ar": data.get("name_ar") or data.get("name", ""),
        "description": data.get("description", ""),
        "product_code": data.get("product_code", ""),
        "category": data.get("category", ""),
        "category_name": data.get("category", ""),
        "shop_id": data.get("shop_id", ""),
        "city": data.get("city", ""),
        "store_type": data.get("store_type", ""),
        "clothing_type": data.get("clothing_type", ""),
        "audience": data.get("audience") or "unisex",  # Default to unisex if empty/None
        "isActive": data.get("isActive", True),
        "price": price,
        "discount_percent": discount,
        "view_count": data.get("view_count", 0),
        "created_at_ts": created_at_ts,
        "store_name": data.get("store_name", ""),
        "name_ar_norm": _normalize_arabic_text(data.get("name_ar") or data.get("name", "")),
        "description_norm": _normalize_arabic_text(data.get("description", "")),
        "product_code_norm": _normalize_arabic_text(data.get("product_code", "")),
        "category_norm": _normalize_arabic_text(data.get("category", "")),
        "category_name_norm": _normalize_arabic_text(data.get("category", "")),
        "store_name_norm": _normalize_arabic_text(data.get("store_name", "")),
    }


def index_product(product_id: str, data: dict):
    """Add or update a product in the Meilisearch index."""
    if client is None:
        return
    try:
        doc = _product_to_meili_doc(product_id, data)
        client.index("products").add_documents([doc])
    except Exception as e:
        print(f"[MEILI] Failed to index product {product_id}: {e}")


def remove_product(product_id: str):
    """Remove a product from the Meilisearch index."""
    if client is None:
        return
    try:
        client.index("products").delete_document(product_id)
    except Exception as e:
        print(f"[MEILI] Failed to remove product {product_id}: {e}")


def search_products(
    query: str,
    *,
    category: str | None = None,
    shop_id: str | None = None,
    city: str | None = None,
    store_type: str | None = None,
    clothing_type: str | None = None,
    audience: str | None = None,
    price_min: float | None = None,
    price_max: float | None = None,
    limit: int = 20,
    offset: int = 0,
) -> dict | None:
    """
    Search products via Meilisearch.
    Returns {"hits": [...], "estimatedTotalHits": N} or None if unavailable.
    """
    if client is None:
        return None

    try:
        # Build filter expressions
        filters = ["isActive = true"]
        if category:
            filters.append(f'category = "{category}"')
        if shop_id and shop_id not in ("undefined", "null"):
            filters.append(f'shop_id = "{shop_id}"')
        if city:
            filters.append(f'city = "{city}"')
        if store_type:
            filters.append(f'store_type = "{store_type}"')
        if clothing_type:
            filters.append(f'clothing_type = "{clothing_type}"')
        if audience:
            # Accept both English 'unisex' (legacy) and Arabic 'للجميع' (new) as unisex markers
            filters.append(
                f'(audience = "{audience}" OR audience = "unisex" OR audience = "للجميع")'
            )
        if price_min is not None:
            try:
                filters.append(f"price >= {float(price_min)}")
            except Exception:
                pass
        if price_max is not None:
            try:
                filters.append(f"price <= {float(price_max)}")
            except Exception:
                pass

        filter_str = " AND ".join(filters)

        normalized_query = _normalize_arabic_text(query)
        final_query = normalized_query or query
        result = client.index("products").search(
            final_query,
            {
                "filter": filter_str,
                "limit": limit,
                "offset": offset,
                "attributesToRetrieve": ["id"],
            },
        )
        return result
    except Exception as e:
        print(f"[MEILI] Search failed, falling back to Firestore: {e}")
        return None


# ═══════════════════════════════════════════════════════════════════
# Store Operations
# ═══════════════════════════════════════════════════════════════════

def _store_to_meili_doc(store_id: str, data: dict) -> dict:
    """Convert a Firestore store dict to a Meilisearch document."""
    created_at_ts = 0
    created_at = data.get("created_at")
    if created_at:
        if hasattr(created_at, "timestamp"):
            created_at_ts = int(created_at.timestamp())
        elif isinstance(created_at, str):
            try:
                from datetime import datetime
                created_at_ts = int(
                    datetime.fromisoformat(created_at.replace("Z", "+00:00")).timestamp()
                )
            except Exception:
                pass

    return {
        "id": store_id,
        "name_ar": data.get("name_ar") or data.get("name", ""),
        "name": data.get("name", ""),
        "description": data.get("description", ""),
        "governorate": data.get("governorate", ""),
        "store_type": data.get("store_type", ""),
        "is_active": data.get("is_active", True),
        "package": data.get("package", "standard"),
        "created_at_ts": created_at_ts,
        "followers_count": data.get("followers_count", 0),
    }


def index_store(store_id: str, data: dict):
    """Add or update a store in the Meilisearch index."""
    if client is None:
        return
    try:
        doc = _store_to_meili_doc(store_id, data)
        client.index("stores").add_documents([doc])
    except Exception as e:
        print(f"[MEILI] Failed to index store {store_id}: {e}")


def remove_store(store_id: str):
    """Remove a store from the Meilisearch index."""
    if client is None:
        return
    try:
        client.index("stores").delete_document(store_id)
    except Exception as e:
        print(f"[MEILI] Failed to remove store {store_id}: {e}")


def search_stores(
    query: str,
    *,
    governorate: str | None = None,
    store_type: str | None = None,
    limit: int = 20,
    offset: int = 0,
) -> dict | None:
    """Search stores via Meilisearch. Returns None if unavailable."""
    if client is None:
        return None
    try:
        filters = ["is_active = true"]
        if governorate:
            filters.append(f'governorate = "{governorate}"')
        if store_type:
            filters.append(f'store_type = "{store_type}"')

        filter_str = " AND ".join(filters)

        return client.index("stores").search(
            query,
            {
                "filter": filter_str,
                "limit": limit,
                "offset": offset,
                "attributesToRetrieve": ["id"],
            },
        )
    except Exception as e:
        print(f"[MEILI] Store search failed: {e}")
        return None


def search_product_suggestions(query: str, *, limit: int = 5) -> list[dict]:
    """
    Lightweight suggestions endpoint powered by Meilisearch only.
    Returns unique text suggestions from product/store/category fields.
    """
    if client is None:
        return []
    q = _normalize_arabic_text(query)
    if not q:
        return []

    try:
        result = client.index("products").search(
            q,
            {
                "filter": "isActive = true",
                "limit": max(limit * 3, 12),
                "offset": 0,
                "attributesToRetrieve": [
                    "name_ar",
                    "name_ar_norm",
                    "category",
                    "category_name",
                    "category_norm",
                    "category_name_norm",
                    "store_name",
                    "store_name_norm",
                ],
                "attributesToHighlight": [
                    "name_ar",
                    "category",
                    "store_name",
                    "name_ar_norm",
                    "category_norm",
                    "store_name_norm",
                ],
                "highlightPreTag": "<em>",
                "highlightPostTag": "</em>",
            },
        )
    except Exception as e:
        print(f"[MEILI] Suggestions search failed: {e}")
        return []

    suggestions: list[dict] = []
    seen_norm: set[str] = set()
    for hit in result.get("hits", []):
        formatted = hit.get("_formatted", {}) or {}
        for key in ("name_ar", "category_name", "category", "store_name"):
            value = str(hit.get(key, "") or "").strip()
            if not value:
                continue
            n = _normalize_arabic_text(value)
            if not n or n in seen_norm:
                continue
            seen_norm.add(n)
            highlighted = str(formatted.get(key, value) or value).strip()
            suggestions.append({
                "text": value,
                "highlighted": highlighted,
            })
            if len(suggestions) >= limit:
                return suggestions
    return suggestions


def search_store_suggestions(query: str, *, limit: int = 5) -> list[dict]:
    """
    Typeahead for store names via Meilisearch stores index.
    Returns {text, highlighted} like product suggestions.
    """
    if client is None:
        return []
    q = _normalize_arabic_text(query)
    if not q:
        return []

    try:
        result = client.index("stores").search(
            q,
            {
                "filter": "is_active = true",
                "limit": max(limit * 3, 12),
                "offset": 0,
                "attributesToRetrieve": ["name_ar", "name"],
                "attributesToHighlight": ["name_ar", "name"],
                "highlightPreTag": "<em>",
                "highlightPostTag": "</em>",
            },
        )
    except Exception as e:
        print(f"[MEILI] Store suggestions search failed: {e}")
        return []

    suggestions: list[dict] = []
    seen_norm: set[str] = set()
    for hit in result.get("hits", []):
        formatted = hit.get("_formatted", {}) or {}
        for key in ("name_ar", "name"):
            value = str(hit.get(key, "") or "").strip()
            if not value:
                continue
            n = _normalize_arabic_text(value)
            if not n or n in seen_norm:
                continue
            seen_norm.add(n)
            highlighted = str(formatted.get(key, value) or value).strip()
            suggestions.append({"text": value, "highlighted": highlighted})
            if len(suggestions) >= limit:
                return suggestions
    return suggestions


# ═══════════════════════════════════════════════════════════════════
# Full Sync (Startup / Manual Reindex)
# ═══════════════════════════════════════════════════════════════════

def sync_all_products():
    """Re-index all Firestore products into Meilisearch."""
    if client is None:
        return 0

    # Collect store info for enrichment
    store_map = {}
    for s_doc in db.collection("stores").stream():
        s_data = s_doc.to_dict()
        store_map[s_doc.id] = {
            "city": (s_data.get("governorate") or "").lower(),
            "store_type": s_data.get("store_type", ""),
            "store_name": s_data.get("name_ar") or s_data.get("name", ""),
        }

    docs = []
    for d in db.collection("products").stream():
        data = d.to_dict()
        # Enrich with store info
        store_info = store_map.get(data.get("shop_id", ""), {})
        data["city"] = store_info.get("city", "")
        data["store_type"] = store_info.get("store_type", "")
        data["store_name"] = store_info.get("store_name", "")
        docs.append(_product_to_meili_doc(d.id, data))

    if docs:
        # Batch add (Meilisearch handles up to ~10k docs per batch efficiently)
        idx = client.index("products")
        for i in range(0, len(docs), 500):
            idx.add_documents(docs[i : i + 500])

    print(f"[MEILI] Synced {len(docs)} products")
    return len(docs)


def sync_all_stores():
    """Re-index all Firestore stores into Meilisearch."""
    if client is None:
        return 0

    docs = []
    for d in db.collection("stores").stream():
        data = d.to_dict()
        docs.append(_store_to_meili_doc(d.id, data))

    if docs:
        idx = client.index("stores")
        for i in range(0, len(docs), 500):
            idx.add_documents(docs[i : i + 500])

    print(f"[MEILI] Synced {len(docs)} stores")
    return len(docs)
