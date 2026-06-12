import React, { useState, useEffect, useRef } from 'react';
import { FaClock, FaCopy } from 'react-icons/fa';
import './WorkingHoursInput.css';

const DAYS = [
  { id: 'sun', label: 'الأحد' },
  { id: 'mon', label: 'الاثنين' },
  { id: 'tue', label: 'الثلاثاء' },
  { id: 'wed', label: 'الأربعاء' },
  { id: 'thu', label: 'الخميس' },
  { id: 'fri', label: 'الجمعة' },
  { id: 'sat', label: 'السبت' },
];

const DEFAULT_OPEN = '09:00';
const DEFAULT_CLOSE = '22:00';

export default function WorkingHoursInput({ value, onChange }) {
  // Initialize state from props or defaults
  const [schedule, setSchedule] = useState(() => {
    if (value && Object.keys(value).length > 0) {
      return value;
    }
    const initial = {};
    DAYS.forEach(day => {
      initial[day.id] = { 
        isOpen: true, 
        start: DEFAULT_OPEN, 
        end: DEFAULT_CLOSE 
      };
    });
    return initial;
  });

  // Ref to hold the latest onChange function to avoid infinite loops
  const onChangeRef = useRef(onChange);

  useEffect(() => {
    onChangeRef.current = onChange;
  }, [onChange]);

  useEffect(() => {
    if (onChangeRef.current) {
      onChangeRef.current(schedule);
    }
  }, [schedule]);

  const handleToggle = (dayId) => {
    setSchedule(prev => ({
      ...prev,
      [dayId]: { ...prev[dayId], isOpen: !prev[dayId].isOpen }
    }));
  };

  const handleTimeChange = (dayId, field, newVal) => {
    setSchedule(prev => ({
      ...prev,
      [dayId]: { ...prev[dayId], [field]: newVal }
    }));
  };

  const copySundayToAll = () => {
    const sundaySettings = schedule['sun'];
    const newSchedule = {};
    DAYS.forEach(day => {
      newSchedule[day.id] = { ...sundaySettings };
    });
    setSchedule(newSchedule);
  };

  return (
    <div className="working-hours-container">
      {/* Header */}
      <div className="working-hours-header">
        <div className="header-title">
          <FaClock className="clock-icon" />
          <h3>ساعات العمل</h3>
        </div>
        <button
          type="button"
          onClick={copySundayToAll}
          className="copy-btn"
          title="تطبيق توقيت يوم الأحد على باقي أيام الأسبوع"
        >
          <FaCopy />
          <span>نسخ توقيت الأحد للكل</span>
        </button>
      </div>

      {/* Days List */}
      <div className="days-list">
        {DAYS.map((day) => {
          const { isOpen, start, end } = schedule[day.id] || { isOpen: false, start: '', end: '' };
          
          return (
            <div key={day.id} className={`day-row ${isOpen ? 'open' : 'closed'}`}>
              
              {/* Toggle & Label */}
              <div className="day-label-group">
                <label className="switch">
                  <input 
                    type="checkbox" 
                    checked={isOpen}
                    onChange={() => handleToggle(day.id)}
                  />
                  <span className="slider round"></span>
                </label>
                <span className="day-name">
                  {day.label}
                </span>
              </div>

              {/* Time Inputs or Closed Label */}
              <div className="day-inputs">
                {isOpen ? (
                  <div className="time-group">
                    <div className="time-field">
                      <span>من</span>
                      <input
                        type="time"
                        value={start}
                        onChange={(e) => handleTimeChange(day.id, 'start', e.target.value)}
                      />
                    </div>
                    <div className="time-field">
                      <span>إلى</span>
                      <input
                        type="time"
                        value={end}
                        onChange={(e) => handleTimeChange(day.id, 'end', e.target.value)}
                      />
                    </div>
                  </div>
                ) : (
                  <span className="closed-badge">
                    مغلق
                  </span>
                )}
              </div>
            </div>
          );
        })}
      </div>
    </div>
  );
}
