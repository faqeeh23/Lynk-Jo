"""
سكريبت تدقيق شامل لكل قيم الداتا بيز (Firestore - products collection).

يطبع تقريراً بجميع القيم الفريدة لكل حقل، ثم يصحّح التسميات غير الموحّدة.

الاستخدام:
    python audit_products.py           # فحص وتصحيح (Live)
    python audit_products.py --dry-run # فحص فقط بدون حفظ
    python audit_products.py --report  # تقرير فقط (لا تغييرات)
"""

import sys, os
sys.path.append(os.path.dirname(os.path.abspath(__file__)))
from services.firebase import db

DRY_RUN   = "--dry-run" in sys.argv
REPORT_ONLY = "--report" in sys.argv

# ═══════════════════════════════════════════════════════════════════════════════
# Canonical mappings  (any legacy value → canonical value)
# ═══════════════════════════════════════════════════════════════════════════════

AUDIENCE_MAP = {
    # Arabic legacy
    "نسائي":  "women",
    "رجالي":  "men",
    "أطفال":  "kids",
    "للجميع": "unisex",
    # Typos / variants
    "woman":   "women",
    "man":     "men",
    "kid":     "kids",
    "children":"kids",
    "child":   "kids",
    "boys":    "kids",
    "girls":   "kids",
    "all":     "unisex",
    "both":    "unisex",
    "unisex":  "unisex",   # already correct → no-op
    "women":   "women",
    "men":     "men",
    "kids":    "kids",
}

CATEGORY_MAP = {
    # Standardize to Arabic (as stored correctly in Firestore)
    "clothes":  "ملابس",
    "clothing": "ملابس",
    "perfumes": "عطور",
    "perfume":  "عطور",
    "beauty":   "تجميل",
    "shoes":    "أحذية",
    "bags":     "حقائب",
    "accessories": "إكسسوارات",
    "gifts":    "هدايا",
    # Consistent Arabic (no-op but good to confirm)
    "ملابس":    "ملابس",
    "عطور":     "عطور",
    "تجميل":    "تجميل",
    "أحذية":    "أحذية",
    "حقائب":    "حقائب",
    "إكسسوارات":"إكسسوارات",
    "هدايا":    "هدايا",
}

# isActive field name — some docs use 'is_active', should be 'isActive'
# (we fix by copying value and removing old key)

# ═══════════════════════════════════════════════════════════════════════════════

def collect_uniques(docs, field):
    vals = {}
    for doc_id, data in docs:
        v = data.get(field)
        key = str(v).strip() if v is not None else "__None__"
        vals.setdefault(key, 0)
        vals[key] += 1
    return vals


def print_report(docs):
    fields_to_audit = [
        "audience", "category", "clothing_type", "isActive", "is_active",
        "season", "processing_status",
    ]
    print("\n" + "═"*60)
    print("  📋 AUDIT REPORT — Unique values per field")
    print("═"*60)
    for field in fields_to_audit:
        uniques = collect_uniques(docs, field)
        if all(k == "__None__" for k in uniques):
            continue
        print(f"\n  [{field}]")
        for val, count in sorted(uniques.items(), key=lambda x: -x[1]):
            marker = " ✅" if val != "__None__" else " ·"
            print(f"    {val:30s} × {count}{marker}")
    print("\n" + "═"*60 + "\n")


def migrate(docs, dry_run=False):
    mode = "DRY RUN" if dry_run else "LIVE"
    print(f"  {'─'*50}")
    print(f"  🔧 AUTO-FIX  [{mode}]")
    print(f"  {'─'*50}")

    batch = db.batch()
    total_fixes = 0

    for doc_id, data, ref in docs:
        fixes = {}

        # 1. audience
        aud = (data.get("audience") or "").strip()
        aud_lower = aud.lower()
        if aud_lower != aud:
            # normalize casing
            aud = aud_lower
        canonical_aud = AUDIENCE_MAP.get(aud)
        if canonical_aud and canonical_aud != data.get("audience"):
            fixes["audience"] = canonical_aud

        # 2. category
        cat = (data.get("category") or "").strip()
        canonical_cat = CATEGORY_MAP.get(cat)
        if canonical_cat and canonical_cat != cat:
            fixes["category"] = canonical_cat

        # 3. isActive / is_active field name inconsistency
        if "is_active" in data and "isActive" not in data:
            fixes["isActive"] = data["is_active"]
            # We can't delete fields with batch.update easily, just set correct key

        # 4. Strip whitespace from string fields
        for field in ("clothing_type", "season", "perfume_volume", "quantity"):
            val = data.get(field)
            if isinstance(val, str) and val != val.strip():
                fixes[field] = val.strip()

        if fixes:
            total_fixes += 1
            desc = ", ".join(f"{k}: '{data.get(k)}' → '{v}'" for k, v in fixes.items())
            print(f"  🔄  {doc_id[:22]:24s} | {desc}")
            if not dry_run:
                batch.update(ref, fixes)

        if total_fixes > 0 and total_fixes % 500 == 0 and not dry_run:
            batch.commit()
            print(f"\n  ⏳ Committed {total_fixes} updates...\n")
            batch = db.batch()

    # Commit remainder
    if total_fixes > 0 and not dry_run:
        batch.commit()

    if total_fixes == 0:
        print("  ✅ لا توجد قيم تحتاج تصحيح — كل شيء موحّد!")
    else:
        status = "ستتم" if dry_run else "تمت"
        print(f"\n  {'─'*50}")
        print(f"  ✅  {status} معالجة {total_fixes} منتج{'ات' if total_fixes > 1 else ''}.")
        if dry_run:
            print("  ℹ️   شغّل بدون --dry-run لتطبيق هذه التغييرات.")
    print(f"  {'─'*50}\n")

    return total_fixes


if __name__ == "__main__":
    print("\n  🚀 جاري تحميل جميع المنتجات من Firestore...\n")

    raw_docs = list(db.collection("products").stream())
    docs_data   = [(d.id, d.to_dict()) for d in raw_docs]       # for report
    docs_full   = [(d.id, d.to_dict(), d.reference) for d in raw_docs]  # for fixes

    print(f"  📦 تم تحميل {len(raw_docs)} منتج\n")

    # Step 1: Report
    print_report(docs_data)

    # Step 2: Fix (unless --report only)
    if not REPORT_ONLY:
        migrate(docs_full, dry_run=DRY_RUN)
