/*!
 * main.js — Premium Tech Blogger Template (RTL Arabic)
 * -----------------------------------------------------
 * Main bundle for misc UI interactions. Self-contained IIFE,
 * pure ES6+ vanilla JS, no dependencies.
 *
 * Includes:
 *   • Mobile menu toggle (`.menu-toggle` → `.mobile-menu` + `.mobile-menu-overlay`)
 *   • Search overlay toggle (`.search-toggle` → `.search-overlay`)
 *   • Back-to-top button (`.back-to-top`, visible after 400px scroll)
 *   • Reading progress bar (`.reading-progress`)
 *   • Copy-to-clipboard button on every `<pre>` block (with toast)
 *   • Toast notification system (`window.showToast(message, type)`)
 *   • Grid / List layout toggle (`.layout-toggle` buttons → `.posts-grid`/`.posts-list`)
 *   • Smooth in-page anchor scrolling
 *   • Active nav link highlighting based on current URL
 *
 * Exposes `window.BloggerTemplate` for external use.
 *
 * Author: Agent-3 (JavaScript Developer)   License: MIT
 */
(function () {
  'use strict';

  /* =========================================================================
   *  1. Toast Notification System
   *  ====================================================================== */

  /** @typedef {'success' | 'error' | 'warning' | 'info'} ToastType */

  var TOAST_ICONS = {
    success: '✓', error: '✕', warning: '⚠', info: 'ℹ'
  };

  var TOAST_TITLES = {
    success: 'تم', error: 'خطأ', warning: 'تنبيه', info: 'معلومة'
  };

  var TOAST_DURATION = 3000; // ms

  /**
   * Ensure the global `.toast-container` element exists.
   * @returns {HTMLElement}
   */
  function ensureToastContainer() {
    var container = document.querySelector('.toast-container');
    if (!container) {
      container = document.createElement('div');
      container.className = 'toast-container';
      container.setAttribute('aria-live', 'polite');
      container.setAttribute('aria-atomic', 'true');
      document.body.appendChild(container);
    }
    return container;
  }

  /**
   * Show a toast notification.
   * @param {string} message — message text (Arabic or English).
   * @param {ToastType} [type='info'] — visual flavour.
   * @param {number} [duration=3000] — auto-dismiss time in ms (0 = sticky).
   * @returns {HTMLElement} the created toast element.
   */
  function showToast(message, type, duration) {
    type = type || 'info';
    if (!TOAST_ICONS[type]) type = 'info';
    duration = typeof duration === 'number' ? duration : TOAST_DURATION;

    var container = ensureToastContainer();
    var toast = document.createElement('div');
    toast.className = 'toast toast-' + type;
    toast.setAttribute('role', 'status');

    var icon = document.createElement('span');
    icon.className = 'toast-icon';
    icon.textContent = TOAST_ICONS[type];

    var content = document.createElement('div');
    content.className = 'toast-content';

    var title = document.createElement('div');
    title.className = 'toast-title';
    title.textContent = TOAST_TITLES[type];

    var msg = document.createElement('div');
    msg.className = 'toast-message';
    msg.textContent = String(message == null ? '' : message);

    content.appendChild(title);
    content.appendChild(msg);

    var closeBtn = document.createElement('button');
    closeBtn.className = 'toast-close';
    closeBtn.setAttribute('aria-label', 'إغلاق');
    closeBtn.innerHTML = '&times;';
    closeBtn.addEventListener('click', function () { dismissToast(toast); });

    toast.appendChild(icon);
    toast.appendChild(content);
    toast.appendChild(closeBtn);
    container.appendChild(toast);

    if (duration > 0) {
      setTimeout(function () { dismissToast(toast); }, duration);
    }

    return toast;
  }

  /**
   * Dismiss a toast with the exit animation, then remove from DOM.
   * @param {HTMLElement} toast
   */
  function dismissToast(toast) {
    if (!toast || !toast.parentNode) return;
    toast.classList.add('toast-out');
    var done = function () {
      if (toast.parentNode) toast.parentNode.removeChild(toast);
    };
    // Wait for the animation to finish, with a hard fallback timer.
    if (toast.addEventListener) {
      toast.addEventListener('animationend', done, { once: true });
    }
    setTimeout(done, 400);
  }

  /* =========================================================================
   *  2. Mobile Menu
   *  ====================================================================== */

  function initMobileMenu() {
    var toggle = document.querySelector('.menu-toggle');
    var menu = document.querySelector('.mobile-menu');
    var overlay = document.querySelector('.mobile-menu-overlay');
    var closeBtn = document.querySelector('.mobile-menu-close');

    if (!toggle || !menu) return;

    function open() {
      menu.classList.add('active');
      if (overlay) overlay.classList.add('active');
      toggle.classList.add('active');
      toggle.setAttribute('aria-expanded', 'true');
      document.body.style.overflow = 'hidden';
      // Focus the menu for screen readers.
      setTimeout(function () { menu.setAttribute('tabindex', '-1'); menu.focus(); }, 50);
    }

    function close() {
      menu.classList.remove('active');
      if (overlay) overlay.classList.remove('active');
      toggle.classList.remove('active');
      toggle.setAttribute('aria-expanded', 'false');
      document.body.style.overflow = '';
      // Return focus to the trigger.
      if (toggle && typeof toggle.focus === 'function') toggle.focus();
    }

    toggle.addEventListener('click', function (e) {
      e.preventDefault();
      if (menu.classList.contains('active')) close();
      else open();
    });

    if (overlay) overlay.addEventListener('click', close);
    if (closeBtn) closeBtn.addEventListener('click', close);

    // Close on Escape (handled by document listener in section 7).
    document.addEventListener('keydown', function (e) {
      if (e.key === 'Escape' && menu.classList.contains('active')) close();
    });

    // Close when clicking a link inside the menu (so navigation feels snappy).
    var links = menu.querySelectorAll('a');
    Array.prototype.forEach.call(links, function (a) {
      a.addEventListener('click', function () {
        // Don't close if the link is just a dropdown toggler.
        if (!a.classList.contains('dropdown-toggle')) close();
      });
    });

    // Reset menu state on resize to desktop.
    window.addEventListener('resize', function () {
      if (window.innerWidth >= 1024 && menu.classList.contains('active')) close();
    }, { passive: true });
  }

  /* =========================================================================
   *  3. Search Overlay
   *  ====================================================================== */

  function initSearch() {
    var triggers = document.querySelectorAll('.search-toggle');
    var overlay = document.querySelector('.search-overlay');
    if (!triggers.length || !overlay) return;

    var input = overlay.querySelector('input[type="search"], input.search-input');
    var closeBtn = overlay.querySelector('.search-close, .search-overlay-close');

    function open() {
      overlay.classList.add('active');
      overlay.setAttribute('aria-hidden', 'false');
      document.body.style.overflow = 'hidden';
      if (input) {
        setTimeout(function () { input.focus(); }, 100);
      }
    }

    function close() {
      overlay.classList.remove('active');
      overlay.setAttribute('aria-hidden', 'true');
      document.body.style.overflow = '';
    }

    Array.prototype.forEach.call(triggers, function (btn) {
      btn.addEventListener('click', function (e) {
        e.preventDefault();
        if (overlay.classList.contains('active')) close();
        else open();
      });
    });

    if (closeBtn) closeBtn.addEventListener('click', close);

    overlay.addEventListener('click', function (e) {
      if (e.target === overlay) close();
    });

    document.addEventListener('keydown', function (e) {
      if (e.key === 'Escape' && overlay.classList.contains('active')) close();
    });
  }

  /* =========================================================================
   *  4. Back to Top
   *  ====================================================================== */

  function initBackToTop() {
    var btn = document.querySelector('.back-to-top');
    if (!btn) return;

    var SHOW_AFTER = 400; // px

    function onScroll() {
      if (window.scrollY > SHOW_AFTER) btn.classList.add('visible');
      else btn.classList.remove('visible');
    }

    // Throttle with requestAnimationFrame for smoothness.
    var ticking = false;
    window.addEventListener('scroll', function () {
      if (ticking) return;
      ticking = true;
      requestAnimationFrame(function () { onScroll(); ticking = false; });
    }, { passive: true });

    btn.addEventListener('click', function (e) {
      e.preventDefault();
      try {
        window.scrollTo({ top: 0, behavior: 'smooth' });
      } catch (_) {
        window.scrollTo(0, 0);
      }
    });

    onScroll();
  }

  /* =========================================================================
   *  5. Reading Progress Bar
   *  ====================================================================== */

  function initReadingProgress() {
    var bar = document.querySelector('.reading-progress');
    if (!bar) return;

    // The progress is computed against the article that contains the bar,
    // falling back to the whole document if no article is found.
    var article = document.querySelector('.single-post, article.post, main') || document.body;

    var ticking = false;
    function update() {
      var scrollTop = window.scrollY || document.documentElement.scrollTop;
      var docHeight = (article.scrollHeight || document.documentElement.scrollHeight) -
                      (window.innerHeight || document.documentElement.clientHeight);
      var pct = docHeight > 0 ? (scrollTop / docHeight) * 100 : 0;
      if (pct < 0) pct = 0;
      if (pct > 100) pct = 100;
      bar.style.width = pct + '%';
      bar.setAttribute('aria-valuenow', String(Math.round(pct)));
    }

    window.addEventListener('scroll', function () {
      if (ticking) return;
      ticking = true;
      requestAnimationFrame(function () { update(); ticking = false; });
    }, { passive: true });

    window.addEventListener('resize', update, { passive: true });
    update();
  }

  /* =========================================================================
   *  6. Copy Code Button on <pre> blocks
   *  ====================================================================== */

  function initCopyCodeButtons() {
    var pres = document.querySelectorAll('.post-body pre, pre.code, pre');
    if (!pres.length) return;

    var COPY_ICON =
      '<svg viewBox="0 0 24 24" width="14" height="14" fill="none" stroke="currentColor" ' +
      'stroke-width="2" stroke-linecap="round" stroke-linejoin="round" aria-hidden="true">' +
      '<rect x="9" y="9" width="13" height="13" rx="2" ry="2"/><path d="M5 15H4a2 2 0 0 1-2-2V4a2 2 0 0 1 2-2h9a2 2 0 0 1 2 2v1"/></svg>';

    Array.prototype.forEach.call(pres, function (pre) {
      // Skip if already wrapped or if inside a figure with a copy button.
      if (pre.parentNode && pre.parentNode.classList &&
          pre.parentNode.classList.contains('code-block-wrapper')) return;

      var wrapper = document.createElement('div');
      wrapper.className = 'code-block-wrapper';
      wrapper.style.position = 'relative';

      var btn = document.createElement('button');
      btn.type = 'button';
      btn.className = 'btn btn-copy-code copy-btn';
      btn.setAttribute('aria-label', 'نسخ الكود');
      btn.innerHTML = COPY_ICON + '<span>نسخ</span>';

      btn.addEventListener('click', function () {
        var text = pre.textContent || pre.innerText || '';
        var done = function () {
          showToast('تم نسخ الكود بنجاح', 'success', 2500);
          btn.classList.add('copied');
          setTimeout(function () { btn.classList.remove('copied'); }, 1500);
        };
        var fail = function () {
          showToast('تعذّر نسخ الكود', 'error', 2500);
        };

        if (navigator.clipboard && navigator.clipboard.writeText) {
          navigator.clipboard.writeText(text).then(done).catch(function () {
            fallbackCopy(text) ? done() : fail();
          });
        } else {
          fallbackCopy(text) ? done() : fail();
        }
      });

      // Insert wrapper before pre, move pre inside, then append button.
      pre.parentNode.insertBefore(wrapper, pre);
      wrapper.appendChild(pre);
      wrapper.appendChild(btn);
    });
  }

  /**
   * Legacy execCommand fallback for browsers without the async Clipboard API.
   * @param {string} text
   * @returns {boolean}
   */
  function fallbackCopy(text) {
    try {
      var ta = document.createElement('textarea');
      ta.value = text;
      ta.setAttribute('readonly', '');
      ta.style.position = 'absolute';
      ta.style.left = '-9999px';
      document.body.appendChild(ta);
      ta.select();
      var ok = document.execCommand('copy');
      document.body.removeChild(ta);
      return ok;
    } catch (_) { return false; }
  }

  /* =========================================================================
   *  7. Layout Toggle (Grid / List)
   *  ====================================================================== */

  function initLayoutToggle() {
    var toggles = document.querySelectorAll('.layout-toggle');
    var container = document.querySelector('.posts-grid, .posts-list, .posts-wrapper');
    if (!toggles.length || !container) return;

    var STORAGE_KEY = 'posts-layout';

    function applyLayout(mode) {
      // Strip any pre-existing layout class.
      container.classList.remove('posts-grid', 'posts-list');
      container.classList.add(mode === 'list' ? 'posts-list' : 'posts-grid');

      Array.prototype.forEach.call(toggles, function (btn) {
        var active = (btn.getAttribute('data-layout') || 'grid') === mode;
        btn.classList.toggle('active', active);
        btn.setAttribute('aria-pressed', String(active));
      });
    }

    function getMode() {
      var saved = null;
      try { saved = localStorage.getItem(STORAGE_KEY); } catch (_) {}
      if (saved === 'list' || saved === 'grid') return saved;
      // Default: grid.
      return 'grid';
    }

    function setMode(mode) {
      applyLayout(mode);
      try { localStorage.setItem(STORAGE_KEY, mode); } catch (_) {}
    }

    // Initial state.
    applyLayout(getMode());

    Array.prototype.forEach.call(toggles, function (btn) {
      btn.addEventListener('click', function () {
        var mode = btn.getAttribute('data-layout') === 'list' ? 'list' : 'grid';
        setMode(mode);
      });
    });
  }

  /* =========================================================================
   *  8. Smooth Anchor Scroll
   *  ====================================================================== */

  function initSmoothAnchors() {
    document.addEventListener('click', function (e) {
      var link = e.target.closest && e.target.closest('a[href^="#"]');
      if (!link) return;
      var href = link.getAttribute('href');
      if (!href || href === '#' || href === '#0') return;

      var target = document.getElementById(href.slice(1));
      if (!target) return;

      e.preventDefault();
      try {
        target.scrollIntoView({ behavior: 'smooth', block: 'start' });
      } catch (_) {
        var top = target.getBoundingClientRect().top + window.scrollY - 80;
        window.scrollTo(0, top);
      }
      // Update the URL hash without jumping.
      try { history.pushState(null, '', href); } catch (_) {}
    });
  }

  /* =========================================================================
   *  9. Active Nav Link Highlighting
   *  ====================================================================== */

  function initActiveNav() {
    var navLinks = document.querySelectorAll('.nav-list a, .main-nav a, .mobile-menu a');
    if (!navLinks.length) return;

    // Normalise the current URL (strip trailing slash & query/hash for matching).
    var here = window.location.href.replace(/[#?].*$/, '').replace(/\/+$/, '');

    Array.prototype.forEach.call(navLinks, function (a) {
      var href = a.getAttribute('href');
      if (!href || href.charAt(0) === '#') return;
      try {
        var url = new URL(a.href, window.location.origin);
        var clean = url.href.replace(/[#?].*$/, '').replace(/\/+$/, '');
        if (clean === here) {
          // Walk up to the nearest <li> and mark it current.
          var li = a.closest('li');
          if (li) li.classList.add('current-menu-item', 'current_page_item');
          a.classList.add('active', 'current-menu-item');
        }
      } catch (_) { /* invalid href — skip */ }
    });
  }

  /* =========================================================================
   *  10. Boot
   *  ====================================================================== */

  function init() {
    try { initMobileMenu(); } catch (e) { /* swallow */ }
    try { initSearch(); } catch (e) {}
    try { initBackToTop(); } catch (e) {}
    try { initReadingProgress(); } catch (e) {}
    try { initCopyCodeButtons(); } catch (e) {}
    try { initLayoutToggle(); } catch (e) {}
    try { initSmoothAnchors(); } catch (e) {}
    try { initActiveNav(); } catch (e) {}
  }

  if (document.readyState === 'loading') {
    document.addEventListener('DOMContentLoaded', init);
  } else {
    init();
  }

  /* ---------------------------- Public API ---------------------------- */

  /**
   * Global namespace for external integrators (e.g. Blogger HTML/JS widgets).
   * @namespace
   */
  window.BloggerTemplate = {
    /** Show a toast notification. @type {typeof showToast} */
    showToast: showToast,
    /** Dismiss a specific toast. @type {typeof dismissToast} */
    dismissToast: dismissToast,
    /** Re-run initialisation (useful after AJAX post-load). */
    refresh: init,
    /** Version tag for diagnostics. */
    version: '1.0.0'
  };
})();
