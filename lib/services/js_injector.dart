import 'dart:convert';

/// Framework-safe JS injection and DOM reply extraction helpers for
/// ChatGPT, Gemini, and Perplexity WebViews.
class JsInjector {
  JsInjector._();

  /// Fills the visible chat input box cleanly across React, ProseMirror,
  /// Quill, and contenteditable editors. Returns `'filled'` or `'not_found'`.
  static String buildFillScript(String prompt) {
    final encodedPrompt = jsonEncode(prompt);
    return '''
(function() {
  try {
    var text = $encodedPrompt;
    var selectors = [
      '#prompt-textarea',
      'rich-textarea div.ql-editor[contenteditable="true"]',
      'div.ql-editor[contenteditable="true"]',
      'div.ql-editor',
      'div.ProseMirror[contenteditable="true"]',
      'div[contenteditable="true"][role="textbox"]',
      'div[contenteditable="true"]',
      'textarea[placeholder]',
      'textarea:not([disabled]):not([readonly])',
      'div[role="textbox"]'
    ];

    function isVisible(el) {
      if (!el) return false;
      var style = window.getComputedStyle(el);
      if (!style || style.display === 'none' || style.visibility === 'hidden' || style.opacity === '0') {
        return false;
      }
      var rect = el.getBoundingClientRect();
      return rect.width >= 40 && rect.height >= 16;
    }

    var target = null;
    for (var i = 0; i < selectors.length; i++) {
      var list;
      try { list = document.querySelectorAll(selectors[i]); } catch (_e) { continue; }
      for (var j = list.length - 1; j >= 0; j--) {
        if (isVisible(list[j])) {
          target = list[j];
          break;
        }
      }
      if (target) break;
    }

    if (!target) return 'not_found';

    target.focus();

    var tag = (target.tagName || '').toUpperCase();
    if (tag === 'TEXTAREA' || tag === 'INPUT') {
      var proto = tag === 'TEXTAREA'
        ? (window.HTMLTextAreaElement && window.HTMLTextAreaElement.prototype)
        : (window.HTMLInputElement && window.HTMLInputElement.prototype);
      var descriptor = proto ? Object.getOwnPropertyDescriptor(proto, 'value') : null;
      if (descriptor && descriptor.set) {
        descriptor.set.call(target, text);
      } else {
        target.value = text;
      }
      target.dispatchEvent(new Event('input', { bubbles: true }));
      target.dispatchEvent(new Event('change', { bubbles: true }));
      target.dispatchEvent(new KeyboardEvent('keyup', { bubbles: true, key: ' ' }));
      return 'filled';
    }

    try {
      var sel = window.getSelection();
      var range = document.createRange();
      range.selectNodeContents(target);
      sel.removeAllRanges();
      sel.addRange(range);
      document.execCommand('delete', false, null);
      var inserted = document.execCommand('insertText', false, text);
      if (!inserted || ((target.innerText || target.textContent || '').trim().length === 0)) {
        target.innerHTML = '';
        var lines = text.split('\\n');
        for (var k = 0; k < lines.length; k++) {
          var p = document.createElement('p');
          p.textContent = lines[k] || '\\u200B';
          target.appendChild(p);
        }
      }
    } catch (_inner) {
      target.textContent = text;
    }

    try {
      target.dispatchEvent(new InputEvent('beforeinput', {
        bubbles: true,
        cancelable: true,
        inputType: 'insertText',
        data: text
      }));
      target.dispatchEvent(new InputEvent('input', {
        bubbles: true,
        inputType: 'insertText',
        data: text
      }));
    } catch (_ie) {
      target.dispatchEvent(new Event('input', { bubbles: true }));
    }
    target.dispatchEvent(new Event('change', { bubbles: true }));
    target.dispatchEvent(new KeyboardEvent('keyup', { bubbles: true, key: ' ' }));
    return 'filled';
  } catch (_err) {
    return 'not_found';
  }
})();
''';
  }

  /// Tries resilient submit button selectors first; falls back to dispatching
  /// Enter key events on the active chat input.
  /// Returns `'sent'`, `'enter_fallback'`, or `'not_found'`.
  static String buildSubmitScript(List<String> submitSelectors) {
    final allSelectors = <String>[
      ...submitSelectors,
      'button[data-testid="send-button"]',
      'button[aria-label*="send" i]',
      'button[aria-label*="submit" i]',
      'button[type="submit"]',
    ];
    final encodedSelectors = jsonEncode(allSelectors);
    return '''
(function() {
  try {
    var selectors = $encodedSelectors;
    function isClickable(el) {
      if (!el) return false;
      if (el.disabled) return false;
      if (el.getAttribute('aria-disabled') === 'true') return false;
      var style = window.getComputedStyle(el);
      if (!style || style.display === 'none' || style.visibility === 'hidden' || style.opacity === '0') {
        return false;
      }
      var rect = el.getBoundingClientRect();
      return rect.width >= 16 && rect.height >= 16;
    }

    for (var i = 0; i < selectors.length; i++) {
      var list;
      try { list = document.querySelectorAll(selectors[i]); } catch (_e) { continue; }
      for (var j = list.length - 1; j >= 0; j--) {
        var btn = list[j];
        if (!isClickable(btn)) continue;
        var label = ((btn.getAttribute('aria-label') || '') + ' ' + (btn.innerText || '')).toLowerCase();
        if (label.indexOf('stop') !== -1 || label.indexOf('attach') !== -1 || label.indexOf('voice') !== -1 || label.indexOf('mic') !== -1 || label.indexOf('upload') !== -1) {
          continue;
        }
        btn.click();
        return 'sent';
      }
    }

    var active = document.activeElement;
    if (active && active !== document.body) {
      var opts = { key: 'Enter', code: 'Enter', keyCode: 13, which: 13, bubbles: true, cancelable: true };
      active.dispatchEvent(new KeyboardEvent('keydown', opts));
      active.dispatchEvent(new KeyboardEvent('keypress', opts));
      active.dispatchEvent(new KeyboardEvent('keyup', opts));
      return 'enter_fallback';
    }
    return 'not_found';
  } catch (_err) {
    return 'not_found';
  }
})();
''';
  }

  /// Inspects the page heuristically for login/captcha blocks and extracts
  /// the latest visible assistant message cleanly inside try/catch.
  /// Returns JSON string `{ "state": "login"|"ok"|"empty", "text": "..." }`.
  static String buildInspectAndExtractScript(List<String> assistantSelectors) {
    final encodedSelectors = jsonEncode(assistantSelectors);
    return '''
(function() {
  try {
    var href = (window.location && window.location.href ? window.location.href : '').toLowerCase();
    var bodyText = (document.body && document.body.innerText ? document.body.innerText : '').toLowerCase();

    var hasPasswordInput = false;
    try {
      var pw = document.querySelector('input[type="password"]');
      if (pw) {
        var pwRect = pw.getBoundingClientRect();
        hasPasswordInput = pwRect.width > 0 && pwRect.height > 0;
      }
    } catch (_pwErr) {}

    var loginUrl = href.indexOf('accounts.google.com') !== -1 ||
      href.indexOf('challenges.cloudflare.com') !== -1 ||
      href.indexOf('/auth/login') !== -1 ||
      href.indexOf('/login') !== -1 ||
      href.indexOf('/signin') !== -1;

    var selectors = $encodedSelectors;
    var fallbacks = [
      '[data-message-author-role="assistant"]',
      'model-response message-content',
      'message-content',
      'article',
      '.markdown',
      '[class*="prose"]'
    ];
    var all = selectors.concat(fallbacks);

    var extracted = '';
    for (var i = 0; i < all.length; i++) {
      var nodes;
      try { nodes = document.querySelectorAll(all[i]); } catch (_qErr) { continue; }
      for (var j = nodes.length - 1; j >= 0; j--) {
        var node = nodes[j];
        var rect = node.getBoundingClientRect();
        if (rect.width <= 0 || rect.height <= 0) continue;
        var clone = node.cloneNode(true);
        try {
          var noise = clone.querySelectorAll('button, svg, script, style, nav');
          for (var n = 0; n < noise.length; n++) {
            noise[n].remove();
          }
        } catch (_cErr) {}
        var txt = (clone.innerText || clone.textContent || '').trim();
        if (txt.length >= 2) {
          extracted = txt;
          break;
        }
      }
      if (extracted.length > 0) break;
    }

    var captchaText = bodyText.indexOf('verify you are human') !== -1 ||
      bodyText.indexOf('checking your browser') !== -1 ||
      bodyText.indexOf('unusual traffic') !== -1;

    if (captchaText || ((loginUrl || hasPasswordInput) && extracted.length < 40)) {
      return JSON.stringify({ state: 'login', text: '' });
    }

    if (extracted.length > 0) {
      return JSON.stringify({ state: 'ok', text: extracted });
    }

    var softLogin = bodyText.indexOf('sign in to continue') !== -1 ||
      bodyText.indexOf('log in to continue') !== -1 ||
      bodyText.indexOf('log in or sign up') !== -1;
    if (softLogin) {
      return JSON.stringify({ state: 'login', text: '' });
    }

    return JSON.stringify({ state: 'empty', text: '' });
  } catch (_err) {
    return JSON.stringify({ state: 'empty', text: '' });
  }
})();
''';
  }

  /// Checks if the result from `buildFillScript` indicates success.
  static bool isFillSuccess(dynamic raw) {
    return _cleanToken(raw) == 'filled';
  }

  /// Checks if the result from `buildSubmitScript` indicates submit fired.
  static bool isSubmitSuccess(dynamic raw) {
    final token = _cleanToken(raw);
    return token == 'sent' || token == 'enter_fallback';
  }

  /// Safely parses `{ state, text }`, tolerating double-encoded WebView JSON.
  static ({String state, String text}) parseInspectResult(dynamic raw) {
    if (raw == null) return (state: 'empty', text: '');
    try {
      dynamic decoded = raw;
      if (raw is String) {
        decoded = jsonDecode(raw);
        if (decoded is String) {
          decoded = jsonDecode(decoded);
        }
      }
      if (decoded is Map) {
        final state = (decoded['state'] ?? 'empty').toString().toLowerCase();
        final text = (decoded['text'] ?? '').toString().trim();
        return (state: state, text: text);
      }
    } catch (_) {}
    return (state: 'empty', text: '');
  }

  static String _cleanToken(dynamic raw) {
    if (raw == null) return '';
    return raw.toString().replaceAll('"', '').trim().toLowerCase();
  }
}
