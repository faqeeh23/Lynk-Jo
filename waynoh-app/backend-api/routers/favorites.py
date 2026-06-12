from fastapi import APIRouter, HTTPException, Request, Depends
from typing import Optional
from datetime import datetime
from services.firebase import db, _serialize, firestore
from services.redis_cache import get_cache, set_cache, delete_cache
from auth_middleware import get_current_user_id
from limiter import limiter

router = APIRouter(prefix="/favorites", tags=["favorites"])


@router.get("")
@limiter.limit("100/minute")
async def get_all_favorites(
    request: Request,
    user_id: str = Depends(get_current_user_id)
):
    """
    Get all favorites for the current user
    """
    try:
        # ── Cache layer ────────────────────────────────────────────────
        cache_key = f"favorites:list:{user_id}"
        cached = get_cache(cache_key)
        if cached is not None:
            return cached

        favorites_ref = db.collection('favorites')
        
        # Query with snake_case (new format)
        query = favorites_ref.where('user_id', '==', user_id)
        docs = list(query.stream())
        
        # If no results, try camelCase (old format) for backwards compatibility
        if not docs:
            query = favorites_ref.where('userId', '==', user_id)
            docs = list(query.stream())
        
        # Collect product_ids first
        fav_by_product: dict = {}  # product_id -> fav_doc
        stale_fav_ids = []
        for doc in docs:
            fav_data = doc.to_dict()
            product_id = fav_data.get('product_id') or fav_data.get('productId')
            if not product_id:
                stale_fav_ids.append(doc.id)
            else:
                fav_by_product[product_id] = doc
        
        # Batch-fetch all product documents at once
        product_ids = list(fav_by_product.keys())
        product_refs = [db.collection('products').document(pid) for pid in product_ids]
        fetched_products: dict = {}
        if product_refs:
            for p_doc in db.get_all(product_refs):
                if p_doc.exists:
                    fetched_products[p_doc.id] = p_doc.to_dict()
        
        favorites = []
        for product_id, fav_doc in fav_by_product.items():
            product_data = fetched_products.get(product_id)
            if not product_data:
                # Product was deleted — mark favorite for cleanup
                stale_fav_ids.append(fav_doc.id)
                continue
            
            # Skip inactive products
            if product_data.get('isActive') is False:
                stale_fav_ids.append(fav_doc.id)
                continue
            
            # Remove large fields not needed for display
            product_data.pop('vector_embedding', None)
            
            # Normalize image_url to use Cloudinary (not old Firebase Storage URLs)
            cloudinary_url = product_data.get('thumbnail_url')
            if not cloudinary_url and product_data.get('images'):
                cloudinary_url = product_data['images'][0] if isinstance(product_data['images'], list) and product_data['images'] else None
            if cloudinary_url:
                product_data['image_url'] = cloudinary_url
            
            product_data['id'] = product_id
            product_data['is_favorite'] = True
            
            favorites.append(_serialize(product_data))
        
        # ── Enrich with store name & logo (batch fetch) ─────────────────
        shop_ids = list(set(
            f.get('shop_id') or f.get('shopId') or ''
            for f in favorites
            if (f.get('shop_id') or f.get('shopId'))
        ))
        store_map = {}
        if shop_ids:
            store_refs = [db.collection("stores").document(sid) for sid in shop_ids]
            for s_doc in db.get_all(store_refs):
                if s_doc.exists:
                    s_data = s_doc.to_dict()
                    store_map[s_doc.id] = {
                        "name": s_data.get("name_ar") or s_data.get("name", ""),
                        "logo": s_data.get("logoUrl") or s_data.get("logo_url") or s_data.get("logo", ""),
                    }
        
        for fav in favorites:
            sid = fav.get('shop_id') or fav.get('shopId') or ''
            if sid in store_map:
                fav['store_name'] = store_map[sid]['name']
                fav['store_logo'] = store_map[sid]['logo']
        
        # Background cleanup: delete orphaned favorite documents
        if stale_fav_ids:
            print(f"[FAV] Cleaning up {len(stale_fav_ids)} orphaned favorites")
            for fav_id in stale_fav_ids:
                try:
                    db.collection('favorites').document(fav_id).delete()
                except Exception as cleanup_err:
                    print(f"[FAV] Cleanup error for {fav_id}: {cleanup_err}")
        
        result = {
            "success": True,
            "favorites": favorites,
            "count": len(favorites)
        }
        # Cache for 2 minutes (invalidated on add/remove)
        set_cache(cache_key, result, ttl=120)
        return result
    
    except Exception as e:
        print(f"Error getting favorites: {str(e)}")
        raise HTTPException(status_code=500, detail=f"Failed to get favorites: {str(e)}")


# Path-based check endpoint for Flutter compatibility
@router.get("/check/{product_id}")
@limiter.limit("200/minute")
async def check_favorite_by_path(
    request: Request,
    product_id: str,
    user_id: str = Depends(get_current_user_id)
):
    """
    Check if product is favorite using path parameter (Flutter-compatible)
    """
    try:
        cache_key = f"favorite:check:{user_id}:{product_id}"
        cached = get_cache(cache_key)
        
        if cached is not None:
            return cached
        
        favorites_ref = db.collection('favorites')
        query = favorites_ref.where('user_id', '==', user_id).where('product_id', '==', product_id)
        docs = query.limit(1).stream()
        favorite_doc = next(docs, None)
        
        result = {
            "is_favorite": bool(favorite_doc),
            "isFavorite": bool(favorite_doc),  # Flutter format
            "favoriteId": favorite_doc.id if favorite_doc else None
        }
        
        set_cache(cache_key, result, ttl=300)
        return result
    
    except Exception as e:
        print(f"Error checking favorite: {str(e)}")
        return {"is_favorite": False, "isFavorite": False}


@router.get("/check")
@limiter.limit("200/minute")  # Increased for development (multiple products on page)
async def check_favorite(
    request: Request,
    product_id: str,
    user_id: str = Depends(get_current_user_id)  # ✅ Authenticated
):
    """
    Check if a product is in user's favorites
    
    Replaces client-side:
    const q = query(collection(db, 'favorites'),
                    where('userId', '==', userId),
                    where('productId', '==', productId));
    const snapshot = await getDocs(q);
    """
    try:
        # Try cache first
        cache_key = f"favorite:check:{user_id}:{product_id}"
        cached = get_cache(cache_key)
        
        if cached is not None:
            return cached
        
        # Cache miss - query Firestore
        favorites_ref = db.collection('favorites')
        
        # Try snake_case first (new format)
        query = favorites_ref.where('user_id', '==', user_id).where('product_id', '==', product_id)
        docs = query.limit(1).stream()
        favorite_doc = next(docs, None)
        
        # If not found, try camelCase (old format) for backwards compatibility
        if not favorite_doc:
            query = favorites_ref.where('userId', '==', user_id).where('productId', '==', product_id)
            docs = query.limit(1).stream()
            favorite_doc = next(docs, None)
        
        result = {
            "isFavorite": bool(favorite_doc),
            "favoriteId": favorite_doc.id if favorite_doc else None
        }
        
        # Cache for 5 minutes (300 seconds)
        set_cache(cache_key, result, ttl=300)
        
        return result
    
    except Exception as e:
        print(f"Error checking favorite: {str(e)}")
        raise HTTPException(status_code=500, detail=f"Failed to check favorite: {str(e)}")


# Flutter-compatible JSON body: POST /favorites with {"product_id": "..."}
@router.post("")
@limiter.limit("20/minute")
async def add_to_favorites_root(
    request: Request,
    product_id: str = None,
    user_id: str = Depends(get_current_user_id)
):
    """
    Add product to favorites (Flutter-compatible endpoint)
    Accepts JSON body with product_id
    """
    try:
        # Get JSON body if product_id not provided
        if not product_id:
            body = await request.json()
            product_id = body.get('product_id')
        
        if not product_id:
            raise HTTPException(status_code=400, detail="product_id is required")
        
        # Check if already favorited
        existing = db.collection('favorites')\
            .where('user_id', '==', user_id)\
            .where('product_id', '==', product_id)\
            .limit(1)\
            .stream()
        
        found = next(existing, None)
        
        if found:
            # Idempotent behavior: if the favorite already exists, return success
            favorite_id = getattr(found, 'id', None)
            # Invalidate cache to keep behavior consistent
            cache_key_check = f"favorite:check:{user_id}:{product_id}"
            delete_cache(cache_key_check)
            delete_cache(f"favorites:list:{user_id}")
            return {
                "success": True,
                "favoriteId": favorite_id,
                "already_favorite": True,
                "message": "Product already in favorites"
            }
        
        # Add to favorites
        favorite_data = {
            'user_id': user_id,
            'product_id': product_id,
            'created_at': firestore.SERVER_TIMESTAMP
        }
        
        doc_ref = db.collection('favorites').add(favorite_data)
        favorite_id = doc_ref[1].id
        
        # Invalidate cache
        cache_key_check = f"favorite:check:{user_id}:{product_id}"
        delete_cache(cache_key_check)
        delete_cache(f"favorites:list:{user_id}")
        
        return {
            "success": True,
            "favoriteId": favorite_id,
            "message": "Product added to favorites"
        }
    
    except HTTPException:
        raise
    except Exception as e:
        print(f"Error adding to favorites: {str(e)}")
        raise HTTPException(status_code=500, detail=f"Failed to add to favorites: {str(e)}")


@router.post("/add")
@limiter.limit("20/minute")
async def add_to_favorites(
    request: Request,
    product_id: str,
    product_name: Optional[str] = None,
    product_price: Optional[float] = None,
    product_image: Optional[str] = None,
    shop_id: Optional[str] = None,
    user_id: str = Depends(get_current_user_id)  # ✅ Authenticated
):
    """
    Add product to user's favorites
    
    Replaces client-side:
    await addDoc(collection(db, 'favorites'), {
        userId: userId,
        productId: productId,
        createdAt: serverTimestamp()
    });
    """
    try:
        # Check if already favorited (try both formats)
        existing = db.collection('favorites')\
            .where('user_id', '==', user_id)\
            .where('product_id', '==', product_id)\
            .limit(1)\
            .stream()
        
        found = next(existing, None)
        
        # If not found in snake_case, check camelCase (old format)
        if not found:
            existing = db.collection('favorites')\
                .where('userId', '==', user_id)\
                .where('productId', '==', product_id)\
                .limit(1)\
                .stream()
            found = next(existing, None)
        
        if found:
            # Idempotent: return success when already favorited
            favorite_id = getattr(found, 'id', None)
            # Invalidate cache to keep consistency
            cache_key = f"favorite:check:{user_id}:{product_id}"
            delete_cache(cache_key)
            delete_cache(f"favorites:list:{user_id}")
            return {
                "success": True,
                "favoriteId": favorite_id,
                "already_favorite": True,
                "message": "Product already in favorites"
            }
        
        # Add to favorites
        favorite_data = {
            'user_id': user_id,
            'product_id': product_id,
            'created_at': firestore.SERVER_TIMESTAMP
        }
        
        # Add optional fields if provided
        if product_name:
            favorite_data['product_name'] = product_name
        if product_price is not None:
            favorite_data['product_price'] = product_price
        if product_image:
            favorite_data['product_image'] = product_image
        if shop_id:
            favorite_data['shop_id'] = shop_id
        
        doc_ref = db.collection('favorites').add(favorite_data)
        favorite_id = doc_ref[1].id
        
        # Invalidate cache
        cache_key = f"favorite:check:{user_id}:{product_id}"
        delete_cache(cache_key)
        delete_cache(f"favorites:list:{user_id}")
        
        return {
            "success": True,
            "favoriteId": favorite_id,
            "message": "Product added to favorites"
        }
    
    except HTTPException:
        raise
    except Exception as e:
        print(f"Error adding to favorites: {str(e)}")
        raise HTTPException(status_code=500, detail=f"Failed to add to favorites: {str(e)}")


# Path-based DELETE endpoint for Flutter compatibility
@router.delete("/{product_id}")
@limiter.limit("20/minute")
async def delete_favorite_by_path(
    request: Request,
    product_id: str,
    user_id: str = Depends(get_current_user_id)
):
    """
    Remove product from favorites using path parameter (Flutter-compatible)
    Can accept either product_id or favorite document ID
    """
    try:
        favorites_ref = db.collection('favorites')
        
        # First, try as product_id (standard case)
        query = favorites_ref.where('user_id', '==', user_id).where('product_id', '==', product_id)
        docs = list(query.limit(1).stream())
        
        # If not found in snake_case, try camelCase
        if not docs:
            query = favorites_ref.where('userId', '==', user_id).where('productId', '==', product_id)
            docs = list(query.limit(1).stream())
        
        # If still not found, try as favorite document ID
        if not docs:
            try:
                fav_doc = favorites_ref.document(product_id).get()
                if fav_doc.exists:
                    fav_data = fav_doc.to_dict()
                    # Verify it belongs to this user
                    if fav_data.get('user_id') == user_id or fav_data.get('userId') == user_id:
                        docs = [fav_doc]
            except Exception as e:
                debugPrint(f"Error checking favorite ID: {e}")
        
        if not docs:
            # Idempotent delete: if favorite not found, treat as success
            cache_key = f"favorite:check:{user_id}:{product_id}"
            delete_cache(cache_key)
            delete_cache(f"favorites:list:{user_id}")
            return {
                "success": True,
                "already_removed": True,
                "message": "Favorite not found; treated as removed"
            }

        # Delete the document
        docs[0].reference.delete()
        
        # Invalidate cache
        cache_key = f"favorite:check:{user_id}:{product_id}"
        delete_cache(cache_key)
        delete_cache(f"favorites:list:{user_id}")
        
        return {
            "success": True,
            "message": "Product removed from favorites"
        }
    
    except HTTPException:
        raise
    except Exception as e:
        print(f"Error removing from favorites: {str(e)}")
        raise HTTPException(status_code=500, detail=f"Failed to remove from favorites: {str(e)}")


@router.delete("/remove")
@limiter.limit("20/minute")
async def remove_from_favorites(
    request: Request,
    product_id: str,
    user_id: str = Depends(get_current_user_id)  # ✅ Authenticated
):
    """
    Remove product from user's favorites
    
    Replaces client-side:
    const q = query(collection(db, 'favorites'),
                    where('userId', '==', userId),
                    where('productId', '==', productId));
    const snapshot = await getDocs(q);
    await deleteDoc(snapshot.docs[0].ref);
    """
    try:
        # Find the favorite document (try snake_case first)
        favorites_ref = db.collection('favorites')
        query = favorites_ref.where('user_id', '==', user_id).where('product_id', '==', product_id)
        docs = list(query.limit(1).stream())
        
        # If not found, try camelCase (old format)
        if not docs:
            query = favorites_ref.where('userId', '==', user_id).where('productId', '==', product_id)
            docs = list(query.limit(1).stream())
        
        if not docs:
            # Idempotent delete: nothing to remove
            cache_key = f"favorite:check:{user_id}:{product_id}"
            delete_cache(cache_key)
            delete_cache(f"favorite:list:{user_id}:*")
            return {
                "success": True,
                "already_removed": True,
                "message": "Favorite not found; treated as removed"
            }

        # Delete the document
        docs[0].reference.delete()

        # Invalidate cache
        cache_key = f"favorite:check:{user_id}:{product_id}"
        delete_cache(cache_key)
        delete_cache(f"favorite:list:{user_id}:*")

        return {
            "success": True,
            "message": "Product removed from favorites"
        }
    
    except HTTPException:
        raise
    except Exception as e:
        print(f"Error removing from favorites: {str(e)}")
        raise HTTPException(status_code=500, detail=f"Failed to remove from favorites: {str(e)}")


@router.get("/list")
@limiter.limit("30/minute")
async def get_user_favorites(
    request: Request,
    limit: Optional[int] = 50,
    offset: int = 0,
    user_id: str = Depends(get_current_user_id)  # ✅ Authenticated
):
    """
    Get all favorites for a user
    
    Useful for favorites page
    """
    try:
        favorites_ref = db.collection('favorites')
        query = favorites_ref.where('user_id', '==', user_id)\
            .order_by('created_at', direction=firestore.Query.DESCENDING)\
            .limit(limit)\
            .offset(offset)
        
        docs = query.stream()
        
        favorites = []
        for doc in docs:
            favorite = _serialize(doc.to_dict())
            favorite['id'] = doc.id
            favorites.append(favorite)
        
        return {
            "favorites": favorites,
            "count": len(favorites),
            "limit": limit,
            "offset": offset
        }
    
    except Exception as e:
        print(f"Error getting favorites: {str(e)}")
        raise HTTPException(status_code=500, detail=f"Failed to get favorites: {str(e)}")
