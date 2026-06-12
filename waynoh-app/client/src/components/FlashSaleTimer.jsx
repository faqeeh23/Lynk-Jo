import React, { useState, useEffect } from 'react';
import { FaBolt } from 'react-icons/fa';

const FlashSaleTimer = ({ durationInSeconds = 3600 }) => {
  const [timeLeft, setTimeLeft] = useState(durationInSeconds);

  useEffect(() => {
    const timer = setInterval(() => {
      setTimeLeft((prev) => (prev > 0 ? prev - 1 : 0));
    }, 1000);
    return () => clearInterval(timer);
  }, []);

  const formatTime = (seconds) => {
    const h = Math.floor(seconds / 3600);
    const m = Math.floor((seconds % 3600) / 60);
    const s = seconds % 60;
    return `${h.toString().padStart(2, '0')}:${m.toString().padStart(2, '0')}:${s.toString().padStart(2, '0')}`;
  };

  if (timeLeft === 0) return null;

  return (
    <div style={{
      background: 'linear-gradient(90deg, #ff4d4f 0%, #f5222d 100%)',
      color: 'white',
      padding: '0.5rem 1rem',
      borderRadius: '8px',
      display: 'inline-flex',
      alignItems: 'center',
      gap: '0.5rem',
      fontWeight: 'bold',
      fontSize: '0.9rem',
      boxShadow: '0 2px 8px rgba(245, 34, 45, 0.3)',
      marginBottom: '1rem'
    }}>
      <FaBolt className="blink" />
      <span>عروض فلاش تنتهي خلال:</span>
      <span style={{ 
        background: 'rgba(0,0,0,0.2)', 
        padding: '2px 6px', 
        borderRadius: '4px',
        fontFamily: 'monospace',
        fontSize: '1rem'
      }}>
        {formatTime(timeLeft)}
      </span>
    </div>
  );
};

export default FlashSaleTimer;