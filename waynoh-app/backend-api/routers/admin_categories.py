# backend-api/routers/admin_categories.py
# Admin endpoints for Categories Management

from fastapi import APIRouter, HTTPException, Depends, File, UploadFile
from typing import List, Optional
from datetime import datetime
import uuid
from pydantic import BaseModel, Field

from models.category import Category, CategoryCreate, CategoryUpdate
from services.firebase import db, bucket as storage_bucket
from auth_middleware import verify_admin_user

# ═══════════════════════════════════════════════════════════════════════
# STORE CATEGORIES — Simple string-based categories for stores
# ═══════════════════════════════════════════════════════════════════════

class StoreCategory(BaseModel):
    id: Optional[str] = None
    name_ar: str = Field(..., min_length=2, max_length=50)
    is_active: bool = True
    order: int = Field(default=0, ge=0)

class StoreCategoryCreate(BaseModel):
    name_ar: str = Field(..., min_length=2, max_length=50)
    is_active: bool = True
    order: int = Field(default=0, ge=0)

class StoreCategoryUpdate(BaseModel):
    name_ar: Optional[str] = Field(None, min_length=2, max_length=50)
    is_active: Optional[bool] = None
    order: Optional[int] = Field(None, ge=0)

store_categories_router = APIRouter(
    prefix="/admin/store-categories",
    tags=["Admin - Store Categories"],
    dependencies=[Depends(verify_admin_user)]
)

STORE_CATEGORIES_COLLECTION = "store_categories"

@store_categories_router.get("", response_model=List[StoreCategory])
async def get_store_categories(current_user: dict = Depends(verify_admin_user)):
    docs = db.collection(STORE_CATEGORIES_COLLECTION).order_by("order").stream()
    result = []
    for doc in docs:
        data = doc.to_dict()
        data["id"] = doc.id
        result.append(StoreCategory(**data))
    return result

@store_categories_router.post("", response_model=StoreCategory)
async def create_store_category(
    category: StoreCategoryCreate,
    current_user: dict = Depends(verify_admin_user)
):
    cat_id = str(uuid.uuid4())
    data = category.model_dump()
    data["id"] = cat_id
    data["created_at"] = datetime.utcnow().isoformat()
    db.collection(STORE_CATEGORIES_COLLECTION).document(cat_id).set(data)
    return StoreCategory(**data)

@store_categories_router.put("/{category_id}", response_model=StoreCategory)
async def update_store_category(
    category_id: str,
    category_update: StoreCategoryUpdate,
    current_user: dict = Depends(verify_admin_user)
):
    doc_ref = db.collection(STORE_CATEGORIES_COLLECTION).document(category_id)
    doc = doc_ref.get()
    if not doc.exists:
        raise HTTPException(status_code=404, detail="Store category not found")
    update_data = {k: v for k, v in category_update.model_dump().items() if v is not None}
    doc_ref.update(update_data)
    data = doc_ref.get().to_dict()
    data["id"] = category_id
    return StoreCategory(**data)

@store_categories_router.delete("/{category_id}")
async def delete_store_category(
    category_id: str,
    current_user: dict = Depends(verify_admin_user)
):
    doc_ref = db.collection(STORE_CATEGORIES_COLLECTION).document(category_id)
    if not doc_ref.get().exists:
        raise HTTPException(status_code=404, detail="Store category not found")
    doc_ref.delete()
    return {"success": True}

router = APIRouter(
    prefix="/admin/categories",
    tags=["Admin - Categories"],
    dependencies=[Depends(verify_admin_user)]  # ✅ Admin only
)

# ═══════════════════════════════════════════════════════════════════════
# HELPER FUNCTIONS
# ═══════════════════════════════════════════════════════════════════════

def get_category_ref(category_id: str):
    """Get Firestore reference for a category"""
    return db.collection('categories').document(category_id)

async def update_product_count(category_id: str):
    """Update product count for a category"""
    try:
        products = db.collection('products').where('category_id', '==', category_id).stream()
        count = sum(1 for _ in products)
        get_category_ref(category_id).update({'product_count': count})
    except Exception as e:
        print(f"Error updating product count: {e}")

# ═══════════════════════════════════════════════════════════════════════
# ADMIN CRUD ENDPOINTS
# ═══════════════════════════════════════════════════════════════════════

@router.get("", response_model=List[Category])
async def get_all_categories(
    include_inactive: bool = True,
    current_user: dict = Depends(verify_admin_user)
):
    """
    Get all categories (including inactive for admin)
    """
    try:
        query = db.collection('categories')
        
        if not include_inactive:
            query = query.where('is_active', '==', True)
        
        # Order by priority and order
        query = query.order_by('priority_score', direction='DESCENDING')
        query = query.order_by('order', direction='ASCENDING')
        
        docs = query.stream()
        categories = []
        
        for doc in docs:
            data = doc.to_dict()
            data['id'] = doc.id
            categories.append(Category(**data))
        
        return categories
    
    except Exception as e:
        raise HTTPException(status_code=500, detail=f"Failed to fetch categories: {str(e)}")


@router.post("", response_model=Category)
async def create_category(
    category: CategoryCreate,
    current_user: dict = Depends(verify_admin_user)
):
    """
    Create a new category
    """
    try:
        # Generate ID
        category_id = str(uuid.uuid4())
        
        # Prepare data
        category_data = category.model_dump()
        category_data['id'] = category_id
        category_data['product_count'] = 0
        category_data['created_at'] = datetime.utcnow()
        category_data['updated_at'] = datetime.utcnow()
        
        # Save to Firestore
        get_category_ref(category_id).set(category_data)
        
        return Category(**category_data)
    
    except Exception as e:
        raise HTTPException(status_code=500, detail=f"Failed to create category: {str(e)}")


@router.put("/{category_id}", response_model=Category)
async def update_category(
    category_id: str,
    category_update: CategoryUpdate,
    current_user: dict = Depends(verify_admin_user)
):
    """
    Update an existing category
    """
    try:
        # Check if exists
        doc = get_category_ref(category_id).get()
        if not doc.exists:
            raise HTTPException(status_code=404, detail="Category not found")
        
        # Prepare update data (exclude None values)
        update_data = category_update.model_dump(exclude_none=True)
        update_data['updated_at'] = datetime.utcnow()
        
        # Update in Firestore
        get_category_ref(category_id).update(update_data)
        
        # Get updated document
        updated_doc = get_category_ref(category_id).get()
        data = updated_doc.to_dict()
        data['id'] = updated_doc.id
        
        return Category(**data)
    
    except HTTPException:
        raise
    except Exception as e:
        raise HTTPException(status_code=500, detail=f"Failed to update category: {str(e)}")


@router.delete("/{category_id}")
async def delete_category(
    category_id: str,
    current_user: dict = Depends(verify_admin_user)
):
    """
    Delete a category
    Note: This will fail if there are products using this category
    """
    try:
        # Check if category exists
        doc = get_category_ref(category_id).get()
        if not doc.exists:
            raise HTTPException(status_code=404, detail="Category not found")
        
        # Check if there are products using this category
        products = db.collection('products').where('category_id', '==', category_id).limit(1).stream()
        if any(products):
            raise HTTPException(
                status_code=400, 
                detail="Cannot delete category with existing products. Please reassign products first."
            )
        
        # Delete the category
        get_category_ref(category_id).delete()
        
        # Delete icon from storage if exists
        data = doc.to_dict()
        if data.get('icon_url'):
            try:
                # Extract filename from URL and delete
                # This is a simplified version - you might need to parse the URL
                pass
            except:
                pass
        
        return {"success": True, "message": "Category deleted successfully"}
    
    except HTTPException:
        raise
    except Exception as e:
        raise HTTPException(status_code=500, detail=f"Failed to delete category: {str(e)}")


@router.post("/{category_id}/icon")
async def upload_category_icon(
    category_id: str,
    file: UploadFile = File(...),
    current_user: dict = Depends(verify_admin_user)
):
    """
    Upload icon for a category
    """
    try:
        # Check if category exists
        doc = get_category_ref(category_id).get()
        if not doc.exists:
            raise HTTPException(status_code=404, detail="Category not found")
        
        # Validate file type
        allowed_types = ['image/jpeg', 'image/png', 'image/webp', 'image/svg+xml']
        if file.content_type not in allowed_types:
            raise HTTPException(status_code=400, detail="Invalid file type. Only images allowed.")
        
        # Generate unique filename
        file_extension = file.filename.split('.')[-1]
        filename = f"categories/{category_id}/icon.{file_extension}"
        
        # Upload to Firebase Storage
        blob = storage_bucket.blob(filename)
        blob.upload_from_file(file.file, content_type=file.content_type)
        blob.make_public()
        
        # Get public URL
        icon_url = blob.public_url
        
        # Update category with new icon URL
        get_category_ref(category_id).update({
            'icon_url': icon_url,
            'updated_at': datetime.utcnow()
        })
        
        return {
            "success": True,
            "icon_url": icon_url,
            "message": "Icon uploaded successfully"
        }
    
    except HTTPException:
        raise
    except Exception as e:
        raise HTTPException(status_code=500, detail=f"Failed to upload icon: {str(e)}")


@router.post("/{category_id}/recount")
async def recount_products(
    category_id: str,
    current_user: dict = Depends(verify_admin_user)
):
    """
    Manually trigger product count update for a category
    """
    try:
        # Check if category exists
        doc = get_category_ref(category_id).get()
        if not doc.exists:
            raise HTTPException(status_code=404, detail="Category not found")
        
        await update_product_count(category_id)
        
        # Get updated count
        updated_doc = get_category_ref(category_id).get()
        count = updated_doc.to_dict().get('product_count', 0)
        
        return {
            "success": True,
            "category_id": category_id,
            "product_count": count
        }
    
    except HTTPException:
        raise
    except Exception as e:
        raise HTTPException(status_code=500, detail=f"Failed to recount products: {str(e)}")
