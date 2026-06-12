import React, { useState, useEffect, useRef, useCallback } from 'react';
import { useSearchParams, useNavigate } from 'react-router-dom';
import { useCombobox } from 'downshift';
import {
  FaFilter, FaSearch, FaSadTear, FaMapMarkerAlt, FaTimes, FaUndo,
  FaTshirt, FaShoePrints, FaGem, FaShoppingBag, FaFlask, FaGift,
  FaGlobe, FaStore, FaSortAmountDown, FaTag, FaChevronDown
} from 'react-icons/fa';
import { HiSparkles } from 'react-icons/hi';
import './SearchPage.css';
import ProductCard from '../components/ProductCard';
import SkeletonCard from '../components/SkeletonCard';
import Swal from 'sweetalert2';
import { buildApiUrl } from '../api';

/* ─────────────────────────────────────────────
   CONSTANTS
───────────────────────────────────────────── */
const GENDER_MAP   = { 'رجالي': 'men', 'نسائي': 'women', 'أطفال': 'kids' };
const JORDAN_CITIES = [
  'عمان','إربد','الزرقاء','العقبة','الكرك','مادبا',
  'السلط','المفرق','جرش','عجلون','الطفيلة','معان'
];

const CATEGORY_OPTIONS = [
  { name: 'ملابس',      icon: <FaTshirt /> },
  { name: 'احذية',     icon: <FaShoePrints /> },
  { name: 'عطور',      icon: <FaFlask /> },
  { name: 'اكسسوارات', icon: <FaGem /> },
  { name: 'حقائب',     icon: <FaShoppingBag /> },
  { name: 'هدايا',     icon: <FaGift /> },
];

const SUB_CATEGORIES = {
  'ملابس':      ['تيشيرت','بنطلون','هودي','جاكيت','قميص','شورت','فستان','معطف','سترة','عباية'],
  'عطور':       ['رجالي','نسائي','عطر مختلط','عطر خفيف'],
  'احذية':      ['حذاء رياضي','حذاء كلاسيكي','شبشب','حذاء عالي','حذاء بدون كعب'],
  'اكسسوارات': ['حقيبة','ساعة','نظارة','حزام','خاتم'],
  'هدايا':      ['هدايا نسائية','هدايا رجالية','هدايا أطفال','مجموعات هدايا'],
};

const SORT_OPTIONS = [
  { value: '',           label: 'الأحدث' },
  { value: 'popular',    label: 'الأكثر شعبية' },
  { value: 'price_asc',  label: 'السعر: من الأقل' },
  { value: 'price_desc', label: 'السعر: من الأعلى' },
];

const TRENDING_TAGS = [
  'عباية','فستان سهرة','هودي','ساعة رجالي','عطر نسائي','تيشيرت','بنطلون','حذاء رياضي'
];

/* ─────────────────────────────────────────────
   HELPERS
───────────────────────────────────────────── */
const labelOf = (key, val) => {
  if (key === 'gender')    return val;
  if (key === 'city')      return val;
  if (key === 'category')  return val;
  if (key === 'subCategory') return val;
  if (key === 'storeType') return val === 'physical' ? 'محل تجاري' : 'صفحة أونلاين';
  return val;
};

const FILTER_LABELS = {
  gender: 'الجمهور', city: 'المدينة', category: 'التصنيف',
  subCategory: 'النوع', storeType: 'نوع المتجر', sort: 'الترتيب'
};

const renderHighlightedSuggestion = (value) => {
  const text = value?.highlighted || value?.text || '';
  const parts = text.split(/(<em>.*?<\/em>)/g).filter(Boolean);
  return parts.map((part, idx) => {
    if (part.startsWith('<em>') && part.endsWith('</em>')) {
      return <mark key={idx} className="sp-suggestion-highlight">{part.slice(4, -5)}</mark>;
    }
    return <span key={idx}>{part}</span>;
  });
};

/* ─────────────────────────────────────────────
   COMPONENT
───────────────────────────────────────────── */
export default function SearchPage() {
  const [searchParams, setSearchParams] = useSearchParams();
  const navigate = useNavigate();

  /* ── State ── */
  const [searchTerm, setSearchTerm]         = useState(searchParams.get('q') || '');
  const [submittedTerm, setSubmittedTerm]   = useState(searchParams.get('q') || '');
  const [stores, setStores]                 = useState([]);
  const [products, setProducts]             = useState([]);
  const [loading, setLoading]               = useState(true);
  const [suggestions, setSuggestions]       = useState([]);
  const [suggestionsLoading, setSuggestionsLoading] = useState(false);
  const [showMobileFilters, setShowMobileFilters] = useState(false);
  const [isSortOpen, setIsSortOpen]         = useState(false);
  const [isCityOpen, setIsCityOpen]         = useState(false);

  const [filters, setFilters] = useState({
    gender:      searchParams.get('gender')      || '',
    category:    searchParams.get('category')    || '',
    subCategory: searchParams.get('sub')         || '',
    city:        searchParams.get('city')        || '',
    storeType:   searchParams.get('storeType')   || '',
    sort:        searchParams.get('sort')        || '',
  });

  const cityRef  = useRef(null);
  const sortRef  = useRef(null);
  const inputRef = useRef(null);

  /* ── Fetch stores once ── */
  useEffect(() => {
    fetch(buildApiUrl('/stores'))
      .then(r => r.ok ? r.json() : null)
      .then(d => d && setStores(d.stores || []))
      .catch(() => {});
  }, []);

  /* ── Sync URL params → state when URL changes externally ── */
  useEffect(() => {
    const q   = searchParams.get('q')         || '';
    const cat = searchParams.get('category')  || '';
    setSearchTerm(q);
    setSubmittedTerm(q);

    const genderValues = ['نسائي', 'رجالي', 'أطفال'];
    const categoryMap  = { 'أحذية':'احذية','إكسسوارات':'اكسسوارات','عبايات':'ملابس' };

    if (cat) {
      if (genderValues.includes(cat)) {
        setFilters(prev => ({ ...prev, gender: cat }));
      } else {
        setFilters(prev => ({ ...prev, category: categoryMap[cat] || cat }));
      }
    }
  }, [searchParams]);

  /* ── Sync state → URL ── */
  const syncUrl = useCallback((term, newFilters) => {
    const p = new URLSearchParams();
    if (term)                p.set('q',         term);
    if (newFilters.gender)   p.set('gender',    newFilters.gender);
    if (newFilters.category) p.set('category',  newFilters.category);
    if (newFilters.subCategory) p.set('sub',    newFilters.subCategory);
    if (newFilters.city)     p.set('city',      newFilters.city);
    if (newFilters.storeType) p.set('storeType', newFilters.storeType);
    if (newFilters.sort)     p.set('sort',      newFilters.sort);
    setSearchParams(p, { replace: true });
  }, [setSearchParams]);

  const submitSearch = useCallback((term = searchTerm) => {
    const clean = term.trim();
    setSubmittedTerm(clean);
    setSearchTerm(clean);
    syncUrl(clean, filters);
  }, [filters, searchTerm, syncUrl]);

  useEffect(() => {
    const query = searchTerm.trim();
    if (query.length < 2) {
      setSuggestions([]);
      setSuggestionsLoading(false);
      return;
    }
    const controller = new AbortController();
    const timer = setTimeout(async () => {
      setSuggestionsLoading(true);
      try {
        const res = await fetch(buildApiUrl(`/products/suggestions?q=${encodeURIComponent(query)}&limit=5`), {
          signal: controller.signal,
        });
        if (!res.ok) return;
        const data = await res.json();
        setSuggestions(Array.isArray(data?.suggestions) ? data.suggestions : []);
      } catch (e) {
        if (e.name !== 'AbortError') setSuggestions([]);
      } finally {
        setSuggestionsLoading(false);
      }
    }, 300);

    return () => {
      clearTimeout(timer);
      controller.abort();
    };
  }, [searchTerm]);

  /* ── Fetch products when filters / submitted search change ── */
  useEffect(() => {
    const controller = new AbortController();

    const run = async () => {
      setLoading(true);
      try {
        const params = new URLSearchParams();
        if (filters.category)    params.append('category',   filters.category);
        if (filters.subCategory) params.append('clothing_type', filters.subCategory);
        if (filters.gender)      params.append('audience',   GENDER_MAP[filters.gender]);
        if (filters.city)        params.append('city',       filters.city);
        if (filters.storeType)   params.append('store_type', filters.storeType);
        if (filters.sort)        params.append('sort',       filters.sort);
        if (submittedTerm)       params.append('q',          submittedTerm);

        const res = await fetch(buildApiUrl(`/products?${params}`), { signal: controller.signal });
        if (!res.ok) return;
        const data = await res.json();
        setProducts(data.success ? data.products : []);

        /* Log analytics */
        if (submittedTerm && submittedTerm.length >= 2) {
          fetch(buildApiUrl('/analytics/search'), {
            method: 'POST',
            headers: { 'Content-Type': 'application/json' },
            body: JSON.stringify({ query: submittedTerm, filters, results_count: (data.products || []).length })
          }).catch(() => {});
        }
      } catch (e) {
        if (e.name !== 'AbortError') console.error('Search fetch error:', e);
      } finally {
        setLoading(false);
      }
    };

    const timer = setTimeout(run, 250);
    return () => { clearTimeout(timer); controller.abort(); };
  }, [filters, submittedTerm]);

  /* ── Product code detection ── */
  const handleSearchChange = (value) => {
    setSearchTerm(value);

    const trimmed = value.trim().toUpperCase();
    if (trimmed.startsWith('LNK-') && trimmed.length >= 10) {
      fetch(buildApiUrl(`/products/code/${encodeURIComponent(trimmed)}`))
        .then(r => r.ok ? r.json() : null)
        .then(d => {
          if (d?.success && d.product) {
            Swal.fire({ icon: 'success', title: 'تم العثور على المنتج!', text: d.product.name_ar || '', timer: 1500, showConfirmButton: false });
            navigate(`/product/${d.product.id}`);
          }
        })
        .catch(() => {});
    }
  };

  const {
    isOpen: suggestionsOpen,
    getMenuProps,
    getInputProps,
    getItemProps,
    highlightedIndex,
    closeMenu,
  } = useCombobox({
    items: suggestions,
    inputValue: searchTerm,
    itemToString: (item) => item?.text || '',
    onInputValueChange: ({ inputValue }) => {
      if (typeof inputValue === 'string') handleSearchChange(inputValue);
    },
    onSelectedItemChange: ({ selectedItem }) => {
      if (selectedItem) {
        submitSearch(selectedItem.text);
        closeMenu();
      }
    },
  });

  const updateFilters = (newFilters) => {
    setFilters(newFilters);
    syncUrl(submittedTerm, newFilters);
  };

  const resetFilters = () => {
    const empty = { gender: '', category: '', subCategory: '', city: '', storeType: '', sort: '' };
    setSearchTerm('');
    setSubmittedTerm('');
    setFilters(empty);
    setSearchParams({}, { replace: true });
    inputRef.current?.focus();
  };

  /* ── Close dropdowns on outside click ── */
  useEffect(() => {
    const handler = (e) => {
      if (cityRef.current && !cityRef.current.contains(e.target)) setIsCityOpen(false);
      if (sortRef.current && !sortRef.current.contains(e.target)) setIsSortOpen(false);
    };
    document.addEventListener('mousedown', handler);
    return () => document.removeEventListener('mousedown', handler);
  }, []);

  /* ── Lock body scroll on mobile drawer ── */
  useEffect(() => {
    document.body.style.overflow = showMobileFilters ? 'hidden' : '';
    const onKey = (e) => { if (e.key === 'Escape') setShowMobileFilters(false); };
    document.addEventListener('keydown', onKey);
    return () => { document.removeEventListener('keydown', onKey); document.body.style.overflow = ''; };
  }, [showMobileFilters]);

  /* ── Active filters list (for chip strip) ── */
  const activeFilters = Object.entries(filters)
    .filter(([k, v]) => v && k !== 'sort')
    .map(([k, v]) => ({ key: k, value: v, label: `${FILTER_LABELS[k]}: ${labelOf(k, v)}` }));

  const currentSortLabel = SORT_OPTIONS.find(o => o.value === filters.sort)?.label || 'ترتيب';
  const hasActiveFilters = activeFilters.length > 0 || searchTerm;

  /* ══════════════════════════════════════════
     RENDER
  ══════════════════════════════════════════ */
  return (
    <div className="sp-root" dir="rtl">

      {/* ═══ HERO SEARCH HEADER ═══ */}
      <div className="sp-hero">
        <div className="sp-hero-inner">

          {/* Title row */}
          <div className="sp-hero-title">
            <span className="sp-hero-badge">
              <HiSparkles /> ابحث في لينك
            </span>
            <h1>اكتشف كل ما تحتاجه</h1>
            <p>ملابس، عطور، إكسسوارات ومزيد من متاجر الأردن</p>
          </div>

          {/* Search composite box */}
          <div className="sp-search-box">
            <div className="sp-field sp-field-search" style={{ position: 'relative' }}>
              <FaSearch className="sp-field-icon" />
              <input
                {...getInputProps({
                  ref: inputRef,
                  type: 'text',
                  placeholder: 'بشو بتفكر؟ قميص، فستان، كود المنتج...',
                  autoComplete: 'off',
                  onKeyDown: (e) => {
                    if (e.key === 'Enter') submitSearch(searchTerm);
                  },
                })}
              />
              {searchTerm && (
                <button className="sp-clear-input" onClick={() => { setSearchTerm(''); setSubmittedTerm(''); syncUrl('', filters); }} aria-label="مسح">
                  <FaTimes size={12} />
                </button>
              )}
              <div {...getMenuProps()} className="sp-dropdown-menu" style={{ display: (suggestionsOpen && searchTerm.trim().length >= 2) ? 'block' : 'none', top: '100%', right: 0, left: 0 }}>
                {suggestionsLoading ? (
                  <div className="sp-dropdown-item">جارِ تحميل الاقتراحات...</div>
                ) : suggestions.length > 0 ? (
                  suggestions.map((item, index) => (
                    <div
                      key={`${item.text}-${index}`}
                      {...getItemProps({ item, index })}
                      className={`sp-dropdown-item ${highlightedIndex === index ? 'active' : ''}`}
                    >
                      {renderHighlightedSuggestion(item)}
                    </div>
                  ))
                ) : (
                  <div className="sp-dropdown-item">لا توجد اقتراحات</div>
                )}
              </div>
            </div>

            <div className="sp-divider" />

            {/* City picker */}
            <div className={`sp-field sp-field-city ${isCityOpen ? 'open' : ''}`} ref={cityRef}>
              <FaMapMarkerAlt className="sp-field-icon" />
              <button className="sp-dropdown-trigger" onClick={() => setIsCityOpen(!isCityOpen)}>
                <span className={!filters.city ? 'sp-placeholder' : ''}>{filters.city || 'كل المدن'}</span>
                <FaChevronDown className={`sp-chevron ${isCityOpen ? 'flipped' : ''}`} />
              </button>
              {isCityOpen && (
                <div className="sp-dropdown-menu">
                  <div className="sp-dropdown-item" onClick={() => { updateFilters({ ...filters, city: '' }); setIsCityOpen(false); }}>كل المدن</div>
                  {JORDAN_CITIES.map(c => (
                    <div key={c} className={`sp-dropdown-item ${filters.city === c ? 'active' : ''}`}
                      onClick={() => { updateFilters({ ...filters, city: c }); setIsCityOpen(false); }}>
                      {c}
                    </div>
                  ))}
                </div>
              )}
            </div>

            {/* Search button */}
            <button className="sp-search-btn" onClick={() => submitSearch()}>
              بحث
            </button>
          </div>

          {/* Trending tags */}
          <div className="sp-trending-row">
            <span className="sp-trending-label"><FaTag size={10} /> رائج:</span>
            {TRENDING_TAGS.map(tag => (
              <button key={tag} className="sp-trend-chip" onClick={() => { setSearchTerm(tag); submitSearch(tag); }}>
                {tag}
              </button>
            ))}
          </div>
        </div>
      </div>

      {/* ═══ MAIN LAYOUT ═══ */}
      <div className="sp-layout">

        {/* Overlay */}
        {showMobileFilters && (
          <div className="sp-overlay" onClick={() => setShowMobileFilters(false)} />
        )}

        {/* ─── FILTER SIDEBAR ─── */}
        <aside className={`sp-sidebar ${showMobileFilters ? 'open' : ''}`} aria-label="تصفية النتائج">
          <div className="sp-sidebar-top">
            <h3>تصفية <span className="sp-filter-count">{activeFilters.length > 0 ? activeFilters.length : ''}</span></h3>
            <button className="sp-sidebar-close" onClick={() => setShowMobileFilters(false)} aria-label="إغلاق">
              <FaTimes />
            </button>
          </div>

          {/* Category filter */}
          <div className="sp-filter-group">
            <span className="sp-filter-label">التصنيف</span>
            <div className="sp-cat-list">
              {CATEGORY_OPTIONS.map(item => (
                <React.Fragment key={item.name}>
                  <button
                    className={`sp-cat-btn ${filters.category === item.name ? 'active' : ''}`}
                    onClick={() => updateFilters({
                      ...filters,
                      category: filters.category === item.name ? '' : item.name,
                      subCategory: ''
                    })}
                  >
                    <span className="sp-cat-icon">{item.icon}</span>
                    <span className="sp-cat-name">{item.name}</span>
                    {filters.category === item.name && <span className="sp-cat-check">✓</span>}
                  </button>

                  {/* Sub-categories */}
                  {filters.category === item.name && SUB_CATEGORIES[item.name] && (
                    <div className="sp-sub-cats">
                      <button
                        className={`sp-sub-chip ${!filters.subCategory ? 'active' : ''}`}
                        onClick={() => updateFilters({ ...filters, subCategory: '' })}
                      >الكل</button>
                      {SUB_CATEGORIES[item.name].map(sub => (
                        <button
                          key={sub}
                          className={`sp-sub-chip ${filters.subCategory === sub ? 'active' : ''}`}
                          onClick={() => updateFilters({ ...filters, subCategory: filters.subCategory === sub ? '' : sub })}
                        >
                          {sub}
                        </button>
                      ))}
                    </div>
                  )}
                </React.Fragment>
              ))}
            </div>
          </div>

          {/* Audience filter */}
          <div className="sp-filter-group">
            <span className="sp-filter-label">الجمهور</span>
            <div className="sp-chip-row">
              {['رجالي', 'نسائي', 'أطفال'].map(g => (
                <button
                  key={g}
                  className={`sp-chip ${filters.gender === g ? 'active' : ''}`}
                  onClick={() => updateFilters({ ...filters, gender: filters.gender === g ? '' : g })}
                >
                  {g}
                </button>
              ))}
            </div>
          </div>

          {/* Store type */}
          <div className="sp-filter-group">
            <span className="sp-filter-label">نوع المتجر</span>
            <div className="sp-chip-row">
              <button
                className={`sp-chip ${filters.storeType === 'physical' ? 'active' : ''}`}
                onClick={() => updateFilters({ ...filters, storeType: filters.storeType === 'physical' ? '' : 'physical' })}
              >
                <FaStore size={11} /> محل تجاري
              </button>
              <button
                className={`sp-chip ${filters.storeType === 'online' ? 'active' : ''}`}
                onClick={() => updateFilters({ ...filters, storeType: filters.storeType === 'online' ? '' : 'online' })}
              >
                <FaGlobe size={11} /> صفحة أونلاين
              </button>
            </div>
          </div>

          <button className="sp-reset-btn" onClick={resetFilters} disabled={!hasActiveFilters}>
            <FaUndo size={12} /> مسح الكل
          </button>
        </aside>

        {/* ─── RESULTS ─── */}
        <section className="sp-results">

          {/* Top bar */}
          <div className="sp-results-bar">
            <div className="sp-results-left">
              <button
                type="button"
                className="sp-mobile-filter-btn"
                onClick={() => setShowMobileFilters(true)}
              >
                <FaFilter size={13} />
                تصفية
                {activeFilters.length > 0 && <span className="sp-badge-dot">{activeFilters.length}</span>}
              </button>

              <span className="sp-count">
                {loading ? '...' : <><b>{products.length}</b> منتج</>}
              </span>
            </div>

            {/* Sort dropdown */}
            <div className={`sp-sort-wrap ${isSortOpen ? 'open' : ''}`} ref={sortRef}>
              <button className="sp-sort-btn" onClick={() => setIsSortOpen(!isSortOpen)}>
                <FaSortAmountDown size={12} />
                {currentSortLabel}
                <FaChevronDown className={`sp-chevron ${isSortOpen ? 'flipped' : ''}`} />
              </button>
              {isSortOpen && (
                <div className="sp-sort-menu">
                  {SORT_OPTIONS.map(opt => (
                    <button
                      key={opt.value}
                      className={`sp-sort-item ${filters.sort === opt.value ? 'active' : ''}`}
                      onClick={() => { updateFilters({ ...filters, sort: opt.value }); setIsSortOpen(false); }}
                    >
                      {opt.label}
                    </button>
                  ))}
                </div>
              )}
            </div>
          </div>

          {/* Active filter chips */}
          {(activeFilters.length > 0 || searchTerm) && (
            <div className="sp-active-filters">
              {searchTerm && (
                <span className="sp-active-chip">
                  <FaSearch size={10} /> "{submittedTerm || searchTerm}"
                  <button onClick={() => { setSearchTerm(''); setSubmittedTerm(''); syncUrl('', filters); }} className="sp-chip-remove"><FaTimes size={9} /></button>
                </span>
              )}
              {activeFilters.map(({ key, label }) => (
                <span key={key} className="sp-active-chip">
                  {label}
                  <button
                    onClick={() => updateFilters({ ...filters, [key]: '', ...(key === 'category' ? { subCategory: '' } : {}) })}
                    className="sp-chip-remove"
                  >
                    <FaTimes size={9} />
                  </button>
                </span>
              ))}
              <button className="sp-clear-all" onClick={resetFilters}>مسح الكل</button>
            </div>
          )}

          {/* Products grid */}
          {loading ? (
            <div className="sp-grid">
              {Array(8).fill(0).map((_, i) => <SkeletonCard key={i} />)}
            </div>
          ) : products.length > 0 ? (
            <div className="sp-grid">
              {products.map(product => (
                <ProductCard
                  key={product.id}
                  product={product}
                  store={stores.find(s => s.id === product.shop_id)}
                />
              ))}
            </div>
          ) : (
            <div className="sp-empty">
              <div className="sp-empty-icon">
                <FaSadTear />
              </div>
              <h2>لا توجد نتائج</h2>
              <p>جرب تغيير الفلاتر أو كلمة البحث</p>
              <button onClick={resetFilters} className="sp-empty-btn">
                عرض جميع المنتجات
              </button>
            </div>
          )}
        </section>
      </div>
    </div>
  );
}
