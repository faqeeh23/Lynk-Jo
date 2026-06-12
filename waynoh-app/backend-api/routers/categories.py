# backend-api/routers/categories.py
# Public endpoints for Categories

from fastapi import APIRouter, HTTPException
from typing import List
from models.category import Category
from services.firebase import db
from services.redis_cache import get_cached, set_cached

router = APIRouter(
    prefix="/categories",
    tags=["Categories"]
)

CACHE_TTL = 7200  # 2 hours


@router.get("/main", response_model=List[Category])
async def get_main_categories():
    """
    Get top-level (main) categories — those with no parent_id.
    Used by the Flutter top horizontal tab bar.
    Cached for 2 hours.
    """
    cache_key = "categories:main"
    cached = get_cached(cache_key)
    if cached:
        return cached

    try:
        from google.cloud.firestore import Query
        # Main categories: active and no parent (parent_id empty/missing)
        query = (
            db.collection('categories')
            .where('is_active', '==', True)
            .where('parent_id', '==', None)
            .order_by('order', direction=Query.ASCENDING)
        )
        docs = query.stream()
        categories = []
        for doc in docs:
            data = doc.to_dict()
            data['id'] = doc.id
            # Skip subcategories that accidentally have parent_id=''
            if data.get('parent_id'):
                continue
            categories.append(Category(**data))

        # Fallback: if Firestore has no parent_id field, return all top-level ones
        if not categories:
            query2 = (
                db.collection('categories')
                .where('is_active', '==', True)
                .where('level', '==', 1)
                .order_by('order', direction=Query.ASCENDING)
            )
            docs2 = query2.stream()
            for doc in docs2:
                data = doc.to_dict()
                data['id'] = doc.id
                categories.append(Category(**data))

        set_cached(cache_key, [cat.model_dump() for cat in categories], CACHE_TTL)
        return categories

    except Exception as e:
        raise HTTPException(status_code=500, detail=f"Failed to fetch main categories: {str(e)}")


@router.get("/{category_id}/sub", response_model=List[Category])
async def get_sub_categories(category_id: str):
    """
    Get subcategories for a given parent category ID.
    Used by the Flutter subcategory circles grid.
    Cached per parent ID for 2 hours.
    """
    cache_key = f"categories:sub:{category_id}"
    cached = get_cached(cache_key)
    if cached:
        return cached

    try:
        from google.cloud.firestore import Query
        query = (
            db.collection('categories')
            .where('is_active', '==', True)
            .where('parent_id', '==', category_id)
            .order_by('order', direction=Query.ASCENDING)
        )
        docs = query.stream()
        categories = []
        for doc in docs:
            data = doc.to_dict()
            data['id'] = doc.id
            categories.append(Category(**data))

        set_cached(cache_key, [cat.model_dump() for cat in categories], CACHE_TTL)
        return categories

    except Exception as e:
        raise HTTPException(status_code=500, detail=f"Failed to fetch subcategories: {str(e)}")


@router.get("", response_model=List[Category])
async def get_active_categories():
    """
    Get all active categories for public display.
    Cached for 2 hours.
    """
    cache_key = "categories:active"
    cached = get_cached(cache_key)
    if cached:
        return cached

    try:
        from google.cloud.firestore import Query
        query = (
            db.collection('categories')
            .where('is_active', '==', True)
            .order_by('priority_score', direction=Query.DESCENDING)
            .order_by('order', direction=Query.ASCENDING)
        )
        docs = query.stream()
        categories = []
        for doc in docs:
            data = doc.to_dict()
            data['id'] = doc.id
            categories.append(Category(**data))

        set_cached(cache_key, [cat.model_dump() for cat in categories], CACHE_TTL)
        return categories

    except Exception as e:
        raise HTTPException(status_code=500, detail=f"Failed to fetch categories: {str(e)}")


@router.get("/{category_id}", response_model=Category)
async def get_category_by_id(category_id: str):
    """Get a single category by ID"""
    try:
        doc = db.collection('categories').document(category_id).get()
        if not doc.exists:
            raise HTTPException(status_code=404, detail="Category not found")
        data = doc.to_dict()
        if not data.get('is_active', False):
            raise HTTPException(status_code=404, detail="Category not found")
        data['id'] = doc.id
        return Category(**data)
    except HTTPException:
        raise
    except Exception as e:
        raise HTTPException(status_code=500, detail=f"Failed to fetch category: {str(e)}")


@router.get("/store-types", tags=["Categories"])
async def get_store_categories():
    """
    Public endpoint: get active store categories for the store registration form.
    Falls back to default list if Firestore collection is empty.
    """
    cache_key = "store_categories:active"
    cached = get_cached(cache_key)
    if cached:
        return cached

    try:
        docs = db.collection("store_categories").where("is_active", "==", True).order_by("order").stream()
        result = []
        for doc in docs:
            data = doc.to_dict()
            result.append({"id": doc.id, "name_ar": data.get("name_ar", "")})

        if not result:
            result = [
                {"id": "ملابس",            "name_ar": "الملابس"},
                {"id": "عطور",             "name_ar": "العطور"},
                {"id": "مستلزمات التجميل", "name_ar": "مستلزمات التجميل"},
                {"id": "هدايا",            "name_ar": "الهدايا"},
                {"id": "حقائب",            "name_ar": "الحقائب"},
                {"id": "أحذية",            "name_ar": "الأحذية"},
            ]

        set_cached(cache_key, result, 3600)
        return result

    except Exception as e:
        return [
            {"id": "ملابس",            "name_ar": "الملابس"},
            {"id": "عطور",             "name_ar": "العطور"},
            {"id": "مستلزمات التجميل", "name_ar": "مستلزمات التجميل"},
            {"id": "هدايا",            "name_ar": "الهدايا"},
            {"id": "حقائب",            "name_ar": "الحقائب"},
            {"id": "أحذية",            "name_ar": "الأحذية"},
        ]

