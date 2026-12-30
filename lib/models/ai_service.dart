import 'package:material_ui/material_ui.dart';

/// Dispatch state badge displayed on each AI pill tab after a prompt is sent.
enum AiDispatchStatus {
  idle,
  filled,
  sent,
  queued,
  copied,
}

/// Configuration for each official AI web app hosted inside AjayDX.
class AiService {
  const AiService({
    required this.id,
    required this.name,
    required this.url,
    required this.accentStart,
    required this.accentEnd,
    required this.submitSelectors,
    required this.assistantSelectors,
  });

  final String id;
  final String name;
  final String url;
  final Color accentStart;
  final Color accentEnd;
  final List<String> submitSelectors;
  final List<String> assistantSelectors;

  LinearGradient get gradient => LinearGradient(
        begin: Alignment.centerLeft,
        end: Alignment.centerRight,
        colors: <Color>[accentStart, accentEnd],
      );
}

const List<AiService> kAiServices = <AiService>[
  AiService(
    id: 'chatgpt',
    name: 'ChatGPT',
    url: 'https://chatgpt.com',
    accentStart: Color(0xFF00F5D4), // Cyan
    accentEnd: Color(0xFF00A3FF), // Electric Blue
    submitSelectors: <String>[
      'button[data-testid="send-button"]',
      'button[aria-label="Send prompt"]',
      'button[aria-label*="Send" i]',
      'form button[type="submit"]',
    ],
    assistantSelectors: <String>[
      '[data-message-author-role="assistant"] .markdown',
      '[data-message-author-role="assistant"]',
      'article[data-testid^="conversation-turn-"] .markdown',
    ],
  ),
  AiService(
    id: 'gemini',
    name: 'Gemini',
    url: 'https://gemini.google.com',
    accentStart: Color(0xFF00A3FF), // Electric Blue
    accentEnd: Color(0xFF8B5CF6), // Cyber Purple
    submitSelectors: <String>[
      'button.send-button',
      'button[aria-label*="Send message" i]',
      'button[aria-label*="Send" i]',
      '.send-button-container button',
    ],
    assistantSelectors: <String>[
      'message-content .markdown',
      'model-response message-content',
      'model-response',
      '.response-content',
    ],
  ),
  AiService(
    id: 'claude',
    name: 'Claude',
    url: 'https://claude.ai',
    accentStart: Color(0xFF8B5CF6), // Cyber Purple
    accentEnd: Color(0xFFFF2E97), // Hot Pink
    submitSelectors: <String>[
      'button[aria-label="Send Message"]',
      'button[aria-label*="Send message" i]',
      'button[aria-label*="Send" i]',
      'fieldset button[type="button"]:last-of-type',
    ],
    assistantSelectors: <String>[
      '.font-claude-response',
      '.font-claude-message',
      '[data-is-streaming] .prose',
      '[data-testid="chat-message-content"]',
    ],
  ),
  AiService(
    id: 'perplexity',
    name: 'Perplexity',
    url: 'https://www.perplexity.ai',
    accentStart: Color(0xFF00C9B7), // Teal Cyan
    accentEnd: Color(0xFF3BF8E8), // Bright Aqua
    submitSelectors: <String>[
      'button[aria-label="Submit"]',
      'button[aria-label*="Submit" i]',
      'button[aria-label*="Send" i]',
      'button[type="submit"]',
    ],
    assistantSelectors: <String>[
      '[class*="prose"]',
      '[data-testid*="answer"]',
      'main article',
    ],
  ),
  AiService(
    id: 'deepseek',
    name: 'DeepSeek',
    url: 'https://chat.deepseek.com',
    accentStart: Color(0xFF00A3FF), // Electric Blue
    accentEnd: Color(0xFF6366F1), // Indigo
    submitSelectors: <String>[
      'div[role="button"][aria-disabled="false"]:last-of-type',
      'button[aria-label*="Send" i]',
      '.ds-icon-button[role="button"]',
      'button[type="submit"]',
    ],
    assistantSelectors: <String>[
      '.ds-markdown',
      '[class*="ds-markdown"]',
      '[class*="assistant"]',
    ],
  ),
  AiService(
    id: 'grok',
    name: 'Grok',
    url: 'https://grok.com',
    accentStart: Color(0xFFC2D1E5), // Cool Silver-Blue
    accentEnd: Color(0xFF00F5D4), // Cyan
    submitSelectors: <String>[
      'button[aria-label="Submit"]',
      'button[aria-label*="Send" i]',
      'button[type="submit"]',
    ],
    assistantSelectors: <String>[
      '.message-bubble .markdown',
      '.response-content-markdown',
      '[data-testid*="assistant"]',
      '.prose',
    ],
  ),
];

/// Local prompt history entry stored as JSON in SharedPreferences.
class PromptHistoryItem {
  const PromptHistoryItem({
    required this.id,
    required this.text,
    required this.timestampMs,
  });

  final String id;
  final String text;
  final int timestampMs;

  DateTime get timestamp => DateTime.fromMillisecondsSinceEpoch(timestampMs);

  Map<String, dynamic> toJson() => <String, dynamic>{
        'id': id,
        'text': text,
        'timestampMs': timestampMs,
      };

  static PromptHistoryItem? fromJson(dynamic raw) {
    if (raw is! Map) return null;
    final id = raw['id'];
    final text = raw['text'];
    final ts = raw['timestampMs'];
    if (id is! String || text is! String || ts is! num) return null;
    if (text.trim().isEmpty) return null;
    return PromptHistoryItem(
      id: id,
      text: text,
      timestampMs: ts.toInt(),
    );
  }
}
