import { getApiErrorMessage } from '../utils/apiErrors';

const _configuredBase = import.meta.env.VITE_API_BASE_URL || 'http://localhost:8000';
// In development, always route through the Vite proxy (/api → external API) to avoid CORS
export const API_BASE_URL = import.meta.env.DEV ? '/api' : _configuredBase;
console.log("[API] api.js loaded - version 2. Base URL:", API_BASE_URL);

export { getApiErrorMessage, parseApiErrorResponse } from '../utils/apiErrors';

export const buildApiUrl = (path) => {
  if (!path) return API_BASE_URL;
  const normalizedPath = path.startsWith('/') ? path : `/${path}`;
  return `${API_BASE_URL}${normalizedPath}`;
};

export const searchByImage = async (imageFile) => {
  const formData = new FormData();
  formData.append('file', imageFile);

  try {
    const response = await fetch(buildApiUrl('/search/visual'), {
      method: 'POST',
      body: formData,
    });

    if (!response.ok) {
      const errorData = await response.json().catch(() => ({}));
      throw new Error(getApiErrorMessage(errorData, 'Image search failed'));
    }

    return await response.json();
  } catch (error) {
    console.error('Image search error:', error);
    throw error;
  }
};