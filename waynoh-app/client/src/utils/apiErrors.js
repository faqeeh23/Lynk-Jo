/**
 * Extract a human-readable message from API JSON error bodies.
 * Supports the app's HTTPException wrapper ({ success: false, error: { message } }),
 * FastAPI-style { detail: string | array }, and plain { message }.
 */
export function getApiErrorMessage(data, fallback = 'حدث خطأ') {
  if (!data || typeof data !== 'object') return fallback;

  const nested = data.error;
  if (nested && typeof nested === 'object') {
    if (nested.message != null && String(nested.message).trim()) {
      return String(nested.message);
    }
    if (nested.message_ar != null && String(nested.message_ar).trim()) {
      return String(nested.message_ar);
    }
  }

  if (typeof data.message === 'string' && data.message.trim()) {
    return data.message;
  }

  const d = data.detail;
  if (typeof d === 'string' && d.trim()) return d;
  if (Array.isArray(d) && d.length > 0) {
    const first = d[0];
    if (typeof first === 'string') return first;
    if (first && typeof first.msg === 'string') return first.msg;
  }

  return fallback;
}

/**
 * Read JSON from a failed Response and return a user-facing message.
 */
export async function parseApiErrorResponse(response, fallback) {
  let data = {};
  try {
    data = await response.json();
  } catch {
    /* non-JSON body */
  }
  const fb = fallback || response.statusText || 'حدث خطأ';
  return getApiErrorMessage(data, fb);
}
