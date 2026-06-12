import React, { useState, useEffect, useRef } from 'react';
import { useParams, Link, useNavigate, useSearchParams } from 'react-router-dom';

// Reduced Firestore imports - only for real-time listeners
import { doc, onSnapshot } from 'firebase/firestore';
import { db } from '../firebase';
import './StorePage.css';
import Swal from 'sweetalert2';
import ProductCard from '../components/ProductCard';
import StorePageSkeleton from '../components/StorePageSkeleton';
import { getSession } from '../session';
import { buildApiUrl } from '../api';
import { useFollowStatus } from '../hooks/useFollowStatus';
import { useContext } from 'react';
import { DataContext } from '../contexts/DataContext';
import { getStoreReviews, checkUserReview, addReview, updateReview } from '../services/reviewsApi';
import { startChat } from '../services/ChatService';

import { FaMapMarkerAlt, FaTag, FaBoxOpen, FaUserPlus, FaCheck, FaUsers, FaStar, FaClock, FaPlus, FaCommentDots, FaShareAlt, FaCheckCircle, FaWhatsapp, FaInstagram, FaFacebook, FaGlobe, FaStore, FaDirections, FaExternalLinkAlt, FaMapMarkedAlt, FaTruck } from 'react-icons/fa';

const dayNamesAr = {
  sun: 'الأحد', mon: 'الاثنين', tue: 'الثلاثاء', wed: 'الأربعاء',
  thu: 'الخميس', fri: 'الجمعة', sat: 'السبت'
};

const getMapEmbedUrl = (store) => {
  if (!store.location_url && !store.location) return null;

  // Try to use the location URL if it's a valid query
  let query = '';

  if (store.location_url) {
    // Extract coordinates or place ID if possible, otherwise just use the URL as a search query is tricky
    // Simple approach: Use store name + location as query
    query = `${store.name} ${store.location}`;
  } else {
    query = `${store.location}`;
  }

  // Encode for URL
  return `https://maps.google.com/maps?q=${encodeURIComponent(query)}&t=&z=15&ie=UTF8&iwloc=&output=embed`;
};

export default function StorePage() {
  const { id } = useParams();
  const navigate = useNavigate();
  const [searchParams, setSearchParams] = useSearchParams();
  const [dealsOnly, setDealsOnly] = useState(searchParams.get('deals') === 'true');
  const { storesMap, setGlobalStores } = useContext(DataContext);
  const [localStore, setLocalStore] = useState(null);

  // Merge context data with local state to ensure real-time synchronization of counters
  const contextStore = storesMap[id];
  const store = contextStore ? { ...localStore, ...contextStore } : localStore;

  const [products, setProducts] = useState([]);
  const [loading, setLoading] = useState(true);
  const { isFollowing, toggleFollow } = useFollowStatus(id);
  const [followLoading, setFollowLoading] = useState(false);
  const [reviews, setReviews] = useState([]);
  const [newReview, setNewReview] = useState({ rating: 0 });
  const [userExistingReview, setUserExistingReview] = useState(null);
  const [hoverRating, setHoverRating] = useState(0);
  const [submittingReview, setSubmittingReview] = useState(false);
  const [showWorkingHours, setShowWorkingHours] = useState(false);
  const [showStickyHeader, setShowStickyHeader] = useState(false);

  // Track if visit has been counted to prevent double-counting
  const visitTracked = useRef(false);

  const currentUser = getSession();

  const userId = currentUser?.uid || currentUser?.localId;

  const isStoreOwner = Boolean(
    currentUser && store && currentUser.position === 'store' &&
    store.email?.toLowerCase() === currentUser.email?.toLowerCase()
  );

  useEffect(() => {
    const fetchData = async () => {
      try {
        const [storeRes, productsRes] = await Promise.all([
          fetch(buildApiUrl(`/stores/${id}`)),
          fetch(buildApiUrl(`/products?shop_id=${id}`))
        ]);

        if (storeRes.ok) {
          const data = await storeRes.json();
          setLocalStore(data.store);
          setGlobalStores([data.store]);
        }
        if (productsRes.ok) {
          const data = await productsRes.json();
          setProducts(data.products || []);
        }

        // Fetch reviews using API
        const reviewsData = await getStoreReviews(id);
        setReviews(reviewsData);

        // Check if user has reviewed using API
        if (userId) {
          const userReviewCheck = await checkUserReview(userId, id);
          if (userReviewCheck.has_reviewed && userReviewCheck.review) {
            setUserExistingReview(userReviewCheck.review);
            setNewReview({ rating: userReviewCheck.review.rating });
          }
        }

        // Track page visit (only once per component mount)
        if (!visitTracked.current) {
          visitTracked.current = true;
          fetch(buildApiUrl(`/analytics/track-visit/${id}`), { method: 'POST' }).catch(() => { });
        }

      } catch (error) {
        console.error("Error:", error);
      } finally {
        setLoading(false);
      }
    };
    fetchData();
  }, [id, userId]);

  // Real-time Follower Count Listener
  useEffect(() => {
    if (!id) return;
    const storeRef = doc(db, 'stores', id);
    const unsubscribe = onSnapshot(storeRef, (docSnap) => {
      if (docSnap.exists()) {
        const data = docSnap.data();
        const updatedStore = { id, ...data };
        setGlobalStores([updatedStore]);
      }
    });
    return () => unsubscribe();
  }, [id]);

  useEffect(() => {
    const handleScroll = () => {
      if (window.scrollY > 300) {
        setShowStickyHeader(true);
      } else {
        setShowStickyHeader(false);
      }
    };
    window.addEventListener('scroll', handleScroll);
    return () => window.removeEventListener('scroll', handleScroll);
  }, []);

  // Track contact clicks
  const trackContactClick = (contactType) => {
    const formData = new FormData();
    formData.append('contact_type', contactType);
    fetch(buildApiUrl(`/analytics/track-contact/${id}`), {
      method: 'POST',
      body: formData
    }).catch(() => { });
  };

  const handleReviewSubmit = async () => {
    if (!currentUser) {
      Swal.fire('تنبيه', 'يرجى تسجيل الدخول للتقييم', 'warning');
      return;
    }
    if (newReview.rating === 0) return;
    setSubmittingReview(true);
    try {
      if (userExistingReview) {
        // Update existing review using API
        await updateReview(userExistingReview.id, newReview.rating, null);
        Swal.fire('تم التحديث', 'تم تعديل تقييمك بنجاح', 'success');
      } else {
        // Add new review using API
        const result = await addReview(id, userId, newReview.rating, null);
        setUserExistingReview({ id: result.review?.id, rating: newReview.rating });
        Swal.fire('شكراً!', 'تم تسجيل تقييمك بنجاح', 'success');
      }

      // Refresh reviews from API (backend auto-updates store rating)
      const updatedReviews = await getStoreReviews(id);
      setReviews(updatedReviews);

    } catch (e) {
      console.error('Review submit error:', e);
      Swal.fire('خطأ', 'حدثت مشكلة أثناء إرسال التقييم. يرجى المحاولة لاحقاً', 'error');
    } finally {
      setSubmittingReview(false);
    }
  };

  const handleFollowToggle = async () => {
    if (isStoreOwner) {
      Swal.fire('تنبيه', 'لا يمكنك متابعة متجرك الخاص', 'info');
      return;
    }

    setFollowLoading(true);
    const result = await toggleFollow(store?.name);
    setFollowLoading(false);

    if (result.requireLogin) {
      navigate('/loginpage');
    } else if (result.success) {
      Swal.fire({
        icon: 'success',
        title: isFollowing ? 'تم إلغاء المتابعة' : 'تمت المتابعة بنجاح!',
        timer: 1500,
        showConfirmButton: false
      });
    }
  };

  const handleMessageStore = async () => {
    if (!currentUser) {
      Swal.fire('تنبيه', 'يرجى تسجيل الدخول أولاً', 'warning');
      navigate('/loginpage');
      return;
    }

    // Prevent messaging own store
    if (isStoreOwner) {
      Swal.fire('تنبيه', 'لا يمكنك مراسلة متجرك الخاص', 'info');
      return;
    }

    // Validate store ID
    if (!id || id === 'undefined' || id === 'null') {
      Swal.fire('خطأ', 'معرّف المتجر غير صالح', 'error');
      return;
    }

    try {
      // Use the enhanced startChat function with built-in validation
      const { startChat } = await import('../services/ChatService');
      const chatId = await startChat(userId, id);

      // Navigate to chat page with the chatId
      navigate('/chat', { state: { chatId, storeName: store?.name } });

    } catch (err) {
      console.error('Chat creation error:', err);

      // Show user-friendly error message
      Swal.fire({
        icon: 'error',
        title: 'تعذر فتح المحادثة',
        text: 'حدث خطأ أثناء إنشاء المحادثة. يرجى المحاولة مرة أخرى.',
        confirmButtonText: 'حسناً'
      });
    }
  };

  const handleShare = async () => {
    const shareData = {
      title: store?.name || 'متجر في لينك',
      text: store?.description || 'اكتشف هذا المتجر الرائع على لينك',
      url: window.location.href,
    };

    try {
      if (navigator.share) {
        await navigator.share(shareData);
      } else {
        await navigator.clipboard.writeText(window.location.href);
        Swal.fire({
          icon: 'success',
          title: 'تم نسخ الرابط!',
          text: 'يمكنك الآن مشاركة الرابط مع أصدقائك.',
          timer: 2000,
          showConfirmButton: false
        });
      }
    } catch (err) {
      console.error('Error sharing:', err);
    }
  };

  // Harmonize property names
  const actualFollowerCount = store?.followerCount ?? store?.followersCount ?? 0;
  const actualRating = store?.averageRating ?? store?.rating ?? 0;

  const checkIsOpen = () => {
    const workingHours = store?.workingHours || store?.working_hours;
    if (!workingHours) return false;

    const now = new Date();
    const days = ['sun', 'mon', 'tue', 'wed', 'thu', 'fri', 'sat'];
    const dayKey = days[now.getDay()];
    const todaySchedule = workingHours[dayKey];

    if (!todaySchedule || !todaySchedule.isOpen) return false;

    const currentTime = `${String(now.getHours()).padStart(2, '0')}:${String(now.getMinutes()).padStart(2, '0')}`;
    return currentTime >= todaySchedule.start && currentTime <= todaySchedule.end;
  };

  if (loading) return <StorePageSkeleton />;
  if (!store) return <div className="error-container">المتجر غير موجود</div>;

  const workingHours = store.workingHours || store.working_hours;
  const isOpen = checkIsOpen();

  return (
    <div className="store-profile-page modern-theme">
      {/* Sticky Header */}
      <div className={`sticky-store-header ${showStickyHeader ? 'visible' : ''}`}>
        <div className="sticky-header-content">
          <img src={store?.logoUrl || store?.image_url || 'https://placehold.co/100x100/202644/ffffff?text=Logo'} alt={store?.name} className="sticky-logo" loading="lazy" />
          <div className="sticky-info">
            <h3>{store?.name}</h3>
            <span>{actualFollowerCount} متابع</span>
          </div>
          <button
            className={`btn-follow-compact ${isFollowing ? 'following' : ''}`}
            onClick={handleFollowToggle}
            disabled={followLoading || isStoreOwner}
          >
            <span style={{ fontSize: '18px', display: 'flex', alignItems: 'center', justifyContent: 'center' }}>
              {isFollowing ? '✓' : '+'}
            </span>
          </button>
        </div>
      </div>

      <div className="store-banner" style={{ backgroundImage: `url(${store.bannerUrl || 'https://placehold.co/1200x400/202644/ffffff?text=Banner'})` }}>
        <div className="store-banner-overlay"></div>
      </div>

      <div className="store-header-container">
        <div className="store-header-main">
          <div className="store-logo-wrapper">
            <img src={store.logoUrl || store.image_url || 'https://placehold.co/150x150/202644/ffffff?text=Logo'} alt={store.name} loading="lazy" />
          </div>

          <div className="store-main-info">
            <div className="title-section">
              <h1>{store.name} {store.isVerified && <FaCheckCircle className="verified-badge" />}</h1>
              <p className="store-tagline">{store.description}</p>
            </div>

            <div className="store-status-row">
              {workingHours && store.store_type !== 'online' && (
                <div className={`live-status-badge ${isOpen ? 'open' : 'closed'}`}>
                  <span className="pulse-dot"></span>
                  {isOpen ? 'مفتوح الآن' : 'مغلق'}
                </div>
              )}
              <div className="mini-meta">
                <span><FaTag /> {store.category}</span>
                {store.store_type !== 'online' && (
                  <span><FaMapMarkerAlt /> {store.location}</span>
                )}
                <span><FaUsers /> {actualFollowerCount} متابع</span>
                {store.store_type && (
                  <span>
                    {store.store_type === 'physical' ? <FaMapMarkerAlt /> : <FaGlobe />}{' '}
                    {store.store_type === 'physical' ? 'محل تجاري' : 'صفحة بيع أونلاين'}
                  </span>
                )}
              </div>
            </div>

          </div>
        </div>

        <div className="store-header-actions">
          <div className="action-hub">
            <button
              className={`btn-primary-follow ${isFollowing ? 'following' : ''}`}
              onClick={handleFollowToggle}
              disabled={followLoading}
            >
              <span style={{ fontSize: '16px', marginLeft: '6px' }}>
                {isFollowing ? <FaCheck /> : <FaUserPlus />}
              </span>
              <span>{isFollowing ? 'متابع' : 'متابعة'}</span>
            </button>

            <button className="btn-prominent-chat" onClick={() => { trackContactClick('chat'); handleMessageStore(); }}>
              <FaCommentDots />
              <span>تواصل عبر الموقع</span>
            </button>

            <button className="btn-icon-action share" onClick={handleShare} title="مشاركة">
              <FaShareAlt />
            </button>
          </div>
        </div>
      </div>

      <main className="store-page-content">
        <div className="store-content-layout">
          <div className="main-feed">
            {/* Deals Toggle */}
            {dealsOnly && (
              <div style={{
                display: 'flex', alignItems: 'center', justifyContent: 'space-between',
                background: 'linear-gradient(135deg, #fef2f2, #fee2e2)',
                border: '1px solid #fecaca', borderRadius: '12px',
                padding: '0.75rem 1rem', marginBottom: '1rem',
                direction: 'rtl'
              }}>
                <div style={{ display: 'flex', alignItems: 'center', gap: '0.5rem' }}>
                  <span style={{ fontSize: '1.2rem' }}>🔥</span>
                  <span style={{ fontWeight: 700, color: '#dc2626', fontSize: '0.9rem' }}>
                    عرض العروض فقط ({products.filter(p => Number(p.discount_percent) > 0).length} منتج)
                  </span>
                </div>
                <button
                  onClick={() => { setDealsOnly(false); setSearchParams({}); }}
                  style={{
                    background: '#fff', border: '1px solid #e2e8f0',
                    borderRadius: '8px', padding: '0.35rem 0.8rem',
                    fontSize: '0.8rem', fontWeight: 600, color: '#475569',
                    cursor: 'pointer'
                  }}
                >
                  عرض الكل
                </button>
              </div>
            )}
            <div className="section-header">
              <h2>{dealsOnly ? 'العروض' : 'منتجاتنا'} <span className="count-pill">{dealsOnly ? products.filter(p => Number(p.discount_percent) > 0).length : products.length}</span></h2>
            </div>
            <div className="modern-products-grid">
              {(() => {
                const displayProducts = dealsOnly
                  ? products.filter(p => Number(p.discount_percent) > 0)
                  : products;
                return displayProducts.length > 0 ? (
                  displayProducts.map((product, idx) => (
                    <ProductCard key={product.id || idx} product={product} store={store} index={idx} />
                  ))
                ) : (
                  <div className="no-products-message">
                    <FaBoxOpen />
                    <p>{dealsOnly ? 'لا توجد عروض حالياً في هذا المتجر' : 'لا توجد منتجات معروضة حالياً في هذا المتجر'}</p>
                  </div>
                );
              })()}
            </div>

            <section className="rating-overview-section">
              <div className="section-header">
                <h2>آراء العملاء</h2>
              </div>
              <div className="rating-card-premium">
                <div className="score-display">
                  <span className="huge-score">{actualRating}</span>
                  <div className="stars-and-count">
                    <div className="stars-row">
                      {[...Array(5)].map((_, i) => (
                        <FaStar key={i} className={i < Math.round(parseFloat(actualRating)) ? 'star-filled' : 'star-empty'} />
                      ))}
                    </div>
                    <span className="total-reviews">{reviews.length} تقييم</span>
                  </div>
                </div>

                {!isStoreOwner && (
                  <div className="add-rating-box">
                    <h3>أضف تقييمك للمتجر</h3>
                    <div className="interactive-stars">
                      {[...Array(5)].map((_, i) => (
                        <FaStar
                          key={i}
                          className={`star-to-rate ${i < (hoverRating || newReview.rating) ? 'active' : ''}`}
                          onMouseEnter={() => setHoverRating(i + 1)}
                          onMouseLeave={() => setHoverRating(0)}
                          onClick={() => setNewReview({ rating: i + 1 })}
                        />
                      ))}
                    </div>
                    <button
                      className={`btn-submit-review ${userExistingReview ? 'update' : ''}`}
                      onClick={handleReviewSubmit}
                      disabled={submittingReview}
                    >
                      {submittingReview ? 'جاري الإرسال...' : userExistingReview ? 'تعديل التقييم' : 'إرسال التقييم'}
                    </button>
                  </div>
                )}
              </div>
            </section>
          </div>


          <aside className="store-sidebar">
            {/* Store Type Card */}
            {store.store_type && (
              <div className="sidebar-card">
                <h3>
                  {store.store_type === 'physical' ? <FaMapMarkerAlt /> : <FaGlobe />} نوع النشاط
                </h3>
                <div style={{
                  padding: '1rem',
                  background: store.store_type === 'physical'
                    ? 'linear-gradient(135deg, #667eea 0%, #764ba2 100%)'
                    : 'linear-gradient(135deg, #f093fb 0%, #f5576c 100%)',
                  borderRadius: '12px',
                  color: 'white',
                  textAlign: 'center',
                  fontWeight: '600',
                  fontSize: '1.1rem',
                  boxShadow: '0 4px 6px rgba(0,0,0,0.1)'
                }}>
                  {store.store_type === 'physical' ? 'محل تجاري' : 'صفحة بيع أونلاين'}
                </div>
                <p style={{
                  marginTop: '0.75rem',
                  fontSize: '0.85rem',
                  color: 'var(--text-secondary)',
                  lineHeight: '1.5'
                }}>
                  {store.store_type === 'physical'
                    ? 'يمكنك زيارة المحل التجاري على العنوان المذكور'
                    : 'هذا المتجر يبيع منتجاته أونلاين فقط'}
                </p>

                {store.store_type === 'online' && store.delivery_cities && store.delivery_cities.length > 0 && (
                  <div style={{ marginTop: '15px', borderTop: '1px solid #eee', paddingTop: '10px' }}>
                    <h4 style={{ fontSize: '0.9rem', color: '#475569', marginBottom: '8px', display: 'flex', alignItems: 'center', gap: '5px' }}>
                      <FaTruck style={{ color: '#3b82f6' }} /> مدن التوصيل المتاحة:
                    </h4>
                    <div style={{ display: 'flex', flexWrap: 'wrap', gap: '6px' }}>
                      {store.delivery_cities.map(city => (
                        <span key={city} style={{
                          background: '#eff6ff',
                          color: '#1d4ed8',
                          padding: '3px 10px',
                          borderRadius: '12px',
                          fontSize: '0.8rem',
                          fontWeight: '500',
                          border: '1px solid #dbeafe'
                        }}>
                          {city}
                        </span>
                      ))}
                    </div>
                  </div>
                )}
              </div>
            )}
          </aside>
        </div>

        {/* New Store Footer Section for Information & Contacts */}
        <section className="store-info-footer">
          <div className="footer-grid">
            {/* Contact Card */}
            <div className="info-card contact-card">
              <h3>تواصل معنا</h3>
              <div className="contact-links">
                {store.whatsapp_phone && (
                  <a href={`https://wa.me/${store.whatsapp_phone}`} target="_blank" rel="noopener noreferrer" className="contact-item whatsapp" onClick={() => trackContactClick('whatsapp')}>
                    <FaWhatsapp />
                    <div className="item-text">
                      <span>واتساب</span>
                      <small>{store.whatsapp_phone}</small>
                    </div>
                  </a>
                )}
                {store.instagram_link && (
                  <a href={store.instagram_link} target="_blank" rel="noopener noreferrer" className="contact-item instagram" onClick={() => trackContactClick('instagram')}>
                    <FaInstagram />
                    <div className="item-text">
                      <span>انستجرام</span>
                      <small>@ {store.name}</small>
                    </div>
                  </a>
                )}
                {store.facebook_link && (
                  <a href={store.facebook_link} target="_blank" rel="noopener noreferrer" className="contact-item facebook" onClick={() => trackContactClick('facebook')}>
                    <FaFacebook />
                    <div className="item-text">
                      <span>فيسبوك</span>
                      <small>{store.name}</small>
                    </div>
                  </a>
                )}
              </div>
            </div>

            {/* Location & Working Hours */}
            {store.store_type !== 'online' && (
              <>
                <div className="info-card location-card">
                  <h3><FaMapMarkerAlt /> الموقع والعنوان</h3>
                  <div className="address-info">
                    <p>{store.location}</p>
                    {store.area && <small>{store.area}</small>}
                  </div>
                  <div className="footer-mini-map">
                    <iframe
                      title="Store Location Footer"
                      width="100%"
                      height="150"
                      frameBorder="0"
                      style={{ border: 0, borderRadius: '12px' }}
                      src={getMapEmbedUrl(store)}
                      allowFullScreen
                    ></iframe>
                  </div>
                  <a
                    href={store.location_url || `https://maps.google.com/?q=${encodeURIComponent(store.location)}`}
                    target="_blank"
                    rel="noopener noreferrer"
                    className="view-on-maps-footer"
                  >
                    افتح في الخرائط <FaDirections style={{ marginRight: '5px' }} />
                  </a>
                </div>

                <div className="info-card hours-card">
                  <h3><FaClock /> أوقات العمل</h3>
                  <div className="working-hours-grid">
                    {workingHours && Object.entries(workingHours).map(([day, config]) => {
                      const days = ['sun', 'mon', 'tue', 'wed', 'thu', 'fri', 'sat'];
                      const isToday = day === days[new Date().getDay()];
                      return (
                        <div key={day} className={`footer-hour-row ${isToday ? 'is-today' : ''} ${!config.isOpen ? 'closed' : ''}`}>
                          <span className="day">{dayNamesAr[day]}</span>
                          <span className="time">{config.isOpen ? `${config.start} - ${config.end}` : 'مغلق'}</span>
                        </div>
                      );
                    })}
                  </div>
                </div>
              </>
            )}
          </div>
        </section>
      </main >
    </div >
  );
}