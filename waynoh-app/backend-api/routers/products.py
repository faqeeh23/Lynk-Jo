from fastapi import APIRouter, HTTPException, File, UploadFile, Form, Request, BackgroundTasks, Depends, Header
from auth_middleware import get_current_user_optional, require_authenticated
from typing import Any, Dict, List, Optional
import uuid
import io
import asyncio
import numpy as np
import random
import string
import hashlib
from datetime import datetime
from PIL import Image
from google.cloud.firestore import FieldFilter
from services.firebase import db, bucket, _serialize, firestore
from services import ai_client as ai_search
from services.redis_cache import get_cache, set_cache, delete_cache
from services import meilisearch_service
from config import settings
from limiter import limiter
import base64
import re

router = APIRouter()

def _normalize_product(pdata: dict) -> dict:
    """Normalize product data: prefer Cloudinary URLs, strip heavy fields"""
    pdata.pop('vector_embedding', None)
    # Prefer Cloudinary thumbnail_url over old Firebase Storage image_url
    cloudinary_url = pdata.get('thumbnail_url')
    if not cloudinary_url and pdata.get('images'):
        imgs = pdata['images']
        if isinstance(imgs, list) and imgs:
            cloudinary_url = imgs[0]
    if cloudinary_url:
        pdata['image_url'] = cloudinary_url
    return pdata

def _build_store_info_map(store_ids: list) -> dict:
    """Batch-fetch store name + logo for a list of store IDs.
    Returns {store_id: {name, logo}} dict.
    """
    if not store_ids:
        return {}
    store_map = {}
    try:
        store_refs = [db.collection("stores").document(sid) for sid in store_ids]
        for s_doc in db.get_all(store_refs):
            if s_doc.exists:
                s_data = s_doc.to_dict()
                store_map[s_doc.id] = {
                    "name": s_data.get("name_ar") or s_data.get("name", ""),
                    "logo": s_data.get("logoUrl") or s_data.get("logo_url") or s_data.get("logo", ""),
                }
    except Exception as e:
        print(f"[STORE_MAP] Warning: could not fetch store info: {e}")
    return store_map

def _enrich_products_with_store_info(products: List[Dict[str, Any]], store_map: Optional[Dict[str, Any]] = None) -> List[Dict[str, Any]]:
    """Add store_name and store_logo fields to each product dict.
    If store_map is already built (e.g. from an earlier all-stores scan), pass it in
    to avoid a redundant Firestore round-trip.
    """
    if store_map is None:
        shop_ids = list(set(p.get("shop_id") for p in products if p.get("shop_id")))
        store_map = _build_store_info_map(shop_ids)
    for p in products:
        sid = p.get("shop_id", "")
        if sid in store_map:
            p.setdefault("store_name", store_map[sid]["name"])
            p.setdefault("store_logo", store_map[sid]["logo"])
    return products


def _normalize_arabic_text(text: str) -> str:
    """Normalize Arabic letter variants for robust text matching."""
    if not text:
        return ""
    text = text.strip().lower()
    text = re.sub(r"[أإآٱ]", "ا", text)
    text = re.sub(r"ة", "ه", text)
    text = re.sub(r"ى", "ي", text)
    text = re.sub(r"[ـ]", "", text)
    text = re.sub(r"\s+", " ", text).strip()
    return text


def _build_relaxed_queries(query: str) -> list[str]:
    """
    Build progressively relaxed queries for zero-results handling.
    Example: "قميص صوف ازرق" -> ["قميص صوف ازرق", "قميص صوف", "قميص"]
    """
    q = _normalize_arabic_text(query)
    if not q:
        return []
    parts = [p for p in q.split(" ") if p]
    variants: list[str] = [q]
    while len(parts) > 1:
        parts = parts[:-1]
        variants.append(" ".join(parts))
    return variants


def _rrf_fuse(primary_ids: list[str], semantic_ids: list[str], k: int = 60, limit: int = 80) -> list[str]:
    """Reciprocal Rank Fusion between lexical and semantic results."""
    scores: dict[str, float] = {}
    for rank, pid in enumerate(primary_ids, start=1):
        scores[pid] = scores.get(pid, 0.0) + (1.0 / (k + rank))
    for rank, pid in enumerate(semantic_ids, start=1):
        scores[pid] = scores.get(pid, 0.0) + (1.0 / (k + rank))
    fused = sorted(scores.items(), key=lambda item: item[1], reverse=True)
    return [pid for pid, _ in fused[:limit]]

def generate_product_code(length=6):
    """Generate a unique uppercase alphanumeric product code (e.g. LNK-A3B7X2)"""
    while True:
        code = 'LNK-' + ''.join(random.choices(string.ascii_uppercase + string.digits, k=length))
        # Check uniqueness in Firestore
        existing = db.collection("products").where(
            filter=FieldFilter("product_code", "==", code)
        ).limit(1).get()
        if len(existing) == 0:
            return code

@router.get("/products")
@limiter.limit("60/minute")
async def get_products(
    request: Request,
    shop_id: Optional[str] = None,
    category: Optional[str] = None,
    audience: Optional[str] = None,
    city: Optional[str] = None,
    store_type: Optional[str] = None,
    clothing_type: Optional[str] = None,
    q: Optional[str] = None,
    sort: Optional[str] = None,   # 'newest' | 'bestsellers' | None (default: pkg+AI relevance)
    price_min: Optional[float] = None,
    price_max: Optional[float] = None,
    limit: Optional[int] = 20,
    offset: int = 0,
    include_inactive: bool = False
):
    # ═══════════════════════════════════════════════════════════════════
    # CACHING LAYER
    # ═══════════════════════════════════════════════════════════════════
    # Generate cache key based on all query parameters
    cache_params = f"{shop_id}:{category}:{audience}:{city}:{store_type}:{clothing_type}:{q}:{sort}:{price_min}:{price_max}:{limit}:{offset}:{include_inactive}"
    cache_key = f"products:list:{hashlib.md5(cache_params.encode()).hexdigest()}"
    
    # Try to get from cache (TTL: 5 minutes)
    cached_result = get_cache(cache_key)
    if cached_result is not None:
        return cached_result
    
    # ═══════════════════════════════════════════════════════════════════
    # HYBRID SEARCH (Lexical + Semantic) with zero-results query relaxation
    # ═══════════════════════════════════════════════════════════════════
    raw_query = (q or "").strip()
    normalized_query = _normalize_arabic_text(raw_query) if raw_query else ""
    ai_results_ids: list[str] = []
    is_semantic = False

    import re
    has_arabic = bool(re.search(r'[\u0600-\u06FF]', raw_query))

    should_run_semantic = bool(normalized_query) and len(normalized_query) >= settings.SEMANTIC_MIN_QUERY_LEN and not has_arabic
    if should_run_semantic and await ai_search.indexes_ready():
        try:
            text_vec = await ai_search.generate_text_embedding(normalized_query or raw_query)
            raw_ai_results = await ai_search.search_similar_async(
                text_vec,
                top_k=20,
                min_score=0.20,
                category=category,
            )
            ai_results_ids = [res["product_id"] for res in raw_ai_results if res.get("product_id")]
            is_semantic = len(ai_results_ids) > 0
        except Exception as e:
            print(f"[WARNING] Semantic search failed: {e}")

    meili_hit_ids: list[str] = []
    meili_total_hits = 0
    if raw_query:
        for candidate_query in _build_relaxed_queries(raw_query):
            meili_result = meilisearch_service.search_products(
                candidate_query,
                category=category,
                shop_id=shop_id,
                city=city,
                store_type=store_type,
                clothing_type=clothing_type,
                audience=audience,
                price_min=price_min,
                price_max=price_max,
                limit=20,
                offset=0,
            )
            if meili_result is not None and meili_result.get("hits"):
                meili_hit_ids = [h["id"] for h in meili_result["hits"] if h.get("id")]
                meili_total_hits = int(meili_result.get("estimatedTotalHits", len(meili_hit_ids)) or len(meili_hit_ids))
                break

    if meili_hit_ids or ai_results_ids:
        fused_ids = _rrf_fuse(meili_hit_ids[:20], ai_results_ids[:20], limit=max((limit or 20) + (offset or 0), 40))
        candidate_ids = fused_ids if fused_ids else (meili_hit_ids or ai_results_ids)

        # Single pass: fetch active stores + package boost + store info
        _pkg_boost = {"premium": 3, "pro": 2, "standard": 1}
        all_stores_q = db.collection("stores").stream()
        store_packages: dict = {}
        store_info_map: dict = {}
        for s_doc in all_stores_q:
            s_data = s_doc.to_dict()
            if s_data.get("is_active", True) is not False:
                pkg = (s_data.get("package") or "standard").lower()
                store_packages[s_doc.id] = _pkg_boost.get(pkg, 0)
                store_info_map[s_doc.id] = {
                    "name": s_data.get("name_ar") or s_data.get("name", ""),
                    "logo": s_data.get("logoUrl") or s_data.get("logo_url") or s_data.get("logo", ""),
                }

        ai_results_set = set(ai_results_ids)
        product_refs = [db.collection("products").document(pid) for pid in candidate_ids]
        products = []
        for p_doc in db.get_all(product_refs):
            if not p_doc.exists:
                continue
            pdata = p_doc.to_dict()
            pid = p_doc.id
            sid = pdata.get("shop_id", "")
            if sid not in store_packages:
                continue
            if not include_inactive and pdata.get("isActive") is False:
                continue

            # Keep audience behavior aligned with non-meili path.
            if audience:
                product_audience = (pdata.get("audience") or "").strip()
                is_unisex = product_audience in ("", "unisex", "للجميع")
                if not is_unisex and product_audience != audience:
                    continue

            boost = store_packages.get(sid, 0)
            products.append(
                _serialize(_normalize_product({
                    **pdata,
                    "id": pid,
                    "is_ai_match": pid in ai_results_set,
                    "_pkg_boost": boost,
                }))
            )

        # Hybrid ranking: RRF order first, then business boosts.
        order_map = {pid: idx for idx, pid in enumerate(candidate_ids)}
        products.sort(
            key=lambda p: (
                p.get("_pkg_boost", 0),
                1 if p.get("is_ai_match") else 0,
                -order_map.get(p.get("id", ""), 10_000),
            ),
            reverse=True,
        )
        for p in products:
            p.pop("_pkg_boost", None)

        total_count = len(products)
        if offset > 0:
            products = products[offset:]
        if limit:
            products = products[:limit]

        products = _enrich_products_with_store_info(products, store_info_map)

        # Price range filter (keeps parity with Firestore fallback)
        if price_min is not None or price_max is not None:
            _min = float(price_min or 0)
            _max = float(price_max) if price_max is not None else None

            def _in_range(p):
                try:
                    val = float(p.get("price") or 0)
                except Exception:
                    val = 0.0
                if val < _min:
                    return False
                if _max is not None and val > _max:
                    return False
                return True

            products = [p for p in products if _in_range(p)]
        result = {
            "success": True,
            "products": products,
            "total": max(meili_total_hits, total_count),
            "is_semantic": is_semantic,
            "search_engine": "hybrid_rrf",
        }
        set_cache(cache_key, result, ttl=300)
        return result

    # ═══════════════════════════════════════════════════════════════════
    # FALLBACK — Firestore scan + AI semantic search
    # ═══════════════════════════════════════════════════════════════════
    # Keep AI results computed above to avoid duplicate embedding work.
    ref = db.collection("products")
    
    if shop_id and shop_id not in ["undefined", "null"]:
        ref = ref.where(filter=FieldFilter("shop_id", "==", shop_id))
    
    if category:
        ref = ref.where(filter=FieldFilter("category", "==", category))
        
    if clothing_type:
        ref = ref.where(filter=FieldFilter("clothing_type", "==", clothing_type))
        
    # NOTE: audience filter moved to post-fetch to include products without audience field
    # (Firestore "in" filter excludes documents where the field doesn't exist)

    store_ids_pool = None
    if city or store_type:
        store_q = db.collection("stores")
        if city:
            store_q = store_q.where(filter=FieldFilter("governorate", "==", city.lower()))
        if store_type:
            store_q = store_q.where(filter=FieldFilter("store_type", "==", store_type))
        
        store_docs = store_q.stream()
        store_ids_pool = [d.id for d in store_docs]
        
        if not store_ids_pool:
            return {"success": True, "products": [], "message": "No stores matching filter"}


    # Pre-fetch ACTIVE store IDs + package boost + store info in ONE pass
    _pkg_boost_map = {"premium": 3, "pro": 2, "standard": 1}
    all_stores_query = db.collection("stores").stream()
    active_store_ids = set()
    store_pkg_boost: dict = {}   # store_id -> int boost
    store_info_map: dict = {}    # store_id -> {name, logo}
    for s_doc in all_stores_query:
        s_data = s_doc.to_dict()
        if s_data.get("is_active", True) is not False:
            active_store_ids.add(s_doc.id)
            pkg = (s_data.get("package") or "standard").lower()
            store_pkg_boost[s_doc.id] = _pkg_boost_map.get(pkg, 0)
            store_info_map[s_doc.id] = {
                "name": s_data.get("name_ar") or s_data.get("name", ""),
                "logo": s_data.get("logoUrl") or s_data.get("logo_url") or s_data.get("logo", ""),
            }

    products = []
    for d in ref.stream():
        pdata = d.to_dict()
        pid = d.id
        
        # Filter out products from inactive or deleted stores
        if pdata.get("shop_id") not in active_store_ids:
            continue
        
        if store_ids_pool is not None and pdata.get("shop_id") not in store_ids_pool:
            continue
            
        if not include_inactive and pdata.get("isActive") is False:
            continue
        
        # Audience filter (post-fetch): strict match only
        # Unisex products (audience = 'unisex', 'للجميع', or empty) appear in ALL audience filters
        if audience:
            product_audience = (pdata.get("audience") or "").strip()
            # Treat both 'unisex' (English legacy) and 'للجميع' (Arabic new) as unisex
            is_unisex = product_audience in ("", "unisex", "للجميع")
            if not is_unisex and product_audience != audience:
                continue
            
        matches = False
        is_ai_match = False
        if not q:
            matches = True
        else:
            query_norm = _normalize_arabic_text(q)
            name_norm = _normalize_arabic_text(pdata.get("name_ar") or pdata.get("name", ""))
            product_code = _normalize_arabic_text(pdata.get("product_code") or "")
            
            # Deep fallback matching
            desc_norm = _normalize_arabic_text(pdata.get("description", ""))
            full_text_norm = name_norm + " " + desc_norm
            query_words = [w for w in query_norm.split() if w]
            
            if query_norm == product_code or query_norm == product_code.replace('lnk-', ''):
                matches = True  # Exact code match (highest priority)
            elif query_words and all(w in full_text_norm for w in query_words):
                matches = True
            elif pid in ai_results_ids:
                matches = True
                is_ai_match = True
                
        if matches:
            boost = store_pkg_boost.get(pdata.get("shop_id", ""), 0)
            products.append(_serialize(_normalize_product({**pdata, "id": pid, "is_ai_match": is_ai_match, "_pkg_boost": boost})))
    
    def _get_ts(p):
        val = p.get("created_at")
        if isinstance(val, datetime):
            return val.timestamp()
        elif isinstance(val, str):
            try: return datetime.fromisoformat(val.replace('Z', '+00:00')).timestamp()
            except: return 0
        return 0

    if sort == 'newest':
        # Sort purely by created_at descending (newest first); pkg boost as tiebreaker
        products.sort(key=lambda p: (p.get('_pkg_boost', 0), _get_ts(p)), reverse=True)
    elif sort == 'bestsellers':
        # Sort by view_count / sales descending; pkg boost as tiebreaker
        products.sort(key=lambda p: (p.get('_pkg_boost', 0), p.get('view_count', 0)), reverse=True)
    else:
        def get_sort_key(p):
            ai_boost = 1000 if p.get('is_ai_match') else 0
            pkg_boost = p.get('_pkg_boost', 0) * 10
            return (ai_boost + pkg_boost, _get_ts(p))
        products.sort(key=get_sort_key, reverse=True)
    # Strip internal field
    for p in products:
        p.pop("_pkg_boost", None)

    # Price range filter (post-fetch)
    if price_min is not None or price_max is not None:
        _min = float(price_min or 0)
        _max = float(price_max) if price_max is not None else None
        filtered = []
        for p in products:
            try:
                val = float(p.get("price") or 0)
            except Exception:
                val = 0.0
            if val < _min:
                continue
            if _max is not None and val > _max:
                continue
            filtered.append(p)
        products = filtered
    
    total_count = len(products)
    if offset > 0:
        products = products[offset:]
    if limit:
        products = products[:limit]

    # Enrich with store info — pass already-built map to avoid extra Firestore call
    products = _enrich_products_with_store_info(products, store_info_map)

    result = {
        "success": True, 
        "products": products, 
        "total": total_count,
        "is_semantic": is_semantic
    }
    
    # Store in cache (TTL: 5 minutes = 300 seconds)
    set_cache(cache_key, result, ttl=300)
    
    return result

@router.get("/products/code/{code}")
@limiter.limit("60/minute")
async def get_product_by_code(code: str, request: Request):
    """Find a product by its unique product code"""
    try:
        # Normalize: support with or without LNK- prefix
        search_code = code.strip().upper()
        if not search_code.startswith('LNK-'):
            search_code = f'LNK-{search_code}'
        
        docs = db.collection("products").where(
            filter=FieldFilter("product_code", "==", search_code)
        ).limit(1).get()
        
        if len(docs) == 0:
            raise HTTPException(status_code=404, detail="لم يتم العثور على منتج بهذا الكود")
        
        doc = docs[0]
        product_data = {**doc.to_dict(), "id": doc.id}
        
        if product_data.get("isActive") is False:
            raise HTTPException(status_code=404, detail="المنتج غير متاح")
        
        return {"success": True, "product": _serialize(_normalize_product(product_data))}
    except HTTPException:
        raise
    except Exception as e:
        raise HTTPException(status_code=500, detail=str(e))

# ═══════════════════════════════════════════════════════════════════
# SPECIFIC PATH ENDPOINTS - Must be BEFORE the {product_id} wildcard
# ═══════════════════════════════════════════════════════════════════

@router.get("/products/flash-sales")
@limiter.limit("60/minute")
async def get_flash_sales(
    request: Request,
    limit: int = 10,
    category: Optional[str] = None
):
    """
    Get flash sale products from premium-package stores only.
    Only returns products with an active discount (discount_percent > 0).
    Sorted by highest discount first.
    """
    try:
        # Check cache (TTL: 15 minutes)
        cache_key = f"products:flash-sales:{category or 'all'}:{limit}"
        cached = get_cache(cache_key)
        if cached is not None:
            return cached

        # 1. Get premium stores only (package == 'premium')
        all_stores = db.collection("stores").stream()
        premium_store_ids = set()
        premium_store_info = {}  # store_id -> {name, logo}
        for s_doc in all_stores:
            s_data = s_doc.to_dict()
            pkg = (s_data.get("package") or "standard").lower()
            is_active = s_data.get("is_active", True) is not False
            if pkg == "premium" and is_active:
                premium_store_ids.add(s_doc.id)
                premium_store_info[s_doc.id] = {
                    "name": s_data.get("name_ar") or s_data.get("name", ""),
                    "logo": s_data.get("logoUrl") or s_data.get("logo", ""),
                }

        if not premium_store_ids:
            result = {"success": True, "products": [], "total": 0}
            set_cache(cache_key, result, ttl=900)
            return result

        # 2. Query products from premium stores that have discounts
        ref = db.collection("products")
        if category:
            ref = ref.where(filter=FieldFilter("category", "==", category))

        products = []
        for doc in ref.stream():
            pdata = doc.to_dict()

            # Must be active
            if pdata.get("isActive") is False:
                continue

            # Must belong to a premium store
            shop_id = pdata.get("shop_id")
            if shop_id not in premium_store_ids:
                continue

            # Must have a discount
            discount = pdata.get("discount_percent", 0)
            try:
                discount = float(discount)
            except (ValueError, TypeError):
                discount = 0
            if discount <= 0:
                continue

            product_data = _serialize(_normalize_product({**pdata, "id": doc.id}))
            # Enrich with store info
            info = premium_store_info.get(shop_id, {})
            product_data["store_name"] = info.get("name", "")
            product_data["store_logo"] = info.get("logo", "")
            products.append(product_data)

        # Sort by highest discount first
        products.sort(
            key=lambda x: float(x.get("discount_percent", 0)),
            reverse=True
        )

        products = products[:limit]

        result = {
            "success": True,
            "products": products,
            "total": len(products)
        }

        # Cache for 15 minutes
        set_cache(cache_key, result, ttl=900)

        return result
    except Exception as e:
        raise HTTPException(status_code=500, detail=str(e))

@router.get("/products/deals")
@limiter.limit("60/minute")
async def get_all_deals(
    request: Request,
    limit: int = 40,
    offset: int = 0,
    category: Optional[str] = None
):
    """
    Get stores that have active deals/discounts.
    Returns store info + deal stats (deal_count, max_discount).
    Sorted by store package tier (premium > pro > standard), then highest deal count.
    """
    try:
        cache_params = f"stores-deals:{category or 'all'}:{limit}:{offset}"
        cache_key = f"products:deals:{hashlib.md5(cache_params.encode()).hexdigest()}"
        cached = get_cache(cache_key)
        if cached is not None:
            return cached

        # 1. Get all active stores + full data in ONE pass
        _pkg_boost_map_d = {"premium": 3, "pro": 2, "standard": 1}
        all_stores = db.collection("stores").stream()
        active_stores: dict = {}  # store_id -> full store data
        for s_doc in all_stores:
            s_data = s_doc.to_dict()
            if s_data.get("is_active", True) is not False:
                pkg = (s_data.get("package") or "standard").lower()
                active_stores[s_doc.id] = {
                    **_serialize(s_data),
                    "id": s_doc.id,
                    "_pkg_boost": _pkg_boost_map_d.get(pkg, 0),
                }

        # 2. Scan products — group deals by store + track featured product
        ref = db.collection("products")
        if category:
            ref = ref.where(filter=FieldFilter("category", "==", category))

        # store_id -> {deal_count, max_discount, min_discount, featured_product}
        store_deals: dict = {}
        now = datetime.utcnow()

        for doc in ref.stream():
            pdata = doc.to_dict()

            if pdata.get("isActive") is False:
                continue

            shop_id = pdata.get("shop_id")
            if shop_id not in active_stores:
                continue

            discount = pdata.get("discount_percent", 0)
            try:
                discount = float(discount)
            except (ValueError, TypeError):
                discount = 0
            if discount <= 0:
                continue

            # Check if discount expired
            discount_end = pdata.get("discount_end")
            if discount_end:
                try:
                    end_dt = datetime.fromisoformat(str(discount_end).replace('Z', '+00:00'))
                    if end_dt.replace(tzinfo=None) < now:
                        continue
                except:
                    pass

            # Build mini product data for featured selection
            price = 0
            try:
                price = float(pdata.get("price", 0))
            except (ValueError, TypeError):
                price = 0
            discounted_price = float(round(price * (1 - discount / 100), 2)) if price > 0 else 0.0

            images = pdata.get("images") or []
            image_url = images[0] if images else (pdata.get("image_url") or "")

            mini_product = {
                "id": doc.id,
                "name": pdata.get("name_ar") or pdata.get("name", ""),
                "image": image_url,
                "price": price,
                "discounted_price": discounted_price,
                "discount_percent": discount,
            }

            # Aggregate per store
            if shop_id not in store_deals:
                entry: Dict[str, Any] = {
                    "deal_count": 0,
                    "max_discount": 0.0,
                    "min_discount": 100.0,
                    "featured_product": None,
                    "_best_discount": 0.0,
                }
                store_deals[shop_id] = entry
            store_deals[shop_id]["deal_count"] = int(store_deals[shop_id]["deal_count"]) + 1
            store_deals[shop_id]["max_discount"] = max(float(store_deals[shop_id]["max_discount"]), discount)
            store_deals[shop_id]["min_discount"] = min(float(store_deals[shop_id]["min_discount"]), discount)

            # Keep the product with the highest discount as featured
            if discount > float(store_deals[shop_id]["_best_discount"]):
                store_deals[shop_id]["_best_discount"] = discount
                store_deals[shop_id]["featured_product"] = mini_product

        # 3. Build result: only stores that have at least one deal
        stores_with_deals = []
        for store_id, deal_info in store_deals.items():
            store_data = active_stores.get(store_id)
            if not store_data:
                continue
            store_entry = {**store_data}
            store_entry["deal_count"] = deal_info["deal_count"]
            store_entry["max_discount"] = deal_info["max_discount"]
            store_entry["min_discount"] = deal_info["min_discount"]
            store_entry["featured_product"] = deal_info.get("featured_product")
            stores_with_deals.append(store_entry)

        # Sort: package tier first, then most deals
        stores_with_deals.sort(
            key=lambda x: (x.get("_pkg_boost", 0), x.get("deal_count", 0)),
            reverse=True
        )
        for s in stores_with_deals:
            s.pop("_pkg_boost", None)

        total_count = len(stores_with_deals)

        # Apply pagination
        if offset > 0:
            stores_with_deals = stores_with_deals[offset:]
        stores_with_deals = stores_with_deals[:limit]

        result = {
            "success": True,
            "stores": stores_with_deals,
            "total": total_count
        }

        # Cache for 10 minutes
        set_cache(cache_key, result, ttl=600)

        return result
    except Exception as e:
        raise HTTPException(status_code=500, detail=str(e))


@router.get("/products/trending")
@limiter.limit("60/minute")
async def get_trending_products(
    request: Request,
    limit: int = 10,
    category: Optional[str] = None
):
    """
    Get trending/popular products
    Sorted by view count (tracked via analytics)
    """
    try:
        # Check cache (TTL: 30 minutes)
        cache_key = f"products:trending:{category or 'all'}:{limit}"
        cached = get_cache(cache_key)
        if cached is not None:
            return cached
        
        # Get active stores + packages + store info in ONE pass
        _pkg_boost_map_t = {"premium": 3, "pro": 2, "standard": 1}
        all_stores = db.collection("stores").stream()
        active_store_ids = set()
        store_pkg_t: dict = {}
        store_info_t: dict = {}
        for s_doc in all_stores:
            s_data = s_doc.to_dict()
            if s_data.get("is_active", True) is not False:
                active_store_ids.add(s_doc.id)
                pkg = (s_data.get("package") or "standard").lower()
                store_pkg_t[s_doc.id] = _pkg_boost_map_t.get(pkg, 0)
                store_info_t[s_doc.id] = {
                    "name": s_data.get("name_ar") or s_data.get("name", ""),
                    "logo": s_data.get("logoUrl") or s_data.get("logo_url") or s_data.get("logo", ""),
                }

        # Query products
        ref = db.collection("products")
        if category:
            ref = ref.where(filter=FieldFilter("category", "==", category))

        products = []
        for doc in ref.stream():
            pdata = doc.to_dict()

            # Filter active products from active stores
            if pdata.get("isActive") is False:
                continue
            if pdata.get("shop_id") not in active_store_ids:
                continue

            product_data = _serialize(_normalize_product({**pdata, "id": doc.id}))
            product_data["_pkg_boost"] = store_pkg_t.get(pdata.get("shop_id", ""), 0)
            products.append(product_data)

        # Sort: package tier first, then view count
        products.sort(key=lambda x: (x.get("_pkg_boost", 0), x.get("view_count", 0)), reverse=True)
        for p in products:
            p.pop("_pkg_boost", None)
        
        # Limit results
        products = products[:limit]

        # Enrich with store info — pass already-built map to avoid extra Firestore call
        products = _enrich_products_with_store_info(products, store_info_t)

        result = {
            "success": True,
            "products": products,
            "total": len(products)
        }
        
        # Cache for 30 minutes
        set_cache(cache_key, result, ttl=1800)
        
        return result
    except Exception as e:
        raise HTTPException(status_code=500, detail=str(e))

@router.get("/products/new")
@limiter.limit("60/minute")
async def get_new_products(
    request: Request,
    limit: int = 10,
    category: Optional[str] = None
):
    """
    Get new arrival products
    Sorted by creation date (newest first)
    """
    try:
        # Check cache (TTL: 15 minutes - shorter for new products)
        cache_key = f"products:new:{category or 'all'}:{limit}"
        cached = get_cache(cache_key)
        if cached is not None:
            return cached
        
        # Get active stores + packages + store info in ONE pass
        _pkg_boost_map_n = {"premium": 3, "pro": 2, "standard": 1}
        all_stores = db.collection("stores").stream()
        active_store_ids = set()
        store_pkg_n: dict = {}
        store_info_n: dict = {}
        for s_doc in all_stores:
            s_data = s_doc.to_dict()
            if s_data.get("is_active", True) is not False:
                active_store_ids.add(s_doc.id)
                pkg = (s_data.get("package") or "standard").lower()
                store_pkg_n[s_doc.id] = _pkg_boost_map_n.get(pkg, 0)
                store_info_n[s_doc.id] = {
                    "name": s_data.get("name_ar") or s_data.get("name", ""),
                    "logo": s_data.get("logoUrl") or s_data.get("logo_url") or s_data.get("logo", ""),
                }

        # Query products
        ref = db.collection("products")
        if category:
            ref = ref.where(filter=FieldFilter("category", "==", category))

        products = []
        for doc in ref.stream():
            pdata = doc.to_dict()

            # Filter active products from active stores
            if pdata.get("isActive") is False:
                continue
            if pdata.get("shop_id") not in active_store_ids:
                continue

            product_data = _serialize(_normalize_product({**pdata, "id": doc.id}))
            product_data["_pkg_boost"] = store_pkg_n.get(pdata.get("shop_id", ""), 0)
            products.append(product_data)

        # Sort: package tier first, then newest first within same tier
        def get_timestamp(p):
            val = p.get("created_at")
            if isinstance(val, datetime):
                return val.timestamp()
            elif isinstance(val, str):
                try:
                    return datetime.fromisoformat(val.replace('Z', '+00:00')).timestamp()
                except:
                    return 0
            return 0

        products.sort(key=lambda p: (p.get("_pkg_boost", 0), get_timestamp(p)), reverse=True)
        for p in products:
            p.pop("_pkg_boost", None)
        
        # Limit results
        products = products[:limit]

        # Enrich with store info — pass already-built map to avoid extra Firestore call
        products = _enrich_products_with_store_info(products, store_info_n)

        result = {
            "success": True,
            "products": products,
            "total": len(products)
        }
        
        # Cache for 15 minutes
        set_cache(cache_key, result, ttl=900)
        
        return result
    except Exception as e:
        raise HTTPException(status_code=500, detail=str(e))

@router.get("/products/{product_id}")
@limiter.limit("60/minute")
async def get_single_product(product_id: str, request: Request):
    try:
        if product_id == "undefined":
            raise HTTPException(status_code=400, detail="Invalid product ID")
        
        doc_ref = db.collection("products").document(product_id).get()
        if not doc_ref.exists:
            raise HTTPException(status_code=404, detail="Product not found")
        
        product_data = {**doc_ref.to_dict(), "id": doc_ref.id}
        shop_id = product_data.get("shop_id")

        # Detect if merchant is calling (skip cache + isActive check for owners)
        is_merchant_owner = False
        auth_header = request.headers.get("Authorization", "")
        if auth_header.startswith("Bearer "):
            try:
                import firebase_admin.auth as fb_auth
                token = auth_header.split(" ", 1)[1]
                decoded = fb_auth.verify_id_token(token)
                caller_uid = decoded.get("uid")
                if shop_id and caller_uid:
                    store_snap = db.collection("stores").document(shop_id).get()
                    if store_snap.exists:
                        owner_uid = store_snap.to_dict().get("owner_uid")
                        if owner_uid == caller_uid:
                            is_merchant_owner = True
            except Exception:
                pass  # Expired or invalid token — fall through to public logic

        # Public visitors: block inactive products
        if not is_merchant_owner:
            # Check cache for public requests only
            cache_key = f"product:single:{product_id}"
            cached = get_cache(cache_key)
            if cached is not None:
                return cached

            is_active = product_data.get("isActive", True)
            if is_active is False:
                raise HTTPException(status_code=404, detail="Product not available")

            # Check if parent store is active
            if shop_id:
                store_doc = db.collection("stores").document(shop_id).get()
                if store_doc.exists and store_doc.to_dict().get("is_active") is False:
                    raise HTTPException(status_code=404, detail="Product not available")

        result = {"success": True, "product": _serialize(_normalize_product(product_data))}

        # Only cache public responses (merchants always get fresh data)
        if not is_merchant_owner:
            set_cache(f"product:single:{product_id}", result, ttl=600)

        return result
    except HTTPException:
        raise
    except Exception as e:
        raise HTTPException(status_code=500, detail=str(e))


# ═══════════════════════════════════════════════════════════════════
# NEW ENDPOINTS - Added to match Flutter API calls
# ═══════════════════════════════════════════════════════════════════

@router.post("/products/search")
@limiter.limit("30/minute")
async def search_products_text(request: Request):
    """
    Text search for products (explicit POST endpoint)
    Delegates to existing GET /products with 'q' parameter
    """
    try:
        body = await request.json()
        query = body.get("query", "")
        filters = body.get("filters", {})
        
        # Call existing get_products function
        return await get_products(
            q=query,
            category=filters.get("category"),
            shop_id=filters.get("shop_id"),
            city=filters.get("city"),
            store_type=filters.get("store_type"),
            clothing_type=filters.get("clothing_type"),
            audience=filters.get("audience"),
            limit=filters.get("limit", 20),
            offset=filters.get("offset", 0)
        )
    except Exception as e:
        raise HTTPException(status_code=500, detail=str(e))


@router.get("/products/suggestions")
@limiter.limit("120/minute")
async def get_product_suggestions(
    request: Request,
    q: str = "",
    limit: int = 5,
):
    """
    High-performance typeahead suggestions via Meilisearch only.
    Returns a unique list of suggestion objects: {text, highlighted}.
    """
    query = (q or "").strip()
    if len(query) < 2:
        return {"success": True, "suggestions": []}

    safe_limit = max(1, min(limit, 10))
    suggestions = meilisearch_service.search_product_suggestions(query, limit=safe_limit)
    return {"success": True, "suggestions": suggestions}



@router.get("/products/{product_id}/similar")
@limiter.limit("30/minute")
async def get_similar_products(product_id: str, request: Request, limit: int = 5):
    try:
        doc_ref = db.collection("products").document(product_id)
        doc = doc_ref.get()
        
        if not doc.exists:
            raise HTTPException(status_code=404, detail="Product not found")
            
        data = doc.to_dict()
        embedding_list = data.get("vector_embedding")
        
        print(f"[SIMILAR] Product {product_id} - has embedding: {embedding_list is not None and len(embedding_list) > 0 if embedding_list else False}")
        
        if not embedding_list:
            print(f"[SIMILAR] No embedding — falling back to category-based search")
            # ── Category-based fallback ──────────────────────────────────────
            product_category = data.get("category") or data.get("category_ai", "").split("_")[0] or None
            product_shop_id  = data.get("shop_id", "")

            # Collect active store IDs in one pass
            active_sids = set()
            store_fb_map: dict = {}
            for s_doc in db.collection("stores").stream():
                s_data = s_doc.to_dict()
                if s_data.get("is_active", True) is not False:
                    active_sids.add(s_doc.id)
                    store_fb_map[s_doc.id] = {
                        "name": s_data.get("name_ar") or s_data.get("name", ""),
                        "logo": s_data.get("logoUrl") or s_data.get("logo_url") or s_data.get("logo", ""),
                    }

            fallback_products = []
            # Query by category if available; otherwise grab recent active products
            if product_category:
                fb_query = (
                    db.collection("products")
                    .where("category", "==", product_category)
                    .where("isActive", "==", True)
                    .limit(limit * 4)
                )
            else:
                fb_query = (
                    db.collection("products")
                    .where("isActive", "==", True)
                    .limit(limit * 4)
                )

            for fb_doc in fb_query.stream():
                if len(fallback_products) >= limit:
                    break
                if fb_doc.id == product_id:
                    continue
                fb_data = fb_doc.to_dict()
                if fb_data.get("shop_id") not in active_sids:
                    continue
                p_data = _serialize(_normalize_product({**fb_data, "id": fb_doc.id}))
                sid = fb_data.get("shop_id", "")
                if sid in store_fb_map:
                    p_data["store_name"] = store_fb_map[sid]["name"]
                    p_data["store_logo"] = store_fb_map[sid]["logo"]
                fallback_products.append(p_data)

            print(f"[SIMILAR] Fallback found {len(fallback_products)} category-based products")
            return {"success": True, "similar_products": fallback_products, "fallback": True}

        if not await ai_search.indexes_ready():
            print("[SIMILAR] AI indexes not ready yet...")

        query_vec = np.array(embedding_list, dtype="float32")
        norm = np.linalg.norm(query_vec)
        if norm > 0:
            query_vec = query_vec / norm
        
        # Get more results to account for filtering
        # Use product's category for better in-category similarity
        product_category = data.get("category_ai", "").split("_")[0] if data.get("category_ai") else data.get("category")
        print(f"[SIMILAR] Searching in category: {product_category}")
        similar_items = await ai_search.search_similar_async(query_vec, top_k=(limit * 3) + 1, min_score=0.1, category=product_category)
        print(f"[SIMILAR] FAISS returned {len(similar_items)} results")
        
        filtered_items = [item for item in similar_items if item["product_id"] != product_id]
        print(f"[SIMILAR] After removing self: {len(filtered_items)} results")
        
        # Single pass: fetch active store IDs + store info
        all_stores = db.collection("stores").stream()
        active_store_ids = set()
        store_info_s: dict = {}
        for s_doc in all_stores:
            s_data = s_doc.to_dict()
            if s_data.get("is_active", True) is not False:
                active_store_ids.add(s_doc.id)
                store_info_s[s_doc.id] = {
                    "name": s_data.get("name_ar") or s_data.get("name", ""),
                    "logo": s_data.get("logoUrl") or s_data.get("logo_url") or s_data.get("logo", ""),
                }
        print(f"[SIMILAR] Active stores: {len(active_store_ids)}")

        # Candidate IDs to fetch (limited to avoid over-fetching)
        candidate_ids = [item["product_id"] for item in filtered_items[: limit * 3]]

        # Batch-fetch all candidate product documents at once
        product_refs = [db.collection("products").document(pid) for pid in candidate_ids]
        fetched: dict = {}  # pid -> data
        for p_doc in db.get_all(product_refs):
            if p_doc.exists:
                fetched[p_doc.id] = p_doc.to_dict()

        similar_products: List[Dict[str, Any]] = []
        skipped_deleted: int = 0
        skipped_inactive: int = 0
        skipped_missing: int = 0
        for item in filtered_items:
            if len(similar_products) >= limit:
                break
            pid = item["product_id"]
            p_data = fetched.get(pid)
            if p_data is None:
                skipped_missing += 1
                continue
            # Skip products from deleted or inactive stores
            if p_data.get("shop_id") not in active_store_ids:
                skipped_deleted += 1
                continue
            # Skip inactive products
            if p_data.get("isActive") is False:
                skipped_inactive += 1
                continue
            product_data = _serialize(_normalize_product({**p_data, "id": pid}))
            similar_products.append(product_data)
        
        print(f"[SIMILAR] Final: {len(similar_products)} products (skipped: {skipped_deleted} deleted stores, {skipped_inactive} inactive, {skipped_missing} missing)")

        # Enrich with store info — pass already-built map to avoid extra Firestore call
        similar_products = _enrich_products_with_store_info(similar_products, store_info_s)

        return {"success": True, "similar_products": similar_products}

    except Exception as e:
        print(f"[ERROR] Similar products error: {e}")
        import traceback
        traceback.print_exc()
        raise HTTPException(status_code=500, detail=str(e))

@router.post("/products/add")
@limiter.limit("10/minute")
async def add_product(
    request: Request,
    background_tasks: BackgroundTasks,
    name_ar: str = Form(...),
    shop_id: str = Form(...),
    images: list[UploadFile] = File(...),
    price: Optional[float] = Form(None),
    category: str = Form(...),
    category_ai: Optional[str] = Form(None),  # Made optional - will auto-generate if missing
    clothing_type: Optional[str] = Form(None),
    description: Optional[str] = Form(None),
    quantity: Optional[str] = Form(None),
    sizes: Optional[str] = Form(None),
    colors: Optional[str] = Form(None),
    season: Optional[str] = Form(None),
    audience: Optional[str] = Form(None),
    perfume_volume: Optional[str] = Form(None),
    discount_percent: Optional[float] = Form(None),
    discount_start: Optional[str] = Form(None),
    discount_end: Optional[str] = Form(None),
    discount_note: Optional[str] = Form(None),
    authorization: Optional[str] = Header(None)
):
    try:
        from auth_middleware import get_current_user_optional
        user_uid = await get_current_user_optional(authorization=authorization)
        if not user_uid:
            raise HTTPException(status_code=401, detail="Authentication required")
            
        # ✅ Check subscription plan limits FIRST (before processing images)
        store_doc = db.collection("stores").document(shop_id).get()
        if not store_doc.exists:
            raise HTTPException(status_code=404, detail="Store not found")
        
        # ✅ Ownership check
        store_owner = store_doc.to_dict().get("owner_uid")
        if user_uid != store_owner:
            user_doc = db.collection("users").document(user_uid).get()
            is_admin = user_doc.exists and user_doc.to_dict().get("position") == "admin"
            if not is_admin:
                raise HTTPException(status_code=403, detail="ليس لديك صلاحية لإضافة منتجات لهذا المتجر")
        
        store_data = store_doc.to_dict()
        subscription_plan = store_data.get("package", "standard").lower()
        
        # Count existing products for this store
        existing_products = db.collection("products").where("shop_id", "==", shop_id).stream()
        product_count = sum(1 for _ in existing_products)
        
        # Define limits
        PLAN_LIMITS = {
            "standard": 15,
            "pro": 30,
            "premium": float('inf')  # Unlimited
        }
        
        limit = PLAN_LIMITS.get(subscription_plan, 15)  # Default to standard
        
        if product_count >= limit:
            plan_names = {
                "standard": "Standard",
                "pro": "Pro",
                "premium": "Premium"
            }
            raise HTTPException(
                status_code=403, 
                detail=f"لقد وصلت للحد الأقصى من المنتجات ({int(limit)}) لحزمة {plan_names.get(subscription_plan, 'Standard')}. يرجى الترقية للحزمة الأعلى."
            )
        
        # Now process images
        from services.images import image_processor
        if not isinstance(images, list): images = [images]
        
        # Read all images into memory for background processing
        image_data_list = []
        for img in images:
            content = await img.read()
            image_data_list.append(content)

        async def process_product_images(doc_id, image_data_list):
            try:
                uploaded_urls = []
                embedding_content = None
                thumbnail_url = None
                
                print(f"[BG] Starting image processing for product {doc_id} with {len(image_data_list)} images")

                for idx, content in enumerate(image_data_list):
                    is_main = (idx == 0)
                    result = await image_processor.process_and_upload(doc_id, content, is_main=is_main)
                    
                    uploaded_urls.append(result["url"])
                    
                    if is_main:
                        embedding_content = result["optimized_bytes"]
                        thumbnail_url = result["thumbnail_url"] # Capture thumbnail for main image

                # Update Firestore
                update_payload = {
                    "images": uploaded_urls,
                    "image_url": uploaded_urls[0] if uploaded_urls else "",
                    "thumbnail_url": thumbnail_url,
                    "processing_status": "completed"
                }
                
                # Generate AI Embedding using the OPTIMIZED main image
                if embedding_content:
                    try:
                        print(f"[BG] Generating AI embedding for {doc_id}...")
                        vec = await ai_search.generate_embedding(embedding_content)
                        vec = vec / np.linalg.norm(vec)
                        update_payload["vector_embedding"] = vec.tolist()

                        _cat_ai_raw = data.get("category_ai")
                        cat = str(_cat_ai_raw).split("_")[0] if _cat_ai_raw and isinstance(_cat_ai_raw, str) else str(data.get("category") or "")
                        await ai_search.add_to_index(doc_id, vec, cat, data.get("category_ai"))
                        print(f"[BG] Added {doc_id} to AI indexes")
                    except Exception as e:
                        print(f"[BG-ERROR] AI Embedding failed: {e}")

                db.collection("products").document(doc_id).update(update_payload)
                print(f"[BG] Completed processing for product {doc_id}")

            except Exception as e:
                print(f"[BG-ERROR] Processing failed for {doc_id}: {e}")
                db.collection("products").document(doc_id).update({"processing_error": str(e)})

        # Auto-generate category_ai if not provided (category_clothingType format)
        if not category_ai and clothing_type:
            category_ai = f"{category}_{clothing_type}"
        elif not category_ai:
            category_ai = category  # Fallback to just category
        
        # Generate unique product code
        product_code = generate_product_code()
        
        # ── Normalize category spelling ──────────────────────────────────
        CATEGORY_SPELLING_MAP = {
            "احذية":     "أحذية",
            "اكسسوارات": "إكسسوارات",
        }
        category = CATEGORY_SPELLING_MAP.get(category.strip(), category.strip())

        data = {
            "name": name_ar,  # Store canonical field for search consistency
            "name_ar": name_ar,
            "shop_id": shop_id,
            "category": category,
            "category_ai": category_ai,
            "product_code": product_code,
            "images": [],
            "image_url": "https://placehold.co/600x600?text=Processing...",
            "thumbnail_url": "",
            "created_at": firestore.SERVER_TIMESTAMP,
            "processing_status": "pending",
            # ── Always set these defaults explicitly ──────────────────
            "isActive": True,          # product is visible by default
            "is_new_arrival": True,     # mark new products as new arrivals
            "is_physical_store": False, # default to online store
            "views": 0,
        }
        
        if price is not None: data["price"] = price
        if clothing_type: data["clothing_type"] = clothing_type
        if description: data["description"] = description
        if quantity: data["quantity"] = quantity
        if sizes: data["sizes"] = sizes
        if colors: data["colors"] = colors
        if season: data["season"] = season
        # ── Validate & normalize audience ──────────────────────────────────
        VALID_AUDIENCES = {"women", "men", "kids", "unisex"}
        LEGACY_AUDIENCE_MAP = {
            "نسائي": "women",
            "رجالي": "men",
            "أطفال": "kids",
            "للجميع": "unisex",
        }
        if audience:
            normalized_audience = LEGACY_AUDIENCE_MAP.get(audience.strip(), audience.strip().lower())
            if normalized_audience not in VALID_AUDIENCES:
                raise HTTPException(
                    status_code=422,
                    detail=f"قيمة audience '‏{audience}' غير صحيحة. القيم المسموح بها: {list(VALID_AUDIENCES)}"
                )
            audience = normalized_audience  # Store canonical English value
            data["audience"] = audience
        if perfume_volume: data["perfume_volume"] = perfume_volume
        if discount_percent is not None: data["discount_percent"] = discount_percent
        if discount_start: data["discount_start"] = discount_start
        if discount_end: data["discount_end"] = discount_end
        if discount_note: data["discount_note"] = discount_note

        _, doc_ref = db.collection("products").add(data)
        
        # Invalidate product list caches
        delete_cache("products:list:*")
        
        # Index in Meilisearch
        meili_data = {**data}
        if 'store_data' in locals() and store_data:
            meili_data["city"] = (store_data.get("governorate") or "").lower()
            meili_data["store_type"] = store_data.get("store_type", "")
            meili_data["store_name"] = store_data.get("name_ar") or store_data.get("name", "")
        meilisearch_service.index_product(doc_ref.id, meili_data)
        
        background_tasks.add_task(process_product_images, doc_ref.id, image_data_list)

        return {"success": True, "productId": doc_ref.id, "product_code": product_code, "message": "Product created, optimizing images in background..."}

    except Exception as e:
        raise HTTPException(status_code=500, detail=str(e))

@router.put("/products/{product_id}")
@limiter.limit("10/minute")
async def update_product(product_id: str, request: Request, background_tasks: BackgroundTasks, authorization: Optional[str] = Header(None)):
    print(f"[DEBUG] update_product called for ID: {product_id}")
    try:
        from auth_middleware import get_current_user_optional
        user_uid = await get_current_user_optional(authorization=authorization)
        if not user_uid:
            raise HTTPException(status_code=401, detail="Authentication required")
            
        from services.images import image_processor
        product_ref = db.collection("products").document(product_id)
        product_doc = product_ref.get()
        if not product_doc.exists:
            print(f"[DEBUG] Product {product_id} not found")
            raise HTTPException(status_code=404, detail="Product not found")

        # ✅ Ownership check
        pdata = product_doc.to_dict()
        shop_id = pdata.get("shop_id")
        if shop_id:
            store_doc = db.collection("stores").document(shop_id).get()
            if store_doc.exists:
                store_owner = store_doc.to_dict().get("owner_uid")
                if user_uid != store_owner:
                    user_doc = db.collection("users").document(user_uid).get()
                    is_admin = user_doc.exists and user_doc.to_dict().get("position") == "admin"
                    if not is_admin:
                        raise HTTPException(status_code=403, detail="ليس لديك صلاحية لتعديل هذا المنتج")

        content_type = request.headers.get("content-type", "")
        print(f"[DEBUG] Content-Type: {content_type}")
        update_dict = {}
        images_to_upload = []

        if "application/json" in content_type:
            update_dict = await request.json()
            print(f"[DEBUG] JSON Body: {update_dict}")
        else:
            form = await request.form()
            print(f"[DEBUG] Form Data Keys: {list(form.keys())}")
            existing_image_urls = form.getlist("existing_images")  # ordered remote URLs kept by merchant

            for key, value in form.items():
                if key in ("images", "existing_images"): continue

                if key in ["price", "discount_percent"] and value:
                    try: update_dict[key] = float(value)
                    except: pass
                elif key == "isActive":
                    update_dict[key] = str(value).lower() == "true"  # type: ignore[assignment]
                elif key == "quantity":
                    if value and str(value).strip():
                        try: update_dict[key] = int(str(value))
                        except: update_dict[key] = 0
                    else:
                        update_dict[key] = None  # type: ignore[assignment]
                elif key == "category_ai" and value == "":
                    update_dict[key] = None  # type: ignore[assignment]
                elif value == "" and key in ["discount_start", "discount_end", "discount_note"]:
                    update_dict[key] = None  # type: ignore[assignment]
                else:
                    update_dict[key] = value
                    if key == "name_ar":
                        update_dict["name"] = value

            images = form.getlist("images")
            if images and isinstance(images[0], UploadFile):
                images_to_upload = images
                print(f"[DEBUG] Images to upload: {len(images_to_upload)}")

            # If the merchant sent an ordered list of existing URLs, store for later merge
            if existing_image_urls:
                update_dict["_existing_images"] = existing_image_urls

        print(f"[DEBUG] Final Update Dict: {update_dict}")

        if images_to_upload:
            # We process images fully in background to avoid timeout
            # But update_product usually expects faster feedback. 
            # For simplicity, we process "inline" BUT inside the request context loop 
            # or we could make it async. 
            # Given the requirement for background, we will delegate.
            
            image_data_list = []
            for img_file in images_to_upload:
                content = await img_file.read()
                if content: image_data_list.append(content)

            # Ordered existing URLs to prepend before newly uploaded ones
            prepend_urls = update_dict.pop("_existing_images", [])

            async def process_update_images(doc_id, image_data_list, prepend_urls):
                try:
                    uploaded_urls = []
                    embedding_content = None
                    thumbnail_url = None

                    print(f"[BG] Processing update images for {doc_id}...")

                    for idx, content in enumerate(image_data_list):
                        is_main = (idx == 0 and not prepend_urls)  # only main if no prepend
                        result = await image_processor.process_and_upload(doc_id, content, is_main=is_main)
                        uploaded_urls.append(result["url"])
                        if is_main:
                            embedding_content = result["optimized_bytes"]
                            thumbnail_url = result["thumbnail_url"]

                    # Final ordered image list: existing first (in their new order), new at end
                    final_images = [*prepend_urls, *uploaded_urls]
                    first_url = final_images[0] if final_images else ""

                    update_payload = {
                        "images": final_images,
                        "image_url": first_url,
                        "thumbnail_url": thumbnail_url or "",
                        "processing_status": "completed"
                    }

                    if embedding_content:
                        try:
                            vec = await ai_search.generate_embedding(embedding_content)
                            vec = vec / np.linalg.norm(vec)
                            update_payload["vector_embedding"] = vec.tolist()
                            await ai_search.add_to_index(doc_id, vec, "", None)
                        except Exception as e:
                            print(f"[BG-WARN] Embedding generation failed during update: {e}")

                    db.collection("products").document(doc_id).update(update_payload)
                    print(f"[BG] Update complete for {doc_id}, total images: {len(final_images)}")

                except Exception as e:
                    print(f"[BG-ERROR] Update processing failed: {e}")

            background_tasks.add_task(process_update_images, product_id, image_data_list, prepend_urls)

            # Immediate placeholder — don't overwrite images until BG task finishes
            update_dict["processing_status"] = "pending"

        # Handle JSON-only reorder (images list sent as JSON array)
        if "images" in update_dict and isinstance(update_dict["images"], list):
            reordered = update_dict["images"]
            if reordered:
                update_dict["image_url"] = reordered[0]
            # images key remains — will be written to Firestore below

        # If no new images were uploaded but the merchant sent an explicit list of
        # existing URLs to keep (e.g. they removed one), update Firestore directly.
        kept_existing = update_dict.pop("_existing_images", None)
        if not images_to_upload and kept_existing is not None:
            if kept_existing:
                update_dict["images"] = kept_existing
                update_dict["image_url"] = kept_existing[0]

        if update_dict:
            final_update = {k: v for k, v in update_dict.items() if v is not None or k.startswith("discount_")}
            if final_update:
                product_ref.update(final_update)
            
            # Sync AI Memory state (Safe Update)
            try:
                if "category" in final_update or "category_ai" in final_update:
                    # Fetch current if needed (to preserve existing value if not in update)
                    current_data = product_ref.get().to_dict()
                    final_cat = final_update.get("category") if final_update.get("category") else current_data.get("category")
                    final_cat_ai = final_update.get("category_ai") if final_update.get("category_ai") else current_data.get("category_ai")
                    
                    await ai_search.update_product_memory(product_id, final_cat, final_cat_ai)
            except Exception as e:
                print(f"[WARN] Failed to update AI memory: {e}")
            # Invalidate caches
            delete_cache(f"product:single:{product_id}")  # Single product cache
            delete_cache("products:list:*")  # All list caches
            
            # Re-index in Meilisearch
            updated_doc = product_ref.get().to_dict()
            if updated_doc:
                meili_data = {**updated_doc}
                sid = meili_data.get("shop_id")
                if sid:
                    s_doc = db.collection("stores").document(sid).get()
                    if s_doc.exists:
                        s_data = s_doc.to_dict()
                        meili_data["city"] = (s_data.get("governorate") or "").lower()
                        meili_data["store_type"] = s_data.get("store_type", "")
                        meili_data["store_name"] = s_data.get("name_ar") or s_data.get("name", "")
                meilisearch_service.index_product(product_id, meili_data)
            
            # Sync AI Memory state
            if "category" in final_update or "category_ai" in final_update:
                await ai_search.update_product_memory(
                    product_id,
                    final_update.get("category"),
                    final_update.get("category_ai")
                )
            
        return {"success": True, "message": "Product updated, images processing in background"}

    except Exception as e:
        import traceback
        traceback.print_exc()
        raise HTTPException(status_code=500, detail=str(e))

@router.delete("/products/{product_id}")
@limiter.limit("10/minute")
async def delete_product(product_id: str, request: Request, user_id: Optional[str] = Depends(get_current_user_optional)):
    try:
        print(f"[DELETE PRODUCT] Attempting to delete product: {product_id}")
        
        # Verify product exists first
        product_ref = db.collection("products").document(product_id)
        product_doc = product_ref.get()
        
        if not product_doc.exists:
            print(f"[DELETE PRODUCT] ❌ Product {product_id} not found!")
            raise HTTPException(status_code=404, detail="المنتج غير موجود")
        
        product_data = product_doc.to_dict()
        print(f"[DELETE PRODUCT] Found product: {product_data.get('name_ar', 'N/A')} (shop: {product_data.get('shop_id', 'N/A')})")
        
        # ✅ Verify ownership: user must own the store or be admin
        if user_id:
            shop_id = product_data.get("shop_id", "")
            # Check if user is the store owner
            user_doc = db.collection("users").document(user_id).get()
            is_admin = False
            is_owner = (user_id == shop_id)
            if user_doc.exists:
                user_data = user_doc.to_dict()
                is_admin = user_data.get("position") == "admin" or user_data.get("role") == "admin"
                is_owner = is_owner or (user_data.get("store_id") == shop_id)
            
            if not is_owner and not is_admin:
                print(f"[DELETE PRODUCT] ❌ User {user_id} not authorized to delete product from shop {shop_id}")
                raise HTTPException(status_code=403, detail="ليس لديك صلاحية حذف هذا المنتج")
        
        # Delete from Firestore
        product_ref.delete()
        print(f"[DELETE PRODUCT] ✅ Deleted from Firestore: {product_id}")
        
        # Verify deletion
        verify = db.collection("products").document(product_id).get()
        if verify.exists:
            print(f"[DELETE PRODUCT] ⚠️ WARNING: Product still exists after delete!")
        else:
            print(f"[DELETE PRODUCT] ✅ Verified: Product {product_id} is gone from Firestore")
        
        # Invalidate caches
        delete_cache(f"product:single:{product_id}")
        delete_cache("products:list:*")
        
        # Remove from Meilisearch
        meilisearch_service.remove_product(product_id)
        
        # Refresh AI index (don't let this block the delete)
        try:
            await ai_search.load_ai_models(force_refresh=True)
            await ai_search.save_partitioned_indexes()
        except Exception as ai_err:
            print(f"[DELETE PRODUCT] ⚠️ AI index refresh failed (non-critical): {ai_err}")
        
        return {"success": True, "message": "تم الحذف"}
    except HTTPException:
        raise
    except Exception as e:
        print(f"[DELETE PRODUCT] ❌ Error: {e}")
        import traceback
        traceback.print_exc()
        raise HTTPException(status_code=500, detail=str(e))

@router.post("/search/visual")
@limiter.limit("20/minute")
async def search_visual(
    request: Request,
    file: UploadFile = File(...), 
    limit: int = 20, 
    min_score: float = 0.15,
    city: Optional[str] = None,
    category: Optional[str] = None,
    shop_id: Optional[str] = None
):
    try:
        if not await ai_search.is_loaded():
            await ai_search.load_ai_models()

        # 1. Pre-filter store IDs if city is provided
        store_ids_pool = None
        if city:
            store_q = db.collection("stores").where(filter=FieldFilter("governorate", "==", city.lower()))
            store_ids_pool = {d.id for d in store_q.stream()}
            if not store_ids_pool:
                return {"success": True, "results": [], "message": "لا يوجد متاجر في هذه المدينة"}

        print(f"[SEARCH] Processing visual search request...")
        content = await file.read()
        
        # 1. Image Preprocessing (Skip cropping as per user request "no generation")
        search_blob = content
        is_cropped = False
        
        # 2. Embedding Generation
        query_vec = await ai_search.generate_embedding(search_blob)
        
        # 3. Determine Search Category
        # Priority 1: Zero-Shot Classification (Most Accurate for "Type" e.g. T-Shirt vs Hoodie)
        detected_category, confidence = await ai_search.classify_image(search_blob)
        print(f"[AI] Zero-Shot Detection: {detected_category} ({confidence:.2f})")
        
        search_cat = None
        best_score = 0
        top_item_category = None
        
        if category:
            search_cat = category
            print(f"[AI] Using user-provided category: {search_cat}")
            
        elif detected_category:
            # Prefer the classifier's result as it's less prone to "visual texture" bias
            search_cat = detected_category
            best_score = confidence
            print(f"[AI] Using Zero-Shot Category: {search_cat}")
            
        else:
            # Priority 2: Nearest Neighbor (Fallback if classifier is unsure)
            print("[AI] Zero-Shot unsure, trying Nearest Neighbor...")
            top_similar_items = await ai_search.search_similar_async(query_vec, top_k=1, min_score=0.1)

            if top_similar_items:
                top_item = top_similar_items[0]
                best_score = top_item["score"]
                top_item_id = top_item["product_id"]
                
                # CRITICAL: Read category_ai DIRECTLY from Firestore for accuracy
                top_product_doc = db.collection("products").document(top_item_id).get()
                if top_product_doc.exists:
                    top_data = top_product_doc.to_dict()
                    search_cat = top_data.get("category_ai")
                    top_item_category = search_cat
                    print(f"[AI] Fallback to Top Match: {top_item_id} | category_ai: '{search_cat}' | score: {best_score:.2f}")

        # 4. Search products from Firebase — query by `category`, filter by synthesized `category_ai`
        # NOTE: Old products don't have `category_ai` in Firestore — it's only generated in memory
        results = []
        
        # Pre-fetch ACTIVE store IDs + store info (for filtering)
        all_stores_q = db.collection("stores").stream()
        active_store_ids = set()
        store_info_map = {}  # store_id -> {governorate, store_type}
        for s_doc in all_stores_q:
            s_data = s_doc.to_dict()
            if s_data.get("is_active", True) is not False:
                active_store_ids.add(s_doc.id)
                store_info_map[s_doc.id] = {
                    "governorate": s_data.get("governorate", ""),
                    "store_type": s_data.get("store_type", "physical"),
                    "store_name": s_data.get("name_ar", s_data.get("name", "")),
                }
        
        # Normalize query vector
        q_vec = query_vec.flatten().astype("float32")
        q_norm = np.linalg.norm(q_vec)
        if q_norm > 0:
            q_vec = q_vec / q_norm
        
        if search_cat:
            print(f"[AI-V2] === NEW SEARCH === target='{search_cat}'")
            
            # Arabic normalization: أ/إ/آ → ا, ة → ه, ى → ي
            def norm_ar(text):
                if not text: return ""
                text = text.replace("أ", "ا").replace("إ", "ا").replace("آ", "ا")
                text = text.replace("ة", "ه").replace("ى", "ي")
                return text.strip()
            
            search_cat_norm = norm_ar(search_cat)
            # Extract parent category (e.g. "عطور" from "عطور_نسائي")
            _sc = str(search_cat) if search_cat else ""
            search_parent = norm_ar(_sc.split("_")[0]) if "_" in _sc else search_cat_norm
            
            # Fetch ALL products
            product_docs = list(db.collection("products").stream())
            print(f"[AI-V2] Total products in DB: {len(product_docs)}")
            
            exact_matches = []
            parent_matches = []
            
            for doc in product_docs:
                pdata = doc.to_dict()
                if pdata.get("isActive") is False: continue
                if pdata.get("shop_id") not in active_store_ids: continue
                if shop_id and pdata.get("shop_id") != shop_id: continue
                if store_ids_pool is not None and pdata.get("shop_id") not in store_ids_pool: continue
                
                # Synthesize category_ai if not stored
                product_cat_ai = pdata.get("category_ai")
                if not product_cat_ai:
                    pcat = pdata.get("category", "")
                    ptype = pdata.get("clothing_type", "")
                    product_cat_ai = f"{pcat}_{ptype}" if ptype else pcat
                
                # Normalize
                product_cat_ai_norm = norm_ar(product_cat_ai)
                product_parent = norm_ar(product_cat_ai.split("_")[0]) if "_" in product_cat_ai else product_cat_ai_norm
                
                # Compute cosine similarity if product has embedding
                product_vec = pdata.get("vector_embedding")
                if product_vec and isinstance(product_vec, list):
                    p_vec = np.array(product_vec, dtype="float32")
                    p_norm = np.linalg.norm(p_vec)
                    if p_norm > 0:
                        p_vec = p_vec / p_norm
                        raw_score = float(np.dot(q_vec, p_vec))
                    else:
                        raw_score = 0.5
                else:
                    raw_score = 0.5
                
                similarity = float(max(0.0, min(1.0, raw_score)))
                
                product_data = _serialize(_normalize_product({**pdata, "id": doc.id}))
                product_data["similarity_score"] = float(round(similarity, 4))
                product_data["match_percentage"] = int(similarity * 100)
                
                # Attach store info for client-side filtering
                sid = pdata.get("shop_id", "")
                s_info = store_info_map.get(sid, {})
                product_data["store_governorate"] = s_info.get("governorate", "")
                product_data["store_type"] = s_info.get("store_type", "physical")
                product_data["store_name"] = s_info.get("store_name", "")
                
                # Check for exact or parent match
                if product_cat_ai_norm == search_cat_norm:
                    product_data["match_quality"] = "exact_category"
                    exact_matches.append(product_data)
                elif product_parent == search_parent:
                    product_data["match_quality"] = "parent_category"
                    parent_matches.append(product_data)
            
            # Use exact matches if available, otherwise fall back to parent category
            if exact_matches:
                results = exact_matches
                print(f"[AI] ✅ Found {len(results)} exact category matches (category_ai='{search_cat}')")
            elif parent_matches:
                results = parent_matches
                print(f"[AI] ✅ Found {len(results)} parent category matches (parent='{search_parent}' from '{search_cat}')")
            else:
                print(f"[AI] ⚠️ No matches for category '{search_cat}' or parent '{search_parent}'")
        
        # ═══════════════════════════════════════════════════════════════
        # FALLBACK: If category match returned 0 results, use pure FAISS
        # similarity search across ALL products regardless of category
        # ═══════════════════════════════════════════════════════════════
        if not results:
            print(f"[AI-FALLBACK] Category match returned 0 results, falling back to pure FAISS similarity...")
            
            # Search FAISS across all indexes (global)
            similar_items = await ai_search.search_similar_async(q_vec, top_k=limit * 3, min_score=0.1)
            print(f"[AI-FALLBACK] FAISS returned {len(similar_items)} candidates")
            
            for item in similar_items:
                if len(results) >= limit:
                    break
                
                pid = item.get("product_id")
                if not pid:
                    print(f"[AI-FALLBACK] Skipping candidate with None product_id (score={item.get('score')})")
                    continue
                    
                p_doc = db.collection("products").document(pid).get()
                if not p_doc.exists:
                    print(f"[AI-FALLBACK] Product {pid} not found in Firestore")
                    continue
                    
                p_data = p_doc.to_dict()
                
                # Skip inactive products/stores
                if p_data.get("isActive") is False:
                    print(f"[AI-FALLBACK] Skipping {pid}: inactive product")
                    continue
                if p_data.get("shop_id") not in active_store_ids:
                    print(f"[AI-FALLBACK] Skipping {pid}: shop_id={p_data.get('shop_id')} not in active stores ({len(active_store_ids)} active)")
                    continue
                if shop_id and p_data.get("shop_id") != shop_id:
                    continue
                if store_ids_pool is not None and p_data.get("shop_id") not in store_ids_pool:
                    continue
                
                similarity = float(max(0.0, min(1.0, float(item["score"]))))
                product_data = _serialize(_normalize_product({**p_data, "id": p_doc.id}))
                product_data["similarity_score"] = float(round(similarity, 4))
                product_data["match_percentage"] = int(similarity * 100)
                product_data["match_quality"] = "similarity_fallback"
                # Attach store info
                fb_sid = p_data.get("shop_id", "")
                fb_s_info = store_info_map.get(fb_sid, {})
                product_data["store_governorate"] = fb_s_info.get("governorate", "")
                product_data["store_type"] = fb_s_info.get("store_type", "physical")
                product_data["store_name"] = fb_s_info.get("store_name", "")
                results.append(product_data)
                print(f"[AI-FALLBACK] ✅ Added {pid} (score={similarity:.4f})")
            
            print(f"[AI-FALLBACK] Found {len(results)} results via FAISS fallback")
        
        # ═══════════════════════════════════════════════════════════════
        # LAST RESORT: If FAISS also failed, do brute-force vector search 
        # directly from Firestore embeddings
        # ═══════════════════════════════════════════════════════════════
        if not results:
            print(f"[AI-LAST-RESORT] FAISS fallback also failed, trying brute-force Firestore vector search...")
            
            all_products = list(db.collection("products").stream())
            scored_products = []
            
            for doc in all_products:
                p_data = doc.to_dict()
                if p_data.get("isActive") is False:
                    continue
                if p_data.get("shop_id") not in active_store_ids:
                    continue
                if shop_id and p_data.get("shop_id") != shop_id:
                    continue
                if store_ids_pool is not None and p_data.get("shop_id") not in store_ids_pool:
                    continue
                
                product_vec = p_data.get("vector_embedding")
                if product_vec and isinstance(product_vec, list):
                    p_vec = np.array(product_vec, dtype="float32")
                    p_norm = np.linalg.norm(p_vec)
                    if p_norm > 0:
                        p_vec = p_vec / p_norm
                        sim_score = float(np.dot(q_vec, p_vec))
                    else:
                        sim_score = 0.0
                else:
                    sim_score = 0.0
                
                if sim_score > 0.1:
                    scored_products.append((doc, p_data, sim_score))
            
            # Sort by similarity
            scored_products.sort(key=lambda x: x[2], reverse=True)
            
            for doc, p_data, sim_score in list(scored_products)[:limit]:
                sim_score = float(sim_score)
                product_data = _serialize(_normalize_product({**p_data, "id": doc.id}))
                product_data["similarity_score"] = float(round(sim_score, 4))
                product_data["match_percentage"] = int(sim_score * 100)
                product_data["match_quality"] = "brute_force"
                # Attach store info
                bf_sid = p_data.get("shop_id", "")
                bf_s_info = store_info_map.get(bf_sid, {})
                product_data["store_governorate"] = bf_s_info.get("governorate", "")
                product_data["store_type"] = bf_s_info.get("store_type", "physical")
                product_data["store_name"] = bf_s_info.get("store_name", "")
                results.append(product_data)
            
            print(f"[AI-LAST-RESORT] Found {len(results)} results via brute-force")

        # Sort by similarity score (best first)
        results.sort(key=lambda x: x["similarity_score"], reverse=True)
        
        # Limit
        if len(results) > limit:
            results = results[:limit]

        search_method = "category_match" if any(r.get("match_quality") == "exact_category" for r in results) else "similarity_fallback"
        print(f"[AI] Returning {len(results)} results via {search_method} (top score: {results[0]['similarity_score'] if results else 0})")
        
        return {
            
            "success": True,
            "results": results,
            "count": len(results),
            "ai_metadata": {
                "detected_category": detected_category,
                "confidence": confidence,
                "searched_index": search_cat,
                "nearest_neighbor_cat": top_item_category,
                "object_cropped": is_cropped,
                "search_method": search_method
            },
            "debug": {
                "total_indexed": await ai_search.get_total_indexed(),
                "best_score": best_score
            }
        }
    except Exception as e:
        print(f"[ERROR] Search error: {e}")
        import traceback
        traceback.print_exc()
        raise HTTPException(status_code=500, detail=str(e))

@router.post("/search/detect")
async def search_detect(file: UploadFile = File(...)):
    """Detect items in image and return crop candidates as base64"""
    try:
        content = await file.read()
        crops = await ai_search.detect_and_crop(content)
        for crop in crops:
            crop["image_base64"] = base64.b64encode(crop["image_bytes"]).decode("utf-8")
            del crop["image_bytes"]
        return {"success": True, "detections": crops}
    except Exception as e:
        print(f"[ERROR] Detection error: {e}")
        raise HTTPException(status_code=500, detail=str(e))


@router.post("/search/outfit")
@limiter.limit("10/minute")
async def search_outfit(request: Request, file: UploadFile = File(...)):
    """
    Full outfit pipeline — single request, grouped results.
    1. YOLOv8 detects all items (shirt, pants, shoes…)
    2. Each crop → CLIP embedding + classification in parallel
    3. Returns: [{label, category, confidence, results: [products]}, ...]

    For each group, products are fetched from Firestore and enriched with store info.
    """
    try:
        content = await file.read()
        groups  = await ai_search.outfit_search(content)

        # Pre-fetch active store IDs + info
        active_store_ids: set = set()
        store_info_map: dict  = {}
        for s_doc in db.collection("stores").stream():
            s_data = s_doc.to_dict()
            if s_data.get("is_active", True) is not False:
                active_store_ids.add(s_doc.id)
                store_info_map[s_doc.id] = {
                    "store_name": s_data.get("name_ar", s_data.get("name", "")),
                    "store_logo": s_data.get("logoUrl") or s_data.get("logo_url") or s_data.get("logo", ""),
                }

        enriched_groups = []
        for group in groups:
            raw_hits = group.get("results", [])
            products = []
            for hit in raw_hits[:12]:
                pid  = hit.get("product_id")
                if not pid:
                    continue
                p_doc = db.collection("products").document(pid).get()
                if not p_doc.exists:
                    continue
                p_data = p_doc.to_dict()
                if p_data.get("isActive") is False:
                    continue
                shop_id = p_data.get("shop_id")
                if shop_id not in active_store_ids:
                    continue
                p_serialized = _serialize(_normalize_product({**p_data, "id": pid}))
                if shop_id in store_info_map:
                    p_serialized.update(store_info_map[shop_id])  # type: ignore[arg-type]
                p_serialized["_score"]   = hit["score"]
                p_serialized["_quality"] = hit["quality"]
                products.append(p_serialized)

            enriched_groups.append({
                "label":      group["label"],
                "category":   group.get("category"),
                "confidence": group.get("confidence"),
                "products":   products,
            })

        return {
            "success": True,
            "groups":  enriched_groups,
            "total_groups": len(enriched_groups),
        }
    except Exception as e:
        print(f"[ERROR] Outfit search error: {e}")
        import traceback; traceback.print_exc()
        raise HTTPException(status_code=500, detail=str(e))


@router.post("/admin/ai-backfill")
async def admin_ai_backfill(request: Request, batch_size: int = 20):
    """
    Admin endpoint: generate vector_embedding for products that are missing one.
    Fetches each product's image from Cloudinary, runs CLIP, updates Firestore.
    """
    try:
        # Light auth check — require Authorization header
        auth_header = request.headers.get("Authorization", "")
        if not auth_header.startswith("Bearer "):
            raise HTTPException(status_code=401, detail="Unauthorized")

        stats = await ai_search.backfill_missing_embeddings(batch_size=batch_size)
        return {"success": True, **stats}
    except HTTPException:
        raise
    except Exception as e:
        raise HTTPException(status_code=500, detail=str(e))


@router.get("/products/{product_id}/complete-the-look")
async def complete_the_look(product_id: str, limit: int = 4):
    """Recommend items that go well with the given product"""
    try:
        # 1. Get current product
        doc_ref = db.collection("products").document(product_id).get()
        if not doc_ref.exists:
            raise HTTPException(status_code=404, detail="Product not found")
        
        p_data = doc_ref.to_dict()
        category = p_data.get("category", "")
        embedding = p_data.get("vector_embedding")
        
        if not embedding:
            return {"success": True, "recommendations": []}
            
        # 2. Define complementary categories
        COMPLEMENTARY = {
            'ملابس': ['أحذية', 'اكسسوارات', 'برفانات'],
            'أحذية': ['ملابس', 'جوارب'],
            'برفانات': ['اكسسوارات', 'ملابس'],
            'اكسسوارات': ['ملابس', 'برفانات']
        }
        
        target_cats = COMPLEMENTARY.get(category, [])
        if not target_cats:
            # Fallback to search similar if no mapping
            similar = await get_similar_products(product_id, limit=limit)
            return similar

        # 3. Search many similar items from FAISS
        query_vec = np.array(embedding, dtype="float32")
        # Normalize
        norm = np.linalg.norm(query_vec)
        if norm > 0: query_vec = query_vec / norm
        
        # Get top 100 to filter by category
        similar_items = await ai_search.search_similar_async(query_vec, top_k=60, min_score=0.1)
        
        recommendations = []
        for item in similar_items:
            if item["product_id"] == product_id:
                continue
                
            p_doc = db.collection("products").document(item["product_id"]).get()
            if p_doc.exists:
                p_item = p_doc.to_dict()
                # Check if it's in a complementary category
                if p_item.get("category") in target_cats:
                    rec_data = _serialize(_normalize_product({**p_item, "id": item["product_id"]}))
                    recommendations.append(rec_data)
                    
            if len(recommendations) >= limit:
                break
                
        return {"success": True, "recommendations": recommendations}

    except Exception as e:
        print(f"[ERROR] Complete the look error: {e}")
        raise HTTPException(status_code=500, detail=str(e))


# ── Notify Me (out-of-stock subscriptions) ────────────────────────────────────

@router.post("/products/{product_id}/notify-me")
@limiter.limit("20/minute")
async def subscribe_notify_me(
    product_id: str,
    request: Request,
    user_id: str = Depends(require_authenticated),
):
    """Subscribe the user to be notified when this product comes back in stock."""
    product_doc = db.collection("products").document(product_id).get()
    if not product_doc.exists:
        raise HTTPException(status_code=404, detail="Product not found")

    sub_ref = (
        db.collection("notify_me")
        .document(product_id)
        .collection("subscribers")
        .document(user_id)
    )
    sub_ref.set({
        "user_id": user_id,
        "product_id": product_id,
        "subscribed_at": datetime.utcnow().isoformat(),
    })
    return {"success": True, "subscribed": True}


@router.delete("/products/{product_id}/notify-me")
@limiter.limit("20/minute")
async def unsubscribe_notify_me(
    product_id: str,
    request: Request,
    user_id: str = Depends(require_authenticated),
):
    """Unsubscribe the user from restock notifications for this product."""
    (
        db.collection("notify_me")
        .document(product_id)
        .collection("subscribers")
        .document(user_id)
        .delete()
    )
    return {"success": True, "subscribed": False}


@router.get("/products/{product_id}/notify-me/status")
@limiter.limit("30/minute")
async def notify_me_status(
    product_id: str,
    request: Request,
    user_id: str = Depends(require_authenticated),
):
    """Check whether the current user is subscribed for restock notifications."""
    sub_ref = (
        db.collection("notify_me")
        .document(product_id)
        .collection("subscribers")
        .document(user_id)
    )
    return {"subscribed": sub_ref.get().exists}


# ═══════════════════════════════════════════════════════════════
# F13: INVENTORY MANAGEMENT
# ═══════════════════════════════════════════════════════════════

from pydantic import BaseModel as _BaseModel

class InventoryUpdateRequest(_BaseModel):
    quantity: int
    action: str = "set"          # "set" | "add" | "subtract"
    track_inventory: bool = True  # if False, stock is considered unlimited


@router.put("/products/{product_id}/inventory")
@limiter.limit("30/minute")
async def update_product_inventory(
    product_id: str,
    payload: InventoryUpdateRequest,
    request: Request,
    user_id: str = Depends(require_authenticated),
):
    """Update stock count for a product (merchant only)."""
    try:
        product_ref = db.collection("products").document(product_id)
        product_doc = product_ref.get()
        if not product_doc.exists:
            raise HTTPException(status_code=404, detail="Product not found")

        pdata = product_doc.to_dict()

        # Ownership: same rules as add_product + optional store email match (merchant_stats).
        store_id = pdata.get("shop_id") or pdata.get("store_id")
        if store_id:
            store_doc = db.collection("stores").document(store_id).get()
            if not store_doc.exists:
                raise HTTPException(status_code=404, detail="Store not found")
            sd = store_doc.to_dict()
            store_owner = sd.get("owner_uid") or sd.get("owner_id")
            if user_id != store_owner:
                user_doc = db.collection("users").document(user_id).get()
                udata = user_doc.to_dict() if user_doc.exists else {}
                is_admin = udata.get("position") == "admin"
                if not is_admin:
                    se = (sd.get("email") or "").strip().lower()
                    ue = (udata.get("email") or "").strip().lower()
                    if not (se and ue and se == ue):
                        raise HTTPException(
                            status_code=403,
                            detail="ليس لديك صلاحية لتعديل مخزون هذا المنتج",
                        )

        current_stock = int(pdata.get("stock_count", 0))

        if payload.action == "set":
            new_stock = max(0, payload.quantity)
        elif payload.action == "add":
            new_stock = current_stock + abs(payload.quantity)
        elif payload.action == "subtract":
            new_stock = max(0, current_stock - abs(payload.quantity))
        else:
            raise HTTPException(status_code=400, detail="Invalid action")

        update_data = {
            "stock_count": new_stock,
            "in_stock": new_stock > 0,
            "track_inventory": payload.track_inventory,
            "updated_at": firestore.SERVER_TIMESTAMP,
        }
        product_ref.update(update_data)

        # Invalidate cache
        await delete_cache(f"product:{product_id}")

        return {
            "success": True,
            "product_id": product_id,
            "previous_stock": current_stock,
            "new_stock": new_stock,
        }

    except HTTPException:
        raise
    except Exception as e:
        print(f"[INVENTORY] Error updating inventory: {e}")
        raise HTTPException(status_code=500, detail=str(e))


@router.get("/products/low-stock")
@limiter.limit("30/minute")
async def get_low_stock_products(
    request: Request,
    store_id: str,
    threshold: int = 5,
    user_id: str = Depends(require_authenticated),
):
    """Get products with stock at or below threshold for a store (merchant only)."""
    try:
        products_query = (
            db.collection("products")
            .where("shop_id", "==", store_id)
            .where("track_inventory", "==", True)
            .get()
        )

        results = []
        for p in products_query:
            pdata = _serialize(p.to_dict())
            stock = int(pdata.get("stock_count", 0))
            if stock <= threshold:
                pdata["id"] = p.id
                _normalize_product(pdata)
                results.append(pdata)

        # Sort by stock ascending (most critical first)
        results.sort(key=lambda x: x.get("stock_count", 0))

        return {"success": True, "products": results, "threshold": threshold}

    except Exception as e:
        print(f"[INVENTORY] Error fetching low stock: {e}")
        raise HTTPException(status_code=500, detail=str(e))
