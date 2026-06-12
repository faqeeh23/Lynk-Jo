"""
سكريبت تصحيح شامل لجميع المشاكل المكتشفة في الداتا بيز.

المشاكل التي يعالجها:
  1. audience = "woman" (typo) → "women"
  2. category = "نسائي" / "رجالي" (خطأ: هي قيم audience)
     → نقل القيمة إلى audience وضبط category = "ملابس"
  3. "احذية" → "أحذية"  |  "اكسسوارات" → "إكسسوارات"
  4. isActive مفقود (18 منتج) → يُضبط على True إذا لم يوجد
  5. is_active → ينسخ قيمتها إلى isActive ويكمل

الاستخدام:
    python fix_products.py --dry-run   # معاينة بدون حفظ
    python fix_products.py             # تطبيق فعلي
"""

import sys, os
sys.path.append(os.path.dirname(os.path.abspath(__file__)))
from services.firebase import db

DRY_RUN = "--dry-run" in sys.argv

# ── Fixed mappings ─────────────────────────────────────────────────────────────

AUDIENCE_TYPOS = {
    "woman": "women",
    "man":   "men",
    "kid":   "kids",
    "نسائي": "women",
    "رجالي": "men",
    "أطفال": "kids",
    "للجميع":"unisex",
    "all":   "unisex",
}

CATEGORY_SPELLING = {
    "احذية":      "أحذية",
    "اكسسوارات":  "إكسسوارات",
    "نسائي":      "ملابس",   # wrong field — should never be category
    "رجالي":      "ملابس",   # wrong field — should never be category
}

# When category is an audience value, set the audience accordingly
CATEGORY_TO_AUDIENCE = {
    "نسائي": "women",
    "رجالي": "men",
}

VALID_AUDIENCES = {"women", "men", "kids", "unisex"}


def fix_all(dry_run=False):
    mode = "🔎 DRY RUN" if dry_run else "✏️  LIVE"
    print(f"\n{'═'*60}")
    print(f"  Fix All Script  [{mode}]")
    print(f"{'═'*60}\n")

    docs = list(db.collection("products").stream())
    print(f"  📦 {len(docs)} منتج مُحمَّل\n")

    batch = db.batch()
    fix_count = 0

    for doc in docs:
        data = doc.to_dict()
        fixes = {}
        notes = []

        # ── 1. audience typos ──────────────────────────────────────────────
        raw_aud = (data.get("audience") or "").strip()
        mapped_aud = AUDIENCE_TYPOS.get(raw_aud)
        if mapped_aud and mapped_aud != raw_aud:
            fixes["audience"] = mapped_aud
            notes.append(f"audience '{raw_aud}'→'{mapped_aud}'")

        # ── 2. category wrongly set to an audience value ───────────────────
        raw_cat = (data.get("category") or "").strip()
        if raw_cat in CATEGORY_TO_AUDIENCE:
            # Move to audience (if not already set correctly)
            intended_audience = CATEGORY_TO_AUDIENCE[raw_cat]
            current_audience = fixes.get("audience") or (data.get("audience") or "").strip()
            if current_audience not in VALID_AUDIENCES:
                fixes["audience"] = intended_audience
                notes.append(f"audience (from category) →'{intended_audience}'")
            # Fix category itself
            fixes["category"] = "ملابس"
            notes.append(f"category '{raw_cat}'→'ملابس'")
        elif raw_cat in CATEGORY_SPELLING:
            fixes["category"] = CATEGORY_SPELLING[raw_cat]
            notes.append(f"category '{raw_cat}'→'{CATEGORY_SPELLING[raw_cat]}'")

        # ── 3. isActive missing / is_active inconsistency ──────────────────
        has_is_active_old = data.get("is_active")  # snake_case (wrong field name)
        has_isActive      = data.get("isActive")   # camelCase (correct)

        if has_isActive is None:
            # Set isActive based on is_active (if present), default True
            new_val = bool(has_is_active_old) if has_is_active_old is not None else True
            fixes["isActive"] = new_val
            notes.append(f"isActive →{new_val} (was missing)")

        # ── Apply ──────────────────────────────────────────────────────────
        if fixes:
            fix_count += 1
            note_str = " | ".join(notes)
            print(f"  🔄  {doc.id[:22]:24s} {note_str}")
            if not dry_run:
                batch.update(doc.reference, fixes)

        # Batch limit
        if fix_count > 0 and fix_count % 500 == 0 and not dry_run:
            batch.commit()
            print(f"\n  ⏳ Committed {fix_count} so far...\n")
            batch = db.batch()

    # Final commit
    if fix_count > 0 and not dry_run:
        batch.commit()

    print(f"\n{'─'*60}")
    if fix_count == 0:
        print("  ✅ لا توجد مشاكل — كل شيء موحّد!")
    else:
        verb = "ستتم معالجة" if dry_run else "تمت معالجة"
        print(f"  ✅  {verb} {fix_count} منتج.")
        if dry_run:
            print("  ℹ️   شغّل بدون --dry-run لتطبيق التغييرات فعلاً.")
    print(f"{'─'*60}\n")


if __name__ == "__main__":
    fix_all(dry_run=DRY_RUN)
