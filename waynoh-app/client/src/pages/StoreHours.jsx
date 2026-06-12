import React, { useState, useEffect } from 'react';
import Swal from 'sweetalert2';
import { useNavigate } from 'react-router-dom';
import { FaArrowRight, FaClock, FaSave } from 'react-icons/fa';
import './StoreHours.css';
import { getSession } from '../session';
import { buildApiUrl } from '../api';

const defaultDays = [
  { id: 'saturday', name: 'السبت' },
  { id: 'sunday', name: 'الأحد' },
  { id: 'monday', name: 'الاثنين' },
  { id: 'tuesday', name: 'الثلاثاء' },
  { id: 'wednesday', name: 'الأربعاء' },
  { id: 'thursday', name: 'الخميس' },
  { id: 'friday', name: 'الجمعة' },
];

export default function StoreHours() {
  const navigate = useNavigate();
  const [schedule, setSchedule] = useState(
    defaultDays.map((day) => ({
      ...day,
      isOpen: day.id !== 'friday',
      openTime: '10:00',
      closeTime: '22:00',
    }))
  );

  // Check if store is online type and redirect
  useEffect(() => {
    const checkStoreType = async () => {
      const session = getSession();
      if (!session?.store_id) return;

      try {
        const res = await fetch(buildApiUrl(`/stores/${session.store_id}`));
        if (res.ok) {
          const data = await res.json();
          if (data.store?.store_type === 'online') {
            await Swal.fire({
              icon: 'info',
              title: 'تنبيه',
              text: 'المتاجر الأونلاين لا تحتاج لتحديد أوقات عمل',
              confirmButtonText: 'حسناً'
            });
            navigate('/storedashboard');
          }
        }
      } catch (error) {
        console.error('Error checking store type:', error);
      }
    };
    checkStoreType();
  }, [navigate]);

  const handleToggle = (dayId) => {
    setSchedule((prev) =>
      prev.map((day) =>
        day.id === dayId ? { ...day, isOpen: !day.isOpen } : day
      )
    );
  };

  const handleTimeChange = (dayId, field, value) => {
    setSchedule((prev) =>
      prev.map((day) =>
        day.id === dayId ? { ...day, [field]: value } : day
      )
    );
  };

  const handleSave = () => {
    Swal.fire('تم الحفظ', 'تم تحديث ساعات وأيام العمل.', 'success');
  };

  return (
    <div className="store-hours">
      <header className="store-hours-header">
        <div>
          <div className="store-hours-title">
            <button type="button" className="store-hours-back-btn" onClick={() => navigate('/storedashboard')}>
              <FaArrowRight /> رجوع للوحة المتجر
            </button>
            <h1><FaClock /> تعديل وقت الدوام</h1>
          </div>
          <p>حدد أيام العمل وساعات الفتح والإغلاق.</p>
        </div>
        <button type="button" className="save-hours-btn" onClick={handleSave}>
          <FaSave /> حفظ التغييرات
        </button>
      </header>

      <section className="store-hours-table">
        {schedule.map((day) => (
          <div key={day.id} className={`hours-row ${day.isOpen ? '' : 'closed'}`}>
            <div className="day-info">
              <span className="day-name">{day.name}</span>
              <label className="toggle">
                <input
                  type="checkbox"
                  checked={day.isOpen}
                  onChange={() => handleToggle(day.id)}
                />
                <span>مفتوح</span>
              </label>
            </div>
            <div className="time-inputs">
              <div className="time-group">
                <label>من</label>
                <input
                  type="time"
                  value={day.openTime}
                  onChange={(e) => handleTimeChange(day.id, 'openTime', e.target.value)}
                  disabled={!day.isOpen}
                />
              </div>
              <div className="time-group">
                <label>إلى</label>
                <input
                  type="time"
                  value={day.closeTime}
                  onChange={(e) => handleTimeChange(day.id, 'closeTime', e.target.value)}
                  disabled={!day.isOpen}
                />
              </div>
            </div>
          </div>
        ))}
      </section>
    </div>
  );
}
