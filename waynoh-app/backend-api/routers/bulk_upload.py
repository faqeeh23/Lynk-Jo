from fastapi import APIRouter, HTTPException, Depends, UploadFile, File, Request
from auth_middleware import require_authenticated
from services.firebase import db, firestore
from limiter import limiter
import io
import uuid
from datetime import datetime, timezone

router = APIRouter(tags=["Bulk Upload"])


@router.post("/merchant/products/bulk-upload")
@limiter.limit("3/minute")
async def bulk_upload_products(
    request: Request,
    file: UploadFile = File(...),
    user_id: str = Depends(require_authenticated),
):
    """Bulk import products from CSV or XLSX file

    Expected columns: name_ar, price, category, description, sizes, colors, quantity
    Optional columns: name_en, audience, season, discount_percent
    """
    if not user_id:
        raise HTTPException(status_code=401, detail="Authentication required")

    # Verify user is a merchant
    user_doc = db.collection("users").document(user_id).get()
    if not user_doc.exists:
        raise HTTPException(status_code=403, detail="User not found")

    user_data = user_doc.to_dict()
    if user_data.get("position") not in ["store", "admin"]:
        raise HTTPException(status_code=403, detail="Not authorized as merchant")

    # Find the user's store
    user_email = user_data.get("email")
    if not user_email:
        raise HTTPException(status_code=400, detail="User email not found")

    stores_query = db.collection("stores").where("email", "==", user_email).limit(1).stream()
    store_id = None
    for s in stores_query:
        store_id = s.id

    if not store_id:
        raise HTTPException(status_code=404, detail="لم يتم العثور على متجرك")

    # Read file
    content = await file.read()
    filename = file.filename or ""

    try:
        import pandas as pd

        if filename.endswith(".xlsx") or filename.endswith(".xls"):
            df = pd.read_excel(io.BytesIO(content), engine="openpyxl")
        elif filename.endswith(".csv"):
            df = pd.read_csv(io.BytesIO(content))
        else:
            raise HTTPException(
                status_code=400,
                detail="صيغة الملف غير مدعومة. يرجى رفع ملف CSV أو XLSX",
            )
    except HTTPException:
        raise
    except Exception as e:
        raise HTTPException(
            status_code=400, detail=f"فشل في قراءة الملف: {str(e)}"
        )

    # Validate required columns
    required = ["name_ar", "price"]
    missing = [col for col in required if col not in df.columns]
    if missing:
        raise HTTPException(
            status_code=400,
            detail=f"أعمدة مطلوبة غير موجودة: {', '.join(missing)}",
        )

    # Process rows
    successes = 0
    errors = []
    now_iso = datetime.now(timezone.utc).isoformat()

    batch = db.batch()
    batch_count = 0

    for idx, row in df.iterrows():
        try:
            name = str(row.get("name_ar", "")).strip()
            price_val = row.get("price")

            if not name:
                errors.append(f"صف {idx + 2}: اسم المنتج فارغ")
                continue

            try:
                price = float(price_val)
            except (ValueError, TypeError):
                errors.append(f"صف {idx + 2}: السعر غير صالح ({price_val})")
                continue

            # Build product document
            product_data = {
                "name_ar": name,
                "price": price,
                "shop_id": store_id,
                "isActive": True,
                "views": 0,
                "images": [],
                "created_at": now_iso,
                "updated_at": now_iso,
            }

            # Optional fields
            if "name_en" in df.columns and pd.notna(row.get("name_en")):
                product_data["name_en"] = str(row["name_en"]).strip()

            if "description" in df.columns and pd.notna(row.get("description")):
                product_data["description"] = str(row["description"]).strip()

            if "category" in df.columns and pd.notna(row.get("category")):
                product_data["category"] = str(row["category"]).strip()

            if "quantity" in df.columns and pd.notna(row.get("quantity")):
                product_data["quantity"] = str(int(row["quantity"]))

            if "sizes" in df.columns and pd.notna(row.get("sizes")):
                product_data["sizes"] = str(row["sizes"]).strip()

            if "colors" in df.columns and pd.notna(row.get("colors")):
                product_data["colors"] = str(row["colors"]).strip()

            if "audience" in df.columns and pd.notna(row.get("audience")):
                product_data["audience"] = str(row["audience"]).strip()

            if "season" in df.columns and pd.notna(row.get("season")):
                product_data["season"] = str(row["season"]).strip()

            if "discount_percent" in df.columns and pd.notna(
                row.get("discount_percent")
            ):
                try:
                    product_data["discount_percent"] = float(row["discount_percent"])
                except (ValueError, TypeError):
                    pass

            # Generate a product code
            product_data["product_code"] = f"LNK-{uuid.uuid4().hex[:6].upper()}"

            # Add to batch
            new_ref = db.collection("products").document()
            batch.set(new_ref, product_data)
            batch_count += 1
            successes += 1

            # Firestore batch limit is 500
            if batch_count >= 400:
                batch.commit()
                batch = db.batch()
                batch_count = 0

        except Exception as e:
            errors.append(f"صف {idx + 2}: {str(e)}")

    # Commit remaining
    if batch_count > 0:
        batch.commit()

    return {
        "success": True,
        "imported": successes,
        "total_rows": len(df),
        "errors": errors[:20],  # Return max 20 errors to avoid huge response
    }
