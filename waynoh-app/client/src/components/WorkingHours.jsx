import React from 'react';
import { FaClock } from 'react-icons/fa';

const DAYS_ORDER = [
  { key: 'sun', label: 'الأحد' },
  { key: 'mon', label: 'الاثنين' },
  { key: 'tue', label: 'الثلاثاء' },
  { key: 'wed', label: 'الأربعاء' },
  { key: 'thu', label: 'الخميس' },
  { key: 'fri', label: 'الجمعة' },
  { key: 'sat', label: 'السبت' },
];

export default function WorkingHours({ workingHours }) {
  if (!workingHours) return null;

  const todayIndex = new Date().getDay(); // 0 = Sunday
  const todayKey = DAYS_ORDER[todayIndex].key;

  // Helper: Check if store is currently open
  const checkIsOpen = () => {
    const todaySchedule = workingHours[todayKey];
    if (!todaySchedule || !todaySchedule.isOpen) return false;
    
    const now = new Date();
    const currentTime = `${String(now.getHours()).padStart(2, '0')}:${String(now.getMinutes()).padStart(2, '0')}`;
    return currentTime >= todaySchedule.start && currentTime <= todaySchedule.end;
  };

  const isOpenNow = checkIsOpen();

  // Helper: Format time (e.g., 14:00 -> 02:00 م)
  const formatTime = (time) => {
    if (!time) return '';
    const [h, m] = time.split(':');
    const hour = parseInt(h, 10);
    const suffix = hour >= 12 ? 'م' : 'ص';
    const formattedHour = hour % 12 || 12;
    return `${formattedHour}:${m} ${suffix}`;
  };

  return (
    <div style={{ width: '100%', fontFamily: 'inherit' }}>
      <div style={{ 
        display: 'flex', 
        justifyContent: 'space-between', 
        alignItems: 'center', 
        paddingBottom: '1rem',
        marginBottom: '0.5rem',
        marginLeft: '3rem',
        borderBottom: '1px solid #eee'
      }}>
        <div style={{ display: 'flex', alignItems: 'center', gap: '0.5rem', color: '#333' }}>
          <FaClock style={{ color: '#202644' }} />
          <h3 style={{ margin: 0, fontSize: '1.1rem' }}>ساعات العمل</h3>
        </div>
        
        <div style={{ 
          display: 'flex', 
          alignItems: 'center', 
          gap: '0.4rem', 
          padding: '0.25rem 0.75rem', 
          borderRadius: '99px', 
          fontSize: '0.8rem', 
          fontWeight: 'bold',
          backgroundColor: isOpenNow ? '#dcfce7' : '#fee2e2',
          color: isOpenNow ? '#166534' : '#991b1b'
        }}>
          <span style={{ 
            width: '8px', 
            height: '8px', 
            borderRadius: '50%',
            backgroundColor: isOpenNow ? '#22c55e' : '#ef4444',
            display: 'inline-block'
          }}></span>
          {isOpenNow ? 'مفتوح الآن' : 'مغلق'}
        </div>
      </div>

      <table style={{ width: '100%', borderCollapse: 'collapse' }}>
        <tbody>
          {DAYS_ORDER.map((day, index) => {
            const isToday = index === todayIndex;
            const schedule = workingHours[day.key];
            const isDayOpen = schedule?.isOpen;

            return (
              <tr key={day.key} style={{ 
                backgroundColor: isToday ? '#eff6ff' : 'transparent',
                borderBottom: '1px solid #f9fafb'
              }}>
                <td style={{ 
                  padding: '0.75rem 0.5rem', 
                  fontWeight: isToday ? 'bold' : 'normal',
                  color: isToday ? '#1e40af' : '#4b5563',
                  width: '40%'
                }}>
                  {day.label}
                </td>
                <td style={{ 
                  padding: '0.75rem 0.5rem', 
                  textAlign: 'left',
                  fontWeight: isToday ? 'bold' : 'normal',
                  color: isToday ? '#1e40af' : '#1f2937',
                  direction: 'ltr'
                }}>
                  {isDayOpen ? (
                    <span>{formatTime(schedule.start)} - {formatTime(schedule.end)}</span>
                  ) : (
                    <span style={{ color: '#ef4444' }}>مغلق</span>
                  )}
                </td>
              </tr>
            );
          })}
        </tbody>
      </table>
    </div>
  );
}