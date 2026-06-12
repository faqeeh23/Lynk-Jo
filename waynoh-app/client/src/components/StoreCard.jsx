import React, { useState } from 'react';
import { useNavigate } from 'react-router-dom';
import {
  FaMapMarkerAlt,
  FaStar,
  FaUsers,
  FaWhatsapp,
  FaExternalLinkAlt,
  FaCheckCircle,
  FaClock,
  FaHeart,
  FaHeartBroken,
  FaGlobe
} from 'react-icons/fa';
import './StoreCard.css';
import { getSession, getFreshToken } from '../session';
import { buildApiUrl } from '../api';
import { optimizeCloudinaryUrl } from '../utils/cloudinaryImage';

const StoreCard = ({ store, isFollowed = false, onUnfollow }) => {
  const navigate = useNavigate();
  const [following, setFollowing] = useState(isFollowed);

  const id = store.id;
  const name = store.name;
  const name_ar = store.name_ar;
  const category = store.category || 'متجر عام';
  const location = store.location || 'عمان';
  const isVerified = store.isVerified;
  const phone = store.phone;
  const whatsapp_phone = store.whatsapp_phone;

  // Harmonize property names — averageRating is computed source of truth
  const followerCount = store.followerCount ?? store.followersCount ?? 0;
  const rating = store.averageRating ?? store.rating ?? 0;

  /* --- Working Hours --- */
  const workingHours = store.working_hours || store.workingHours;

  /* --- Images (Fallbacks) --- */
  const coverImage =
    store.bannerUrl ||
    store.banner ||
    store.image_url ||
    'https://placehold.co/600x200/202644/ffffff?text=Store';

  const logoImage =
    store.logoUrl ||
    store.logo ||
    store.image_url ||
    'https://placehold.co/150x150/202644/ffffff?text=Logo';

  const coverSrc = optimizeCloudinaryUrl(coverImage, { width: 720 });
  const logoSrc = optimizeCloudinaryUrl(logoImage, { width: 200 });

  /* --- Open / Closed Logic --- */
  const isStoreOpen = () => {
    if (!workingHours) return false;

    const now = new Date();
    const daysMap = ['sun', 'mon', 'tue', 'wed', 'thu', 'fri', 'sat'];
    const todayKey = daysMap[now.getDay()];
    const todaySchedule = workingHours[todayKey];

    if (!todaySchedule || !todaySchedule.isOpen) return false;

    const currentMins = now.getHours() * 60 + now.getMinutes();

    const [startH, startM] = todaySchedule.start.split(':').map(Number);
    const [endH, endM] = todaySchedule.end.split(':').map(Number);

    const startMins = startH * 60 + startM;
    const endMins = endH * 60 + endM;

    return currentMins >= startMins && currentMins <= endMins;
  };

  const isOpen = isStoreOpen();

  const getHoursText = () => {
    if (!workingHours) return 'ساعات العمل غير محددة';

    const daysMap = ['sun', 'mon', 'tue', 'wed', 'thu', 'fri', 'sat'];
    const todaySchedule = workingHours[daysMap[new Date().getDay()]];

    if (!todaySchedule?.isOpen) return 'مغلق اليوم';
    return `${todaySchedule.start} - ${todaySchedule.end}`;
  };

  /* --- Handlers --- */
  const handleCardClick = () => {
    navigate(`/shop/${id}`);
  };

  const handleDetailsClick = (e) => {
    e.stopPropagation();
    navigate(`/shop/${id}`);
  };

  const handleWhatsAppClick = (e) => {
    e.stopPropagation();
    const num = whatsapp_phone || phone;
    if (num) window.open(`https://wa.me/${num}`, '_blank');
  };

  const handleUnfollow = async (e) => {
    e.stopPropagation();
    const session = getSession();
    if (!session?.uid) return;

    try {
      const token = await getFreshToken();
      if (!token) return;

      const res = await fetch(buildApiUrl(`/stores/${id}/follow`), {
        method: 'DELETE',
        headers: {
          'Content-Type': 'application/json',
          'Authorization': `Bearer ${token}`
        }
      });
      if (res.ok) {
        setFollowing(false);
        if (onUnfollow) onUnfollow(id);
      }
    } catch (err) {
      console.error('Unfollow error:', err);
    }
  };

  return (
    <div className="store-card" onClick={handleCardClick} style={{ cursor: 'pointer' }}>

      {/* Unfollow Button - Top Left */}
      {following && (
        <button className="unfollow-btn" onClick={handleUnfollow} title="إلغاء المتابعة">
          <FaHeartBroken size={14} />
        </button>
      )}

      {/* Header Banner */}
      <div className="card-banner">
        <img src={coverSrc} alt={name} className="banner-img" width="600" height="200" loading="lazy" decoding="async" />
        <div className="banner-overlay"></div>
      </div>

      {/* Floating Logo */}
      <div className="avatar-container">
        <div className="avatar-wrapper">
          <img src={logoSrc} alt={name} className="avatar-img" width="60" height="60" loading="lazy" decoding="async" />
        </div>
      </div>

      {/* Main Content */}
      <div className="card-content">
        <span className="store-category">{category}</span>

        <h3 className="store-name">
          {name_ar && <span className="store-name-ar">{name_ar}</span>}
          {name_ar && name && <span className="store-separator"> | </span>}
          <span className="store-name-en">{name}</span>
          {isVerified && <FaCheckCircle color="#3b82f6" size={16} />}
        </h3>

        <div className="store-location">
          {store.store_type !== 'online' && (
            <>
              <FaMapMarkerAlt color="#ef4444" size={12} /> {location}
            </>
          )}
          {store.store_type === 'online' && (
            <span style={{ fontSize: '0.85rem', color: 'var(--text-secondary)' }}>
              📦 التوصيل لجميع المناطق
            </span>
          )}
          {store.store_type && (
            <span style={{
              marginLeft: '0.5rem',
              fontSize: '0.75rem',
              padding: '0.15rem 0.4rem',
              borderRadius: '8px',
              background: store.store_type === 'physical' ? '#e0e7ff' : '#fce7f3',
              color: store.store_type === 'physical' ? '#4338ca' : '#be185d'
            }}>
              {store.store_type === 'physical' ? <FaMapMarkerAlt size={12} /> : <FaGlobe size={12} />}
            </span>
          )}
        </div>

        {store.store_type !== 'online' && (
          <>
            <div className={`status-badge ${isOpen ? 'open' : 'closed'}`}>
              <span className="status-dot"></span>
              {isOpen ? 'مفتوح الآن' : 'مغلق'}
            </div>

            <div className="working-hours">
              <FaClock size={10} /> {getHoursText()}
            </div>
          </>
        )}
      </div>

      {/* Stats */}
      <div className="stats-strip">
        <div className="stat-item">
          <FaStar color="#fbbf24" /> {Number(rating).toFixed(1)}
        </div>
        <div className="stat-item">
          <FaUsers color="#8b5cf6" /> {followerCount}
        </div>
      </div>

    </div>
  );
};

export default React.memo(StoreCard);
