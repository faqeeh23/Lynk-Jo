from fastapi import APIRouter, HTTPException, Depends, UploadFile, File, Form, Body
import httpx
import uuid
import firebase_admin
from enum import Enum
from datetime import datetime
from pydantic import BaseModel
from typing import Optional
from services.firebase import db, firestore, bucket, auth
from services import ai_client as ai_search
from auth_middleware import require_admin


# =======================
# MODELS
# =======================

class StorePackage(str, Enum):
    standard = "standard"
    pro = "pro"
    premium = "premium"

class StoreCreate(BaseModel):
    name: str
    email: str
    password: str
    package: StorePackage = StorePackage.standard

router = APIRouter(
    prefix="/admin",
    tags=["admin"],
    dependencies=[Depends(require_admin)]
)

public_router = APIRouter(
    prefix="/admin",
    tags=["admin"]
)

@router.post("/rebuild-index")
async def rebuild_index():
    try:
        print("🔄 Rebuilding...")
        await ai_search.load_ai_models(force_refresh=True)
        products_count = db.collection("products").count().get()[0][0].value
        total_indexed = await ai_search.get_total_indexed()
        return {
            "success": True,
            "message": "تم إعادة البناء",
            "stats": {
                "total_products": products_count,
                "indexed": total_indexed,
                "missing": products_count - total_indexed
            }
        }
    except Exception as e:
        raise HTTPException(status_code=500, detail=str(e))

@router.get("/index-status")
async def index_status():
    try:
        products_count = db.collection("products").count().get()[0][0].value
        missing = []
        for p in db.collection("products").stream():
            data = p.to_dict()
            if not data.get("vector_embedding"):
                missing.append({"id": p.id, "name": data.get("name_ar", "Unknown")})
        
        ai_status = await ai_search.get_status()
        return {
            "success": True,
            "model_loaded": ai_status.get("loaded", False),
            "index_ready": ai_status.get("total_indexed", 0) > 0,
            "stats": {
                "total_products": products_count,
                "indexed": ai_status.get("total_indexed", 0),
                "missing_embeddings": len(missing),
                "examples": missing[:5]
            }
        }
    except Exception as e:
        raise HTTPException(status_code=500, detail=str(e))

@router.post("/generate-missing-embeddings")
async def generate_missing_embeddings():
    """Generate embeddings for missing products"""
    try:
        print("🔄 Generating missing embeddings...")
        generated = 0
        failed = 0
        
        for product_ref in db.collection("products").stream():
            product_id = product_ref.id
            data = product_ref.to_dict()
            
            if data.get("vector_embedding"):
                continue
            
            try:
                image_url = data.get("image_url")
                if not image_url:
                    print(f"[WARN] Skipping {product_id}: no image_url")
                    failed += 1
                    continue
                
                async with httpx.AsyncClient() as client:
                    response = await client.get(image_url, timeout=10.0)
                
                if response.status_code != 200:
                    print(f"[WARN] Failed to download image for {product_id}")
                    failed += 1
                    continue
                
                vec = await ai_search.generate_embedding(response.content)
                vec = vec / np.linalg.norm(vec)
                
                db.collection("products").document(product_id).update({
                    "vector_embedding": vec.tolist()
                })
                
                await ai_search.add_to_index(product_id, vec, data.get("category", ""), data.get("category_ai"))
                
                generated += 1
                print(f"[OK] Generated embedding for {product_id}")
                
            except Exception as e:
                print(f"[ERROR] Failed to generate for {product_id}: {e}")
                failed += 1
        
        await ai_search.save_partitioned_indexes()

        return {
            "success": True,
            "message": f"Generated {generated} embeddings",
            "stats": {
                "generated": generated,
                "failed": failed,
                "total_indexed": await ai_search.get_total_indexed()
            }
        }
    except Exception as e:
        print(f"[ERROR] Error: {e}")
        raise HTTPException(status_code=500, detail=str(e))

@router.get("/stats")
async def admin_stats():
    return {"success": True, "stats": {"total_users": db.collection("users").count().get()[0][0].value, "total_stores": db.collection("stores").count().get()[0][0].value, "total_products": db.collection("products").count().get()[0][0].value}}

@router.get("/activity")
async def get_activity():
    try:
        activity_list = []
        
        stores = db.collection("stores").order_by("created_at", direction=firestore.Query.DESCENDING).limit(10).stream()
        for s in stores:
            data = s.to_dict()
            activity_list.append({
                "id": s.id,
                "type": "store",
                "message": f"New Store: {data.get('name')}",
                "time": data.get("created_at"),
                "icon": "store"
            })
            
        products = db.collection("products").order_by("created_at", direction=firestore.Query.DESCENDING).limit(10).stream()
        for p in products:
            data = p.to_dict()
            activity_list.append({
                "id": p.id,
                "type": "product",
                "message": f"New Product: {data.get('name_ar') or data.get('name')}",
                "time": data.get("created_at"),
                "icon": "product"
            })
            
        def sort_key(x):
            t = x.get("time")
            if t is None: return ""
            if isinstance(t, datetime): return t.isoformat()
            return str(t)
            
        activity_list.sort(key=sort_key, reverse=True)
        
        return {"success": True, "activity": activity_list[:15]}
    except Exception as e:
        print(f"Error fetching activity: {e}")
        return {"success": False, "activity": [], "error": str(e)}

@router.get("/stats/category-distribution")
async def category_dist():
    counts = {}
    for p in db.collection("products").select(["category"]).stream():
        c = p.to_dict().get("category") or "Other"
        counts[c] = counts.get(c, 0) + 1
    return {"success": True, "distribution": [{"name": k, "value": v} for k, v in counts.items()]}

@router.get("/users/stats")
async def user_stats():
    return {"success": True, "distribution": [
        {"name": "Amman", "value": 0},
        {"name": "Irbid", "value": 0},
        {"name": "Zarqa", "value": 0},
        {"name": "Aqaba", "value": 0},
    ]}

@router.get("/stats/reviews-chart")
async def reviews_chart():
    return {"success": True, "chart_data": []}

@router.get("/reports")
async def get_reports():
    try:
        reports = []
        docs = db.collection("reports").order_by("timestamp", direction=firestore.Query.DESCENDING).stream()
        for doc in docs:
            data = doc.to_dict()
            data["id"] = doc.id
            if data.get("timestamp"):
                # Convert timestamp to ISO string if needed, or keep as is
                pass
            reports.append(data)
        return {"success": True, "reports": reports}
    except Exception as e:
        print(f"Error fetching reports: {e}")
        raise HTTPException(status_code=500, detail=str(e))

@router.delete("/reports/{report_id}")
async def delete_report(report_id: str):
    try:
        db.collection("reports").document(report_id).delete()
        return {"success": True, "message": "Report deleted"}
    except Exception as e:
        print(f"Error deleting report: {e}")
        raise HTTPException(status_code=500, detail=str(e))

@router.get("/products")
async def get_admin_products(limit: int = 200, offset: int = 0):
    try:
        products = []
        query = db.collection("products").order_by("created_at", direction=firestore.Query.DESCENDING)
        
        if limit:
            query = query.limit(limit)
        if offset:
            query = query.offset(offset)
            
        docs = query.stream()
        for doc in docs:
            data = doc.to_dict()
            data["id"] = doc.id
            products.append(data)
            
        return {"success": True, "products": products}
    except Exception as e:
        print(f"Error fetching admin products: {e}")
        raise HTTPException(status_code=500, detail=str(e))

@router.delete("/products/{product_id}")
async def delete_product(product_id: str):
    try:
        from services.redis_cache import delete_cache
        from services import ai_client as ai_search
        
        db.collection("products").document(product_id).delete()
        
        # Invalidate caches
        delete_cache(f"product:single:{product_id}")
        delete_cache("products:list:*")
        
        # Refresh AI index
        try:
            await ai_search.load_ai_models(force_refresh=True)
            await ai_search.save_partitioned_indexes()
        except Exception as e:
            print(f"Warning: AI index refresh failed: {e}")
        
        return {"success": True, "message": "Product deleted successfully"}
    except Exception as e:
        print(f"Error deleting product: {e}")
        raise HTTPException(status_code=500, detail=str(e))

@router.put("/products/{product_id}/toggle-visibility")
async def toggle_product_visibility(product_id: str):
    try:
        doc_ref = db.collection("products").document(product_id)
        doc = doc_ref.get()
        if not doc.exists:
            raise HTTPException(status_code=404, detail="Product not found")
            
        current_status = doc.to_dict().get("isActive", True)
        new_status = not current_status
        
        doc_ref.update({"isActive": new_status})
        
        return {
            "success": True, 
            "message": "Product visibility updated", 
            "new_status": new_status
        }
    except Exception as e:
        print(f"Error toggling product visibility: {e}")
        raise HTTPException(status_code=500, detail=str(e))

# =======================
# LOGS ENDPOINTS
# =======================

@router.get("/logs")
async def get_logs():
    try:
        logs = []
        # Limit logs to last 100 entries
        docs = db.collection("admin_logs").order_by("timestamp", direction=firestore.Query.DESCENDING).limit(100).stream()
        for doc in docs:
            data = doc.to_dict()
            data["id"] = doc.id
            logs.append(data)
        return {"success": True, "logs": logs}
    except Exception as e:
        print(f"Error fetching logs: {e}")
        return {"success": False, "logs": []}

@router.post("/logs")
async def create_log(log_data: dict = Body(...)):
    try:
        log_entry = {
            "admin_name": log_data.get("admin_name", "Admin"),
            "action": log_data.get("action", "UNKNOWN"),
            "target_id": log_data.get("target_id"),
            "timestamp": datetime.now().isoformat()
        }
        db.collection("admin_logs").add(log_entry)
        return {"success": True, "message": "Log entry created"}
    except Exception as e:
        print(f"Error creating log: {e}")
        # Don't crash for logging errors
        return {"success": False, "error": str(e)}

# =======================
# BANNERS ENDPOINTS
# =======================

@router.get("/banners")
async def get_banners():
    try:
        banners = []
        docs = db.collection("banners").order_by("created_at", direction=firestore.Query.DESCENDING).stream()
        for doc in docs:
            data = doc.to_dict()
            data["id"] = doc.id
            banners.append(data)
        return {"success": True, "banners": banners}
    except Exception as e:
        print(f"Error fetching banners: {e}")
        return {"success": False, "banners": []}

@router.post("/banners")
async def create_banner(
    title: str = Form(...),
    link: str = Form(""),
    image: UploadFile = File(...)
):
    try:
        # 1. Upload image to Firebase Storage
        filename = f"banners/{uuid.uuid4()}_{image.filename}"
        blob = bucket.blob(filename)
        blob.upload_from_file(image.file, content_type=image.content_type)
        blob.make_public()
        image_url = blob.public_url

        # 2. Save to Firestore
        new_banner = {
            "title": title,
            "link": link,
            "image_url": image_url,
            "is_active": True,
            "created_at": datetime.now().isoformat()
        }
        doc_ref = db.collection("banners").document()
        doc_ref.set(new_banner)

        return {"success": True, "message": "Banner created", "banner": {**new_banner, "id": doc_ref.id}}
    except Exception as e:
        print(f"Error creating banner: {e}")
        raise HTTPException(status_code=500, detail=str(e))

@router.put("/banners/{banner_id}/toggle")
async def toggle_banner(banner_id: str):
    try:
        doc_ref = db.collection("banners").document(banner_id)
        doc = doc_ref.get()
        if not doc.exists:
            raise HTTPException(status_code=404, detail="Banner not found")
        
        current = doc.to_dict().get("is_active", True)
        doc_ref.update({"is_active": not current})
        return {"success": True, "message": "Banner toggled"}
    except Exception as e:
        print(f"Error toggling banner: {e}")
        raise HTTPException(status_code=500, detail=str(e))

@router.delete("/banners/{banner_id}")
async def delete_banner(banner_id: str):
    try:
        db.collection("banners").document(banner_id).delete()
        # Optional: Delete image from storage if we had the path
        return {"success": True, "message": "Banner deleted"}
    except Exception as e:
        print(f"Error deleting banner: {e}")
        raise HTTPException(status_code=500, detail=str(e))

# =======================
# STORES MANAGEMENT
# =======================

@router.get("/stores")
async def get_admin_stores():
    """Get all stores for admin management (name, email, package)"""
    try:
        stores = []
        docs = db.collection("stores").order_by("created_at", direction=firestore.Query.DESCENDING).stream()
        for doc in docs:
            data = doc.to_dict()
            created_at = data.get("created_at")
            if hasattr(created_at, 'isoformat'):
                created_at = created_at.isoformat()
            stores.append({
                "id": doc.id,
                "name": data.get("name") or data.get("name_ar") or "—",
                "email": data.get("email") or "—",
                "package": data.get("package", "standard"),
                "is_active": data.get("is_active", True),
                "created_at": created_at,
            })
        return {"success": True, "stores": stores}
    except Exception as e:
        print(f"Error fetching admin stores: {e}")
        raise HTTPException(status_code=500, detail=str(e))

@router.post("/stores")
async def create_admin_store(payload: StoreCreate):
    """Create a new store with Firebase Auth user (admin-only, no image required)"""
    try:
        # 1. Create Firebase Auth user
        try:
            user = auth.create_user(
                email=payload.email,
                password=payload.password,
                display_name=payload.name
            )
            db.collection("users").document(user.uid).set({
                "uid": user.uid,
                "name": payload.name,
                "email": payload.email,
                "position": "store",
                "store_id": None,
                "createdAt": firestore.SERVER_TIMESTAMP,
            }, merge=True)
        except firebase_admin._auth_utils.EmailAlreadyExistsError:
            user = auth.get_user_by_email(payload.email)
            db.collection("users").document(user.uid).set({"position": "store"}, merge=True)

        # 2. Create Firestore store document
        store_data = {
            "name": payload.name,
            "name_ar": payload.name,
            "email": payload.email,
            "owner_uid": user.uid,
            "package": payload.package.value,
            "is_active": True,
            "isVerified": False,
            "approval_status": "pending",
            "logoUrl": "",
            "bannerUrl": None,
            "created_at": firestore.SERVER_TIMESTAMP,
        }
        _, ref = db.collection("stores").add(store_data)
        store_id = ref.id

        # 3. Link store to user
        db.collection("users").document(user.uid).update({"store_id": store_id})

        return {
            "success": True,
            "store_id": store_id,
            "message": f"تم إنشاء المتجر '{payload.name}' بنجاح",
        }
    except HTTPException:
        raise
    except Exception as e:
        print(f"Error creating admin store: {e}")
        raise HTTPException(status_code=500, detail=str(e))

# =======================
# STORE STATISTICS
# =======================

@router.get("/stats/stores")
async def get_store_statistics():
    """Get order statistics for all stores"""
    try:
        stores_stats = []
        
        # Get all stores
        stores_ref = db.collection("stores").stream()
        
        for store_doc in stores_ref:
            store_data = store_doc.to_dict()
            store_id = store_doc.id
            
            # Count orders for this store
            orders_ref = db.collection("orders")\
                .where("store_id", "==", store_id)\
                .stream()
            
            total_orders = 0
            successful_orders = 0
            failed_orders = 0
            
            for order_doc in orders_ref:
                order_data = order_doc.to_dict()
                status = order_data.get("status", "").lower()
                
                total_orders += 1
                
                if status in ["delivered", "completed", "success"]:
                    successful_orders += 1
                elif status in ["cancelled", "failed", "rejected"]:
                    failed_orders += 1
            
            # Only include stores with orders
            if total_orders > 0:
                stores_stats.append({
                    "store_id": store_id,
                    "store_name": store_data.get("name", "Unknown Store"),
                    "store_logo": store_data.get("logo_url"),
                    "total_orders": total_orders,
                    "successful_orders": successful_orders,
                    "failed_orders": failed_orders
                })
        
        return {
            "success": True,
            "stores": stores_stats
        }
        
    except Exception as e:
        print(f"Error fetching store stats: {e}")
        raise HTTPException(status_code=500, detail="حدث خطأ في تحميل الإحصائيات")


# =======================
# STORE APPROVALS
# =======================

@router.get("/stores/pending")
async def get_pending_stores():
    """Get all stores with approval_status = pending"""
    try:
        pending = []
        docs = db.collection("stores").where("approval_status", "==", "pending").stream()
        for doc in docs:
            data = doc.to_dict()
            created_at = data.get("created_at")
            if hasattr(created_at, 'isoformat'):
                created_at = created_at.isoformat()
            pending.append({
                "id": doc.id,
                "name": data.get("name") or data.get("name_ar") or "—",
                "email": data.get("email") or "—",
                "logoUrl": data.get("logoUrl"),
                "package": data.get("package", "standard"),
                "created_at": created_at,
                "approval_status": "pending",
            })
        return {"success": True, "stores": pending}
    except Exception as e:
        print(f"Error fetching pending stores: {e}")
        raise HTTPException(status_code=500, detail=str(e))


@router.put("/stores/{store_id}/approve")
async def approve_store(store_id: str):
    """Approve a pending store"""
    try:
        doc_ref = db.collection("stores").document(store_id)
        doc = doc_ref.get()
        if not doc.exists:
            raise HTTPException(status_code=404, detail="المتجر غير موجود")

        doc_ref.update({
            "approval_status": "approved",
            "is_active": True,
            "approved_at": datetime.now().isoformat(),
        })

        return {"success": True, "message": "تم الموافقة على المتجر"}
    except HTTPException:
        raise
    except Exception as e:
        print(f"Error approving store: {e}")
        raise HTTPException(status_code=500, detail=str(e))


@router.put("/stores/{store_id}/reject")
async def reject_store(store_id: str):
    """Reject a pending store"""
    try:
        doc_ref = db.collection("stores").document(store_id)
        doc = doc_ref.get()
        if not doc.exists:
            raise HTTPException(status_code=404, detail="المتجر غير موجود")

        doc_ref.update({
            "approval_status": "rejected",
            "is_active": False,
            "rejected_at": datetime.now().isoformat(),
        })

        return {"success": True, "message": "تم رفض المتجر"}
    except HTTPException:
        raise
    except Exception as e:
        print(f"Error rejecting store: {e}")
        raise HTTPException(status_code=500, detail=str(e))


# =======================
# F10: CSV EXPORT
# =======================

import csv
import io
from fastapi.responses import StreamingResponse

@router.get("/export/orders")
async def export_orders_csv():
    """Export all orders as a CSV file (admin only)."""
    try:
        output = io.StringIO()
        fieldnames = ["id", "status", "total", "store_id", "user_id", "created_at"]
        writer = csv.DictWriter(output, fieldnames=fieldnames, extrasaction="ignore")
        writer.writeheader()

        for doc in db.collection("orders").stream():
            data = doc.to_dict()
            created = data.get("created_at") or data.get("createdAt")
            writer.writerow({
                "id": doc.id,
                "status": data.get("status", ""),
                "total": data.get("total", 0),
                "store_id": data.get("store_id", ""),
                "user_id": data.get("user_id", ""),
                "created_at": created.isoformat() if hasattr(created, "isoformat") else str(created or ""),
            })

        output.seek(0)
        return StreamingResponse(
            iter([output.getvalue()]),
            media_type="text/csv",
            headers={"Content-Disposition": "attachment; filename=orders.csv"},
        )
    except Exception as e:
        print(f"Error exporting orders: {e}")
        raise HTTPException(status_code=500, detail=str(e))


@router.get("/export/products")
async def export_products_csv():
    """Export all products as a CSV file (admin only)."""
    try:
        output = io.StringIO()
        fieldnames = ["id", "name_ar", "name_en", "price", "category", "shop_id", "is_active", "created_at"]
        writer = csv.DictWriter(output, fieldnames=fieldnames, extrasaction="ignore")
        writer.writeheader()

        for doc in db.collection("products").stream():
            data = doc.to_dict()
            created = data.get("created_at") or data.get("createdAt")
            writer.writerow({
                "id": doc.id,
                "name_ar": data.get("name_ar", ""),
                "name_en": data.get("name_en", ""),
                "price": data.get("price", 0),
                "category": data.get("category", ""),
                "shop_id": data.get("shop_id", ""),
                "is_active": data.get("isActive", data.get("is_active", True)),
                "created_at": created.isoformat() if hasattr(created, "isoformat") else str(created or ""),
            })

        output.seek(0)
        return StreamingResponse(
            iter([output.getvalue()]),
            media_type="text/csv",
            headers={"Content-Disposition": "attachment; filename=products.csv"},
        )
    except Exception as e:
        print(f"Error exporting products: {e}")
        raise HTTPException(status_code=500, detail=str(e))


# =======================
# F11: AUDIT LOG
# =======================

@router.get("/audit-log")
async def get_audit_log(limit: int = 100, action: str = ""):
    """
    Fetch structured audit log entries written by audit_service.log_action().
    Supports optional ?action= filter.
    """
    try:
        query = db.collection("audit_logs").order_by(
            "created_at", direction=firestore.Query.DESCENDING
        ).limit(limit)

        logs = []
        for doc in query.stream():
            data = doc.to_dict()
            if action and data.get("action") != action:
                continue
            created = data.get("created_at")
            logs.append({
                "id": doc.id,
                "admin_id": data.get("admin_id", ""),
                "action": data.get("action", ""),
                "target_id": data.get("target_id", ""),
                "details": data.get("details", {}),
                "created_at": created.isoformat() if hasattr(created, "isoformat") else data.get("created_at_iso", ""),
            })
        return {"success": True, "logs": logs}
    except Exception as e:
        print(f"Error fetching audit log: {e}")
        raise HTTPException(status_code=500, detail=str(e))
