import React, { useState, useEffect, useRef } from 'react';
import { FaCamera, FaCloudUploadAlt, FaRobot, FaMapMarkerAlt, FaStore } from 'react-icons/fa';
import { IoIosArrowDown } from 'react-icons/io';
import './ImageSearchPage.css';
import ProductCard from '../components/ProductCard';
import { API_BASE_URL } from '../api';

export default function ImageSearchPage() {
  const [stores, setStores] = useState([]);
  const [searchResults, setSearchResults] = useState([]);
  const [loadingStores, setLoadingStores] = useState(true);
  const [analyzing, setAnalyzing] = useState(false);
  const [previewImage, setPreviewImage] = useState(null);
  const [analysisError, setAnalysisError] = useState('');
  const [searchPerformed, setSearchPerformed] = useState(false);
  const [debugInfo, setDebugInfo] = useState(null);
  const [aiMetadata, setAiMetadata] = useState(null);
  const [selectedCategory, setSelectedCategory] = useState('');
  const [rawImageFile, setRawImageFile] = useState(null);

  // Filters State
  const [selectedCity, setSelectedCity] = useState('');
  const [selectedStoreType, setSelectedStoreType] = useState('');

  // Dropdown States
  const [isCityOpen, setIsCityOpen] = useState(false);
  const [isTypeOpen, setIsTypeOpen] = useState(false);
  const [isCategoryOpen, setIsCategoryOpen] = useState(false);

  const cityRef = useRef(null);
  const typeRef = useRef(null);
  const categoryRef = useRef(null);

  // Hardcoded Jordan Cities (Matches SearchPage logic)
  const jordanCities = [
    "عمان", "الزرقاء", "إربد", "عجلون",
    "جرش", "المفرق", "السلط", "مادبا", "الكرك",
    "الطفيلة", "معان", "العقبة"
  ];

  const categories = ["ملابس", "أحذية", "عطور", "اكسسوارات"];

  // Close dropdowns on outside click
  useEffect(() => {
    const handleClickOutside = (event) => {
      if (cityRef.current && !cityRef.current.contains(event.target)) setIsCityOpen(false);
      if (typeRef.current && !typeRef.current.contains(event.target)) setIsTypeOpen(false);
      if (categoryRef.current && !categoryRef.current.contains(event.target)) setIsCategoryOpen(false);
    };
    document.addEventListener("mousedown", handleClickOutside);
    return () => document.removeEventListener("mousedown", handleClickOutside);
  }, []);

  useEffect(() => {
    const fetchStores = async () => {
      try {
        const response = await fetch(`${API_BASE_URL}/stores`);
        if (response.ok) {
          const data = await response.json();
          setStores(data.stores || []);
        }
      } catch (error) {
        console.error("❌ Error fetching stores:", error);
      } finally {
        setLoadingStores(false);
      }
    };
    fetchStores();
  }, []);

  const handleImageUpload = async (e, forcedCategory = null) => {
    const file = e?.target?.files?.[0] || rawImageFile;
    if (!file) return;

    if (e?.target?.files?.[0]) {
      setRawImageFile(file);
      const reader = new FileReader();
      reader.onloadend = () => setPreviewImage(reader.result);
      reader.readAsDataURL(file);
    }

    setAnalyzing(true);
    setAnalysisError('');
    setSearchResults([]);
    setSearchPerformed(true);

    const formData = new FormData();
    formData.append('file', file);
    if (forcedCategory) {
      formData.append('category', forcedCategory);
    } else if (selectedCategory) {
      formData.append('category', selectedCategory);
    }

    try {
      const response = await fetch(
        `${API_BASE_URL}/search/visual?limit=50&min_score=0`, // Increased limit to allow for client-side filtering
        {
          method: 'POST',
          body: formData,
        }
      );

      if (response.ok) {
        const data = await response.json();
        console.log('[SEARCH] Visual Search Response:', data);

        if (data.success) {
          let items = data.results || [];
          console.log('[ITEMS] Items from API:', items);

          if (items.length > 0) {
            setSearchResults(items); // Store all results, filter in visual render
            setDebugInfo(data.debug);
            setAiMetadata(data.ai_metadata);
            if (data.ai_metadata?.detected_category && !selectedCategory && !forcedCategory) {
              setSelectedCategory(data.ai_metadata.detected_category);
            }
          } else {
            setSearchResults([]);
          }
        } else {
          setAnalysisError(data.message || 'فشل البحث');
        }
      } else {
        setAnalysisError('فشل الاتصال بالخادم');
      }
    } catch (error) {
      console.error("[ERROR] Search Error:", error);
      setAnalysisError('حدث خطأ أثناء معالجة الصورة. يرجى المحاولة مرة أخرى');
    } finally {
      setAnalyzing(false);
    }
  };

  const getMatchDisplay = (score) => {
    const percentage = Math.round(score * 100);
    if (percentage >= 90) return { color: '#059669', label: 'تطابق مذهل', emoji: '🌟', bg: '#ecfdf5' }; // Emerald
    if (percentage >= 75) return { color: '#10b981', label: 'تطابق ممتاز', emoji: '🔥', bg: '#f0fdf4' }; // Green
    if (percentage >= 60) return { color: '#3b82f6', label: 'تطابق جيد جدًا', emoji: '✨', bg: '#eff6ff' }; // Blue
    if (percentage >= 45) return { color: '#6366f1', label: 'تطابق جيد', emoji: '👍', bg: '#eef2ff' }; // Indigo
    return { color: '#8b5cf6', label: 'أقرب تطابق', emoji: '🔍', bg: '#f5f3ff' }; // Violet
  };

  // Filter Logic
  const filteredResults = searchResults.filter(product => {
    const storeId = product.shop_id || product.store_id;
    const store = stores.find(s => s.id === storeId);

    // Filter out products from deleted stores
    if (!store || store.deleted) return false;

    // Filter by City
    if (selectedCity && store.city !== selectedCity) return false;

    // Filter by Store Type
    if (selectedStoreType) {
      const isOnline = store.is_online || store.store_type === 'online';
      if (selectedStoreType === 'online' && !isOnline) return false;
      if (selectedStoreType === 'physical' && isOnline) return false;
    }

    return true;
  }).sort((a, b) => b.similarity_score - a.similarity_score); // Ensure sorted by score

  const [isDragging, setIsDragging] = useState(false);

  const handleDrag = (e) => {
    e.preventDefault();
    e.stopPropagation();
    if (e.type === "dragenter" || e.type === "dragover") {
      setIsDragging(true);
    } else if (e.type === "dragleave") {
      setIsDragging(false);
    }
  };

  const handleDrop = (e) => {
    e.preventDefault();
    e.stopPropagation();
    setIsDragging(false);
    if (e.dataTransfer.files && e.dataTransfer.files[0]) {
      handleImageUpload({ target: { files: e.dataTransfer.files } });
    }
  };

  return (
    <div className="image-search-page">
      <div className="search-header-section">
        <h1>البحث البصري الذكي <FaCamera /></h1>
        <p className="subtitle">صور أي قطعة بدك اياها، وبنحكيلك وين موجودة!</p>

        <div
          className={`image-search-area ${isDragging ? 'dragging' : ''}`}
          onDragEnter={handleDrag}
          onDragLeave={handleDrag}
          onDragOver={handleDrag}
          onDrop={handleDrop}
        >
          <label className="upload-label">
            <input type="file" accept="image/*" onChange={handleImageUpload} hidden />
            <div className="upload-placeholder">
              {previewImage ? (
                <img src={previewImage} alt="Preview" className="image-preview" />
              ) : (
                <>
                  <FaCloudUploadAlt className="upload-icon" />
                  <span>اضغط أو اسحب صورة هنا للبحث</span>
                </>
              )}
            </div>
          </label>

          {analyzing && (
            <div className="analyzing-status">
              جاري البحث عن تطابق... <FaRobot className="fa-spin" />
            </div>
          )}
        </div>
      </div>

      {/* Filters Section - Only show after search */}
      {searchPerformed && (
        <div className="filters-section">
          {/* City Filter */}
          <div className="filter-group" ref={cityRef}>
            <div className="custom-dropdown-v2" onClick={() => setIsCityOpen(!isCityOpen)}>
              <div style={{ display: 'flex', alignItems: 'center', gap: '8px' }}>
                <FaMapMarkerAlt color="var(--primary)" />
                <span className={`dropdown-value ${!selectedCity ? 'placeholder' : ''}`}>
                  {selectedCity || "كل المدن"}
                </span>
              </div>
              <IoIosArrowDown />
            </div>
            {isCityOpen && (
              <div className="dropdown-menu-v2">
                <div className="dropdown-item" onClick={() => { setSelectedCity(''); setIsCityOpen(false); }}>كل المدن</div>
                {jordanCities.map(city => (
                  <div key={city} className="dropdown-item" onClick={() => { setSelectedCity(city); setIsCityOpen(false); }}>
                    {city}
                  </div>
                ))}
              </div>
            )}
          </div>

          {/* Store Type Filter */}
          <div className="filter-group" ref={typeRef}>
            <div className="custom-dropdown-v2" onClick={() => setIsTypeOpen(!isTypeOpen)}>
              <div style={{ display: 'flex', alignItems: 'center', gap: '8px' }}>
                <FaStore color="var(--primary)" />
                <span className={`dropdown-value ${!selectedStoreType ? 'placeholder' : ''}`}>
                  {selectedStoreType === 'physical' ? 'محلات تجارية' : selectedStoreType === 'online' ? 'صفحات اونلاين' : "كل المتاجر"}
                </span>
              </div>
              <IoIosArrowDown />
            </div>
            {isTypeOpen && (
              <div className="dropdown-menu-v2">
                <div className="dropdown-item" onClick={() => { setSelectedStoreType(''); setIsTypeOpen(false); }}>كل المتاجر</div>
                <div className="dropdown-item" onClick={() => { setSelectedStoreType('physical'); setIsTypeOpen(false); }}>محلات تجارية</div>
                <div className="dropdown-item" onClick={() => { setSelectedStoreType('online'); setIsTypeOpen(false); }}>صفحات اونلاين</div>
              </div>
            )}
          </div>
        </div>
      )}

      {/* AI Intelligence Feedback */}
      {searchPerformed && aiMetadata && !analyzing && (
        <div className="ai-feedback-container">
          <div className={`ai-badge ${aiMetadata.confidence < 0.8 ? 'low-conf' : 'high-conf'}`}>
            <FaRobot />
            <span>
              {aiMetadata.confidence < 0.8
                ? `هل تبحث عن ${aiMetadata.detected_category}؟`
                : `تم التعرّف على: ${aiMetadata.detected_category}`}
            </span>
          </div>

          <div className="category-switcher" ref={categoryRef}>
            <button className="btn-change-cat" onClick={() => setIsCategoryOpen(!isCategoryOpen)}>
              تغيير الفئة <IoIosArrowDown />
            </button>
            {isCategoryOpen && (
              <div className="cat-dropdown">
                {categories.map(cat => (
                  <div key={cat} className={`cat-item ${selectedCategory === cat ? 'active' : ''}`}
                    onClick={() => {
                      setSelectedCategory(cat);
                      setIsCategoryOpen(false);
                      handleImageUpload(null, cat);
                    }}
                  >
                    {cat}
                  </div>
                ))}
              </div>
            )}
          </div>
        </div>
      )}

      <div className="search-results">
        {analysisError && (
          <div className="error-message">
            {analysisError}
          </div>
        )}


        <div className="stores-grid">
          {filteredResults.length > 0 ? (
            filteredResults.map((product) => {
              const storeId = product.shop_id || product.store_id;
              const store = stores.find(s => s.id === storeId);
              const match = getMatchDisplay(product.similarity_score);
              const cardKey = product.id ? `${product.id}` : `prod-${Math.random()}`;

              return (
                <div key={cardKey} className="result-card-container">
                  <div className="match-badge" style={{
                    backgroundColor: match.bg,
                    color: match.color,
                    border: `1px solid ${match.color}40`, // Add 25% opacity to border color
                    boxShadow: `0 4px 12px ${match.color}15`
                  }}>
                    {match.emoji} <b>{Math.round(product.similarity_score * 100)}%</b> {match.label}
                  </div>
                  <ProductCard product={product} store={store} />
                </div>
              );
            })
          ) : (
            !analyzing && searchPerformed && (
              <div className="no-results-message">
                <p>لم يتم العثور على منتجات مطابقة 😔</p>
                <small>جرب تغيير الفلاتر أو استخدام صورة أخرى</small>
              </div>
            )
          )}
        </div>
      </div>
    </div>
  );
}
