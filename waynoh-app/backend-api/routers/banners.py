# routers/banners.py
# Banner Management API Endpoints

from fastapi import APIRouter, HTTPException, Depends, UploadFile, File, Form
from fastapi.responses import JSONResponse
from typing import Optional, List
from fastapi import Request
from firebase_admin import firestore, storage
from datetime import datetime
import uuid
import os
import time
from auth_middleware import verify_firebase_token
from core.cache import cache
from limiter import limiter
from core.cloudinary_config import cloudinary_manager

router = APIRouter(prefix="/api", tags=["Banners"])

# ═══════════════════════════════════════════════════════════════════════
# GET BANNERS (PUBLIC)
# ═══════════════════════════════════════════════════════════════════════

@router.get("/banners")
async def get_banners():
    """Get all active banners ordered by position"""
    try:
        db = firestore.client()
        
        # Fetch all banners (simple query - no composite index needed)
        banners_ref = db.collection('banners').stream()
        
        banners = []
        for doc in banners_ref:
            banner_data = doc.to_dict()
            banner_data['id'] = doc.id
            
            # Filter only active banners
            if banner_data.get('is_active', False):
                banners.append(banner_data)
        
        # Sort by order field in Python
        banners.sort(key=lambda x: x.get('order', 0))
        
        return {
            "success": True,
            "banners": banners
        }
        
    except Exception as e:
        print(f"[ERROR] Get banners failed: {e}")
        raise HTTPException(status_code=500, detail="حدث خطأ في تحميل البنرات")

# ═══════════════════════════════════════════════════════════════════════
# UPLOAD BANNER (ADMIN)
# ═══════════════════════════════════════════════════════════════════════

@router.post("/admin/banners")
@limiter.limit("10/minute")  # Max 10 banner uploads per minute
async def upload_banner(
    request: Request,
    file: UploadFile = File(...),
    link_url: Optional[str] = Form(None),
    title: Optional[str] = Form(None),
    description: Optional[str] = Form(None),
    cta_text: Optional[str] = Form(None),
    current_user: dict = Depends(verify_firebase_token)
):
    """Upload a new banner image (Admin only)"""
    try:
        # Check if user is admin
        if not current_user.get('admin', False):
            raise HTTPException(status_code=403, detail="غير مصرح لك بهذه العملية")
        
        # Validate file type
        allowed_types = ['image/jpeg', 'image/png', 'image/jpg', 'image/webp']
        if file.content_type not in allowed_types:
            raise HTTPException(status_code=400, detail="نوع الملف غير مدعوم. استخدم JPG أو PNG أو WebP")
        
        # Read file content
        file_content = await file.read()
        
        # Generate unique filename with timestamp to prevent any collision
        file_extension = file.filename.split('.')[-1].lower()
        timestamp = int(time.time() * 1000)  # millisecond timestamp
        unique_id = uuid.uuid4().hex[:12]     # short UUID
        unique_filename = f"banner_{timestamp}_{unique_id}.{file_extension}"
        public_id = f"banner_{timestamp}_{unique_id}"  # no extension for Cloudinary
        
        try:
            # Try Cloudinary first (CDN with auto-optimization)
            image_url = cloudinary_manager.upload_image(
                file_content,
                folder="banners",
                public_id=public_id   # timestamp-based unique ID
            )
            print(f"[INFO] ✅ Uploaded to Cloudinary CDN: {image_url}")
            
        except Exception as cloudinary_error:
            # Fallback to Firebase Storage
            print(f"[WARN] Cloudinary failed, using Firebase Storage: {cloudinary_error}")
            
            bucket = storage.bucket()
            blob = bucket.blob(f"banners/{unique_filename}")
            blob.upload_from_string(file_content, content_type=file.content_type)
            blob.make_public()
            image_url = blob.public_url
            print(f"[INFO] ✅ Uploaded to Firebase Storage: {image_url}")
        
        # Get next order number
        db = firestore.client()
        banners_ref = db.collection('banners').order_by('order', direction=firestore.Query.DESCENDING).limit(1).stream()
        next_order = 0
        for banner in banners_ref:
            next_order = banner.to_dict().get('order', 0) + 1
            break
        
        # Save to Firestore
        banner_data = {
            'image_url': image_url,
            'link_url': link_url,
            'title': title,
            'description': description,
            'cta_text': cta_text,
            'order': next_order,
            'is_active': True,
            'created_at': firestore.SERVER_TIMESTAMP,
            'created_by': current_user['uid']
        }
        
        banner_ref = db.collection('banners').add(banner_data)
        banner_id = banner_ref[1].id
        
        # Invalidate dashboard stats cache
        cache.delete("admin:dashboard_stats")
        
        # Return created banner
        return {
            "success": True,
            "message": "تم رفع البنر بنجاح",
            "id": banner_id,
            "image_url": image_url,
            "link_url": link_url,
            "title": title,
            "description": description,
            "cta_text": cta_text,
            "order": next_order,
            "is_active": True,
            "created_at": datetime.now().isoformat()
        }
        
    except HTTPException:
        raise
    except Exception as e:
        print(f"[ERROR] Upload banner failed: {e}")
        raise HTTPException(status_code=500, detail="حدث خطأ في رفع البنر")

# ═══════════════════════════════════════════════════════════════════════
# DELETE BANNER (ADMIN)
# ═══════════════════════════════════════════════════════════════════════

@router.delete("/admin/banners/{banner_id}")
@limiter.limit("20/minute")  # Max 20 deletions per minute
async def delete_banner(
    request: Request,
    banner_id: str,
    current_user: dict = Depends(verify_firebase_token)
):
    """Delete a banner (Admin only)"""
    try:
        # Check if user is admin
        if not current_user.get('admin', False):
            raise HTTPException(status_code=403, detail="غير مصرح لك بهذه العملية")
        
        db = firestore.client()
        banner_ref = db.collection('banners').document(banner_id)
        banner_doc = banner_ref.get()
        
        if not banner_doc.exists:
            raise HTTPException(status_code=404, detail="البنر غير موجود")
        
        # Get banner data to delete image from storage
        banner_data = banner_doc.to_dict()
        image_url = banner_data.get('image_url', '')
        
        # Delete from Firestore
        banner_ref.delete()
        
        # Invalidate dashboard stats cache
        cache.delete("admin:dashboard_stats")
        
        # Optionally delete from Firebase Storage
        # (You may want to keep images for backup/recovery)
        try:
            if image_url and 'firebase' in image_url:
                # Extract blob path from public URL
                # Format: https://storage.googleapis.com/{bucket}/banners/{filename}
                parts = image_url.split('/')
                if len(parts) >= 2:
                    blob_path = '/'.join(parts[-2:])  # banners/{filename}
                    bucket = storage.bucket()
                    blob = bucket.blob(blob_path)
                    if blob.exists():
                        blob.delete()
        except Exception as e:
            print(f"[WARNING] Failed to delete image from storage: {e}")
        
        return {
            "success": True,
            "message": "تم حذف البنر بنجاح"
        }
        
    except HTTPException:
        raise
    except Exception as e:
        print(f"[ERROR] Delete banner failed: {e}")
        raise HTTPException(status_code=500, detail="حدث خطأ في حذف البنر")

# 
# ADMIN DASHBOARD STATS
# 

@router.get("/admin/dashboard-stats")
@limiter.limit("60/minute")  # Max 60 requests per minute
async def get_dashboard_stats(
    request: Request,
    current_user: dict = Depends(verify_firebase_token)
):
    """
    Get admin dashboard statistics with Redis caching.
    Cache TTL: 5 minutes
    Cache invalidation: On banner/store/product/order changes
    """
    try:
        # Verify admin access
        if not current_user.get('admin', False):
            raise HTTPException(status_code=403, detail="غير مصرح لك بهذه العملية")
        
        # Try cache first
        cache_key = "admin:dashboard_stats"
        cached_stats = cache.get(cache_key)
        
        if cached_stats:
            return {
                "success": True,
                "stats": cached_stats,
                "cached": True,
                "cache_age": "fresh"  # Could track this with timestamp if needed
            }
        
        # Cache miss - query Firestore
        db = firestore.client()
        
        # استخدام count().get() للحصول على العدد فقط دون جلب البيانات (أسرع وأرخص بـ 10 مرات)
        banners_count = db.collection('banners').count().get()[0][0].value
        stores_count = db.collection('stores').count().get()[0][0].value
        products_count = db.collection('products').count().get()[0][0].value
        users_count = db.collection('users').count().get()[0][0].value
        
        # حساب الطلبات الناجحة
        try:
            successful_orders = db.collection('orders').where('status', '==', 'success').count().get()[0][0].value
        except:
            successful_orders = 0
        
        # حساب طلبات المتاجر المميزة المعلقة
        # Note: Since we don't have a pending requests collection yet,
        # we'll return 0 for now. This can be updated when the collection is created.
        try:
            # Try to count pending featured stores (if collection exists)
            pending_featured_requests = db.collection('featured_stores').where('status', '==', 'pending').count().get()[0][0].value
        except Exception as e:
            # If collection doesn't exist or query fails, return 0
            print(f"Featured stores pending count error: {e}")
            pending_featured_requests = 0
        
        stats = {
            "banners_count": banners_count,
            "stores_count": stores_count,
            "products_count": products_count,
            "users_count": users_count,
            "successful_orders": successful_orders,
            "pending_requests": pending_featured_requests,
        }
        
        # Cache for 5 minutes (300 seconds)
        cache.set(cache_key, stats, ttl=300)
        
        return {
            "success": True,
            "stats": stats,
            "cached": False
        }
    except HTTPException:
        raise
    except Exception as e:
        print(f"[ERROR] Dashboard stats failed: {e}")
        raise HTTPException(status_code=500, detail="حدث خطأ في تحميل الإحصائيات")
