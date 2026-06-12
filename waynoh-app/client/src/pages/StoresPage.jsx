import React, { useState, useEffect, useRef, useContext } from 'react';
import { FaStore, FaRedo, FaSearch, FaMapMarkerAlt, FaFilter } from 'react-icons/fa';
import './StoresPage.css';
import StoreCard from '../components/StoreCard';
import SkeletonStoreCard from '../components/SkeletonStoreCard';
import { buildApiUrl } from '../api';
import { DataContext } from '../contexts/DataContext';

export default function StoresPage() {
  const { storesMap, setGlobalStores } = useContext(DataContext);
  const [storeIds, setStoreIds] = useState([]);
  const [searchTerm, setSearchTerm] = useState('');
  const [selectedCity, setSelectedCity] = useState('');
  const [storeType, setStoreType] = useState('');
  const [loading, setLoading] = useState(true);
  const [error, setError] = useState(null);

  const [isCityOpen, setIsCityOpen] = useState(false);
  const [isTypeOpen, setIsTypeOpen] = useState(false);

  const cityRef = useRef(null);
  const typeRef = useRef(null);

  const jordanCities = [
    "عمان", "إربد", "الزرقاء", "العقبة", "الكرك",
    "مادبا", "السلط", "المفرق", "جرش", "عجلون", "الطفيلة", "معان"
  ];

  const fetchStores = async () => {
    setLoading(true);
    setError(null);
    try {
      const params = new URLSearchParams();
      if (selectedCity) params.append('city', selectedCity);
      if (searchTerm) params.append('q', searchTerm);
      if (storeType) params.append('store_type', storeType);

      const response = await fetch(buildApiUrl(`/stores?${params.toString()}`));
      if (!response.ok) throw new Error('Failed to fetch stores');
      const data = await response.json();

      if (data.success && Array.isArray(data.stores)) {
        setGlobalStores(data.stores);
        setStoreIds(data.stores.map(s => s.id));
      } else {
        setStoreIds([]);
      }
    } catch (err) {
      setError("تعذر تحميل المتاجر. يرجى التأكد من تشغيل الخادم.");
    } finally {
      setLoading(false);
    }
  };

  useEffect(() => {
    fetchStores();
  }, [searchTerm, selectedCity, storeType]);

  const filteredStores = storeIds
    .map(id => storesMap[String(id)])
    .filter(store => {
      if (!store) return false;
      const matchesType = storeType === '' || (store?.store_type === storeType);
      return matchesType;
    });

  return (
    <div className="stores-page">
      <header className="stores-page-header">
        <h1>دليل المتاجر <FaStore /></h1>
        <p>اكتشف أفضل المحلات في مدينتك عبر منصة lynk لينك</p>
      </header>

      {/* شريط الأدوات (البحث + الفلتر) */}
      <div className="filter-wrapper">
        <div className="search-input-container">
          <FaSearch className="search-icon" />
          <input
            type="text"
            className="stores-search-input"
            placeholder="ابحث عن متجر بالاسم..."
            value={searchTerm}
            onChange={(e) => setSearchTerm(e.target.value)}
          />
        </div>

        <div className="city-filter-container" ref={cityRef}>
          <FaMapMarkerAlt className="filter-icon" />
          <div className="custom-dropdown-v2-stores" onClick={() => setIsCityOpen(!isCityOpen)}>
            <span className={`dropdown-value ${!selectedCity ? 'placeholder' : ''}`}>
              {selectedCity || "جميع المدن"}
            </span>
            {isCityOpen && (
              <div className="dropdown-menu-v2 downwards">
                <div className="dropdown-item" onClick={() => { setSelectedCity(''); setIsCityOpen(false); }}>جميع المدن</div>
                {jordanCities.map(city => (
                  <div key={city} className="dropdown-item" onClick={() => { setSelectedCity(city); setIsCityOpen(false); }}>
                    {city}
                  </div>
                ))}
              </div>
            )}
          </div>
        </div>

        <div className="city-filter-container type-filter-container" ref={typeRef}>
          <FaFilter className="filter-icon" />
          <div className="custom-dropdown-v2-stores" onClick={() => setIsTypeOpen(!isTypeOpen)}>
            <span className={`dropdown-value ${!storeType ? 'placeholder' : ''}`}>
              {storeType === 'physical' ? 'محل تجاري' : storeType === 'online' ? 'صفحة أونلاين' : 'نوع المتجر'}
            </span>
            {isTypeOpen && (
              <div className="dropdown-menu-v2 downwards">
                <div className="dropdown-item" onClick={() => { setStoreType(''); setIsTypeOpen(false); }}>نوع المتجر</div>
                <div className="dropdown-item" onClick={() => { setStoreType('physical'); setIsTypeOpen(false); }}>محل تجاري</div>
                <div className="dropdown-item" onClick={() => { setStoreType('online'); setIsTypeOpen(false); }}>صفحة أونلاين</div>
              </div>
            )}
          </div>
        </div>
      </div>

      {loading && (
        <div className="stores-grid">
          {[...Array(8)].map((_, i) => <SkeletonStoreCard key={i} />)}
        </div>
      )}

      {error && (
        <div className="error-container">
          <h3>حدث خطأ في الاتصال!</h3>
          <p>{error}</p>
          <button onClick={fetchStores} className="retry-button">
            <FaRedo /> إعادة المحاولة
          </button>
        </div>
      )}

      {!loading && !error && filteredStores.length > 0 && (
        <div className="stores-grid">
          {filteredStores.map(store => (
            <StoreCard key={store.id} store={store} />
          ))}
        </div>
      )}

      {!loading && !error && filteredStores.length === 0 && (
        <div className="no-stores">
          <p>لا توجد متاجر تطابق خياراتك الحالية.</p>
          <button
            onClick={() => { setSearchTerm(''); setSelectedCity(''); setStoreType(''); }}
            className="reset-filter-btn"
          >
            إعادة ضبط الفلاتر
          </button>
        </div>
      )}
    </div >
  );
}