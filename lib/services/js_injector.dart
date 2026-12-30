import 'dart:convert';

/// Builds defensive, JSON-escaped JavaScript snippets for injecting prompts,
/// triggering optional auto-send clicks, and extracting assistant replies.
class JsInjector {
  JsInjector._();

  /// Returns a JS expression that fills the active chat composer box and
  /// returns `'filled'` or `'not_found'`. Never throws uncaught exceptions.
  static String buildFillScript(String prompt) {
    final encodedPrompt = jsonEncode(prompt);
    return '''
(function() {
  try {
    var text = $encodedPrompt;
    var selectors = [
      '#prompt-textarea',
      'div.ql-editor[contenteditable="true"]',
      'div.ql-editor',
      'div.ProseMirror[contenteditable="true"]',
      'div[contenteditable="true"][role="textbox"]',
      'div[contenteditable="true"]',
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
      var list = document.querySelectorAll(selectors[i]);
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
        ? window.HTMLTextAreaElement && window.HTMLTextAreaElement.prototype
        : window.HTMLInputElement && window.HTMLInputElement.prototype;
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

    // ContentEditable editors (ProseMirror, Quill, Slate, Lexical)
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
  } catch (err) {
    return 'not_found';
  }
})();
''';
  }

  /// Returns a JS expression that tries to click a visible, enabled Send/Submit
  /// button safely. Returns `'sent'` if clicked, otherwise `'not_found'`.
  static String buildAutoSendScript(List<String> extraSelectors) {
    final allSelectors = <String>[
      ...extraSelectors,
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
      try {
        list = document.querySelectorAll(selectors[i]);
      } catch (_selErr) {
        continue;
      }
      for (var j = list.length - 1; j >= 0; j--) {
        var btn = list[j];
        if (!isClickable(btn)) continue;
        var label = ((btn.getAttribute('aria-label') || '') + ' ' + (btn.innerText || '')).toLowerCase();
        if (label.indexOf('stop') !== -1 || label.indexOf('attach') !== -1 || label.indexOf('voice') !== -1 || label.indexOf('mic') !== -1) {
          continue;
        }
        btn.click();
        return 'sent';
      }
    }
    return 'not_found';
  } catch (err) {
    return 'not_found';
  }
})();
''';
  }

  /// Returns a JSON-encoded string `{ "source": "selection"|"assistant"|"none", "text": "..." }`.
  static String buildExtractReplyScript(List<String> assistantSelectors) {
    final encodedSelectors = jsonEncode(assistantSelectors);
    return '''
(function() {
  try {
    var selected = '';
    try {
      var sel = window.getSelection();
      if (sel) selected = (sel.toString() || '').trim();
    } catch (_sErr) {}
    if (selected.length > 0) {
      return JSON.stringify({ source: 'selection', text: selected });
    }

    var selectors = $encodedSelectors;
    var fallbacks = [
      '[data-message-author-role="assistant"]',
      'message-content',
      '.font-claude-response',
      '.ds-markdown',
      '.markdown',
      '.prose',
      'article'
    ];
    var all = selectors.concat(fallbacks);

    for (var i = 0; i < all.length; i++) {
      var nodes;
      try {
        nodes = document.querySelectorAll(all[i]);
      } catch (_qErr) {
        continue;
      }
      for (var j = nodes.length - 1; j >= 0; j--) {
        var node = nodes[j];
        var rect = node.getBoundingClientRect();
        if (rect.width <= 0 || rect.height <= 0) continue;
        var txt = (node.innerText || node.textContent || '').trim();
        if (txt.length >= 2) {
          return JSON.stringify({ source: 'assistant', text: txt });
        }
      }
    }
    return JSON.stringify({ source: 'none', text: '' });
  } catch (err) {
    return JSON.stringify({ source: 'none', text: '' });
  }
})();
''';
  }

  /// Parses the string returned from `evaluateJavascript(buildExtractReplyScript(...))`.
  static ({String source, String text}) parseExtractResult(dynamic raw) {
    if (raw == null) return (source: 'none', text: '');
    try {
      dynamic decoded = raw;
      if (raw is String) {
        decoded = jsonDecode(raw);
        // Android WebView can occasionally double-encode JSON strings.
        if (decoded is String) {
          decoded = jsonDecode(decoded);
        }
      }
      if (decoded is Map) {
        final source = (decoded['source'] ?? 'none').toString();
        final text = (decoded['text'] ?? '').toString().trim();
        return (source: source, text: text);
      }
    } catch (_) {}
    return (source: 'none', text: '');
  }
}
