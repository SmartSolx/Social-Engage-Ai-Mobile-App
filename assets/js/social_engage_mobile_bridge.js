(() => {
  if (window.__socialEngageMobileBridgeLoaded) {
    if (typeof window.__socialEngageRescan === 'function') {
      window.__socialEngageRescan();
    }
    return;
  }
  window.__socialEngageMobileBridgeLoaded = true;

  const badgeMap = new Map(); // editor -> badgeEl
  let editorSeq = 0;

  // Exact Chrome Extension BrandLogo SVG (`extension/src/content/ui/popover.js`)
  const LOGO_SVG = `
    <svg viewBox="0 0 24 24" width="16" height="16" fill="none" aria-hidden="true" style="display:block;flex-shrink:0;">
      <defs>
        <linearGradient id="seMobGrad" x1="2" y1="2" x2="22" y2="22" gradientUnits="userSpaceOnUse">
          <stop offset="0%" stop-color="#1E1B4B"/>
          <stop offset="50%" stop-color="#6366F1"/>
          <stop offset="100%" stop-color="#22D3EE"/>
        </linearGradient>
      </defs>
      <rect x="1.5" y="1.5" width="21" height="21" rx="6.5" fill="url(#seMobGrad)"/>
      <path d="M8.4 6.2H15.6C17.2 6.2 18.4 7.4 18.4 9V13.4C18.4 15 17.2 16.2 15.6 16.2H10.6L6.6 18.8L7.6 15.9C6.4 15.4 5.6 14.5 5.6 13.4V9C5.6 7.4 6.8 6.2 8.4 6.2Z" fill="#FFFFFF"/>
      <path d="M11.8 8.3L12.7 10.6L15 11.5L12.7 12.4L11.8 14.7L10.9 12.4L8.6 11.5L10.9 10.6L11.8 8.3Z" fill="url(#seMobGrad)"/>
      <circle cx="15.6" cy="8.7" r="1" fill="url(#seMobGrad)"/>
    </svg>
  `;

  function detectPlatform() {
    const h = (window.location.hostname || '').toLowerCase();
    if (h.includes('linkedin.com')) return 'linkedin';
    if (h.includes('facebook.com')) return 'facebook';
    if (h.includes('instagram.com')) return 'instagram';
    if (h.includes('x.com') || h.includes('twitter.com')) return 'x';
    return 'linkedin';
  }

  function normalizeText(str) {
    return (str || '').replace(/\s+/g, ' ').trim();
  }

  function isDmContext(editor) {
    const path = (window.location.pathname || '').toLowerCase();
    if (path.includes('/messaging') || path.includes('/messages') || path.includes('/direct')) {
      return true;
    }
    if (editor.closest('.msg-form__contenteditable, [data-test-id="msg-form"], [class*="msg-"], [aria-label*="message" i]')) {
      return true;
    }
    const ph = ((editor.getAttribute('placeholder') || editor.getAttribute('aria-label') || '') + '').toLowerCase();
    return ph.includes('message') || ph.includes('dm');
  }

  function getEditorText(editor) {
    if (!editor) return '';
    if (editor.tagName === 'TEXTAREA' || editor.tagName === 'INPUT') {
      return normalizeText(editor.value || '');
    }
    return normalizeText(editor.innerText || editor.textContent || '');
  }

  function extractContext(editor, platform, isDm) {
    let postText = '';
    let author = '';

    if (isDm) {
      const msgSelectors = [
        '.msg-s-event-listitem__body',
        '.msg-s-event__content',
        '[data-testid="messageEntry"]',
        'div[dir="auto"]',
      ];
      const thread =
        editor.closest('.msg-thread, .msg-overlay-conversation-bubble, main, [role="main"]') ||
        document.body;
      for (const sel of msgSelectors) {
        const nodes = thread.querySelectorAll(sel);
        if (nodes.length > 0) {
          const texts = [];
          for (let i = Math.max(0, nodes.length - 4); i < nodes.length; i++) {
            const t = normalizeText(nodes[i].innerText || nodes[i].textContent);
            if (t.length >= 2) texts.push(t);
          }
          if (texts.length > 0) {
            postText = texts.join('\n');
            break;
          }
        }
      }
      const senderEl = thread.querySelector(
        '.msg-entity-lockup__entity-title, .msg-overlay-bubble-header__title, h2, header span'
      );
      if (senderEl) author = normalizeText(senderEl.innerText || senderEl.textContent);
    } else {
      const container =
        editor.closest(
          '.feed-shared-update-v2, [data-urn^="urn:li:activity:"], [data-urn^="urn:li:ugcPost:"], article, [role="article"], [data-testid="tweet"], main'
        ) || document.body;

      const textSelectors = [
        '.update-components-text',
        '.feed-shared-update-v2__description',
        '.attributed-text-segment-list__content',
        '[data-testid="tweetText"]',
        '[data-ad-preview="message"]',
        'p',
      ];
      for (const sel of textSelectors) {
        const el = container.querySelector(sel);
        if (el && !editor.contains(el)) {
          const t = normalizeText(el.innerText || el.textContent);
          if (t.length >= 12) {
            postText = t.slice(0, 2000);
            break;
          }
        }
      }
      const authorEl = container.querySelector(
        ".update-components-actor__title span[aria-hidden='true'], .update-components-actor__name, [data-testid='User-Name'], h3, strong"
      );
      if (authorEl) author = normalizeText(authorEl.innerText || authorEl.textContent).slice(0, 100);
    }

    return {
      platform,
      mode: isDm ? 'dm' : 'comment',
      postText,
      author,
      currentDraft: getEditorText(editor),
      threadUrl: window.location.href,
      editorId: editor.getAttribute('data-se-editor-id') || '',
    };
  }

  function ensureLayer() {
    let layer = document.getElementById('se-mobile-overlay-layer');
    if (!layer) {
      layer = document.createElement('div');
      layer.id = 'se-mobile-overlay-layer';
      layer.style.cssText =
        'position:fixed;inset:0;pointer-events:none;z-index:2147483647;';
      document.documentElement.appendChild(layer);
    }
    return layer;
  }

  function createBadge(editor) {
    const id = editor.getAttribute('data-se-editor-id') || `se-ed-${++editorSeq}`;
    editor.setAttribute('data-se-editor-id', id);

    const btn = document.createElement('button');
    btn.type = 'button';
    btn.innerHTML = `${LOGO_SVG}<span>AI</span>`;
    btn.setAttribute('aria-label', 'Open Social Engage AI Assistant');
    // Matches exact Chrome Extension trigger pill style
    btn.style.cssText = [
      'position:fixed',
      'pointer-events:auto',
      'display:inline-flex',
      'align-items:center',
      'justify-content:center',
      'gap:5px',
      'height:28px',
      'padding:0 9px',
      'border-radius:999px',
      'border:1px solid rgba(99,102,241,0.58)',
      'background:linear-gradient(135deg,rgba(14,21,53,0.92),rgba(30,27,75,0.92))',
      'backdrop-filter:blur(8px)',
      '-webkit-backdrop-filter:blur(8px)',
      'color:#22d3ee',
      'font-family:-apple-system,BlinkMacSystemFont,Segoe UI,Roboto,sans-serif',
      'font-size:11px',
      'font-weight:700',
      'letter-spacing:0.02em',
      'box-shadow:0 4px 14px rgba(99,102,241,0.38)',
      'cursor:pointer',
      'z-index:2147483647',
      'transition:transform 0.12s ease',
    ].join(';');

    btn.addEventListener('click', (ev) => {
      ev.preventDefault();
      ev.stopPropagation();
      const platform = detectPlatform();
      const isDm = isDmContext(editor);
      const payload = extractContext(editor, platform, isDm);
      if (window.SocialEngageBridge && typeof window.SocialEngageBridge.postMessage === 'function') {
        window.SocialEngageBridge.postMessage(JSON.stringify(payload));
      }
    });

    ensureLayer().appendChild(btn);
    badgeMap.set(editor, btn);
    positionBadge(editor, btn);
  }

  function positionBadge(editor, btn) {
    if (!editor.isConnected) {
      btn.remove();
      badgeMap.delete(editor);
      return;
    }
    const rect = editor.getBoundingClientRect();
    const vw = window.innerWidth;
    const vh = window.innerHeight;
    if (
      rect.width < 50 ||
      rect.height < 18 ||
      rect.bottom <= 0 ||
      rect.top >= vh ||
      rect.right <= 0 ||
      rect.left >= vw
    ) {
      btn.style.display = 'none';
      return;
    }
    const badgeW = 54;
    const badgeH = 28;
    const left = Math.max(8, Math.min(vw - badgeW - 8, rect.right - badgeW - 6));
    const top = Math.max(4, Math.min(vh - badgeH - 4, rect.top + (rect.height > 44 ? 6 : (rect.height - badgeH) / 2)));
    btn.style.display = 'inline-flex';
    btn.style.left = `${Math.round(left)}px`;
    btn.style.top = `${Math.round(top)}px`;
  }

  function findEditors() {
    const selector = [
      '.comments-comment-box [contenteditable="true"]',
      '.comments-comment-texteditor [contenteditable="true"]',
      '.msg-form__contenteditable',
      '[contenteditable="true"][role="textbox"]',
      '[contenteditable="true"][aria-label*="comment" i]',
      '[contenteditable="true"][aria-label*="reply" i]',
      '[contenteditable="true"][aria-label*="message" i]',
      'textarea[placeholder*="comment" i]',
      'textarea[placeholder*="reply" i]',
      'textarea[placeholder*="message" i]',
      'textarea[aria-label*="comment" i]',
      'textarea[aria-label*="message" i]',
    ].join(',');

    return Array.from(document.querySelectorAll(selector)).filter((el) => {
      if (el.closest('#se-mobile-overlay-layer')) return false;
      const r = el.getBoundingClientRect();
      return r.width >= 50 && r.height >= 18;
    });
  }

  function scanAndPosition() {
    const editors = findEditors();
    editors.forEach((ed) => {
      if (!badgeMap.has(ed)) {
        createBadge(ed);
      }
    });
    for (const [ed, btn] of badgeMap.entries()) {
      positionBadge(ed, btn);
    }
  }

  window.__socialEngageRescan = scanAndPosition;

  window.__socialEngageInsertText = function (editorId, text) {
    const editor =
      (editorId && document.querySelector(`[data-se-editor-id="${editorId}"]`)) ||
      document.activeElement;
    if (!editor) return false;
    editor.focus();

    if (editor.tagName === 'TEXTAREA' || editor.tagName === 'INPUT') {
      const proto = editor.tagName === 'TEXTAREA' ? HTMLTextAreaElement.prototype : HTMLInputElement.prototype;
      const setter = Object.getOwnPropertyDescriptor(proto, 'value')?.set;
      if (setter) {
        setter.call(editor, text);
      } else {
        editor.value = text;
      }
      editor.dispatchEvent(new Event('input', { bubbles: true }));
      editor.dispatchEvent(new Event('change', { bubbles: true }));
      return true;
    }

    // ContentEditable (LinkedIn / Facebook / X / Instagram)
    try {
      const selection = window.getSelection();
      const range = document.createRange();
      range.selectNodeContents(editor);
      selection.removeAllRanges();
      selection.addRange(range);
      if (!document.execCommand('insertText', false, text)) {
        editor.textContent = text;
      }
    } catch (_) {
      editor.textContent = text;
    }
    editor.dispatchEvent(new InputEvent('input', { bubbles: true, data: text, inputType: 'insertText' }));
    return true;
  };

  window.addEventListener('scroll', scanAndPosition, { passive: true });
  window.addEventListener('resize', scanAndPosition, { passive: true });
  const observer = new MutationObserver(() => {
    clearTimeout(window.__seScanT);
    window.__seScanT = setTimeout(scanAndPosition, 220);
  });
  observer.observe(document.documentElement, { childList: true, subtree: true });
  setTimeout(scanAndPosition, 400);
  setTimeout(scanAndPosition, 1500);
})();
