from fastapi import APIRouter, HTTPException, Depends, Request, UploadFile, File, BackgroundTasks
from pydantic import BaseModel
from typing import List, Optional
from services.firebase import db, firestore, _serialize
from auth_middleware import require_authenticated
from limiter import limiter
from datetime import datetime
import uuid

router = APIRouter(tags=["Reviews"])


@router.post("/reviews/upload-image")
@limiter.limit("20/minute")
async def upload_review_image(
    request: Request,
    file: UploadFile = File(...),
    user_id: str = Depends(require_authenticated),
):
    """Upload a review image to Cloudinary"""
    try:
        from services.images import image_processor

        image_bytes = await file.read()
        if len(image_bytes) > 5 * 1024 * 1024:
            raise HTTPException(status_code=400, detail="Image too large (max 5MB)")

        optimized = image_processor.optimize(image_bytes)
        public_id = f"review_{user_id}_{uuid.uuid4().hex[:8]}"
        url = image_processor.upload_to_cloudinary(
            optimized, public_id, folder="waynoh/reviews"
        )
        return {"success": True, "url": url}
    except HTTPException:
        raise
    except Exception as e:
        print(f"[REVIEW] Image upload error: {e}")
        raise HTTPException(status_code=500, detail=str(e))


@router.get("/reviews/pending")
@limiter.limit("10/minute")
async def get_pending_reviews(
    request: Request,
    user_id: str = Depends(require_authenticated),
):
    """Get delivered orders that the user hasn't reviewed yet"""
    try:
        # Get user's delivered orders
        orders = (
            db.collection("orders")
            .where("user_id", "==", user_id)
            .where("status", "==", "delivered")
            .limit(20)
            .get()
        )

        if not orders:
            return {"pending": []}

        pending = []
        for order_doc in orders:
            order_data = order_doc.to_dict()
            order_id = order_doc.id
            items = order_data.get("items", [])
            store_id = order_data.get("shop_id", "")

            for item in items:
                product_id = item.get("product_id", "")
                if not product_id:
                    continue

                # Check if already reviewed
                existing = (
                    db.collection("reviews")
                    .where("user_id", "==", user_id)
                    .where("order_id", "==", order_id)
                    .where("product_id", "==", product_id)
                    .limit(1)
                    .get()
                )
                if len(existing) == 0:
                    pending.append({
                        "order_id": order_id,
                        "product_id": product_id,
                        "store_id": store_id,
                        "product_name": item.get("name", "منتج"),
                        "product_image": item.get("image", ""),
                    })

            if len(pending) >= 5:
                break

        return {"pending": pending}
    except Exception as e:
        print(f"[REVIEW] Error fetching pending reviews: {e}")
        raise HTTPException(status_code=500, detail=str(e))


class CreateReviewRequest(BaseModel):
    order_id: str
    product_id: str
    store_id: str
    rating: int  # 1-5
    comment: Optional[str] = None
    images: Optional[List[str]] = None  # Up to 3 image URLs


@router.post("/reviews")
@limiter.limit("10/minute")
async def create_review(
    request: Request,
    payload: CreateReviewRequest,
    background_tasks: BackgroundTasks,
    user_id: str = Depends(require_authenticated),
):
    """Create a review for a delivered order"""
    if not user_id:
        raise HTTPException(status_code=401, detail="Authentication required")

    if payload.rating < 1 or payload.rating > 5:
        raise HTTPException(status_code=400, detail="Rating must be between 1 and 5")

    try:
        # Check order belongs to user and is delivered
        order_ref = db.collection("orders").document(payload.order_id)
        order_doc = order_ref.get()
        if not order_doc.exists:
            raise HTTPException(status_code=404, detail="Order not found")

        order_data = order_doc.to_dict()
        # Allow admin to review any order
        user_doc_check = db.collection("users").document(user_id).get()
        is_admin = user_doc_check.exists and user_doc_check.to_dict().get("position") == "admin"
        if order_data.get("user_id") != user_id and not is_admin:
            raise HTTPException(status_code=403, detail="Not your order")

        if order_data.get("status") != "delivered":
            raise HTTPException(
                status_code=400, detail="Can only review delivered orders"
            )

        # Check if user already reviewed this product for this order
        existing = (
            db.collection("reviews")
            .where("user_id", "==", user_id)
            .where("order_id", "==", payload.order_id)
            .where("product_id", "==", payload.product_id)
            .limit(1)
            .get()
        )
        if len(existing) > 0:
            raise HTTPException(
                status_code=400, detail="You already reviewed this product"
            )

        # Get user info
        user_doc = db.collection("users").document(user_id).get()
        user_data = user_doc.to_dict() if user_doc.exists else {}

        review_data = {
            "user_id": user_id,
            "user_name": user_data.get("name", "مستخدم"),
            "user_photo": user_data.get("photoURL", user_data.get("photo_url", "")),
            "order_id": payload.order_id,
            "product_id": payload.product_id,
            "store_id": payload.store_id,
            "rating": payload.rating,
            "comment": payload.comment or "",
            "images": (payload.images or [])[:3],  # Max 3 images
            "created_at": firestore.SERVER_TIMESTAMP,
        }

        review_ref = db.collection("reviews").add(review_data)
        review_id = review_ref[1].id

        # Update product average rating
        _update_product_rating(payload.product_id)
        # Update store average rating
        _update_store_rating(payload.store_id)

        # Background: analyze sentiment if comment exists
        if payload.comment and len(payload.comment.strip()) >= 3:
            background_tasks.add_task(
                _analyze_and_store_sentiment, review_id, payload.comment
            )

        return {"id": review_id, "message": "تم إضافة التقييم بنجاح"}

    except HTTPException:
        raise
    except Exception as e:
        print(f"[REVIEW] Error creating review: {e}")
        raise HTTPException(status_code=500, detail=str(e))


def _analyze_and_store_sentiment(review_id: str, comment: str):
    """Background task: analyze sentiment and update the review document."""
    try:
        from services.sentiment import analyze_sentiment

        result = analyze_sentiment(comment)
        if result:
            db.collection("reviews").document(review_id).update(
                {
                    "sentiment": result["label"],
                    "sentiment_score": result["score"],
                }
            )
            print(f"[SENTIMENT] Review {review_id}: {result['label']} ({result['score']})")
    except Exception as e:
        print(f"[SENTIMENT] Background task error for review {review_id}: {e}")


def _update_product_rating(product_id: str):
    """Recalculate product average rating"""
    try:
        reviews = (
            db.collection("reviews")
            .where("product_id", "==", product_id)
            .get()
        )
        if not reviews:
            return

        total = sum(r.to_dict().get("rating", 0) for r in reviews)
        count = len(reviews)
        avg = round(total / count, 1) if count > 0 else 0

        db.collection("products").document(product_id).update(
            {
                "average_rating": avg,
                "review_count": count,
            }
        )
    except Exception as e:
        print(f"[REVIEW] Error updating product rating: {e}")


def _update_store_rating(store_id: str):
    """Recalculate store average rating"""
    try:
        reviews = (
            db.collection("reviews")
            .where("store_id", "==", store_id)
            .get()
        )
        if not reviews:
            return

        total = sum(r.to_dict().get("rating", 0) for r in reviews)
        count = len(reviews)
        avg = round(total / count, 1) if count > 0 else 0

        db.collection("stores").document(store_id).update(
            {
                "average_rating": avg,
                "review_count": count,
            }
        )
    except Exception as e:
        print(f"[REVIEW] Error updating store rating: {e}")


@router.get("/reviews/product/{product_id}")
@limiter.limit("30/minute")
async def get_product_reviews(
    request: Request,
    product_id: str,
    limit: int = 20,
    offset: int = 0,
):
    """Get reviews for a product"""
    try:
        query = (
            db.collection("reviews")
            .where("product_id", "==", product_id)
            .limit(200)
        )
        reviews = query.get()

        results = []
        for r in reviews:
            data = _serialize(r.to_dict())
            data["id"] = r.id
            results.append(data)

        # Sort by created_at descending (in Python to avoid composite index)
        results.sort(key=lambda x: x.get("created_at", ""), reverse=True)
        # Apply pagination
        results = results[offset : offset + limit]

        return {"reviews": results, "count": len(results)}
    except Exception as e:
        print(f"[REVIEW] Error fetching product reviews: {e}")
        raise HTTPException(status_code=500, detail=str(e))


@router.get("/reviews/store/{store_id}")
@limiter.limit("30/minute")
async def get_store_reviews(
    request: Request,
    store_id: str,
    limit: int = 20,
    offset: int = 0,
):
    """Get reviews for a store"""
    try:
        query = (
            db.collection("reviews")
            .where("store_id", "==", store_id)
            .limit(200)
        )
        reviews = query.get()

        results = []
        for r in reviews:
            data = _serialize(r.to_dict())
            data["id"] = r.id
            results.append(data)

        results.sort(key=lambda x: x.get("created_at", ""), reverse=True)
        results = results[offset : offset + limit]

        return {"reviews": results, "count": len(results)}
    except Exception as e:
        print(f"[REVIEW] Error fetching store reviews: {e}")
        raise HTTPException(status_code=500, detail=str(e))


@router.get("/reviews/stats/{store_id}")
@limiter.limit("30/minute")
async def get_store_review_stats(
    request: Request,
    store_id: str,
):
    """Get review statistics for a store"""
    try:
        reviews = (
            db.collection("reviews")
            .where("store_id", "==", store_id)
            .get()
        )

        if not reviews:
            return {
                "average_rating": 0,
                "total_reviews": 0,
                "rating_breakdown": {1: 0, 2: 0, 3: 0, 4: 0, 5: 0},
            }

        breakdown = {1: 0, 2: 0, 3: 0, 4: 0, 5: 0}
        total = 0
        for r in reviews:
            rating = r.to_dict().get("rating", 0)
            total += rating
            if rating in breakdown:
                breakdown[rating] += 1

        count = len(reviews)
        avg = round(total / count, 1) if count > 0 else 0

        return {
            "average_rating": avg,
            "total_reviews": count,
            "rating_breakdown": breakdown,
        }
    except Exception as e:
        print(f"[REVIEW] Error fetching store stats: {e}")
        raise HTTPException(status_code=500, detail=str(e))


@router.get("/reviews/sentiment-stats/{store_id}")
@limiter.limit("30/minute")
async def get_sentiment_stats(
    store_id: str,
    request: Request,
    user_id: str = Depends(require_authenticated),
):
    """Get sentiment analysis statistics for a store's reviews (admin dashboard)."""
    try:
        reviews = (
            db.collection("reviews")
            .where("store_id", "==", store_id)
            .get()
        )

        stats = {"positive": 0, "negative": 0, "neutral": 0, "unanalyzed": 0}
        for r in reviews:
            data = r.to_dict()
            sentiment = data.get("sentiment")
            if sentiment in stats:
                stats[sentiment] += 1
            else:
                stats["unanalyzed"] += 1

        total_analyzed = stats["positive"] + stats["negative"] + stats["neutral"]

        return {
            "store_id": store_id,
            "total_reviews": len(reviews),
            "total_analyzed": total_analyzed,
            "sentiment_counts": {
                "positive": stats["positive"],
                "negative": stats["negative"],
                "neutral": stats["neutral"],
            },
            "sentiment_percentages": {
                "positive": round(stats["positive"] / total_analyzed * 100, 1) if total_analyzed > 0 else 0,
                "negative": round(stats["negative"] / total_analyzed * 100, 1) if total_analyzed > 0 else 0,
                "neutral": round(stats["neutral"] / total_analyzed * 100, 1) if total_analyzed > 0 else 0,
            },
        }
    except Exception as e:
        print(f"[SENTIMENT] Error fetching sentiment stats: {e}")
        raise HTTPException(status_code=500, detail=str(e))


# ── Merchant Reply ────────────────────────────────────────────────────────────

class MerchantReplyRequest(BaseModel):
    reply_text: str


@router.post("/reviews/{review_id}/reply")
@limiter.limit("20/minute")
async def merchant_reply_to_review(
    review_id: str,
    payload: MerchantReplyRequest,
    request: Request,
    user_id: str = Depends(require_authenticated),
):
    """Allow the store owner to post a single reply on a customer review."""
    reply_text = payload.reply_text.strip()
    if not reply_text:
        raise HTTPException(status_code=400, detail="Reply text cannot be empty")

    review_ref = db.collection("reviews").document(review_id)
    review_doc = review_ref.get()
    if not review_doc.exists:
        raise HTTPException(status_code=404, detail="Review not found")

    review_data = review_doc.to_dict()
    store_id = review_data.get("store_id")
    if not store_id:
        raise HTTPException(status_code=422, detail="Review has no store_id")

    store_doc = db.collection("stores").document(store_id).get()
    if not store_doc.exists:
        raise HTTPException(status_code=404, detail="Store not found")

    store_data = store_doc.to_dict()
    user_doc = db.collection("users").document(user_id).get()
    is_admin = user_doc.exists and user_doc.to_dict().get("position") == "admin"
    is_owner = store_data.get("owner_uid") == user_id

    if not is_admin and not is_owner:
        raise HTTPException(status_code=403, detail="Only the store owner can reply to reviews")

    now = datetime.utcnow().isoformat()
    review_ref.update({
        "merchant_reply": reply_text,
        "merchant_replied_at": now,
    })

    return {
        "success": True,
        "review_id": review_id,
        "merchant_reply": reply_text,
        "merchant_replied_at": now,
    }


@router.delete("/reviews/{review_id}/reply")
@limiter.limit("10/minute")
async def delete_merchant_reply(
    review_id: str,
    request: Request,
    user_id: str = Depends(require_authenticated),
):
    """Allow the store owner (or admin) to delete their reply."""
    review_ref = db.collection("reviews").document(review_id)
    review_doc = review_ref.get()
    if not review_doc.exists:
        raise HTTPException(status_code=404, detail="Review not found")

    store_id = review_doc.to_dict().get("store_id")
    store_doc = db.collection("stores").document(store_id).get() if store_id else None
    user_dict = db.collection("users").document(user_id).get().to_dict() or {}
    is_admin = user_dict.get("position") == "admin"
    is_owner = store_doc and store_doc.exists and store_doc.to_dict().get("owner_uid") == user_id

    if not is_admin and not is_owner:
        raise HTTPException(status_code=403, detail="Not authorized")

    review_ref.update({"merchant_reply": None, "merchant_replied_at": None})
    return {"success": True}


@router.get("/reviews/store/{store_id}/mine")
@limiter.limit("30/minute")
async def get_my_store_reviews(
    store_id: str,
    request: Request,
    limit: int = 50,
    offset: int = 0,
    user_id: str = Depends(require_authenticated),
):
    """All reviews for a store — used by the merchant review management screen."""
    store_doc = db.collection("stores").document(store_id).get()
    if not store_doc.exists:
        raise HTTPException(status_code=404, detail="Store not found")

    store_data = store_doc.to_dict()
    user_doc = db.collection("users").document(user_id).get()
    is_admin = user_doc.exists and user_doc.to_dict().get("position") == "admin"
    is_owner = store_data.get("owner_uid") == user_id

    if not is_admin and not is_owner:
        raise HTTPException(status_code=403, detail="Not authorized")

    try:
        reviews_query = (
            db.collection("reviews")
            .where("store_id", "==", store_id)
            .stream()
        )
        reviews = []
        for doc in reviews_query:
            data = {**doc.to_dict(), "id": doc.id}
            reviews.append(_serialize(data))
        reviews.sort(key=lambda r: r.get("created_at", ""), reverse=True)
        reviews = reviews[offset: offset + limit]
        return {"success": True, "reviews": reviews, "count": len(reviews)}
    except Exception as e:
        raise HTTPException(status_code=500, detail=str(e))
