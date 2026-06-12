import React, { useState, useEffect } from 'react';
import { Link, useNavigate } from 'react-router-dom';
import { FaHeart, FaRegHeart, FaShareAlt, FaCheck, FaPlus, FaCheckCircle } from 'react-icons/fa';
import { checkFavorite, addToFavorites, removeFromFavorites } from '../services/favoritesApi';
import Swal from 'sweetalert2';
import { getSession } from '../session';
import { startChat, sendMessage } from '../services/ChatService';
import './ProductCard.css';
import { useFollowStatus } from '../hooks/useFollowStatus';
import { optimizeCloudinaryUrl } from '../utils/cloudinaryImage';
const ProductCard = ({ product, store, index }) => {

  const [isFavorite, setIsFavorite] = useState(false);
  const [imageLoaded, setImageLoaded] = useState(false);
  const [isTogglingFavorite, setIsTogglingFavorite] = useState(false);
  const navigate = useNavigate();
  const currentUser = getSession();

  const { isFollowing: isStoreFollowing, toggleFollow: toggleFollowStore } = useFollowStatus(store?.id || product?.shop_id);

  const getUserId = () => {
    if (currentUser && (currentUser.uid || currentUser.localId)) {
      return currentUser.uid || currentUser.localId;
    }
    return null;
  };

  const basePrice = Number(product?.price) || 0;
  const discountPercent = Number(product?.discount_percent || 0);
  const discountedPrice = discountPercent > 0 ? basePrice * (1 - discountPercent / 100) : basePrice;

  const allImages = product?.images && product.images.length > 0
    ? product.images
    : (product?.image_url ? [product.image_url] : []);

  const productImages = allImages.filter(url =>
    url && typeof url === 'string' && url.trim() !== '' && !url.includes('placehold.co') && !url.includes('Processing')
  );

  const currentProductImage = productImages.length > 0
    ? productImages[0]
    : 'https://placehold.co/400x533/f1f5f9/64748b?text=Product';

  useEffect(() => {
    const checkFavoriteStatus = async () => {
      const userId = getUserId();
      if (userId && product?.id) {
        try {
          const result = await checkFavorite(userId, product.id);
          setIsFavorite(result.isFavorite);
        } catch (err) {
          console.error("Error checking favorite:", err);
        }
      }
    };
    checkFavoriteStatus();
  }, [product?.id]);

  const toggleLike = async (e) => {
    e.preventDefault();
    e.stopPropagation();

    if (isTogglingFavorite) return; // prevent double clicks
    setIsTogglingFavorite(true);

    const userId = getUserId();
    if (!userId) {
      setIsTogglingFavorite(false);
      Swal.fire({
        title: 'تنبيه',
        text: 'يرجى تسجيل الدخول لحفظ المنتجات في المفضلة',
        icon: 'info',
        confirmButtonColor: '#202644',
        confirmButtonText: 'تسجيل الدخول'
      });
      return;
    }

    const prevStatus = isFavorite;
    setIsFavorite(!prevStatus);

    try {
      if (!prevStatus) {
        await addToFavorites(userId, product.id, {
          name: product.name_ar,
          price: product.price,
          image: product.images?.[0] || product.image_url,
          shop_id: product.shop_id
        });
      } else {
        await removeFromFavorites(userId, product.id);
      }
    } catch (error) {
      console.error("Error toggling favorite:", error);
      try {
        const result = await checkFavorite(userId, product.id);
        setIsFavorite(result.isFavorite);
      } catch (recheckError) {
        setIsFavorite(prevStatus);
      }
      Swal.fire({
        icon: 'error',
        title: 'خطأ',
        text: 'حدث خطأ أثناء تحديث المفضلة',
        timer: 2000,
        showConfirmButton: false
      });
    } finally {
      setIsTogglingFavorite(false);
    }
  };

  const handleAskPrice = async (e) => {
    e.preventDefault();
    e.stopPropagation();

    const userId = getUserId();
    if (!userId) {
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
      });

      if (userMessage === undefined) return;
      messageText = userMessage || 'أهلاً، أود الاستفسار عن هذا المنتج';
    }

    try {
      Swal.fire({
        title: 'جاري بدء المحادثة...',
        allowOutsideClick: false,
        didOpen: () => Swal.showLoading()
      });

      const targetId = String(product.shop_id);
      const myId = String(userId);
      const chatId = await startChat(myId, targetId);

      const productData = {
        id: product.id || '',
        name: product.name_ar || 'منتج بدون اسم',
        price: product.price || null,
        imageUrl: productImages[0] || 'https://placehold.co/150x150/f1f5f9/64748b?text=Product',
        shop_id: targetId
      };
      await sendMessage(chatId, myId, targetId, messageText, 'product', productData);

      Swal.close();
      navigate('/chat', { state: { chatId } });
    } catch (error) {
      console.error(error);
      Swal.fire('خطأ', 'فشل بدء المحادثة. يرجى المحاولة لاحقاً', 'error');
    }
  };

  const handleFollowStore = async (e) => {
    e.preventDefault();
    e.stopPropagation();
    const result = await toggleFollowStore(store?.name);
    if (result && result.requireLogin) {
      navigate('/loginpage');
    }
  };

  const handleShareProd = (e) => {
    e.preventDefault();
    e.stopPropagation();
    const url = `${window.location.origin}/product/${product.id}`;
    if (navigator.share) {
      navigator.share({
        title: product.name_ar,
        text: `شاهد هدا المنتج: ${product.name_ar}`,
        url: url
      });
    } else {
      navigator.clipboard.writeText(url);
      Swal.fire({ icon: 'success', title: 'تم نسخ الرابط', timer: 1500, showConfirmButton: false });
    }
  };

  const isPriority = index !== undefined && index < 2;

  const getColorsArray = () => {
    if (!product.colors) return [];
    if (Array.isArray(product.colors)) return product.colors;
    return String(product.colors).split(',');
  };

  const colorsList = getColorsArray();

  return (
    <Link to={`/product/${product.id}`} className="modern-product-card">
      <div className="image-container">
        {discountPercent > 0 && <span className="discount-tag">-{discountPercent}%</span>}

        {!imageLoaded && <div className="shimmer-loader"></div>}
        <img
          src={optimizeCloudinaryUrl(currentProductImage, { width: 480 })}
          alt={product.name_ar}
          className={`main-img ${imageLoaded ? 'visible' : ''}`}
          onLoad={() => setImageLoaded(true)}
          loading={isPriority ? "eager" : "lazy"}
          fetchPriority={isPriority ? "high" : "auto"}
          decoding="async"
          width="400"
          height="533"
          style={{ filter: product.quantity !== undefined && Number(product.quantity) === 0 ? 'grayscale(100%)' : 'none' }}
        />

        {/* تراكب نفاد الكمية */}
        {product.quantity !== undefined && Number(product.quantity) === 0 && (
          <div className="out-of-stock-overlay">
            <span>نفدت الكمية</span>
          </div>
        )}

        {/* تراكب كمية محدودة */}
        {product.quantity !== undefined && Number(product.quantity) > 0 && Number(product.quantity) < 10 && (
          <div className="low-stock-badge">
            <span>{Number(product.quantity) < 5 ? 'كمية محدودة جداً' : 'كمية محدودة'}</span>
          </div>
        )}

        {/* زر المفضلة */}
        <div className={`fav-circle ${isFavorite ? 'active' : ''}`} onClick={toggleLike} role="button" aria-label="المفضلة">
          {isFavorite ? <FaHeart color="#e11d48" /> : <FaRegHeart color="#94a3b8" />}
        </div>

        {/* نقل Store Pill لتكون بأسفل الصورة على اليمين كما في التصميم المطلوب */}
        <div className="store-pill">
          <p className="brand-name">
            {store?.name || 'متجر غير معروف'}
            {store?.isVerified && <FaCheckCircle className="verified-icon" color="#000080" />}
          </p>
        </div>
        
        {/* شارات المنتج */}
        <div className="product-badges-overlay">
            {product?.is_new && <span className="badge new">جديد</span>}
            {product.perfume_volume && <span className="badge volume">{product.perfume_volume} مل</span>}
        </div>
      </div>

      <div className="info-container">
        <h3 className="title" title={product.name_ar}>{product.name_ar}</h3>
        
        {/* Color Swatches */}
        {colorsList.length > 0 && (
          <div className="color-swatches">
            {colorsList.slice(0, 4).map((color, idx) => {
              const colorMap = {
                'أسود': '#000', 'أبيض': '#fff', 'أحمر': '#e53935', 'أزرق': '#1e88e5', 'أخضر': '#43a047', 'أصفر': '#fdd835', 'برتقالي': '#fb8c00', 'بنفسجي': '#8e24aa', 'وردي': '#ec407a', 'رمادي': '#757575', 'بني': '#6d4c41', 'بيج': '#d7ccc8',
                'black': '#000', 'white': '#fff', 'red': '#e53935', 'blue': '#1e88e5', 'green': '#43a047', 'yellow': '#fdd835', 'orange': '#fb8c00', 'purple': '#8e24aa', 'pink': '#ec407a', 'gray': '#757575', 'brown': '#6d4c41', 'beige': '#d7ccc8'
              };
              const bgColor = colorMap[String(color).trim().toLowerCase()] || '#ddd';
              return (
                <span key={idx} className="color-dot" style={{ background: bgColor, border: bgColor === '#fff' || bgColor === '#d7ccc8' ? '1px solid #ccc' : 'none' }} title={String(color).trim()} />
              );
            })}
            {colorsList.length > 4 && <span className="color-more">+{colorsList.length - 4}</span>}
          </div>
        )}

        <div className="info-bottom">
          <div className="price-stack">
            {basePrice > 0 ? (
              <>
                <span className="current-price">{discountedPrice.toFixed(2)} د.أ</span>
                {discountPercent > 0 && <span className="old-price">{basePrice.toFixed(2)} د.أ</span>}
              </>
            ) : (
              <button className="ask-price" onClick={handleAskPrice}>اسأل عن السعر</button>
            )}
          </div>

          <div className="quick-actions">
            <button onClick={handleShareProd} className="icon-btn share-btn" aria-label="مشاركة">
              <FaShareAlt size={14} />
            </button>
          </div>
        </div>
      </div>
    </Link>
  );
};

export default React.memo(ProductCard);