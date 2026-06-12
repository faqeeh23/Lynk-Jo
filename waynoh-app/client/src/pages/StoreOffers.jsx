import React, { useEffect, useState } from 'react';
import Swal from 'sweetalert2';
import { useNavigate } from 'react-router-dom';
import { FaArrowRight, FaPercent, FaTag } from 'react-icons/fa';
import './StoreOffers.css';
import { buildApiUrl } from '../api';
import { getFreshToken } from '../session';
import { getApiErrorMessage } from '../utils/apiErrors';

export default function StoreOffers({ user }) {
  const navigate = useNavigate();
  const [store, setStore] = useState(null);
  const [products, setProducts] = useState([]);
  const [selectedIds, setSelectedIds] = useState(new Set());
  const [discountPercent, setDiscountPercent] = useState(10);
  const [discountStart, setDiscountStart] = useState('');
  const [discountEnd, setDiscountEnd] = useState('');
  const [discountNote, setDiscountNote] = useState('');
  const [loading, setLoading] = useState(true);
  const [saving, setSaving] = useState(false);
  const [error, setError] = useState(null);

  useEffect(() => {
    const fetchStoreData = async () => {
      try {
        setError(null);
        const response = await fetch(buildApiUrl('/stores'));
        if (!response.ok) {
          throw new Error('فشل في جلب بيانات المتاجر');
        }
        const data = await response.json();
        const stores = data.stores || [];
        // Improved matching logic: Try ID first (if available), then case-insensitive email
        const myStore = stores.find((s) => {
          const emailMatch = s.email?.toLowerCase() === user.email?.toLowerCase();
          const idMatch = user.store_id && String(s.id) === String(user.store_id);
          return idMatch || emailMatch;
        });
        setStore(myStore);
        if (myStore) {
          await fetchProducts(myStore.id);
        }
      } catch (err) {
        console.error('Error fetching store:', err);
        setError('تعذر الاتصال بالخادم. يرجى التأكد من تشغيل الباك اند (Backend).');
      } finally {
        setLoading(false);
      }
    };

    fetchStoreData();
  }, [user]);

  const fetchProducts = async (storeId) => {
    try {
      const response = await fetch(buildApiUrl(`/products?shop_id=${storeId}`));
      if (response.ok) {
        const data = await response.json();
        const allProducts = data.products || [];
        setProducts(allProducts.filter((p) => p.shop_id === storeId));
      } else {
        setProducts([]);
      }
    } catch (err) {
      console.error('Error fetching products:', err);
      setProducts([]);
    }
  };

  const toggleSelection = (productId) => {
    setSelectedIds((prev) => {
      const next = new Set(prev);
      if (next.has(productId)) {
        next.delete(productId);
      } else {
        next.add(productId);
      }
      return next;
    });
  };

  const toggleSelectAll = () => {
    if (selectedIds.size === products.length) {
      setSelectedIds(new Set());
    } else {
      setSelectedIds(new Set(products.map(p => p.id)));
    }
  };

  const updateProductsDiscount = async (percent, overrideStart = null, overrideEnd = null) => {
    if (!store) return;
    const ids = Array.from(selectedIds);
    if (ids.length === 0) {
      Swal.fire('تنبيه', 'اختر منتجات لتطبيق العرض.', 'warning');
      return;
    }

    setSaving(true);
    try {
      const token = await getFreshToken();
      if (!token) {
        Swal.fire('تنبيه', 'يرجى تسجيل الدخول', 'warning');
        return;
      }

      await Promise.all(
        ids.map(async (productId) => {
          const formData = new FormData();
          formData.append('discount_percent', String(percent));
          // Use override if provided (even empty string), otherwise fall back to state
          const start = overrideStart !== null ? overrideStart : discountStart;
          const end = overrideEnd !== null ? overrideEnd : discountEnd;

          formData.append('discount_start', start || '');
          formData.append('discount_end', end || '');
          formData.append('discount_note', discountNote || '');

          const response = await fetch(buildApiUrl(`/products/${productId}`), {
            method: 'PUT',
            headers: { Authorization: `Bearer ${token}` },
            body: formData,
          });

          if (!response.ok) {
            const data = await response.json().catch(() => ({}));
            throw new Error(getApiErrorMessage(data, 'فشل تحديث الخصم'));
          }
        })
      );

      await fetchProducts(store.id);
      setSelectedIds(new Set());
      Swal.fire('تم', percent > 0 ? 'تم تطبيق الخصم بنجاح.' : 'تم إزالة الخصم بنجاح.', 'success');
    } catch (err) {
      console.error('Error updating discount:', err);
      Swal.fire({
        icon: 'error',
        title: 'خطأ',
        text: err.message || 'حدث خطأ أثناء تحديث الخصم. يرجى المحاولة لاحقاً',
        confirmButtonText: 'حسناً'
      });
    } finally {
      setSaving(false);
    }
  };

  const handleApplyDiscount = () => {
    const percent = Number(discountPercent);
    if (!Number.isFinite(percent) || percent <= 0 || percent >= 100) {
      Swal.fire('تنبيه', 'حدد نسبة خصم صحيحة بين 1 و 99.', 'warning');
      return;
    }
    updateProductsDiscount(percent);
  };

  const handleClearDiscount = () => {
    // Explicitly pass empty strings to clear dates
    updateProductsDiscount(0, '', '');
  };

  const normalizeDateTimeLocal = (value) => {
    if (!value) return '';
    const date = new Date(value);
    if (Number.isNaN(date.getTime())) return '';
    const tzOffset = date.getTimezoneOffset() * 60000;
    return new Date(date.getTime() - tzOffset).toISOString().slice(0, 16);
  };

  const handleEditOffer = (product) => {
    setSelectedIds(new Set([product.id]));
    setDiscountPercent(product.discount_percent ?? 10);
    setDiscountStart(normalizeDateTimeLocal(product.discount_start));
    setDiscountEnd(normalizeDateTimeLocal(product.discount_end));
    setDiscountNote(product.discount_note || '');
    const target = document.getElementById('offer-builder-section');
    if (target) {
      target.scrollIntoView({ behavior: 'smooth', block: 'start' });
    }
  };

  const handleDeleteOffer = (productId) => {
    // Set selection temporarily to deletion target
    setSelectedIds(new Set([productId]));
    // Pass 0 percent and empty dates
    updateProductsDiscount(0, '', '').then(() => {
      // Clear local inputs as well for clarity
      setDiscountStart('');
      setDiscountEnd('');
      setDiscountNote('');
    });
  };

  const applyQuickDuration = (days) => {
    const startValue = discountStart ? new Date(discountStart) : new Date();
    if (Number.isNaN(startValue.getTime())) {
      return;
    }
    const endValue = new Date(startValue.getTime());
    endValue.setDate(endValue.getDate() + days);
    const tzOffset = startValue.getTimezoneOffset() * 60000;
    const tzOffsetEnd = endValue.getTimezoneOffset() * 60000;
    setDiscountStart(new Date(startValue.getTime() - tzOffset).toISOString().slice(0, 16));
    setDiscountEnd(new Date(endValue.getTime() - tzOffsetEnd).toISOString().slice(0, 16));
  };

  const discountedProducts = products.filter((p) => Number(p.discount_percent ?? 0) > 0);

  if (loading) return <div className="store-offers-loading">جاري التحميل...</div>;
  if (error) return <div className="store-offers-error">{error}</div>;
  if (!store) return <div className="store-offers-error">لم يتم العثور على متجر خاص بك.</div>;

  return (
    <div className="store-offers">
      <header className="store-offers-header">
        <div>
          <div className="store-offers-title">
            <button type="button" className="store-offers-back-btn" onClick={() => navigate('/storedashboard')}>
              <FaArrowRight /> رجوع للوحة المتجر
            </button>
            <h1>عروض المتجر</h1>
          </div>
          <p>أنشئ عروض جديدة وادير الخصومات بسهولة.</p>
        </div>
        <span className="store-offers-tag"><FaTag /> {store.name}</span>
      </header>

      <section className="offer-builder" id="offer-builder-section">
        <h2><FaPercent /> إنشاء عرض جديد</h2>
        <div className="offer-controls">
          <label className="offer-label">نسبة الخصم</label>
          <div className="offer-inputs">
            <input
              type="range"
              min="1"
              max="90"
              value={discountPercent}
              onChange={(e) => setDiscountPercent(e.target.value)}
            />
            <input
              type="number"
              min="1"
              max="90"
              value={discountPercent}
              onChange={(e) => setDiscountPercent(e.target.value)}
            />
            <span className="offer-percent">%</span>
          </div>
          <div className="offer-percent-buttons">
            <button type="button" onClick={() => setDiscountPercent(10)}>10%</button>
            <button type="button" onClick={() => setDiscountPercent(25)}>25%</button>
            <button type="button" onClick={() => setDiscountPercent(50)}>50%</button>
          </div>
          <div className="offer-actions">
            <button className="apply-offer-btn" type="button" onClick={handleApplyDiscount} disabled={saving}>
              {saving ? 'جاري التطبيق...' : 'تطبيق الخصم'}
            </button>
            <button className="clear-offer-btn" type="button" onClick={handleClearDiscount} disabled={saving}>
              إزالة الخصم
            </button>
          </div>
        </div>

        <div className="offer-timing">
          <label className="offer-label">توقيت العرض</label>
          <div className="offer-timing-inputs">
            <div className="offer-input-group">
              <span>بداية العرض</span>
              <input
                type="datetime-local"
                value={discountStart}
                onChange={(e) => setDiscountStart(e.target.value)}
              />
            </div>
            <div className="offer-input-group">
              <span>نهاية العرض</span>
              <input
                type="datetime-local"
                value={discountEnd}
                onChange={(e) => setDiscountEnd(e.target.value)}
              />
            </div>
          </div>
          <div className="offer-duration-buttons">
            <button type="button" onClick={() => applyQuickDuration(1)}>يوم</button>
            <button type="button" onClick={() => applyQuickDuration(7)}>7 أيام</button>
            <button type="button" onClick={() => applyQuickDuration(10)}>10 أيام</button>
            <button type="button" onClick={() => applyQuickDuration(20)}>20 يوم</button>
          </div>
        </div>

        <div className="offer-note">
          <label className="offer-label">نص العرض (اختياري)</label>
          <textarea
            rows="2"
            placeholder="مثال: خصم خاص لنهاية الأسبوع"
            value={discountNote}
            onChange={(e) => setDiscountNote(e.target.value)}
          />
        </div>

        <div style={{ display: 'flex', justifyContent: 'space-between', alignItems: 'center', marginBottom: '1rem' }}>
          <h3>اختر المنتجات</h3>
          <button
            type="button"
            onClick={toggleSelectAll}
            style={{
              padding: '0.4rem 0.8rem',
              borderRadius: '8px',
              border: '1px solid var(--border)',
              background: 'white',
              cursor: 'pointer',
              fontSize: '0.85rem',
              color: 'var(--primary)',
              fontWeight: '600'
            }}
          >
            {selectedIds.size === products.length ? 'إلغاء تحديد الكل' : 'تحديد الكل'}
          </button>
        </div>

        <div className="products-select-grid">
          {products.length === 0 ? (
            <p className="no-products">لا توجد منتجات لإضافة عروض.</p>
          ) : (
            products.map((product) => {
              const isSelected = selectedIds.has(product.id);
              const image = product.image_url || (product.images && product.images[0]) || 'https://placehold.co/120x120/f1f5f9/64748b?text=Product';
              return (
                <button
                  type="button"
                  key={product.id}
                  className={`product-select-card ${isSelected ? 'selected' : ''}`}
                  onClick={() => toggleSelection(product.id)}
                >
                  <img src={image} alt={product.name_ar} loading="lazy" />
                  <div>
                    <h4>{product.name_ar}</h4>
                    <span>{product.price} د.أ</span>
                  </div>
                </button>
              );
            })
          )}
        </div>
      </section>

      <section className="discounted-products" id="discounted-section">
        <h2>المنتجات المخفضة</h2>
        {discountedProducts.length === 0 ? (
          <p className="no-products">لا توجد منتجات عليها خصومات حالياً.</p>
        ) : (
          <div className="discounted-grid">
            {discountedProducts.map((product) => (
              <div key={product.id} className="discounted-card">
                <span className="discounted-badge">خصم {product.discount_percent}%</span>
                <h4>{product.name_ar}</h4>
                <p>السعر بعد الخصم يظهر في الصفحة الرئيسية.</p>
                {product.discount_note && (
                  <p className="discount-note">{product.discount_note}</p>
                )}
                <div className="discounted-actions">
                  <button type="button" className="edit-offer-btn" onClick={() => handleEditOffer(product)}>
                    تعديل
                  </button>
                  <button type="button" className="delete-offer-btn" onClick={() => handleDeleteOffer(product.id)}>
                    حذف
                  </button>
                </div>
              </div>
            ))}
          </div>
        )}
      </section>
    </div>
  );
}
