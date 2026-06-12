"""
سكريبت ترحيل قيم حقل audience من العربي إلى الإنجليزي في Firestore.

الاستخدام:
    cd waynoh-app/backend-api
    python migrate_audience.py

⚠️  تنويه: يُفضل أخذ نسخة احتياطية (Backup) قبل التشغيل.
"""

import sys
import os

# Use the project's existing Firebase setup so we don't need a separate key file
sys.path.append(os.path.dirname(os.path.abspath(__file__)))
from services.firebase import db  # reuse existing initialized Firestore client

# ── Value mapping: Arabic (legacy) → English (canonical) ──────────────────────
LEGACY_AUDIENCE_MAP = {
    "نسائي": "women",
    "رجالي": "men",
    "أطفال": "kids",
    "للجميع": "unisex",
}

VALID_ENGLISH = {"women", "men", "kids", "unisex"}


def migrate_audiences(dry_run: bool = False):
    """
    Scan all products and migrate legacy Arabic audience values to English.

    Args:
        dry_run: If True, only prints what would change without writing to Firestore.
    """
    mode = "🔎 DRY RUN (لن يتم حفظ أي تغيير)" if dry_run else "✏️  LIVE (سيتم الحفظ فعلاً)"
    print(f"{'='*50}")
    print(f"  Audience Migration Script  —  {mode}")
    print(f"{'='*50}\n")

    products_ref = db.collection("products")
    docs = list(products_ref.stream())

    batch = db.batch()
    updated_count = 0
    skipped_count = 0
    total_scanned = len(docs)

    for doc in docs:
        data = doc.to_dict()
        current_audience = data.get("audience")

        if current_audience in LEGACY_AUDIENCE_MAP:
            new_audience = LEGACY_AUDIENCE_MAP[current_audience]
            print(f"  🔄  {doc.id[:20]:22s} | '{current_audience}' → '{new_audience}'")
            if not dry_run:
                batch.update(doc.reference, {"audience": new_audience})
            updated_count += 1

            # Commit each 500 docs (Firestore batch limit)
            if updated_count > 0 and updated_count % 500 == 0 and not dry_run:
                batch.commit()
                print(f"\n  ⏳ Committed {updated_count} updates so far...\n")
                batch = db.batch()

        elif current_audience in VALID_ENGLISH or current_audience is None:
            skipped_count += 1  # Already correct or empty — skip silently
        else:
            print(f"  ⚠️  {doc.id[:20]:22s} | مجهول: '{current_audience}' — تم تخطيه")
            skipped_count += 1

    # Commit remaining
    if updated_count > 0 and updated_count % 500 != 0 and not dry_run:
        batch.commit()

    print(f"\n{'─'*50}")
    print(f"  📊 تقرير النتائج")
    print(f"{'─'*50}")
    print(f"  🔍 إجمالي المنتجات المفحوصة :  {total_scanned}")
    print(f"  ✅ منتجات تم {'محاكاة ' if dry_run else ''}تحديثها  :  {updated_count}")
    print(f"  ⏭️  منتجات تم تخطيها         :  {skipped_count}")
    if not dry_run and updated_count > 0:
        print(f"\n  🎉 اكتملت العملية! قاعدة البيانات الآن موحّدة.")
    elif dry_run:
        print(f"\n  ℹ️  شغّل بدون --dry-run لتطبيق التغييرات فعلاً.")
    else:
        print(f"\n  ✅ لا توجد قيم تحتاج تحديث.")
    print(f"{'='*50}\n")


if __name__ == "__main__":
    # Pass --dry-run as argument to preview without saving
    dry = "--dry-run" in sys.argv
    migrate_audiences(dry_run=dry)
