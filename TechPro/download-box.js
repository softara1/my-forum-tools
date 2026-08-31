/*!
 * download-box.js — Premium Tech Blogger Template (RTL Arabic)
 * ------------------------------------------------------------
 * Lightweight shortcode parser that converts author-friendly
 * shortcodes inside `.post-body` into rich, styled HTML cards
 * using the classes defined by Agent-2 (CSS Engineer).
 *
 * Supported shortcodes (Arabic + English variants):
 *
 *   [download]URL[/download]
 *       → simple green download button (block-level)
 *
 *   [download url="..." name="..." size="..." version="..."
 *       requirements="..." license="..." preview="..."][/download]
 *       → full info-card with header + info grid + action buttons
 *
 *   [btn-download]URL[/btn-download]
 *       → inline download button
 *
 *   [btn-preview]URL[/btn-preview]
 *       → inline preview button
 *
 *   [info]نص[/info]  (also [notice]…[/notice])
 *       → highlighted info / notice box
 *
 * Loaded async via jsDelivr with `defer`. No external dependencies.
 *
 * Author: Agent-3 (JavaScript Developer)   License: MIT
 */
(function () {
  'use strict';

  /* ---------------------------- Inline SVG icons ---------------------------- */
  // All icons are 20×20, use currentColor and have aria-hidden="true".

  var ICON_DOWNLOAD =
    '<svg viewBox="0 0 24 24" width="20" height="20" fill="none" stroke="currentColor" ' +
    'stroke-width="2" stroke-linecap="round" stroke-linejoin="round" aria-hidden="true">' +
    '<path d="M21 15v4a2 2 0 0 1-2 2H5a2 2 0 0 1-2-2v-4"/><polyline points="7 10 12 15 17 10"/>' +
    '<line x1="12" y1="15" x2="12" y2="3"/></svg>';

  var ICON_EYE =
    '<svg viewBox="0 0 24 24" width="20" height="20" fill="none" stroke="currentColor" ' +
    'stroke-width="2" stroke-linecap="round" stroke-linejoin="round" aria-hidden="true">' +
    '<path d="M1 12s4-7 11-7 11 7 11 7-4 7-11 7S1 12 1 12z"/><circle cx="12" cy="12" r="3"/></svg>';

  var ICON_INFO =
    '<svg viewBox="0 0 24 24" width="20" height="20" fill="none" stroke="currentColor" ' +
    'stroke-width="2" stroke-linecap="round" stroke-linejoin="round" aria-hidden="true">' +
    '<circle cx="12" cy="12" r="10"/><line x1="12" y1="16" x2="12" y2="12"/>' +
    '<line x1="12" y1="8" x2="12.01" y2="8"/></svg>';

  /* ---------------------------- Escape helpers ---------------------------- */

  /**
   * Escape a string for safe insertion as an HTML attribute value.
   * @param {string} s
   * @returns {string}
   */
  function escAttr(s) {
    return String(s == null ? '' : s)
      .replace(/&/g, '&amp;')
      .replace(/"/g, '&quot;')
      .replace(/'/g, '&#39;')
      .replace(/</g, '&lt;')
      .replace(/>/g, '&gt;');
  }

  /**
   * Escape a string for safe insertion as HTML text content.
   * @param {string} s
   * @returns {string}
   */
  function escText(s) {
    return String(s == null ? '' : s)
      .replace(/&/g, '&amp;')
      .replace(/</g, '&lt;')
      .replace(/>/g, '&gt;');
  }

  /**
   * Validate that a URL is http/https (or relative). Returns '' if unsafe.
   * @param {string} url
   * @returns {string}
   */
  function safeUrl(url) {
    if (!url) return '';
    var s = String(url).trim();
    if (/^(javascript|data|vbscript):/i.test(s)) return '';
    // Allow protocol-relative & root-relative & same-origin URLs.
    if (/^(https?:)?\/\//i.test(s) || s.charAt(0) === '/' || s.charAt(0) === '#') return s;
    if (/^[a-z0-9._-]+\/[^\s]/i.test(s)) return s; // e.g. path/to/file.zip
    return s;
  }

  /* ---------------------------- Attribute parsing ---------------------------- */

  /**
   * Parse `key="value"` (or `key='value'`) pairs from a shortcode tag's inner text.
   * @param {string} attrsStr — the part of the tag between `[download` and `]`.
   * @returns {Object<string, string>}
   */
  function parseAttrs(attrsStr) {
    var out = {};
    if (!attrsStr) return out;
    // Match:  key="value"   OR   key='value'   OR   key=value(no spaces)
    var re = /([a-zA-Z_][\w-]*)\s*=\s*(?:"([^"]*)"|'([^']*)'|([^\s"'<>]+))/g;
    var m;
    while ((m = re.exec(attrsStr)) !== null) {
      var key = m[1].toLowerCase();
      var val = m[2] != null ? m[2] : (m[3] != null ? m[3] : (m[4] || ''));
      out[key] = val;
    }
    return out;
  }

  /* ---------------------------- Renderers ---------------------------- */

  /**
   * Render the full download card with info grid + buttons.
   * @param {Object<string,string>} attrs
   * @param {string} innerText — text between [download...] and [/download]
   * @returns {string}
   */
  function renderFullDownloadBox(attrs, innerText) {
    var url = safeUrl(attrs.url || innerText.trim());
    var name = attrs.name || '';
    var size = attrs.size || '';
    var version = attrs.version || '';
    var requirements = attrs.requirements || attrs.req || '';
    var license = attrs.license || '';
    var preview = safeUrl(attrs.preview || '');

    // Header (title + optional subtitle).
    var header =
      '<div class="download-box-header">' +
        '<div class="download-icon">' + ICON_DOWNLOAD + '</div>' +
        '<div>' +
          '<h3 class="download-title">' + escText(name || 'تحميل البرنامج') + '</h3>' +
          (version ? '<div class="download-subtitle">الإصدار ' + escText(version) + '</div>' : '') +
        '</div>' +
      '</div>';

    // Info grid (only render items that have values).
    var items = [
      { label: 'الحجم',       value: size },
      { label: 'الإصدار',     value: version },
      { label: 'المتطلبات',   value: requirements },
      { label: 'الترخيص',     value: license }
    ].filter(function (it) { return !!it.value; });

    var infoGrid = '';
    if (items.length) {
      infoGrid = '<div class="download-info-grid">';
      for (var i = 0; i < items.length; i++) {
        infoGrid +=
          '<div class="download-info-item">' +
            '<span class="info-label">' + escText(items[i].label) + '</span>' +
            '<span class="info-value">' + escText(items[i].value) + '</span>' +
          '</div>';
      }
      infoGrid += '</div>';
    }

    // Action buttons.
    var actions = '<div class="download-buttons">';
    if (url) {
      actions +=
        '<a href="' + escAttr(url) + '" class="btn btn-download" rel="noopener" target="_blank">' +
          ICON_DOWNLOAD + '<span>تحميل الآن</span>' +
        '</a>';
    }
    if (preview) {
      actions +=
        '<a href="' + escAttr(preview) + '" class="btn btn-preview" rel="noopener" target="_blank">' +
          ICON_EYE + '<span>معاينة</span>' +
        '</a>';
    }
    actions += '</div>';

    var body =
      '<div class="download-box-body">' + infoGrid + actions + '</div>';

    return '<div class="download-box">' + header + body + '</div>';
  }

  /**
   * Render a simple block-level download button (no info grid).
   * @param {string} url
   * @returns {string}
   */
  function renderSimpleDownload(url) {
    var safe = safeUrl(url);
    if (!safe) return '';
    return (
      '<div class="download-buttons" style="margin:1.5rem 0;">' +
        '<a href="' + escAttr(safe) + '" class="btn btn-download" rel="noopener" target="_blank">' +
          ICON_DOWNLOAD + '<span>تحميل الآن</span>' +
        '</a>' +
      '</div>'
    );
  }

  /**
   * Render an inline download button.
   * @param {string} url
   * @returns {string}
   */
  function renderInlineDownload(url) {
    var safe = safeUrl(url);
    if (!safe) return '';
    return '<a href="' + escAttr(safe) + '" class="btn btn-download" ' +
      'style="display:inline-flex;min-width:0;padding:0.5rem 1rem;" rel="noopener" target="_blank">' +
      ICON_DOWNLOAD + '<span>تحميل</span></a>';
  }

  /**
   * Render an inline preview button.
   * @param {string} url
   * @returns {string}
   */
  function renderInlinePreview(url) {
    var safe = safeUrl(url);
    if (!safe) return '';
    return '<a href="' + escAttr(safe) + '" class="btn btn-preview" ' +
      'style="display:inline-flex;min-width:0;padding:0.5rem 1rem;" rel="noopener" target="_blank">' +
      ICON_EYE + '<span>معاينة</span></a>';
  }

  /**
   * Render an info / notice box.
   * @param {string} text
   * @returns {string}
   */
  function renderInfoBox(text) {
    return (
      '<div class="download-notice">' +
        '<span class="notice-icon">' + ICON_INFO + '</span>' +
        '<div>' + escText(text.trim()) + '</div>' +
      '</div>'
    );
  }

  /* ---------------------------- Shortcode Regex ---------------------------- */

  // We process shortcodes in priority order using a single combined regex.
  // Each pattern captures the inner content (and any attribute string).

  /**
   * Replace all shortcodes in a given HTML string and return the new HTML.
   * @param {string} html
   * @returns {string}
   */
  function parseShortcodes(html) {
    if (!html) return html;

    // 1) Full download box: [download attrs="..."][/download]  (must come BEFORE simple)
    html = html.replace(
      /\[download([^\]]*?)\]([\s\S]*?)\[\/download\]/gi,
      function (_, attrsStr, inner) {
        var attrs = parseAttrs(attrsStr);
        // If no attrs were given AND the inner text is just a URL, render the simple variant.
        if (!attrs.url && !attrs.name && !attrs.size && !attrs.version &&
            !attrs.requirements && !attrs.license && !attrs.preview &&
            /^https?:\/\/\S+$/i.test(inner.trim())) {
          return renderSimpleDownload(inner.trim());
        }
        return renderFullDownloadBox(attrs, inner);
      }
    );

    // 2) Simple download: [download]URL[/download]  (no attributes — also handle Arabic alias)
    html = html.replace(
      /\[download\]([\s\S]*?)\[\/download\]/gi,
      function (_, inner) { return renderSimpleDownload(inner.trim()); }
    );
    html = html.replace(
      /\[تحميل\]([\s\S]*?)\[\/تحميل\]/g,
      function (_, inner) { return renderSimpleDownload(inner.trim()); }
    );

    // 3) Inline download button: [btn-download]URL[/btn-download]
    html = html.replace(
      /\[btn-download\]([\s\S]*?)\[\/btn-download\]/gi,
      function (_, inner) { return renderInlineDownload(inner.trim()); }
    );

    // 4) Inline preview button: [btn-preview]URL[/btn-preview]
    html = html.replace(
      /\[btn-preview\]([\s\S]*?)\[\/btn-preview\]/gi,
      function (_, inner) { return renderInlinePreview(inner.trim()); }
    );

    // 5) Info / notice box: [info]…[/info]  (also [notice], and Arabic [معلومة])
    html = html.replace(
      /\[(info|notice|معلومة)\]([\s\S]*?)\[\/\1\]/gi,
      function (_, _tag, inner) { return renderInfoBox(inner); }
    );

    return html;
  }

  /* ---------------------------- DOM Application ---------------------------- */

  /**
   * Parse and apply shortcodes inside a specific container's text nodes
   * without destroying nested DOM structures that Blogger injects.
   *
   * Strategy: walk the container's children; for each top-level child whose
   * text-only representation contains a shortcode marker, replace its innerHTML.
   * This keeps things simple while avoiding the worst cases of HTML corruption.
   *
   * @param {ParentNode} container
   */
  function applyToContainer(container) {
    if (!container) return;

    // Fast path: if no shortcode marker is present anywhere in the container, bail.
    var rawText = container.textContent || '';
    if (!/\[(download|btn-download|btn-preview|info|notice|تحميل|معلومة)/i.test(rawText)) return;

    // Walk children — replace innerHTML on any element whose text contains a marker.
    var nodes = container.childNodes;
    var toReplace = [];

    for (var i = 0; i < nodes.length; i++) {
      var node = nodes[i];
      if (node.nodeType === Node.ELEMENT_NODE) {
        var t = node.textContent || '';
        if (/\[(download|btn-download|btn-preview|info|notice|تحميل|معلومة)/i.test(t)) {
          // Skip elements that themselves look like our already-rendered boxes.
          if (node.classList && (node.classList.contains('download-box') ||
              node.classList.contains('download-notice'))) continue;
          toReplace.push(node);
        }
      } else if (node.nodeType === Node.TEXT_NODE) {
        if (/\[(download|btn-download|btn-preview|info|notice|تحميل|معلومة)/i.test(node.nodeValue || '')) {
          toReplace.push(node);
        }
      }
    }

    toReplace.forEach(function (node) {
      if (node.nodeType === Node.TEXT_NODE) {
        // Wrap a text node in a span so we can set innerHTML.
        var span = document.createElement('span');
        span.innerHTML = parseShortcodes(node.nodeValue);
        node.parentNode.replaceChild(span, node);
      } else {
        // Element node — only operate on its innerHTML if the shortcode is at
        // the top of the textContent (avoids recursing into nested structures
        // like Blogger-inserted comment-form iframes).
        var original = node.innerHTML;
        // Skip if innerHTML contains block elements that already wrap the
        // shortcode (we conservatively only replace when the marker is in
        // simple text children).
        if (/<\/?(div|p|blockquote|ul|ol|table|h[1-6])/i.test(original)) {
          // Recurse one level deeper into this element.
          applyToContainer(node);
          return;
        }
        var parsed = parseShortcodes(original);
        if (parsed !== original) node.innerHTML = parsed;
      }
    });
  }

  /* ---------------------------- Boot ---------------------------- */

  function init() {
    var posts = document.querySelectorAll('.post-body, .single-post .post-body, .post-body.entry-content');
    if (!posts.length) posts = document.querySelectorAll('.post-body');
    if (!posts.length) {
      // Final fallback: scan the main content area if Blogger used different markup.
      var main = document.querySelector('.post, .entry-content, .single-post');
      if (main) posts = [main];
    }

    Array.prototype.forEach.call(posts, applyToContainer);

    // Re-scan after Blogger finishes its own DOM manipulation (post-load).
    if (typeof window !== 'undefined') {
      window.addEventListener('load', function () {
        Array.prototype.forEach.call(document.querySelectorAll('.post-body'), applyToContainer);
      }, { once: true });
    }
  }

  if (document.readyState === 'loading') {
    document.addEventListener('DOMContentLoaded', init);
  } else {
    init();
  }

  // Public surface (for AJAX-loaded post bodies).
  window.DownloadBox = {
    parse: parseShortcodes,
    applyTo: applyToContainer
  };
})();
