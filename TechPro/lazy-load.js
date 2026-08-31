/*!
 * lazy-load.js — Premium Tech Blogger Template (RTL Arabic)
 * ----------------------------------------------------------
 * Defer loading of off-screen images using IntersectionObserver,
 * with a graceful scroll-listener fallback for legacy browsers.
 *
 * Features:
 *   • Reads `data-src` / `data-srcset` and swaps them in when near viewport
 *   • Adds native `loading="lazy"` as a secondary fallback
 *   • Adds a `.loaded` class on the <img> once decoded (for fade-in CSS)
 *   • Optional "blur-up" effect via `.blur-up` class
 *   • Re-scan support for dynamically added images (e.g. mega-menu AJAX)
 *     via `window.LazyLoader.scan()`
 *
 * Loaded async via jsDelivr with `defer`. No external dependencies.
 *
 * Author: Agent-3 (JavaScript Developer)   License: MIT
 */
(function () {
  'use strict';

  var ROOT_MARGIN = '300px 0px';   // start loading 300px before entering viewport
  var THRESHOLD = 0.01;

  var observer = null;
  var scrollFallbackBound = false;
  var pendingImages = [];  // tracked only when the observer is unsupported

  /* ---------------------------- Image Loader ---------------------------- */

  /**
   * Swap placeholder attributes for real ones, decode, then mark loaded.
   * @param {HTMLImageElement} img
   */
  function loadImage(img) {
    if (!img || img.__lazyLoaded) return;
    img.__lazyLoaded = true;

    var src = img.getAttribute('data-src');
    var srcset = img.getAttribute('data-srcset');

    if (!src && !srcset) return;

    // Mark as no longer lazy for any external observers.
    img.removeAttribute('data-src');
    img.removeAttribute('data-srcset');

    var onLoad = function () {
      img.classList.add('loaded');
      img.classList.remove('blur-up');
      img.dispatchEvent(new CustomEvent('lazyloaded', { bubbles: true }));
    };

    img.addEventListener('load', onLoad, { once: true });
    img.addEventListener('error', function () {
      img.classList.add('lazy-error');
      img.classList.remove('blur-up');
    }, { once: true });

    // Apply responsive srcset first so the browser picks the right asset.
    if (srcset) img.setAttribute('srcset', srcset);
    if (src) img.setAttribute('src', src);

    // If the image is already cached, the load event may not fire.
    if (img.complete && img.naturalWidth > 0) onLoad();
  }

  /* ---------------------------- IntersectionObserver Path ---------------------------- */

  function supportsIO() {
    return typeof window !== 'undefined' &&
      'IntersectionObserver' in window &&
      'IntersectionObserverEntry' in window;
  }

  function createObserver() {
    try {
      observer = new IntersectionObserver(function (entries) {
        for (var i = 0; i < entries.length; i++) {
          var entry = entries[i];
          if (entry.isIntersecting) {
            loadImage(entry.target);
            observer.unobserve(entry.target);
          }
        }
      }, { rootMargin: ROOT_MARGIN, threshold: THRESHOLD });
      return true;
    } catch (_) {
      observer = null;
      return false;
    }
  }

  /* ---------------------------- Scroll Fallback Path ---------------------------- */

  function isNearViewport(img) {
    var rect = img.getBoundingClientRect();
    var buffer = 300;
    return (
      rect.top <= (window.innerHeight || document.documentElement.clientHeight) + buffer &&
      rect.bottom >= -buffer &&
      rect.left <= (window.innerWidth || document.documentElement.clientWidth) + buffer &&
      rect.right >= -buffer
    );
  }

  function checkPending() {
    var stillPending = [];
    for (var i = 0; i < pendingImages.length; i++) {
      var img = pendingImages[i];
      if (!img.__lazyLoaded) {
        if (isNearViewport(img)) loadImage(img);
        else stillPending.push(img);
      }
    }
    pendingImages = stillPending;
    if (pendingImages.length === 0 && scrollFallbackBound) {
      window.removeEventListener('scroll', checkPending, { passive: true });
      window.removeEventListener('resize', checkPending);
      scrollFallbackBound = false;
    }
  }

  function startScrollFallback(img) {
    if (!scrollFallbackBound) {
      window.addEventListener('scroll', checkPending, { passive: true });
      window.addEventListener('resize', checkPending);
      scrollFallbackBound = true;
    }
    pendingImages.push(img);
    checkPending();
  }

  /* ---------------------------- Registration ---------------------------- */

  /**
   * Find all lazy candidates within a scope and register them.
   * @param {ParentNode} [scope=document]
   */
  function scan(scope) {
    var root = scope || document;
    var candidates = root.querySelectorAll('img[data-src], img[data-srcset]');
    if (!candidates.length) return;

    Array.prototype.forEach.call(candidates, function (img) {
      // Add native lazy-loading hint (defensive — only if not already set).
      if (!img.hasAttribute('loading')) img.setAttribute('loading', 'lazy');

      // Initialise blur-up state if the markup opted in via class.
      if (img.classList.contains('blur-up')) {
        // CSS handles the actual filter; we just make sure the class is present.
        img.classList.add('blur-up');
      }

      if (supportsIO()) {
        if (!observer && !createObserver()) {
          startScrollFallback(img);
          return;
        }
        observer.observe(img);
      } else {
        startScrollFallback(img);
      }
    });
  }

  /* ---------------------------- Public API ---------------------------- */

  window.LazyLoader = {
    /**
     * Scan the document (or a sub-tree) for new lazy images and start tracking them.
     * Useful after AJAX-loaded content (e.g. mega-menu, infinite scroll).
     * @param {ParentNode} [scope]
     */
    scan: scan,

    /** Force-load a single image immediately (e.g. on print). */
    force: loadImage
  };

  /* ---------------------------- Boot ---------------------------- */

  function init() {
    scan(document);

    // When printing, ensure all images are loaded so they appear in the output.
    if ('matchMedia' in window) {
      try {
        var mq = window.matchMedia('print');
        var onPrint = function () {
          var imgs = document.querySelectorAll('img[data-src], img[data-srcset]');
          Array.prototype.forEach.call(imgs, loadImage);
        };
        if (mq.addEventListener) mq.addEventListener('change', onPrint);
        else if (mq.addListener) mq.addListener(onPrint);
      } catch (_) { /* ignore */ }
    }

    // Re-scan after window load to catch any late-injected Blogger widgets.
    window.addEventListener('load', function () { scan(document); }, { once: true });
  }

  if (document.readyState === 'loading') {
    document.addEventListener('DOMContentLoaded', init);
  } else {
    init();
  }
})();
