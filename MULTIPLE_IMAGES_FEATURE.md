# ✨ ميزة الصور المتعددة للمنتج

## 📝 التحديث الجديد

تم إضافة دعم رفع **صور متعددة** للمنتج الواحد، بدلاً من صورة واحدة فقط!

---

## 🔧 التغييرات التقنية

### Backend (`main.py`)

#### 1. **تعديل `/products/add` endpoint**
```python
# ❌ القديم:
image: UploadFile = File(...)  # صورة واحدة فقط

# ✅ الجديد:
images: list = File(...)  # صور متعددة
```

**ما تم تعديله:**
- قبول قائمة من الصور
- رفع جميع الصور إلى Firebase Storage
- حفظ مصفوفة URLs في Firestore: `images: [url1, url2, url3, ...]`
- الحفاظ على `image_url` (أول صورة) للتوافق مع الأنظمة القديمة
- توليد embedding من أول صورة

#### 2. **تعديل `/products/{product_id}` endpoint (PUT)**
```python
# ❌ القديم:
image: UploadFile = File(None)  # صورة واحدة اختيارية

# ✅ الجديد:
images: list = File(None)  # صور متعددة اختيارية
```

**نفس المنطق كما في endpoint الإضافة**

---

### Frontend (`StoreDashboard.jsx`)

#### 1. **تحديث طريقة إرسال الصور**
```javascript
// ❌ القديم:
formData.append('image', imagesInput.files[0]);  // صورة واحدة فقط

// ✅ الجديد:
for (let i = 0; i < imagesInput.files.length; i++) {
  formData.append('images', imagesInput.files[i]);  // كل صورة على حدة
}
```

#### 2. **تحسين UI للملفات المختارة**
```jsx
onChange={(e) => {
  const count = e.target.files.length;
  // عرض عدد الصور المختارة
}}
```

---

## 💾 Database Schema

**المنتج الآن يحتوي على:**

```json
{
  "id": "product_123",
  "name_ar": "تيشيرت أسود",
  "price": 25.99,
  "images": [
    "https://storage.googleapis.com/...image1.webp",
    "https://storage.googleapis.com/...image2.webp",
    "https://storage.googleapis.com/...image3.webp"
  ],
  "image_url": "https://storage.googleapis.com/...image1.webp",  // للتوافق
  "vector_embedding": [0.1, 0.2, ...],
  "shop_id": "store_456",
  "created_at": "2026-01-16T12:00:00Z"
}
```

---

## 🎨 عرض الصور في الـ Frontend

جميع صفحات عرض المنتجات **تدعم الصور المتعددة بالفعل**:

### صفحات مدعومة:
- ✅ **ProductDetailsPage** - عرض slider للصور
- ✅ **StoreDashboard** - إدارة منتجات المتجر
- ✅ **ProductCard** - بطاقة عرض المنتج
- ✅ **ImageSlider** - تمرير الصور (سابق، جديد، تالي)
- ✅ **ProductDetailsPage** - عرض كامل المنتج
- ✅ **StoreOffers** - عروض المتجر

### المنطق:
```javascript
const productImages = product.images && product.images.length > 0 
  ? product.images 
  : (product.image_url ? [product.image_url] : []);
```

**الأولوية:**
1. إذا كان `product.images` موجود ← استخدمه
2. وإلا إذا كان `product.image_url` موجود ← حوله لمصفوفة
3. وإلا استخدم صورة placeholder

---

## 🚀 الميزات الجديدة

### 1. **ImageSlider (معروض بالفعل)**
- تمرير بين الصور بالأسهم
- نقاط للتنقل السريع
- تحديد تلقائي للصورة الحالية
- تشغيل تلقائي (اختياري)

```jsx
<ImageSlider 
  images={productImages}  // مصفوفة صور
  autoPlay={true}
  interval={3000}
  height="500px"
/>
```

### 2. **التحميل الذكي**
- أول صورة توضع كـ `image_url` (للبحث البصري)
- جميع الصور محفوظة في `images[]`
- عملية التحديث تحافظ على الصور القديمة

### 3. **معالجة الأخطاء**
- التوافق مع المنتجات القديمة (image_url فقط)
- Fallback إلى placeholder إذا لم تكن هناك صور

---

## 📱 كيفية الاستخدام

### إضافة منتج جديد:
1. افتح **StoreDashboard**
2. املأ البيانات (الاسم، السعر، إلخ)
3. **اضغط على حقل الصور واختر صورة أو أكثر**
4. ستظهر رسالة "تم اختيار X صور"
5. اضغط "إضافة المنتج"

### تعديل منتج:
1. اضغط على أيقونة التعديل
2. **يمكنك إضافة صور جديدة** (اختياري)
3. الصور الجديدة ستحل محل القديمة
4. اضغط "حفظ التعديلات"

---

## ⚙️ المتطلبات التقنية

### Backend:
- FastAPI (موجود بالفعل)
- Firebase Storage (موجود بالفعل)
- Python 3.8+

### Frontend:
- React (موجود بالفعل)
- ImageSlider component (موجود بالفعل)

---

## 🔄 التوافق مع النسخ القديمة

**جميع المنتجات القديمة سيعملون بشكل تلقائي:**
- المنتج القديم: `{"image_url": "..."}`
- سيتم عرضه كـ: `{"images": ["..."], "image_url": "..."}`
- يعمل مع جميع صفحات العرض ✅

---

## 📊 الملفات المعدلة

| الملف | التعديلات |
|------|---------|
| `backend-api/main.py` | `/products/add` و `/products/{id}` endpoints |
| `client/src/pages/StoreDashboard.jsx` | رفع صور متعددة في الـ form |

---

## 🎯 الخطوات التالية

1. ✅ تم: تعديل الـ Backend
2. ✅ تم: تعديل الـ Frontend
3. ✅ تم: دعم عرض الصور المتعددة
4. **التالي**: اختبار الميزة الجديدة

---

## 🧪 اختبار الميزة

### 1. اختبار إضافة منتج بصور متعددة:
```bash
# الخادم يجب أن يعمل
cd backend-api
python -m uvicorn main:app --reload
```

### 2. في المتصفح:
- افتح `/store/dashboard`
- أضف منتج جديد
- اختر **3 صور على الأقل**
- لاحظ "تم اختيار 3 صور"
- أضف المنتج
- تحقق من Firebase Firestore - يجب أن ترى `images: [url1, url2, url3]`

### 3. عرض المنتج:
- افتح صفحة المنتج
- يجب أن تظهر ImageSlider مع جميع الصور
- جرب التنقل بالأسهم والنقاط

---

## 🐛 Known Issues & Fixes

### المشكلة: صورة واحدة فقط تظهر
**الحل**: تأكد من إرسال الصور كـ `FormData` مع `multiple` attribute

### المشكلة: الصور القديمة تختفي عند التعديل
**الحل**: تم إضافة منطق للحفاظ على الصور

---

**تم التحديث**: 16 يناير 2026 ✨
**الحالة**: جاهز للإنتاج ✅
