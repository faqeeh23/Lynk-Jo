import React, { useState, useEffect, useCallback } from 'react';
import { useParams, Link, useNavigate } from 'react-router-dom';
import { FaArrowRight, FaCheck, FaHeart, FaRegHeart, FaStore, FaCommentDots, FaLayerGroup, FaSun, FaUserFriends, FaTimes, FaSearchPlus, FaSearchMinus, FaShareAlt, FaCheckCircle, FaChevronLeft, FaChevronRight, FaExpand } from 'react-icons/fa';
import ProductCard from '../components/ProductCard';
import Swal from 'sweetalert2';
import './ProductDetailsPage.css';
import { getSession } from '../session';
import { startChat, sendMessage } from '../services/ChatService';
import { buildApiUrl } from '../api';
import { useFollowStatus } from '../hooks/useFollowStatus';
import { checkFavorite, addToFavorites, removeFromFavorites } from '../services/favoritesApi';
import CheckoutModal from '../components/CheckoutModal';
import { FaShoppingBag, FaCartPlus } from 'react-icons/fa';
import { addToCart } from '../utils/cartUtils';

const colorMap = {
  'Black': '#000000', 'White': '#ffffff', 'Red': '#ef4444', 'Blue': '#3b82f6',
  'Green': '#22c5e', 'Yellow': '#facc15', 'Navy': '#1e3a8a', 'Gray': '#6b7280',
  'Beige': '#e5d3b3', 'Orange': '#f97316', 'Purple': '#a855f7', 'Pink': '#ec4899',
  'Brown': '#78350f', 'Gold': '#ffd700', 'Silver': '#c0c0c0',
  'أسود': '#000000', 'أبيض': '#ffffff', 'أحمر': '#ef4444', 'أزرق': '#3b82f6',
  'أخضر': '#22c5e', 'أصفر': '#facc15', 'كحلي': '#1e3a8a', 'رمادي': '#6b7280',
  'بيج': '#e5d3b3', 'برتقالي': '#f97316', 'بني': '#78350f'
};

const isLightColor = (colorName) => {
  const lightColors = ['White', 'Beige', 'Yellow', 'Silver', 'أبيض', 'بيج', 'أصفر'];
  return lightColors.includes(colorName);
};

const getColorHex = (colorName) => {
  if (!colorName) return '#e5e7eb';
  const normalizedColor = String(colorName).trim();
  if (colorMap[normalizedColor]) return colorMap[normalizedColor];
  const key = Object.keys(colorMap).find(k => k.toLowerCase() === normalizedColor.toLowerCase());
  if (key) return colorMap[key];
  return normalizedColor;
};

export default function ProductDetailsPage() {
  const { id } = useParams();
  const navigate = useNavigate();
  const [product, setProduct] = useState(null);
  const [loading, setLoading] = useState(true);
  const [selectedColor, setSelectedColor] = useState(null);
  const [selectedSize, setSelectedSize] = useState(null);
  const [isFavorite, setIsFavorite] = useState(false);
  const [isTogglingFavorite, setIsTogglingFavorite] = useState(false);
  const [relatedProducts, setRelatedProducts] = useState([]);
  const [similarItems, setSimilarItems] = useState([]);
  const [similarStores, setSimilarStores] = useState({});
  const [store, setStore] = useState(null);
  const [isCheckoutModalOpen, setIsCheckoutModalOpen] = useState(false);
  const [orderQuantity, setOrderQuantity] = useState(1);

  const currentUser = getSession();
  const currentUserId = currentUser ? (currentUser.uid || currentUser.localId) : null;

  // Follow logic using the unified hook
  const { isFollowing: isStoreFollowing, toggleFollow: toggleFollowStore } = useFollowStatus(product?.shop_id);

  const [isImageModalOpen, setIsImageModalOpen] = useState(false);
  const [fullScreenImage, setFullScreenImage] = useState(null);
  const [zoomLevel, setZoomLevel] = useState(1);
  const [currentImageIndex, setCurrentImageIndex] = useState(0);

  const productImages = product?.images && product.images.length > 0 ? product.images : (product?.image_url ? [product.image_url] : []);

  // Swipe handlers
  const [touchStart, setTouchStart] = useState(null);
  const [touchEnd, setTouchEnd] = useState(null);
  const minSwipeDistance = 50;

  const onTouchStart = (e) => {
    setTouchEnd(null);
    setTouchStart(e.targetTouches[0].clientX);
  };

  const onTouchMove = (e) => {
    setTouchEnd(e.targetTouches[0].clientX);
  };

  const onTouchEnd = () => {
    if (!touchStart || !touchEnd) return;
    if (zoomLevel > 1) return;
    const distance = touchStart - touchEnd;
    if (distance > minSwipeDistance) {
      goToImage((currentImageIndex + 1) % productImages.length);
    } else if (distance < -minSwipeDistance) {
      goToImage((currentImageIndex - 1 + productImages.length) % productImages.length);
    }
  };

  const goToImage = useCallback((idx) => {
    setCurrentImageIndex(idx);
    setFullScreenImage(productImages[idx]);
    setZoomLevel(1);
  }, [productImages]);

  const openImageModal = (idx = currentImageIndex) => {
    setFullScreenImage(productImages[idx]);
    setCurrentImageIndex(idx);
    setIsImageModalOpen(true);
    setZoomLevel(1);
  };

  const closeImageModal = () => {
    setIsImageModalOpen(false);
    setZoomLevel(1);
  };

  const nextImage = useCallback((e) => {
    if (e) e.stopPropagation();
    goToImage((currentImageIndex + 1) % productImages.length);
  }, [currentImageIndex, productImages.length, goToImage]);

  const prevImage = useCallback((e) => {
    if (e) e.stopPropagation();
    goToImage((currentImageIndex - 1 + productImages.length) % productImages.length);
  }, [currentImageIndex, productImages.length, goToImage]);

  const handleZoomIn = (e) => { e.stopPropagation(); setZoomLevel(prev => Math.min(prev + 0.5, 4)); };
  const handleZoomOut = (e) => { e.stopPropagation(); setZoomLevel(prev => Math.max(prev - 0.5, 1)); };

  // Keyboard navigation
  useEffect(() => {
    if (!isImageModalOpen) return;
    const handler = (e) => {
      if (e.key === 'ArrowLeft')  nextImage();
      if (e.key === 'ArrowRight') prevImage();
      if (e.key === 'Escape')     closeImageModal();
    };
    window.addEventListener('keydown', handler);
    return () => window.removeEventListener('keydown', handler);
  }, [isImageModalOpen, nextImage, prevImage]);

  const getRemainingLabel = (item) => {
    if (!item?.discount_end) return null;
    const discountEnd = new Date(item.discount_end);
    if (Number.isNaN(discountEnd.getTime())) return null;
    const discountPercent = Number(item?.discount_percent ?? 0);
    if (!Number.isFinite(discountPercent) || discountPercent <= 0) return null;
    const diffMs = discountEnd.getTime() - Date.now();
    if (diffMs <= 0) return 'انتهى العرض';
    const totalMinutes = Math.ceil(diffMs / (1000 * 60));
    const days = Math.floor(totalMinutes / (60 * 24));
    if (days > 0) return `ينتهي خلال ${days} يوم`;
    const hours = Math.floor(totalMinutes / 60);
    if (hours > 0) return `ينتهي خلال ${hours} ساعة`;
    return `ينتهي خلال ${totalMinutes} دقيقة`;
  };

  useEffect(() => {
    window.scrollTo(0, 0); // Scroll to top when product changes
    const fetchProduct = async () => {
      try {
        const response = await fetch(buildApiUrl(`/products/${id}`));
        if (response.ok) {
          const jsonResponse = await response.json();
          const data = jsonResponse.product || jsonResponse;

          if (data.colors && typeof data.colors === 'string') {
            data.colors = data.colors.split(',').map(c => c.trim()).filter(Boolean);
          }
          if (data.sizes && typeof data.sizes === 'string') {
            data.sizes = data.sizes.split(',').map(s => s.trim()).filter(Boolean);
          }

          setProduct({ favoritesCount: 0, ...data });
          if (data.colors && data.colors.length > 0) setSelectedColor(data.colors[0]);
          if (data.sizes && data.sizes.length > 0) setSelectedSize(data.sizes[0]);

          if (data.shop_id) {
            const storeRes = await fetch(buildApiUrl(`/stores/${data.shop_id}`));
            if (storeRes.ok) {
              const storeResp = await storeRes.json();
              const storeData = storeResp.store || storeResp;
              setStore(storeData);
              // Check follow status is now handled by the useFollowStatus hook
            }

            const relatedRes = await fetch(buildApiUrl(`/products?shop_id=${data.shop_id}`));
            if (relatedRes.ok) {
              const relatedJson = await relatedRes.json();
              const relatedData = relatedJson.products || relatedJson;
              if (Array.isArray(relatedData)) {
                setRelatedProducts(relatedData.filter(p => String(p.id) !== String(id)).slice(0, 4));
              }
            }

            // Fetch Similar Products (AI)
            const similarRes = await fetch(buildApiUrl(`/products/${id}/similar?limit=4`));
            if (similarRes.ok) {
              const similarJson = await similarRes.json();
              if (similarJson.success && similarJson.similar_products) {
                const items = similarJson.similar_products;
                setSimilarItems(items);
                // Fetch store data for each similar product
                const storeMap = {};
                const uniqueShopIds = [...new Set(items.map(p => p.shop_id).filter(Boolean))];
                await Promise.all(uniqueShopIds.map(async (sid) => {
                  try {
                    const sRes = await fetch(buildApiUrl(`/stores/${sid}`));
                    if (sRes.ok) {
                      const sJson = await sRes.json();
                      storeMap[sid] = sJson.store || sJson;
                    }
                  } catch (e) { /* store might be deleted */ }
                }));
                setSimilarStores(storeMap);
              }
            }
          }

          if (currentUserId) {
            // Use API to check favorites
            const favResult = await checkFavorite(currentUserId, id);
            setIsFavorite(favResult.isFavorite);
          }
        }
        // Track product view
        fetch(buildApiUrl(`/analytics/track-product-view/${id}`), { method: 'POST' }).catch(() => { });
      } catch (error) {
        console.error("Error fetching product:", error);
      } finally {
        setLoading(false);
      }
    };
    fetchProduct();
  }, [id, currentUserId]);

  useEffect(() => {
    if (product) {
      const viewed = JSON.parse(localStorage.getItem('recentlyViewed') || '[]');
      const filtered = viewed.filter(p => String(p.id) !== String(product.id));
      const updated = [product, ...filtered].slice(0, 10);
      localStorage.setItem('recentlyViewed', JSON.stringify(updated));
    }
  }, [product]);

  const toggleFavorite = async () => {
    if (isTogglingFavorite) return;
    setIsTogglingFavorite(true);
    if (!currentUserId) {
      setIsTogglingFavorite(false);
      Swal.fire({
        title: 'تنبيه',
        text: 'يرجى تسجيل الدخول لإضافة المنتج للمفضلة',
        icon: 'info',
        confirmButtonColor: '#202644',
        confirmButtonText: 'تسجيل الدخول'
      });
      return;
    }

    // Optimistic Update
    const prevStatus = isFavorite;
    const prevCount = product.favoritesCount || 0;

    setIsFavorite(!prevStatus);
    setProduct(prev => ({
      ...prev,
      favoritesCount: !prevStatus ? prevCount + 1 : Math.max(prevCount - 1, 0)
    }));

    try {
      if (!prevStatus) {
        // Adding - Use API
        await addToFavorites(currentUserId, id, {
          name: product.name_ar,
          price: product.price,
          image: productImages[0]
        });
      } else {
        // Removing - Use API
        await removeFromFavorites(currentUserId, id);
      }
    } catch (e) {
      console.error("Favorite toggle error:", e);
      // Revert UI on error
      setIsFavorite(prevStatus);
      setProduct(prev => ({ ...prev, favoritesCount: prevCount }));

      Swal.fire({
        icon: 'error',
        title: 'خطأ',
        text: 'فشل في تحديث المفضلة',
        timer: 2000,
        showConfirmButton: false
      });
    } finally {
      setIsTogglingFavorite(false);
    }
  };

  const handleFollowStore = async (e) => {
    e.preventDefault(); e.stopPropagation();
    if (!product?.shop_id) return;

    const result = await toggleFollowStore(store?.name);

    if (result.requireLogin) {
      Swal.fire({
        title: 'تنبيه',
        text: 'يرجى تسجيل الدخول لمتابعة المتجر',
        icon: 'warning',
        confirmButtonColor: '#202644',
        confirmButtonText: 'حسناً'
      });
      navigate('/loginpage');
    }
  };

  const handleShare = async () => {
    if (navigator.share) {
      try { await navigator.share({ title: product.name_ar, text: `شاهد ${product.name_ar} على وصلة`, url: window.location.href }); } catch (e) { }
    } else {
      navigator.clipboard.writeText(window.location.href);
      Swal.fire({ icon: 'success', title: 'تم النسخ', timer: 1500, showConfirmButton: false });
    }
  };

  const handleAskPrice = async () => {
    if (!currentUserId) {
      Swal.fire({
        title: 'تنبيه',
        text: 'يرجى تسجيل الدخول للاستفسار',
        icon: 'info',
        confirmButtonColor: '#202644',
        confirmButtonText: 'تسجيل الدخول'
      });
      return;
    }

    if (!product || !store) return;

    let messageText = `أود الاستفسار عن سعر: ${product.name_ar}`;
    const hasPrice = product.price && Number(product.price) > 0;

    if (hasPrice) {
      const { value: userMessage } = await Swal.fire({
        title: 'استفسار حول المنتج',
        input: 'text',
        inputLabel: 'اكتب استفسارك هنا (اختياري)',
        inputValue: 'أهلاً، أود الاستفسار عن هذا المنتج',
        showCancelButton: true,
        confirmButtonText: 'إرسال',
        cancelButtonText: 'إلغاء',
        confirmButtonColor: '#10b981',
        customClass: {
          container: 'rtl-modal-container',
          popup: 'rtl-modal-popup',
          input: 'rtl-modal-input'
        },
        didOpen: (popup) => {
          // Fix input width manually
          const input = popup.querySelector('.swal2-input');
          if (input) {
            input.style.width = '90%';
            input.style.maxWidth = '90%';
            input.style.margin = '0.6rem auto';
            input.style.display = 'block';
            input.style.boxSizing = 'border-box';
          }
          // Ensure popup container is properly sized
          popup.style.overflow = 'hidden';
        }
      });

      if (userMessage === undefined) return; // User cancelled
      messageText = userMessage || 'أهلاً، أود الاستفسار عن هذا المنتج';
    }

    try {
      Swal.fire({
        title: 'جاري بدء المحادثة...',
        allowOutsideClick: false,
        didOpen: () => Swal.showLoading()
      });

      const targetId = String(product.shop_id);
      const myId = String(currentUserId);

      // 1. Start/Find chat
      const chatId = await startChat(myId, targetId);

      // 2. Send automated message as a product card
      const productData = {
        id: product.id || '',
        name: product.name_ar || 'منتج بدون اسم',
        price: product.price || null,
        imageUrl: productImages[0] || 'https://placehold.co/150x150/f1f5f9/64748b?text=Product',
        shop_id: targetId
      };
      await sendMessage(chatId, myId, targetId, messageText, 'product', productData);

      Swal.close();

      // 3. Navigate to chat page
      navigate('/chat', { state: { chatId } });
    } catch (error) {
      console.error("Error asking for price:", error);
      Swal.fire('خطأ', 'فشل بدء المحادثة. يرجى المحاولة لاحقاً', 'error');
    }
  };

  const handleOrderNow = () => {
    const price = Number(product?.price) || 0;
    // Check stock if defined
    if (product?.quantity !== undefined && product?.quantity !== null && Number(product.quantity) <= 0) {
      Swal.fire({
        title: 'نفدت الكمية',
        text: 'عذراً، هذا المنتج غير متوفر حالياً',
        icon: 'warning',
        confirmButtonColor: '#202644'
      });
      return;
    }

    if (price <= 0) {
      Swal.fire({
        title: 'غير متاح',
        text: 'هذا المنتج غير متاح للطلب المباشر، يرجى التواصل مع المتجر للاستفسار',
        icon: 'warning',
        confirmButtonColor: '#202644'
      });
      return;
    }

    if (!currentUserId) {
      Swal.fire({
        title: 'تنبيه',
        text: 'يرجى تسجيل الدخول للطلب',
        icon: 'info',
        confirmButtonColor: '#202644',
        confirmButtonText: 'تسجيل الدخول'
      });
      navigate('/loginpage');
      return;
    }
    setIsCheckoutModalOpen(true);
  };

  const handleAddToCart = () => {
    const price = Number(product?.price) || 0;
    // Check stock if defined
    if (product?.quantity !== undefined && product?.quantity !== null && Number(product.quantity) <= 0) {
      Swal.fire({
        title: 'نفدت الكمية',
        text: 'عذراً، هذا المنتج غير متوفر حالياً',
        icon: 'warning',
        confirmButtonColor: '#202644'
      });
      return;
    }

    if (price <= 0) {
      Swal.fire({
        title: 'غير متاح',
        text: 'هذا المنتج غير متاح للطلب',
        icon: 'warning',
        confirmButtonColor: '#202644'
      });
      return;
    }

    addToCart(product, selectedColor, selectedSize);

    Swal.fire({
      icon: 'success',
      title: 'تمت الإضافة للسلة',
      text: 'تم إضافة المنتج إلى سلة المشتريات بنجاح',
      showConfirmButton: false,
      timer: 1500,
      position: 'top-end',
      toast: true
    });
  };

  if (loading) {
    return (
      <div className="skeleton-loader">
        <div className="skeleton-header"></div>
        <div className="skeleton-grid">
          <div className="skeleton-image"></div>
          <div style={{ display: 'flex', flexDirection: 'column', gap: '1rem' }}>
            <div className="skeleton-text" style={{ width: '80%', height: '40px' }}></div>
            <div className="skeleton-text" style={{ width: '40%', height: '30px' }}></div>
            <div className="skeleton-text" style={{ width: '100%', height: '100px', marginTop: '1rem' }}></div>
            <div className="skeleton-text" style={{ width: '60%', height: '50px', marginTop: '1rem' }}></div>
          </div>
        </div>
      </div>
    );
  }
  if (!product) return <div className="error-message">المنتج غير موجود</div>;

  // החשבונות הפיננסיים למחיר
  const basePrice = Number(product?.price) || 0;
  const discountPercent = Number(product?.discount_percent || 0);
  const discountedPrice = discountPercent > 0 ? basePrice * (1 - discountPercent / 100) : basePrice;



  return (
    <div className="product-details-page">

      <div className="back-link">
        <Link to="/"> <FaArrowRight /> العودة للرئيسية</Link>
      </div>

      <div className="product-container">
        {/* ── Image Gallery ── */}
        <div className="pdp-gallery">
          {/* Main Image */}
          <div
            className="pdp-gallery-main"
            onTouchStart={onTouchStart}
            onTouchMove={onTouchMove}
            onTouchEnd={onTouchEnd}
          >
            <img
              key={currentImageIndex}
              src={productImages[currentImageIndex]}
              alt={product.name_ar}
              className="pdp-gallery-img"
              onClick={() => openImageModal(currentImageIndex)}
            />

            {/* Expand hint */}
            <button className="pdp-expand-btn" onClick={() => openImageModal(currentImageIndex)} aria-label="تكبير">
              <FaExpand />
            </button>

            {/* Counter badge (desktop) */}
            {productImages.length > 1 && (
              <div className="pdp-img-counter pdp-img-counter--desktop">{currentImageIndex + 1} / {productImages.length}</div>
            )}

            {/* Story-style progress bar (mobile) */}
            {productImages.length > 1 && (
              <div className="pdp-progress-bar">
                {productImages.map((_, idx) => (
                  <button
                    key={idx}
                    className={`pdp-progress-seg ${idx === currentImageIndex ? 'pdp-progress-seg--active' : ''}`}
                    onClick={(e) => { e.stopPropagation(); setCurrentImageIndex(idx); }}
                    aria-label={`صورة ${idx + 1}`}
                  />
                ))}
              </div>
            )}

            {/* Prev / Next */}
            {productImages.length > 1 && (
              <>
                <button className="pdp-gal-arrow pdp-gal-arrow--prev" onClick={(e) => prevImage(e)} aria-label="السابق">
                  <FaChevronRight />
                </button>
                <button className="pdp-gal-arrow pdp-gal-arrow--next" onClick={(e) => nextImage(e)} aria-label="التالي">
                  <FaChevronLeft />
                </button>
              </>
            )}
          </div>

          {/* Thumbnail Strip */}
          {productImages.length > 1 && (
            <div className="pdp-thumbs">
              {productImages.map((img, idx) => (
                <button
                  key={idx}
                  className={`pdp-thumb ${idx === currentImageIndex ? 'pdp-thumb--active' : ''}`}
                  onClick={() => { setCurrentImageIndex(idx); setFullScreenImage(img); }}
                  aria-label={`صورة ${idx + 1}`}
                >
                  <img src={img} alt={`${product.name_ar} ${idx + 1}`} />
                </button>
              ))}
            </div>
          )}
        </div>

        <div className="product-info-section">
          <div className="title-row">
            <div style={{ display: 'flex', alignItems: 'center', gap: '10px', flex: 1 }}>
              <h1 className="product-title" style={{ margin: 0 }}>{product.name_ar}</h1>
              <button onClick={handleShare} style={{ background: 'none', border: 'none', cursor: 'pointer', color: '#64748b', padding: '5px' }} title="مشاركة">
                <FaShareAlt size={18} />
              </button>
            </div>
            <button className="favorite-btn" onClick={toggleFavorite}>
              {isFavorite ? <FaHeart color="#ef4444" /> : <FaRegHeart />}
            </button>
          </div>

          {/* السعر */}
          <div className="pdp-price-block">
            {basePrice > 0 ? (
              discountPercent > 0 ? (
                <>
                  <div className="pdp-price-row">
                    <span className="pdp-price-discounted">{discountedPrice.toFixed(2)} <small>د.أ</small></span>
                    <span className="pdp-discount-badge">خصم {discountPercent}%</span>
                  </div>
                  <span className="pdp-price-original">{basePrice.toFixed(2)} د.أ</span>
                </>
              ) : (
                <span className="pdp-price-main">{basePrice.toFixed(2)} <small>د.أ</small></span>
              )
            ) : (
              <span className="pdp-price-ask">اسأل عن السعر</span>
            )}
          </div>

          {getRemainingLabel(product) && (
            <p className="discount-timer" style={{ background: '#fff7ed', color: '#c2410c', padding: '8px 12px', borderRadius: '8px', display: 'inline-block', fontSize: '0.9rem', fontWeight: '600', marginBottom: '15px' }}>
              ⏳ {getRemainingLabel(product)}
            </p>
          )}

          {store && (
            <div className="pdp-store-card">
              <Link to={`/shop/${store.id}`} className="pdp-store-link">
                <img src={store.logoUrl || store.image_url || 'https://placehold.co/50x50/202644/ffffff?text=S'} alt={store.name} loading="lazy" className="pdp-store-logo" />
                <div className="pdp-store-info">
                  <span className="pdp-store-name">
                    {store.name} {store.isVerified && <FaCheckCircle className="pdp-verified-icon" />}
                  </span>
                  <span className="pdp-store-sub"><FaStore /> زيارة المتجر</span>
                </div>
              </Link>
              <button onClick={handleFollowStore} className={`pdp-follow-btn ${isStoreFollowing ? 'pdp-follow-btn--active' : ''}`}>
                {isStoreFollowing ? 'متابَع' : 'متابعة'}
              </button>
            </div>
          )}

          <div className="product-specs-badges" style={{ display: 'flex', gap: '10px', margin: '1rem 0', flexWrap: 'wrap' }}>
            {product.product_code && <span className="spec-badge" onClick={() => { navigator.clipboard.writeText(product.product_code); Swal.fire({ icon: 'success', title: 'تم نسخ الكود!', text: product.product_code, timer: 1200, showConfirmButton: false, toast: true, position: 'top-end' }); }} style={{ background: 'linear-gradient(135deg, #eef2ff, #e0e7ff)', color: '#4338ca', padding: '6px 14px', borderRadius: '20px', fontSize: '0.85rem', fontWeight: '700', fontFamily: 'monospace', letterSpacing: '1px', cursor: 'pointer', border: '1px solid #c7d2fe' }} title="اضغط للنسخ">📦 {product.product_code}</span>}
            {product.category && <span className="spec-badge" style={{ background: '#e0f2fe', color: '#0369a1', padding: '6px 12px', borderRadius: '20px', fontSize: '0.85rem', fontWeight: '600' }}><FaLayerGroup /> {product.category}</span>}
            {product.perfume_volume && <span className="spec-badge" style={{ background: '#f0fdf4', color: '#15803d', padding: '6px 12px', borderRadius: '20px', fontSize: '0.85rem', fontWeight: '600' }}>🧴 {product.perfume_volume} مل</span>}
            {product.season && <span className="spec-badge" style={{ background: '#fef3c7', color: '#b45309', padding: '6px 12px', borderRadius: '20px', fontSize: '0.85rem', fontWeight: '600' }}><FaSun /> {product.season}</span>}
            {product.audience && <span className="spec-badge" style={{ background: '#fce7f3', color: '#be185d', padding: '6px 12px', borderRadius: '20px', fontSize: '0.85rem', fontWeight: '600' }}><FaUserFriends /> {product.audience}</span>}
          </div>

          <div className="product-description">
            <h3>تفاصيل المنتج</h3>
            <p>{product.description || 'لا يوجد وصف متاح.'}</p>
          </div>

          {product.colors && product.colors.length > 0 && (
            <div className="product-options">
              <h3>الألوان المتوفرة:</h3>
              <div style={{ display: 'flex', gap: '12px', flexWrap: 'wrap' }}>
                {product.colors.map(color => {
                  const hex = getColorHex(color);
                  const isSelected = selectedColor === color;
                  return (
                    <button key={color} onClick={() => setSelectedColor(color)} style={{ width: '36px', height: '36px', borderRadius: '50%', backgroundColor: hex, border: isSelected ? '2px solid #202644' : '1px solid #9ca3af', cursor: 'pointer', display: 'flex', alignItems: 'center', justifyContent: 'center' }}>
                      {isSelected && <FaCheck style={{ color: isLightColor(color) ? '#000' : '#fff', fontSize: '14px' }} />}
                    </button>
                  );
                })}
              </div>
            </div>
          )}

          {product.sizes && product.sizes.length > 0 && (
            <div className="product-options">
              <h3>المقاسات المتوفرة:</h3>
              <div className="sizes-grid">
                {product.sizes.map(size => (
                  <button key={size} className={`size-btn ${selectedSize === size ? 'active' : ''}`} onClick={() => setSelectedSize(size)}>{size}</button>
                ))}
              </div>
            </div>
          )}

          <div className="action-buttons pdp-actions-in-card" style={{ marginTop: '20px', display: 'flex', gap: '10px', flexDirection: 'column' }}>
            {/* Quantity / Stock Display */}
            <div className="product-stock-status" style={{ margin: '1rem 0' }}>
              {product.quantity !== undefined && product.quantity !== null && Number(product.quantity) > 0 ? (
                Number(product.quantity) < 5 ? (
                  <span style={{
                    color: '#c2410c',
                    fontWeight: 'bold',
                    display: 'flex',
                    alignItems: 'center',
                    gap: '8px',
                    padding: '8px 12px',
                    background: '#fff7ed',
                    borderRadius: '8px',
                    width: 'fit-content',
                    border: '1px solid #ffedd5',
                    animation: 'pulse 2s infinite'
                  }}>
                    🔥 عرض محدود: باقي {product.quantity} قطع فقط!
                  </span>
                ) : (
                  <span style={{
                    color: '#15803d',
                    fontWeight: 'bold',
                    fontSize: '0.95rem',
                    display: 'flex',
                    alignItems: 'center',
                    gap: '8px',
                    padding: '8px 12px',
                    background: '#f0fdf4',
                    borderRadius: '8px',
                    width: 'fit-content',
                    border: '1px solid #dcfce7'
                  }}>
                    <FaCheck /> الكمية المتوفرة: {product.quantity} قطعة
                  </span>
                )
              ) : (
                <span style={{
                  color: '#15803d',
                  fontWeight: 'bold',
                  fontSize: '0.95rem',
                  display: 'flex',
                  alignItems: 'center',
                  gap: '8px',
                  padding: '8px 12px',
                  background: '#f0fdf4',
                  borderRadius: '8px',
                  width: 'fit-content',
                  border: '1px solid #dcfce7'
                }}>
                  <FaCheck /> متوفر
                </span>
              )}
            </div>

            {basePrice > 0 && (
              <>
                {/* Quantity Selector */}
                <div style={{
                  display: 'flex',
                  alignItems: 'center',
                  justifyContent: 'space-between',
                  padding: '16px 20px',
                  background: 'linear-gradient(135deg, #f0f4ff 0%, #f8fafc 100%)',
                  borderRadius: '16px',
                  border: '1px solid #dbeafe',
                  marginBottom: '12px',
                  boxShadow: '0 2px 8px rgba(32, 38, 68, 0.06)'
                }}>
                  <span style={{
                    fontSize: '1rem',
                    fontWeight: '700',
                    color: '#334155',
                    letterSpacing: '0.3px'
                  }}>الكمية</span>
                  <div style={{
                    display: 'flex',
                    alignItems: 'center',
                    gap: '0',
                    borderRadius: '14px',
                    overflow: 'hidden',
                    boxShadow: '0 2px 10px rgba(32, 38, 68, 0.15)',
                    border: '2px solid #202644'
                  }}>
                    <button
                      onClick={() => setOrderQuantity(Math.max(1, orderQuantity - 1))}
                      style={{
                        width: '44px', height: '44px',
                        background: orderQuantity <= 1 ? '#f1f5f9' : 'linear-gradient(135deg, #202644, #3b5998)',
                        color: orderQuantity <= 1 ? '#94a3b8' : 'white',
                        border: 'none',
                        cursor: orderQuantity <= 1 ? 'not-allowed' : 'pointer',
                        fontSize: '1.3rem', fontWeight: 'bold',
                        display: 'flex', alignItems: 'center', justifyContent: 'center',
                        transition: 'all 0.25s ease'
                      }}
                      disabled={orderQuantity <= 1}
                    >−</button>
                    <span style={{
                      width: '60px', height: '44px',
                      display: 'flex', alignItems: 'center', justifyContent: 'center',
                      background: 'white',
                      fontSize: '1.25rem', fontWeight: '800', color: '#1e293b',
                      borderLeft: '1px solid #e2e8f0',
                      borderRight: '1px solid #e2e8f0',
                      userSelect: 'none'
                    }}>{orderQuantity}</span>
                    <button
                      onClick={() => {
                        const maxQty = product.quantity ? Number(product.quantity) : 99;
                        setOrderQuantity(Math.min(maxQty, orderQuantity + 1));
                      }}
                      style={{
                        width: '44px', height: '44px',
                        background: 'linear-gradient(135deg, #202644, #3b5998)',
                        color: 'white',
                        border: 'none',
                        cursor: 'pointer', fontSize: '1.3rem', fontWeight: 'bold',
                        display: 'flex', alignItems: 'center', justifyContent: 'center',
                        transition: 'all 0.25s ease'
                      }}
                    >+</button>
                  </div>
                  {orderQuantity > 1 && (
                    <div style={{
                      display: 'flex',
                      flexDirection: 'column',
                      alignItems: 'flex-start',
                      gap: '2px'
                    }}>
                      <span style={{ fontSize: '0.75rem', color: '#64748b', fontWeight: '500' }}>المجموع</span>
                      <span style={{
                        fontSize: '1.1rem',
                        fontWeight: '800',
                        color: '#202644',
                        background: 'linear-gradient(135deg, #202644, #3b5998)',
                        WebkitBackgroundClip: 'text',
                        WebkitTextFillColor: 'transparent'
                      }}>
                        {(basePrice * orderQuantity).toFixed(2)} د.أ
                      </span>
                    </div>
                  )}
                </div>
                <div style={{ display: 'grid', gridTemplateColumns: '1fr 1fr', gap: '10px' }}>
                  <button
                    className="order-now-btn"
                    onClick={handleOrderNow}
                    disabled={Number(product.quantity) === 0}
                    style={{
                      padding: '1rem',
                      backgroundColor: Number(product.quantity) === 0 ? '#94a3b8' : '#202644',
                      color: 'white',
                      border: 'none',
                      borderRadius: '8px',
                      fontSize: '1rem',
                      fontWeight: 'bold',
                      cursor: Number(product.quantity) === 0 ? 'not-allowed' : 'pointer',
                      display: 'flex',
                      alignItems: 'center',
                      justifyContent: 'center',
                      gap: '0.5rem',
                      transition: '0.2s',
                      boxShadow: Number(product.quantity) === 0 ? 'none' : '0 4px 12px rgba(32, 38, 68, 0.2)',
                      opacity: Number(product.quantity) === 0 ? 0.7 : 1
                    }}>
                    <FaShoppingBag /> {Number(product.quantity) === 0 ? 'نفدت الكمية' : 'اطلب الآن'}
                  </button>
                  <button
                    onClick={handleAddToCart}
                    disabled={Number(product.quantity) === 0}
                    style={{
                      padding: '1rem',
                      backgroundColor: 'white',
                      color: Number(product.quantity) === 0 ? '#94a3b8' : '#202644',
                      border: Number(product.quantity) === 0 ? '1px solid #cbd5e1' : '1px solid #202644',
                      borderRadius: '8px',
                      fontSize: '1rem',
                      fontWeight: 'bold',
                      cursor: Number(product.quantity) === 0 ? 'not-allowed' : 'pointer',
                      display: 'flex',
                      alignItems: 'center',
                      justifyContent: 'center',
                      gap: '0.5rem',
                      transition: '0.2s'
                    }}>
                    <FaCartPlus /> أضف للسلة
                  </button>
                </div>
              </>
            )}
            <button className="ask-price-btn" onClick={handleAskPrice} style={{ width: '100%', padding: '1rem', backgroundColor: '#10b981', color: 'white', border: 'none', borderRadius: '8px', fontSize: '1.1rem', fontWeight: 'bold', cursor: 'pointer', display: 'flex', alignItems: 'center', justifyContent: 'center', gap: '0.75rem', transition: '0.2s' }}>
              <FaCommentDots /> {basePrice > 0 ? 'استفسار حول المنتج' : 'اسأل عن السعر'}
            </button>
          </div>
        </div>
      </div>

      {/* ── Mobile Sticky Action Bar ── */}
      <div className="pdp-sticky-bar">
        {basePrice > 0 ? (
          <>
            {/* Quantity control */}
            <div className="pdp-sticky-qty">
              <button
                className="pdp-sticky-qty-btn"
                onClick={() => setOrderQuantity(Math.max(1, orderQuantity - 1))}
                disabled={orderQuantity <= 1}
                aria-label="تقليل"
              >−</button>
              <span className="pdp-sticky-qty-val">{orderQuantity}</span>
              <button
                className="pdp-sticky-qty-btn"
                onClick={() => setOrderQuantity(Math.min(product.quantity ? Number(product.quantity) : 99, orderQuantity + 1))}
                aria-label="زيادة"
              >+</button>
            </div>

            {/* Order button */}
            <button
              className="pdp-sticky-order"
              onClick={handleOrderNow}
              disabled={Number(product.quantity) === 0}
            >
              <FaShoppingBag />
              {Number(product.quantity) === 0 ? 'نفدت الكمية' : 'اطلب الآن'}
            </button>

            {/* Ask / chat icon */}
            <button className="pdp-sticky-chat" onClick={handleAskPrice} aria-label="استفسار">
              <FaCommentDots />
            </button>
          </>
        ) : (
          <button className="pdp-sticky-ask--full" onClick={handleAskPrice}>
            <FaCommentDots />
            اسأل عن السعر
          </button>
        )}
      </div>

      {similarItems.length > 0 && (
        <div className="related-products-section" style={{ marginTop: '50px' }}>
          <h2><FaLayerGroup /> منتجات مشابهة </h2>
          <div className="related-grid">
            {similarItems
              .filter(item => similarStores[item.shop_id])
              .map(item => <ProductCard key={item.id} product={item} store={similarStores[item.shop_id]} />)}
          </div>
        </div>
      )}

      {relatedProducts.length > 0 && (
        <div className="related-products-section">
          <h2><FaStore /> المزيد من هذا المتجر</h2>
          <div className="related-grid">
            {relatedProducts.map(item => <ProductCard key={item.id} product={item} store={store} />)}
          </div>
        </div>
      )}

      {isImageModalOpen && (
        <div
          className="pdp-modal-overlay"
          onClick={closeImageModal}
          onTouchStart={onTouchStart}
          onTouchMove={onTouchMove}
          onTouchEnd={onTouchEnd}
        >
          {/* Top bar */}
          <div className="pdp-modal-topbar" onClick={(e) => e.stopPropagation()}>
            <div className="pdp-modal-counter">{currentImageIndex + 1} / {productImages.length}</div>
            <div className="pdp-modal-zoom-group">
              <button className="pdp-modal-ctrl-btn" onClick={handleZoomOut} disabled={zoomLevel <= 1}><FaSearchMinus /></button>
              <span className="pdp-modal-zoom-pct">{Math.round(zoomLevel * 100)}%</span>
              <button className="pdp-modal-ctrl-btn" onClick={handleZoomIn} disabled={zoomLevel >= 4}><FaSearchPlus /></button>
            </div>
            <button className="pdp-modal-close" onClick={closeImageModal} aria-label="إغلاق"><FaTimes /></button>
          </div>

          {/* Prev / Next */}
          {productImages.length > 1 && (
            <>
              <button className="pdp-modal-nav pdp-modal-nav--prev" onClick={prevImage} aria-label="السابق"><FaChevronRight /></button>
              <button className="pdp-modal-nav pdp-modal-nav--next" onClick={nextImage} aria-label="التالي"><FaChevronLeft /></button>
            </>
          )}

          {/* Main image */}
          <div className="pdp-modal-img-wrap" onClick={(e) => e.stopPropagation()}>
            <img
              key={currentImageIndex}
              src={productImages[currentImageIndex]}
              alt={product.name_ar}
              className="pdp-modal-img"
              style={{ transform: `scale(${zoomLevel})` }}
            />
          </div>

          {/* Thumbnails strip */}
          {productImages.length > 1 && (
            <div className="pdp-modal-thumbs" onClick={(e) => e.stopPropagation()}>
              {productImages.map((img, idx) => (
                <button
                  key={idx}
                  className={`pdp-modal-thumb ${idx === currentImageIndex ? 'pdp-modal-thumb--active' : ''}`}
                  onClick={() => goToImage(idx)}
                >
                  <img src={img} alt={`${idx + 1}`} />
                </button>
              ))}
            </div>
          )}
        </div>
      )}
      <CheckoutModal
        isOpen={isCheckoutModalOpen}
        onClose={() => setIsCheckoutModalOpen(false)}
        product={product}
        store={store}
        selectedColor={selectedColor}
        selectedSize={selectedSize}
        orderQuantity={orderQuantity}
      />
    </div>
  );
}