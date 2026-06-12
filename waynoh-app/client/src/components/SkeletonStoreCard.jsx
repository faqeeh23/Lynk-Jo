// c:\Users\moham\OneDrive\Documents\GitHub\WASLAH\waynoh-app\client\src\components\SkeletonStoreCard.jsx
import React from 'react';
import './SkeletonStoreCard.css';

const SkeletonStoreCard = () => {
  return (
    <div className="skeleton-store-card">
      {/* Banner */}
      <div className="skeleton-banner skeleton-pulse"></div>

      {/* Avatar */}
      <div className="skeleton-avatar-container">
        <div className="skeleton-avatar skeleton-pulse"></div>
      </div>

      {/* Info */}
      <div className="skeleton-info">
        <div className="skeleton-title skeleton-pulse"></div>
        <div className="skeleton-meta-row">
          <div className="skeleton-meta-item skeleton-pulse"></div>
          <div className="skeleton-meta-item skeleton-pulse"></div>
        </div>
        <div className="skeleton-badge skeleton-pulse"></div>
      </div>

      {/* Stats */}
      <div className="skeleton-stats">
        <div className="skeleton-stat-box skeleton-pulse"></div>
        <div className="skeleton-stat-box skeleton-pulse"></div>
      </div>

    </div>
  );
};

export default SkeletonStoreCard;
