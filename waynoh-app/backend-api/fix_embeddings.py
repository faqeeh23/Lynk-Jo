"""
Quick script to generate missing embeddings for all products.
Run: python fix_embeddings.py

Requires the AI microservice to be reachable via AI_SERVICE_URL env var
(default http://localhost:8001).
"""
import asyncio
import numpy as np
import httpx
from services.firebase import db
from services import ai_client as ai_search


async def main():
    print("🔄 Checking AI service status...")
    status = await ai_search.get_status()
    if not status.get("loaded"):
        print(f"⚠️ AI service not ready (status={status}). Triggering reload...")
        await ai_search.load_ai_models()
        print("⏳ Wait a few seconds for models to load, then re-run this script.")
        return

    print("📊 Checking products...")
    products = list(db.collection("products").stream())

    missing = []
    has_embedding = 0
    for p in products:
        data = p.to_dict()
        if data.get("vector_embedding"):
            has_embedding += 1
        else:
            missing.append((p.id, data))

    print(f"✅ Products with embedding: {has_embedding}")
    print(f"❌ Products WITHOUT embedding: {len(missing)}")

    if not missing:
        print("🎉 All products already have embeddings!")
        return

    generated = 0
    failed = 0

    async with httpx.AsyncClient(timeout=20.0) as client:
        for product_id, data in missing:
            try:
                image_url = data.get("image_url")
                if not image_url and data.get("images"):
                    image_url = data["images"][0] if isinstance(data["images"], list) else None

                if not image_url:
                    print(f"  ⚠️ Skip {product_id}: no image URL")
                    failed += 1
                    continue

                print(f"  🔄 Generating for {product_id} ({data.get('name_ar', 'Unknown')})...")

                response = await client.get(image_url)
                if response.status_code != 200:
                    print(f"  ⚠️ Skip {product_id}: image download failed ({response.status_code})")
                    failed += 1
                    continue

                vec = await ai_search.generate_embedding(response.content)
                vec = vec / np.linalg.norm(vec)

                update_payload = {"vector_embedding": vec.tolist()}

                if not data.get("category_ai"):
                    try:
                        label, conf = await ai_search.classify_image(response.content)
                        update_payload["category_ai"] = label
                        print(f"    → AI classified as: {label} ({conf:.2f})")
                    except Exception:
                        pass

                db.collection("products").document(product_id).update(update_payload)

                cat_source = data.get("category_ai") or update_payload.get("category_ai", "")
                cat = cat_source.split("_")[0] if isinstance(cat_source, str) else ""
                await ai_search.add_to_index(
                    product_id,
                    vec,
                    cat,
                    data.get("category_ai") or update_payload.get("category_ai"),
                )

                generated += 1
                print(f"  ✅ Done ({generated}/{len(missing)})")

            except Exception as e:
                print(f"  ❌ Failed {product_id}: {e}")
                failed += 1

    print("\n💾 Saving FAISS indexes...")
    await ai_search.save_partitioned_indexes()

    total = await ai_search.get_total_indexed()
    print(f"\n🎉 Complete!")
    print(f"   ✅ Generated: {generated}")
    print(f"   ❌ Failed: {failed}")
    print(f"   📊 Total indexed now: {total}")


if __name__ == "__main__":
    asyncio.run(main())
