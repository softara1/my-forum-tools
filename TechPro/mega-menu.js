/*!
 * mega-menu.js — Premium Tech Blogger Template (RTL Arabic)
 * ----------------------------------------------------------
 * Mega-menu behaviour for primary navigation.
 *
 *   • Desktop: open on hover (200ms open delay, 250ms close delay)
 *   • Mobile / tablet: open on click/tap
 *   • Fetches latest 5 posts per label from Blogger's JSON feed API
 *     using the global `window.BLOGGER_CONFIG.blogUrl` value that the
 *     template is expected to set on every page.
 *   • In-memory cache so each label is fetched only once per session.
 *   • Loading skeleton while the request is in flight.
 *   • Keyboard accessible (Enter / Space to toggle).
 *   • Close on outside click and Escape.
 *
 * Loaded async via jsDelivr with `defer`. No external dependencies.
 *
 * Author: Agent-3 (JavaScript Developer)   License: MIT
 */
(function () {
  'use strict';

  /* ---------------------------- Selectors & Config ---------------------------- */

  var TRIGGER_SELECTOR = '.has-mega-menu';
  var PANEL_SELECTOR = '.mega-menu-panel, .mega-menu';
  var GRID_SELECTOR = '.mega-menu-grid';

  var HOVER_OPEN_DELAY = 200;   // ms before opening on hover
  var HOVER_CLOSE_DELAY = 250;  // ms before closing on hover

  var MOBILE_BREAKPOINT = 1024; // px — below this, click/tap is used

  var DEFAULT_THUMB =
    'data:image/svg+xml;utf8,' + encodeURIComponent(
      '<svg xmlns="http://www.w3.org/2000/svg" width="160" height="90" viewBox="0 0 160 90">' +
      '<rect width="160" height="90" fill="#e5e7eb"/>' +
      '<text x="50%" y="50%" font-family="sans-serif" font-size="12" fill="#94a3b8" ' +
      'text-anchor="middle" dominant-baseline="middle">almoatn</text></svg>'
    );

  /* ---------------------------- State ---------------------------- */

  /** @type {Map<string, Promise<Array>>} */
  var feedCache = new Map();

  /** Currently open menu trigger (for keyboard handling / outside-click). */
  var openTrigger = null;

  /* ---------------------------- Utilities ---------------------------- */

  /**
   * Determine whether the current viewport is desktop-sized.
   * @returns {boolean}
   */
  function isDesktop() {
    return (window.innerWidth || document.documentElement.clientWidth) >= MOBILE_BREAKPOINT;
  }

  /**
   * Resolve the blog base URL from `window.BLOGGER_CONFIG`.
   * Falls back to the current origin so the menu still works during local testing.
   * @returns {string}
   */
  function getBlogUrl() {
    var cfg = window.BLOGGER_CONFIG || {};
    var url = (cfg.blogUrl || '').replace(/\/+$/, '');
    if (!url) {
      url = (window.location.origin || window.location.protocol + '//' + window.location.host);
    }
    return url;
  }

  /**
   * Build the Blogger JSON-feed URL for a given label.
   * @param {string} label
   * @returns {string}
   */
  function buildFeedUrl(label) {
    var base = getBlogUrl();
    var safeLabel = encodeURIComponent(label);
    return base + '/feeds/posts/default/-/' + safeLabel + '?alt=json&max-results=5';
  }

  /**
   * Minimal escape function for attribute values used inside HTML strings.
   * @param {string} s
   * @returns {string}
   */
  function escapeAttr(s) {
    return String(s == null ? '' : s)
      .replace(/&/g, '&amp;')
      .replace(/"/g, '&quot;')
      .replace(/'/g, '&#39;')
      .replace(/</g, '&lt;')
      .replace(/>/g, '&gt;');
  }

  function escapeText(s) {
    return String(s == null ? '' : s)
      .replace(/&/g, '&amp;')
      .replace(/</g, '&lt;')
      .replace(/>/g, '&gt;');
  }

  /**
   * Format an ISO date string into Arabic locale.
   * @param {string} iso
   * @returns {string}
   */
  function formatDate(iso) {
    if (!iso) return '';
    try {
      var d = new Date(iso);
      if (isNaN(d.getTime())) return '';
      return d.toLocaleDateString('ar-EG', { day: 'numeric', month: 'short', year: 'numeric' });
    } catch (_) {
      return '';
    }
  }

  /* ---------------------------- Blogger Feed Fetch ---------------------------- */

  /**
   * Fetch the latest 5 posts for a label. Cached per-label per-session.
   * @param {string} label
   * @returns {Promise<Array<Object>>}
   */
  function fetchLabelPosts(label) {
    if (!label) return Promise.resolve([]);
    if (feedCache.has(label)) return feedCache.get(label);

    var promise = new Promise(function (resolve, reject) {
      var url = buildFeedUrl(label);
      var xhr;
      try { xhr = new XMLHttpRequest(); }
      catch (e) { reject(e); return; }

      xhr.open('GET', url, true);
      xhr.timeout = 9000;
      xhr.onreadystatechange = function () {
        if (xhr.readyState !== 4) return;
        if (xhr.status >= 200 && xhr.status < 400) {
          try {
            var data = JSON.parse(xhr.responseText);
            var entries = (data && data.feed && data.feed.entry) || [];
            resolve(entries.map(parseEntry));
          } catch (e) {
            reject(e);
          }
        } else {
          reject(new Error('HTTP ' + xhr.status));
        }
      };
      xhr.ontimeout = function () { reject(new Error('timeout')); };
      xhr.onerror = function () { reject(new Error('network error')); };
      xhr.send();
    });

    // Cache the promise itself (dedupes concurrent calls).
    feedCache.set(label, promise);

    // On failure, evict the cache so the next attempt can retry.
    promise.catch(function () { feedCache.delete(label); });

    return promise;
  }

  /**
   * Map a Blogger JSON feed `entry` to a tiny post object.
   * @param {Object} entry
   * @returns {{title:string, url:string, thumb:string, date:string}}
   */
  function parseEntry(entry) {
    var title = entry.title ? entry.title.$t : '';
    var url = '';
    if (Array.isArray(entry.link)) {
      for (var i = 0; i < entry.link.length; i++) {
        if (entry.link[i].rel === 'alternate') {
          url = entry.link[i].href;
          break;
        }
      }
    }
    var thumb = DEFAULT_THUMB;
    if (entry.media$thumbnail && entry.media$thumbnail.url) {
      thumb = entry.media$thumbnail.url.replace(/\/s72-c\//, '/s320-c/');
    }
    var date = entry.published ? entry.published.$t : (entry.updated ? entry.updated.$t : '');
    return { title: title, url: url, thumb: thumb, date: date };
  }

  /* ---------------------------- Rendering ---------------------------- */

  /**
   * Render 3 skeleton cards into the grid while waiting for the network.
   * @param {HTMLElement} grid
   */
  function renderSkeleton(grid) {
    var html = '';
    for (var i = 0; i < 3; i++) {
      html +=
        '<div class="mega-menu-item skeleton-card" aria-hidden="true">' +
          '<div class="skeleton skeleton-thumb"></div>' +
          '<div class="skeleton skeleton-text w-100"></div>' +
          '<div class="skeleton skeleton-text w-50"></div>' +
        '</div>';
    }
    grid.innerHTML = html;
  }

  /**
   * Render the final list of posts into the grid.
   * @param {HTMLElement} grid
   * @param {Array<Object>} posts
   */
  function renderPosts(grid, posts) {
    if (!posts || posts.length === 0) {
      grid.innerHTML =
        '<div class="mega-menu-empty" style="grid-column:1/-1;padding:1rem;color:var(--text-muted);text-align:center;font-size:0.85rem;">' +
        'لا توجد تدوينات حالياً.</div>';
      return;
    }

    var html = '';
    for (var i = 0; i < posts.length; i++) {
      var p = posts[i];
      html +=
        '<a class="mega-menu-item" href="' + escapeAttr(p.url || '#') + '">' +
          '<img src="' + escapeAttr(p.thumb) + '" alt="' + escapeAttr(p.title) + '" loading="lazy" width="320" height="180">' +
          '<span class="mega-title-link">' + escapeText(p.title || 'بدون عنوان') + '</span>' +
          (p.date ? '<span class="mega-meta">' + escapeText(formatDate(p.date)) + '</span>' : '') +
        '</a>';
    }
    grid.innerHTML = html;

    // Re-scan the new images through the lazy loader, if present.
    if (window.LazyLoader && typeof window.LazyLoader.scan === 'function') {
      try { window.LazyLoader.scan(grid); } catch (_) {}
    }
  }

  /**
   * Render an error state inside the grid.
   * @param {HTMLElement} grid
   */
  function renderError(grid) {
    grid.innerHTML =
      '<div class="mega-menu-empty" style="grid-column:1/-1;padding:1rem;color:var(--text-muted);text-align:center;font-size:0.85rem;">' +
      'تعذّر تحميل التدوينات.</div>';
  }

  /* ---------------------------- Per-trigger Wiring ---------------------------- */

  /**
   * Ensure posts have been (or are being) fetched for this trigger's label.
   * @param {HTMLElement} trigger
   */
  function ensurePosts(trigger) {
    var panel = trigger.querySelector(PANEL_SELECTOR);
    if (!panel) return;
    var grid = panel.querySelector(GRID_SELECTOR) || panel;
    var label = trigger.getAttribute('data-label') || '';

    if (!label) return;
    if (trigger.__megaLoaded) return;

    renderSkeleton(grid);
    trigger.__megaLoading = true;

    fetchLabelPosts(label)
      .then(function (posts) {
        renderPosts(grid, posts);
        trigger.__megaLoaded = true;
      })
      .catch(function () {
        renderError(grid);
      })
      .then(function () {
        trigger.__megaLoading = false;
      });
  }

  /* ---------------------------- Open / Close Logic ---------------------------- */

  function openMenu(trigger) {
    if (!trigger) return;
    trigger.classList.add('mega-open');
    trigger.setAttribute('aria-expanded', 'true');
    openTrigger = trigger;
    ensurePosts(trigger);
  }

  function closeMenu(trigger) {
    if (!trigger) {
      // Close whichever menu is currently open.
      if (openTrigger) {
        openTrigger.classList.remove('mega-open');
        openTrigger.setAttribute('aria-expanded', 'false');
        openTrigger = null;
      }
      return;
    }
    trigger.classList.remove('mega-open');
    trigger.setAttribute('aria-expanded', 'false');
    if (openTrigger === trigger) openTrigger = null;
  }

  function toggleMenu(trigger) {
    if (trigger.classList.contains('mega-open')) closeMenu(trigger);
    else {
      // Close any other open menu first.
      if (openTrigger && openTrigger !== trigger) closeMenu(openTrigger);
      openMenu(trigger);
    }
  }

  /* ---------------------------- Hover Handling (desktop) ---------------------------- */

  function bindHover(trigger) {
    var openTimer = null;
    var closeTimer = null;

    trigger.addEventListener('mouseenter', function () {
      if (!isDesktop()) return;
      clearTimeout(closeTimer);
      openTimer = setTimeout(function () { openMenu(trigger); }, HOVER_OPEN_DELAY);
    });

    trigger.addEventListener('mouseleave', function () {
      if (!isDesktop()) return;
      clearTimeout(openTimer);
      closeTimer = setTimeout(function () { closeMenu(trigger); }, HOVER_CLOSE_DELAY);
    });

    // While hovering the panel itself, keep the menu open.
    var panel = trigger.querySelector(PANEL_SELECTOR);
    if (panel) {
      panel.addEventListener('mouseenter', function () {
        if (!isDesktop()) return;
        clearTimeout(closeTimer);
      });
      panel.addEventListener('mouseleave', function () {
        if (!isDesktop()) return;
        closeTimer = setTimeout(function () { closeMenu(trigger); }, HOVER_CLOSE_DELAY);
      });
    }
  }

  /* ---------------------------- Click / Keyboard Handling ---------------------------- */

  function bindClickAndKeyboard(trigger) {
    // We attach to the trigger's <a>/<button> element if present, else the trigger itself.
    var link = trigger.querySelector('a, button') || trigger;

    link.addEventListener('click', function (e) {
      // On desktop hover-enabled viewports, only respond to keyboard activation
      // (Enter/Space) so a tap still navigates normally if the link has an href.
      if (isDesktop() && !e.__fromKeyboard) return;
      e.preventDefault();
      toggleMenu(trigger);
    });

    link.addEventListener('keydown', function (e) {
      if (e.key === 'Enter' || e.key === ' ' || e.code === 'Space') {
        e.preventDefault();
        e.__fromKeyboard = true;
        var ev = new MouseEvent('click', { bubbles: true, cancelable: true });
        ev.__fromKeyboard = true;
        link.dispatchEvent(ev);
      } else if (e.key === 'Escape') {
        if (trigger.classList.contains('mega-open')) {
          closeMenu(trigger);
          link.focus();
        }
      }
    });
  }

  /* ---------------------------- Global Handlers ---------------------------- */

  function onDocumentClick(e) {
    if (!openTrigger) return;
    // If the click happened outside the open trigger (and its panel), close it.
    if (!openTrigger.contains(e.target)) {
      closeMenu(openTrigger);
    }
  }

  function onKeydown(e) {
    if (e.key === 'Escape' && openTrigger) {
      closeMenu(openTrigger);
      var link = openTrigger.querySelector('a, button') || openTrigger;
      if (link && typeof link.focus === 'function') link.focus();
    }
  }

  /* ---------------------------- Init ---------------------------- */

  function init() {
    var triggers = document.querySelectorAll(TRIGGER_SELECTOR);
    if (!triggers.length) return;

    Array.prototype.forEach.call(triggers, function (trigger) {
      if (trigger.__megaBound) return;
      trigger.__megaBound = true;

      trigger.setAttribute('aria-haspopup', 'true');
      trigger.setAttribute('aria-expanded', 'false');

      bindHover(trigger);
      bindClickAndKeyboard(trigger);
    });

    document.addEventListener('click', onDocumentClick);
    document.addEventListener('keydown', onKeydown);

    // Close any open menu when the viewport shrinks to mobile.
    window.addEventListener('resize', function () {
      if (!isDesktop() && openTrigger) closeMenu(openTrigger);
    }, { passive: true });
  }

  if (document.readyState === 'loading') {
    document.addEventListener('DOMContentLoaded', init);
  } else {
    init();
  }

  // Public surface (optional — mainly for testing / debugging).
  window.MegaMenu = {
    refresh: init,
    clearCache: function () { feedCache.clear(); }
  };
})();
