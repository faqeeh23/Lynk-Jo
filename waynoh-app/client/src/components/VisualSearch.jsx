// c:\Users\moham\OneDrive\Documents\GitHub\WASLAH\waynoh-app\client\src\components\VisualSearch.jsx
import React, { useState } from 'react';
import { FaCamera, FaTimes, FaSearch, FaImage } from 'react-icons/fa';
import { searchByImage } from '../services/api';
import ProductCard from './ProductCard';
import { useContext } from 'react';
import { DataContext } from '../contexts/DataContext';

export default function VisualSearch() {
  const { storesMap } = useContext(DataContext);
  const [selectedImage, setSelectedImage] = useState(null);
  const [previewUrl, setPreviewUrl] = useState(null);
  const [results, setResults] = useState([]);
  const [loading, setLoading] = useState(false);
  const [error, setError] = useState(null);

  const handleImageChange = (e) => {
    const file = e.target.files[0];
    if (file) {
      setSelectedImage(file);
      setPreviewUrl(URL.createObjectURL(file));
      setResults([]);
      setError(null);
    }
  };

  const handleSearch = async () => {
    if (!selectedImage) return;

    setLoading(true);
    setError(null);

    try {
      const response = await searchByImage(selectedImage);
      if (response.success && response.results) {
        setResults(response.results);
        if (response.results.length === 0) {
            setError('No similar products found.');
        }
      } else {
        setError('No results found or an error occurred.');
      }
    } catch (err) {
      setError('Failed to perform visual search. Please try again.');
    } finally {
      setLoading(false);
    }
  };

  const clearSelection = () => {
    setSelectedImage(null);
    setPreviewUrl(null);
    setResults([]);
    setError(null);
  };

  return (
    <div className="visual-search-container w-full max-w-7xl mx-auto p-4">
      {/* Upload Section */}
      <div className="bg-white p-6 rounded-xl shadow-sm border border-gray-100 mb-8 max-w-2xl mx-auto text-center">
        <h2 className="text-2xl font-bold mb-2 text-gray-800 flex items-center justify-center gap-2">
            <FaCamera className="text-blue-600" /> Visual Search
        </h2>
        <p className="text-gray-500 mb-6">Upload a photo to find similar products in our store</p>

        {!previewUrl ? (
          <div className="relative border-2 border-dashed border-gray-300 rounded-xl p-10 hover:bg-gray-50 transition-colors cursor-pointer group">
            <input
              type="file"
              accept="image/*"
              onChange={handleImageChange}
              className="absolute inset-0 w-full h-full opacity-0 cursor-pointer z-10"
            />
            <div className="flex flex-col items-center pointer-events-none">
              <div className="bg-blue-50 p-4 rounded-full mb-3 group-hover:scale-110 transition-transform">
                <FaImage className="text-3xl text-blue-500" />
              </div>
              <span className="text-gray-600 font-medium">Click to upload or drag and drop</span>
              <span className="text-gray-400 text-sm mt-1">Supports JPG, PNG</span>
            </div>
          </div>
        ) : (
          <div className="relative inline-block">
            <div className="relative rounded-lg overflow-hidden shadow-md border border-gray-200">
                <img src={previewUrl} alt="Preview" className="max-h-64 object-contain bg-gray-50" />
                <button
                onClick={clearSelection}
                className="absolute top-2 right-2 bg-white/90 text-red-500 rounded-full p-2 hover:bg-red-500 hover:text-white transition-colors shadow-sm backdrop-blur-sm"
                title="Remove image"
                >
                <FaTimes />
                </button>
            </div>
            
            <div className="mt-6">
                <button
                    onClick={handleSearch}
                    disabled={loading}
                    className="bg-blue-600 text-white px-8 py-3 rounded-full font-semibold hover:bg-blue-700 transition-all disabled:opacity-70 disabled:cursor-not-allowed flex items-center justify-center mx-auto gap-2 shadow-lg shadow-blue-600/20"
                >
                    {loading ? (
                        <>
                            <div className="w-5 h-5 border-2 border-white border-t-transparent rounded-full animate-spin"></div>
                            Analyzing...
                        </>
                    ) : (
                        <><FaSearch /> Find Matches</>
                    )}
                </button>
            </div>
          </div>
        )}
      </div>

      {/* Error Message */}
      {error && (
        <div className="max-w-2xl mx-auto mb-8 p-4 bg-red-50 text-red-600 rounded-lg text-center border border-red-100">
            {error}
        </div>
      )}

      {/* Results Grid */}
      {results.length > 0 && (
        <div className="results-section animate-fade-in">
          <div className="flex items-center justify-between mb-6 border-b pb-4">
            <h3 className="text-xl font-bold text-gray-800">Search Results</h3>
            <span className="bg-blue-100 text-blue-800 text-sm font-medium px-3 py-1 rounded-full">
                {results.length} Matches Found
            </span>
          </div>
          
          <div className="grid grid-cols-1 sm:grid-cols-2 md:grid-cols-3 lg:grid-cols-4 gap-6">
            {results.map((product) => (
              <div key={product.id} className="relative group">
                  <ProductCard product={product} store={storesMap[String(product?.shop_id)] || null} />
                  {/* Match Score Badge */}
                  <div className="absolute top-3 left-3 bg-green-500/90 backdrop-blur-sm text-white text-xs font-bold px-2 py-1 rounded shadow-sm z-10">
                      {product.match_score}% Match
                  </div>
              </div>
            ))}
          </div>
        </div>
      )}
    </div>
  );
}
