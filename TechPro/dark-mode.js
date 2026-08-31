/*!
 * dark-mode.js — Premium Tech Blogger Template (RTL Arabic)
 * -----------------------------------------------------------
 * Dark / Light theme toggle with localStorage persistence,
 * prefers-color-scheme fallback, animated icon swap and a
 * global `themechange` event that other modules can subscribe to.
 *
 * Loaded async via jsDelivr with `defer`. No external dependencies.
 * Exposes a single global: `window.ThemeManager`.
 *
 * Author: Agent-3 (JavaScript Developer)   License: MIT
 */
(function () {
  'use strict';

  /** @typedef {'light' | 'dark'} ThemeName */

  var STORAGE_KEY = 'theme';
  var THEME_ATTR = 'data-theme';
  var DARK = 'dark';
  var LIGHT = 'light';

  /** Toggle buttons — support both `.dark-mode-toggle` (task spec) and `.theme-toggle` (CSS). */
  var TOGGLE_SELECTOR = '.dark-mode-toggle, .theme-toggle';

  /* ---------------------------- Icons (inline SVG) ---------------------------- */
  var SUN_SVG =
    '<svg class="icon-sun" viewBox="0 0 24 24" width="20" height="20" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round" aria-hidden="true"><circle cx="12" cy="12" r="4"/><path d="M12 2v2M12 20v2M4.93 4.93l1.41 1.41M17.66 17.66l1.41 1.41M2 12h2M20 12h2M4.93 19.07l1.41-1.41M17.66 6.34l1.41-1.41"/></svg>';
  var MOON_SVG =
    '<svg class="icon-moon" viewBox="0 0 24 24" width="20" height="20" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round" aria-hidden="true"><path d="M21 12.79A9 9 0 1 1 11.21 3 7 7 0 0 0 21 12.79z"/></svg>';

  /* ---------------------------- Utilities ---------------------------- */

  /**
   * Detect user's OS-level theme preference.
   * @returns {ThemeName}
   */
  function detectSystemTheme() {
    try {
      if (window.matchMedia && window.matchMedia('(prefers-color-scheme: dark)').matches) {
        return DARK;
      }
    } catch (_) { /* matchMedia may be unavailable — ignore */ }
    return LIGHT;
  }

  /**
   * Read persisted theme, falling back to system preference then 'light'.
   * @returns {ThemeName}
   */
  function getStoredTheme() {
    try {
      var t = localStorage.getItem(STORAGE_KEY);
      if (t === DARK || t === LIGHT) return t;
    } catch (_) { /* private mode / disabled storage */ }
    return detectSystemTheme();
  }

  /**
   * Persist the chosen theme. Fails silently if storage is unavailable.
   * @param {ThemeName} theme
   */
  function storeTheme(theme) {
    try { localStorage.setItem(STORAGE_KEY, theme); } catch (_) {}
  }

  /* ---------------------------- Theme Application ---------------------------- */

  /**
   * Apply the given theme to the document root and update toggle buttons.
   * @param {ThemeName} theme
   * @param {boolean} [animate=false] — spin the toggle icon when triggered by user.
   */
  function applyTheme(theme, animate) {
    var html = document.documentElement;
    if (theme === DARK) {
      html.setAttribute(THEME_ATTR, DARK);
    } else {
      html.removeAttribute(THEME_ATTR);
    }

    // Update every toggle button on the page (header + mobile menu, etc.).
    var buttons = document.querySelectorAll(TOGGLE_SELECTOR);
    Array.prototype.forEach.call(buttons, function (btn) {
      btn.setAttribute('aria-label', theme === DARK ? 'تفعيل الوضع النهاري' : 'تفعيل الوضع الليلي');
      btn.setAttribute('aria-pressed', String(theme === DARK));
      btn.setAttribute('title', theme === DARK ? 'الوضع النهاري' : 'الوضع الليلي');

      // Render the *opposite* icon (action you'll perform on click).
      btn.innerHTML = theme === DARK ? SUN_SVG : MOON_SVG;

      if (animate && typeof btn.animate === 'function') {
        try {
          btn.animate(
            [{ transform: 'rotate(0deg)' }, { transform: 'rotate(360deg)' }],
            { duration: 450, easing: 'cubic-bezier(0.4, 0, 0.2, 1)' }
          );
        } catch (_) { /* Web Animations API not supported — skip */ }
      }
    });

    // Let other modules react (mega-menu cache invalidation, lazy-load, etc.).
    try {
      window.dispatchEvent(new CustomEvent('themechange', { detail: { theme: theme } }));
    } catch (_) {
      // Older browsers: fall back to a plain Event.
      var ev = document.createEvent('Event');
      ev.initEvent('themechange', true, true);
      ev.theme = theme;
      window.dispatchEvent(ev);
    }
  }

  /* ---------------------------- Public API ---------------------------- */

  /** @type {ThemeName} */
  var currentTheme = LIGHT;

  var ThemeManager = {
    /**
     * Get the active theme.
     * @returns {ThemeName}
     */
    getTheme: function () { return currentTheme; },

    /**
     * Programmatically set the theme (no animation).
     * @param {ThemeName} theme
     */
    setTheme: function (theme) {
      if (theme !== DARK && theme !== LIGHT) return;
      currentTheme = theme;
      storeTheme(theme);
      applyTheme(theme, false);
    },

    /**
     * Toggle between dark and light (animated). Returns the new theme.
     * @returns {ThemeName}
     */
    toggle: function () {
      var next = currentTheme === DARK ? LIGHT : DARK;
      currentTheme = next;
      storeTheme(next);
      applyTheme(next, true);
      return next;
    }
  };

  // Expose globally.
  window.ThemeManager = ThemeManager;

  /* ---------------------------- Boot ---------------------------- */

  function bindToggles() {
    var buttons = document.querySelectorAll(TOGGLE_SELECTOR);
    Array.prototype.forEach.call(buttons, function (btn) {
      if (btn.__themeBound) return; // guard against double-binding on SPA-like re-renders
      btn.__themeBound = true;
      btn.setAttribute('role', 'switch');
      btn.addEventListener('click', function (e) {
        e.preventDefault();
        ThemeManager.toggle();
      });
      // Keyboard accessibility: Enter/Space already trigger click on <button>,
      // but we add Space explicitly for non-button elements (<a>, <div>).
      btn.addEventListener('keydown', function (e) {
        if (e.key === ' ' || e.code === 'Space') {
          e.preventDefault();
          ThemeManager.toggle();
        }
      });
    });
  }

  /**
   * React to OS-level theme changes when the user has NOT made an explicit choice.
   */
  function watchSystemPreference() {
    try {
      var mq = window.matchMedia('(prefers-color-scheme: dark)');
      if (!mq || !mq.addEventListener) return;
      mq.addEventListener('change', function (e) {
        // Only auto-update if the user hasn't explicitly saved a preference.
        var hasUserChoice = false;
        try { hasUserChoice = localStorage.getItem(STORAGE_KEY) !== null; } catch (_) {}
        if (!hasUserChoice) {
          var next = e.matches ? DARK : LIGHT;
          currentTheme = next;
          applyTheme(next, false);
        }
      });
    } catch (_) { /* ignore */ }
  }

  function init() {
    currentTheme = getStoredTheme();
    applyTheme(currentTheme, false);
    bindToggles();
    watchSystemPreference();
  }

  // Run as soon as DOM is ready (or immediately if already loaded).
  if (document.readyState === 'loading') {
    document.addEventListener('DOMContentLoaded', init);
  } else {
    init();
  }

  // Apply theme ASAP (before DOMContentLoaded) to avoid a flash of wrong theme.
  // This block runs once at script parse time (defer guarantees DOM is parsed
  // but paint may not have happened yet).
  try {
    currentTheme = getStoredTheme();
    if (currentTheme === DARK) {
      document.documentElement.setAttribute(THEME_ATTR, DARK);
    }
  } catch (_) { /* noop */ }
})();
