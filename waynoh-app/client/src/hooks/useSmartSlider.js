import { useState, useEffect, useRef, useCallback } from 'react';

/**
 * useSmartSlider - Robust RTL-compatible horizontal slider hook
 * 
 * @returns {Object} { ref, isAtStart, isAtEnd, scroll, checkScroll }
 */
export const useSmartSlider = () => {
  const ref = useRef(null);
  const [isAtStart, setIsAtStart] = useState(true);
  const [isAtEnd, setIsAtEnd] = useState(false);

  const checkScroll = useCallback(() => {
    if (!ref.current) return;

    const { scrollLeft, scrollWidth, clientWidth } = ref.current;
    
    // In RTL environments:
    // - Most modern browsers: scrollLeft is 0 at start (right), negative as you go left.
    // - scrollWidth - clientWidth is the total scrollable distance.
    
    const scrollAbs = Math.abs(scrollLeft);
    const maxScroll = scrollWidth - clientWidth;

    // We use a small tolerance (5px) to handle sub-pixel rendering and browser differences
    setIsAtStart(scrollAbs < 5);
    setIsAtEnd(Math.abs(scrollAbs - maxScroll) < 10);
  }, []);

  useEffect(() => {
    const el = ref.current;
    if (!el) return;

    // Initial check
    checkScroll();

    // Listen for events
    el.addEventListener('scroll', checkScroll, { passive: true });
    window.addEventListener('resize', checkScroll);

    // MutationObserver to detect content changes (useful if data loads later)
    const observer = new MutationObserver(checkScroll);
    observer.observe(el, { childList: true, subtree: true });

    return () => {
      el.removeEventListener('scroll', checkScroll);
      window.removeEventListener('resize', checkScroll);
      observer.disconnect();
    };
  }, [checkScroll]);

  /**
   * scroll - Scrolls the slider in a specific direction
   * @param {string} direction - 'next' or 'prev'
   */
  const scroll = (direction) => {
    if (!ref.current) return;

    const { clientWidth } = ref.current;
    // Scroll 80-85% of the container width as requested
    const distance = clientWidth * 0.85;

    // RTL Logic:
    // Next (Left) -> scrollLeft decreases (becomes more negative)
    // Prev (Right) -> scrollLeft increases (towards 0)
    const multiplier = direction === 'next' ? -1 : 1;

    ref.current.scrollBy({
      left: distance * multiplier,
      behavior: 'smooth'
    });
    
    // Safety check after a delay for smooth scroll to finish
    setTimeout(checkScroll, 500);
  };

  return { ref, isAtStart, isAtEnd, scroll, checkScroll };
};

export default useSmartSlider;
