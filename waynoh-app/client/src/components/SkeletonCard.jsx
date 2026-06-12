import React from 'react';
import './SkeletonCard.css';

const SkeletonCard = () => {
  return (
    <div className="skeleton-card">
      <div className="skeleton-image skeleton-pulse"></div>
      <div className="skeleton-content">
        <div className="skeleton-title skeleton-pulse"></div>
        <div className="skeleton-price skeleton-pulse"></div>
        
        <div className="skeleton-store">
          <div className="skeleton-store-avatar skeleton-pulse"></div>
          <div className="skeleton-store-name skeleton-pulse"></div>
        </div>
      </div>
    </div>
  );
};

export default SkeletonCard;