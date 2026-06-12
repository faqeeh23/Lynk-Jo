import React, { useState, useEffect } from 'react';
import { FaChevronLeft, FaChevronRight } from 'react-icons/fa';

const ImageSlider = ({ images, autoPlay = true, interval = 3000, height = '200px', onImageClick }) => {
  const [currentIndex, setCurrentIndex] = useState(0);

  // التأكد من وجود مصفوفة صور صالحة، وإلا استخدام صورة افتراضية
  const filteredImages = (images || []).filter(url =>
    url && typeof url === 'string' && url.trim() !== '' && !url.includes('placehold.co') && !url.includes('Processing')
  );
  const validImages = filteredImages.length > 0 ? filteredImages : ['https://placehold.co/400x400/f1f5f9/64748b?text=Product'];

  useEffect(() => {
    if (!autoPlay || validImages.length <= 1) return;

    const timer = setInterval(() => {
      setCurrentIndex((prev) => (prev + 1) % validImages.length);
    }, interval);

    return () => clearInterval(timer);
  }, [validImages.length, autoPlay, interval]);

  const nextSlide = (e) => {
    e.preventDefault();
    e.stopPropagation();
    setCurrentIndex((prev) => (prev + 1) % validImages.length);
  };

  const prevSlide = (e) => {
    e.preventDefault();
    e.stopPropagation();
    setCurrentIndex((prev) => (prev - 1 + validImages.length) % validImages.length);
  };

  return (
    <div className="image-slider" style={{ position: 'relative', width: '100%', height: height, overflow: 'hidden', borderRadius: '8px' }}>
      <img
        src={validImages[currentIndex]}
        alt={`Slide ${currentIndex}`}
        style={{
          width: '100%',
          height: '100%',
          objectFit: 'cover',
          transition: 'opacity 0.5s ease-in-out',
          cursor: onImageClick ? 'zoom-in' : 'default'
        }}
        onClick={() => onImageClick && onImageClick(validImages[currentIndex])}
      />

      {validImages.length > 1 && (
        <>
          <button onClick={prevSlide} style={{
            position: 'absolute', left: '10px', top: '50%', transform: 'translateY(-50%)',
            background: 'rgba(255, 255, 255, 0.95)', color: 'var(--primary)', border: 'none', borderRadius: '50%',
            width: '40px', height: '40px', padding: 0,
            display: 'flex', alignItems: 'center', justifyContent: 'center',
            cursor: 'pointer', zIndex: 10, boxShadow: '0 4px 12px rgba(0,0,0,0.15)',
            transition: 'all 0.3s ease'
          }} aria-label="Previous Slide">
            <FaChevronLeft style={{ width: '18px', height: '18px', display: 'block' }} />
          </button>

          <button onClick={nextSlide} style={{
            position: 'absolute', right: '10px', top: '50%', transform: 'translateY(-50%)',
            background: 'rgba(255, 255, 255, 0.95)', color: 'var(--primary)', border: 'none', borderRadius: '50%',
            width: '40px', height: '40px', padding: 0,
            display: 'flex', alignItems: 'center', justifyContent: 'center',
            cursor: 'pointer', zIndex: 10, boxShadow: '0 4px 12px rgba(0,0,0,0.15)',
            transition: 'all 0.3s ease'
          }} aria-label="Next Slide">
            <FaChevronRight style={{ width: '18px', height: '18px', display: 'block' }} />
          </button>

          <div style={{ position: 'absolute', bottom: '10px', left: '50%', transform: 'translateX(-50%)', display: 'flex', gap: '5px', zIndex: 2 }}>
            {validImages.map((_, idx) => (
              <div key={idx} style={{ width: '6px', height: '6px', borderRadius: '50%', background: idx === currentIndex ? 'white' : 'rgba(255,255,255,0.5)' }}></div>
            ))}
          </div>
        </>
      )}
    </div>
  );
};

export default ImageSlider;