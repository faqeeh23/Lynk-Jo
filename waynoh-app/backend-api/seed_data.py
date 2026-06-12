import os
import sys
import uuid
from datetime import datetime
from google.cloud import firestore

sys.path.append('.')
from services.firebase import db
from services.redis_cache import redis_client

categories_data = [
    {
        "id": "cat_women",
        "name_ar": "نسائي",
        "name_en": "Women",
        "icon_url": "https://images.unsplash.com/photo-1515886657613-9f3515b0c78f?w=400&h=400&fit=crop",
        "order": 1,
        "priority_score": 100,
        "is_active": True,
        "product_count": 5
    },
    {
        "id": "cat_men",
        "name_ar": "رجالي",
        "name_en": "Men",
        "icon_url": "https://images.unsplash.com/photo-1617137968427-85924c800a22?w=400&h=400&fit=crop",
        "order": 2,
        "priority_score": 90,
        "is_active": True,
        "product_count": 5
    },
    {
        "id": "cat_kids",
        "name_ar": "أطفال",
        "name_en": "Kids",
        "icon_url": "https://images.unsplash.com/photo-1519238263530-99abad67b282?w=400&h=400&fit=crop",
        "order": 3,
        "priority_score": 80,
        "is_active": True,
        "product_count": 0
    },
    {
        "id": "cat_beauty",
        "name_ar": "تجميل",
        "name_en": "Beauty",
        "icon_url": "https://images.unsplash.com/photo-1596462502278-27bfdc403348?w=400&h=400&fit=crop",
        "order": 4,
        "priority_score": 70,
        "is_active": True,
        "product_count": 0
    },
    {
        "id": "cat_home",
        "name_ar": "المنزل",
        "name_en": "Home",
        "icon_url": "https://images.unsplash.com/photo-1513694203232-719a280e022f?w=400&h=400&fit=crop",
        "order": 5,
        "priority_score": 60,
        "is_active": True,
        "product_count": 0
    }
]

subcategories_data = [
    {
        "id": "sub_women_dresses",
        "parent_id": "cat_women",
        "name_ar": "فساتين",
        "name_en": "Dresses",
        "icon_url": "https://images.unsplash.com/photo-1595777457583-95e059d581b8?w=200&h=200&fit=crop",
        "order": 1,
        "priority_score": 100,
        "is_active": True,
        "product_count": 3
    },
    {
        "id": "sub_women_shoes",
        "parent_id": "cat_women",
        "name_ar": "أحذية",
        "name_en": "Shoes",
        "icon_url": "https://images.unsplash.com/photo-1543163521-1bf539c55dd2?w=200&h=200&fit=crop",
        "order": 2,
        "priority_score": 90,
        "is_active": True,
        "product_count": 2
    },
    {
        "id": "sub_men_shirts",
        "parent_id": "cat_men",
        "name_ar": "قمصان",
        "name_en": "Shirts",
        "icon_url": "https://images.unsplash.com/photo-1596755094514-f87e32f85e23?w=200&h=200&fit=crop",
        "order": 1,
        "priority_score": 100,
        "is_active": True,
        "product_count": 5
    }
]

products_data = [
    {
        "id": "prod_w_1",
        "name_ar": "فستان سهرة أنيق",
        "name_en": "Elegant Evening Dress",
        "description": "فستان سهرة طويل بلون أحمر غامق، مناسب للحفلات والمناسبات.",
        "price": 45.00,
        "discount_percent": 15.0,
        "shop_id": "shop_1",
        "category_id": "cat_women",
        "category": "نسائي",
        "subcategory_id": "sub_women_dresses",
        "images": ["https://images.unsplash.com/photo-1595777457583-95e059d581b8?w=600&h=800&fit=crop"],
        "sizes": ["S", "M", "L"],
        "colors": ["أحمر", "أسود"],
        "audience": "نسائي",
        "is_active": True,
        "is_new_arrival": True,
        "is_physical_store": True,
        "views": 120,
        "created_at": firestore.SERVER_TIMESTAMP
    },
    {
        "id": "prod_w_2",
        "name_ar": "حذاء كعب عالي",
        "name_en": "High Heels",
        "description": "حذاء كعب عالي للسهرات مريح وأنيق.",
        "price": 25.00,
        "discount_percent": 0.0,
        "shop_id": "shop_1",
        "category_id": "cat_women",
        "category": "نسائي",
        "subcategory_id": "sub_women_shoes",
        "images": ["https://images.unsplash.com/photo-1543163521-1bf539c55dd2?w=600&h=800&fit=crop"],
        "sizes": ["37", "38", "39"],
        "colors": ["بيج"],
        "audience": "نسائي",
        "is_active": True,
        "is_new_arrival": False,
        "is_physical_store": False,
        "views": 85,
        "created_at": firestore.SERVER_TIMESTAMP
    },
    {
        "id": "prod_m_1",
        "name_ar": "قميص كلاسيكي",
        "name_en": "Classic Shirt",
        "description": "قميص رجالي كلاسيكي مناسب للعمل والمناسبات الرسمية.",
        "price": 20.00,
        "discount_percent": 20.0,
        "shop_id": "shop_2",
        "category_id": "cat_men",
        "category": "رجالي",
        "subcategory_id": "sub_men_shirts",
        "images": ["https://images.unsplash.com/photo-1596755094514-f87e32f85e23?w=600&h=800&fit=crop"],
        "sizes": ["M", "L", "XL"],
        "colors": ["أبيض", "أزرق"],
        "audience": "رجالي",
        "is_active": True,
        "is_new_arrival": True,
        "is_physical_store": True,
        "views": 200,
        "created_at": firestore.SERVER_TIMESTAMP
    }
]

faqs_data = [
    {
        "id": "faq_cat_general",
        "category": "عام",
        "order": 1,
        "questions": [
            {"q": "ما هو لينك؟", "a": "لينك هو أكبر محرك بحث للمنتجات في الأردن. يتيح لك البحث عن المنتجات من مختلف المتاجر المحلية والإلكترونية في مكان واحد."},
            {"q": "كيف يعمل لينك؟", "a": "لينك يجمع المنتجات من المتاجر المختلفة ويعرضها لك في مكان واحد. يمكنك البحث عن المنتجات باستخدام الكلمات المفتاحية أو حتى بالصور!"}
        ]
    },
    {
        "id": "faq_cat_account",
        "category": "الحساب",
        "order": 2,
        "questions": [
            {"q": "كيف أنشئ حساب في لينك؟", "a": "يمكنك إنشاء حساب بالضغط على 'تسجيل' في الأعلى، ثم إدخال بريدك الإلكتروني وكلمة المرور."},
            {"q": "نسيت كلمة المرور، ماذا أفعل؟", "a": "في صفحة تسجيل الدخول، اضغط على 'نسيت كلمة المرور' وسنرسل لك رابط لإعادة تعيين كلمة المرور."}
        ]
    }
]

team_members_data = [
    {
        "id": "team_1",
        "name": "Mohammed Al faqeeh",
        "role": "Full Stack Developer",
        "desc": "خبير في بناء الحلول البرمجية المتكاملة وربط الأنظمة لضمان أداء سلس.",
        "color": "#202644",
        "linkedin": "https://linkedin.com/in/mohammed-al-faqeeh-3a67a52a2",
        "image_url": "https://ui-avatars.com/api/?name=Mohammed&background=202644&color=fff"
    },
    {
        "id": "team_2",
        "name": "Ahmed Hussein",
        "role": "Full Stack Developer",
        "desc": "متخصص في هندسة السيرفرات وقواعد البيانات وعمليات الـ Cloud المتطورة.",
        "color": "#FF8F5E",
        "linkedin": "https://linkedin.com/in/ahamd-hussein-7bb1802b4",
        "image_url": "https://ui-avatars.com/api/?name=Ahmed&background=FF8F5E&color=fff"
    },
    {
        "id": "team_3",
        "name": "Aiham Bawaneh",
        "role": "AI Engineer",
        "desc": "متخصص في تطوير خوارزميات الذكاء الاصطناعي وتعلم الآلة.",
        "color": "#8B5CF6",
        "linkedin": "https://linkedin.com/in/aiham-bawaneh",
        "image_url": "https://ui-avatars.com/api/?name=Aiham&background=8B5CF6&color=fff"
    }
]

app_info_data = [
    {
        "id": "about_us",
        "key": "about_us",
        "values": {
            "ar": "نحن مجموعة من المطورين الشغوفين، اجتمعنا لتقديم تجربة تسوق رقمية تجمع بين الذكاء البرمجي والتصميم العصري.",
            "en": "We are a group of passionate developers, gathered to provide a digital shopping experience that combines programming intelligence and modern design."
        }
    },
    {
        "id": "contact_info",
        "key": "contact_info",
        "values": {
            "email": "support@lynkjo.com",
            "whatsapp": "962789132084",
            "website": "www.lynkjo.com"
        }
    },
    {
        "id": "privacy_policy",
        "key": "privacy_policy",
        "values": {
            "ar": "سياسة الخصوصية الخاصة بنا تضمن حماية بياناتك...",
            "en": "Our privacy policy ensures the protection of your data..."
        }
    }
]

def seed():
    batch = db.batch()
    
    # 1. Add Main Categories
    print("Seeding Main Categories...")
    for cat in categories_data:
        doc_ref = db.collection('categories').document(cat['id'])
        batch.set(doc_ref, cat)
        
    # 2. Add Subcategories
    print("Seeding Subcategories...")
    for sub in subcategories_data:
        doc_ref = db.collection('subcategories').document(sub['id'])
        batch.set(doc_ref, sub)
        
    # 3. Add Products
    print("Seeding Products...")
    for prod in products_data:
        doc_ref = db.collection('products').document(prod['id'])
        batch.set(doc_ref, prod)
        
    # 4. Add Shops
    shop_ref = db.collection('stores').document('shop_1')
    batch.set(shop_ref, {
        "id": "shop_1",
        "name_ar": "بوتيك الأناقة",
        "name_en": "Elegance Boutique",
        "logo": "https://ui-avatars.com/api/?name=Elegance&background=202644&color=fff",
        "is_active": True,
        "is_physical": True,
        "city": "Amman"
    })
    
    shop2_ref = db.collection('stores').document('shop_2')
    batch.set(shop2_ref, {
        "id": "shop_2",
        "name_ar": "معرض الرجال",
        "name_en": "Men Gallery",
        "logo": "https://ui-avatars.com/api/?name=Men&background=E8453C&color=fff",
        "is_active": True,
        "is_physical": False,
        "city": "Amman"
    })

    # 5. Add FAQs
    print("Seeding FAQs...")
    for faq in faqs_data:
        doc_ref = db.collection('faqs').document(faq['id'])
        batch.set(doc_ref, faq)

    # 6. Add Team Members
    print("Seeding Team Members...")
    for member in team_members_data:
        doc_ref = db.collection('team_members').document(member['id'])
        batch.set(doc_ref, member)

    # 7. Add App Info
    print("Seeding App Info...")
    for info in app_info_data:
        doc_ref = db.collection('app_info').document(info['id'])
        batch.set(doc_ref, info)

    print("Committing batch...")
    batch.commit()
    print("Done!")
    
    if redis_client:
        redis_client.flushall()
        print("Cleared redis cache.")

if __name__ == '__main__':
    seed()
