/**
 * Cloudinary delivery URLs: insert f_auto,q_auto,w_*,c_limit when no transform chain yet.
 * No-op for other hosts (Firebase Storage, placeholders, etc.).
 */
const UPLOAD_MARKER = '/image/upload/';

/**
 * @param {string | undefined | null} url
 * @param {{ width?: number }} [options]
 * @returns {string}
 */
export function optimizeCloudinaryUrl(url, options = {}) {
  if (!url || typeof url !== 'string') return url;
  if (!url.includes('res.cloudinary.com')) return url;

  const i = url.indexOf(UPLOAD_MARKER);
  if (i === -1) return url;

  const tail = url.slice(i + UPLOAD_MARKER.length);
  const firstSegment = tail.split('/')[0] || '';
  if (
    firstSegment.includes(',') ||
    /^(f_|q_|w_|c_|h_|dpr_|ar_|e_|b_|o_|t_|x_|y_|a_|fl_|so_)/.test(firstSegment)
  ) {
    return url;
  }

  const w = Math.min(Math.max(Number(options.width) || 640, 80), 2000);
  const base = url.slice(0, i + UPLOAD_MARKER.length);
  return `${base}f_auto,q_auto:eco,w_${w},c_limit/${tail}`;
}
