import React, { useState } from 'react';
import { FaTimes, FaCheck, FaChevronDown } from 'react-icons/fa';
import './ProductFilter.css'; // Import the new CSS

const GENDERS = ['رجالي', 'نسائي', 'أطفال', 'للجنسين'];
const CATEGORIES = ['تيشيرت', 'بنطال', 'هودي', 'جاكيت', 'أحذية', 'إكسسوارات', 'عطور', 'هدايا'];
const SIZES = ['XS', 'S', 'M', 'L', 'XL', 'XXL'];

export default function ProductFilter({ filters, setFilters, isOpen, onClose }) {
  const [expanded, setExpanded] = useState({
    gender: false,
    category: false,
    price: false,
    sizes: false
  });

  const toggleSection = (section) => {
    setExpanded(prev => ({ ...prev, [section]: !prev[section] }));
  };
  
  const clearSection = (e, section) => {
    e.stopPropagation();
    setFilters(prev => {
      if (section === 'price') {
        return { ...prev, priceRange: { min: 0, max: 1000 } };
      }
      return { ...prev, [section]: [] };
    });
  };

  const handleCheckboxChange = (section, value) => {
    setFilters(prev => {
      const current = prev[section];
      const updated = current.includes(value)
        ? current.filter(item => item !== value)
        : [...current, value];
      return { ...prev, [section]: updated };
    });
  };

  const handlePriceChange = (e) => {
    const { name, value } = e.target;
    setFilters(prev => ({
      ...prev,
      priceRange: { ...prev.priceRange, [name]: Number(value) }
    }));
  };

  const handleSizeToggle = (size) => {
    handleCheckboxChange('sizes', size);
  };

  const FilterContent = () => (
    <div className="filter-sections-wrapper">
      {/* Gender Filter */}
      <div className="filter-section">
        <div className="section-header-row" onClick={() => toggleSection('gender')}>
          <div className="section-title-group">
            <h3 className="section-title">الجنس</h3>
            {filters.gender.length > 0 && (
              <>
                <span className="count-badge">{filters.gender.length}</span>
                <button className="clear-section-btn" onClick={(e) => clearSection(e, 'gender')} title="مسح فلاتر الجنس">مسح</button>
              </>
            )}
          </div>
          <FaChevronDown className={`accordion-icon ${expanded.gender ? 'expanded' : ''}`} />
        </div>
        <div className={`accordion-content ${expanded.gender ? 'open' : ''}`}>
          <div className="accordion-inner">
        <div className="options-list">
          {GENDERS.map((gender) => (
            <label key={gender} className="checkbox-label">
              <div className="checkbox-wrapper">
                <input
                  type="checkbox"
                  className="hidden-checkbox"
                  checked={filters.gender.includes(gender)}
                  onChange={() => handleCheckboxChange('gender', gender)}
                />
                <div className="custom-checkbox">
                  <FaCheck className="checkbox-icon" />
                </div>
              </div>
              <span className="option-text">{gender}</span>
            </label>
          ))}
        </div>
          </div>
        </div>
      </div>

      {/* Category Filter */}
      <div className="filter-section">
        <div className="section-header-row" onClick={() => toggleSection('category')}>
          <div className="section-title-group">
            <h3 className="section-title">القسم</h3>
            {filters.category.length > 0 && (
              <>
                <span className="count-badge">{filters.category.length}</span>
                <button className="clear-section-btn" onClick={(e) => clearSection(e, 'category')} title="مسح فلاتر القسم">مسح</button>
              </>
            )}
          </div>
          <FaChevronDown className={`accordion-icon ${expanded.category ? 'expanded' : ''}`} />
        </div>
        <div className={`accordion-content ${expanded.category ? 'open' : ''}`}>
          <div className="accordion-inner">
        <div className="options-list">
          {CATEGORIES.map((category) => (
            <label key={category} className="checkbox-label">
              <div className="checkbox-wrapper">
                <input
                  type="checkbox"
                  className="hidden-checkbox"
                  checked={filters.category.includes(category)}
                  onChange={() => handleCheckboxChange('category', category)}
                />
                <div className="custom-checkbox">
                  <FaCheck className="checkbox-icon" />
                </div>
              </div>
              <span className="option-text">{category}</span>
            </label>
          ))}
        </div>
          </div>
        </div>
      </div>

      {/* Price Range Filter */}
      <div className="filter-section">
        <div className="section-header-row" onClick={() => toggleSection('price')}>
          <div className="section-title-group">
            <h3 className="section-title">السعر (د.أ)</h3>
            {(filters.priceRange.min > 0 || filters.priceRange.max < 1000) && (
              <button className="clear-section-btn" onClick={(e) => clearSection(e, 'price')} title="إعادة تعيين السعر">مسح</button>
            )}
          </div>
          <FaChevronDown className={`accordion-icon ${expanded.price ? 'expanded' : ''}`} />
        </div>
        <div className={`accordion-content ${expanded.price ? 'open' : ''}`}>
          <div className="accordion-inner">
        <div className="price-inputs-row">
          <div className="price-input-group">
            <span className="input-label">من</span>
            <input
              type="number"
              name="min"
              value={filters.priceRange.min}
              onChange={handlePriceChange}
              className="price-field"
            />
          </div>
          <span className="price-separator">-</span>
          <div className="price-input-group">
            <span className="input-label">إلى</span>
            <input
              type="number"
              name="max"
              value={filters.priceRange.max}
              onChange={handlePriceChange}
              className="price-field"
            />
          </div>
        </div>
        <input 
          type="range" 
          min="0" 
          max="500" 
          value={filters.priceRange.max} 
          name="max"
          onChange={handlePriceChange}
          className="range-slider"
        />
          </div>
        </div>
      </div>

      {/* Size Filter */}
      <div className="filter-section">
        <div className="section-header-row" onClick={() => toggleSection('sizes')}>
          <div className="section-title-group">
            <h3 className="section-title">المقاس</h3>
            {filters.sizes.length > 0 && (
              <>
                <span className="count-badge">{filters.sizes.length}</span>
                <button className="clear-section-btn" onClick={(e) => clearSection(e, 'sizes')} title="مسح فلاتر المقاس">مسح</button>
              </>
            )}
          </div>
          <FaChevronDown className={`accordion-icon ${expanded.sizes ? 'expanded' : ''}`} />
        </div>
        <div className={`accordion-content ${expanded.sizes ? 'open' : ''}`}>
          <div className="accordion-inner">
        <div className="size-grid">
          {SIZES.map((size) => (
            <button
              key={size}
              onClick={() => handleSizeToggle(size)}
              className={`size-btn ${filters.sizes.includes(size) ? 'active' : ''}`}
            >
              {size}
            </button>
          ))}
        </div>
          </div>
        </div>
      </div>
    </div>
  );

  return (
    <>
      {/* Desktop Sidebar */}
      <aside className="product-filter-sidebar">
        <div className="filter-sticky-wrapper">
          <div className="filter-header">
            <h2 className="filter-heading">تصفية</h2>
            <button 
              onClick={() => setFilters({ gender: [], category: [], priceRange: { min: 0, max: 1000 }, sizes: [] })}
              className="reset-btn"
            >
              إعادة تعيين
            </button>
          </div>
          <FilterContent />
        </div>
      </aside>

      {/* Mobile Drawer */}
      {isOpen && (
        <>
          <div className="mobile-overlay" onClick={onClose}></div>
          
          <div className="mobile-drawer">
            <div className="mobile-drawer-header">
              <h2 className="filter-heading">تصفية</h2>
              <button onClick={onClose} className="close-drawer-btn">
                <FaTimes />
              </button>
            </div>
            
            <div className="mobile-drawer-content">
              <FilterContent />
            </div>
            
            <div className="mobile-drawer-footer">
              <button onClick={onClose} className="apply-btn">
                عرض النتائج
              </button>
            </div>
          </div>
        </>
      )}
    </>
  );
}