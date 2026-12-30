import 'package:material_ui/material_ui.dart';

import '../theme/app_theme.dart';

/// Exactly 3 active AI bots supported by AjayDX.
enum AiBotId {
  chatgpt('chatgpt'),
  gemini('gemini'),
  perplexity('perplexity');

  const AiBotId(this.key);

  final String key;

  /// Parses stored bot keys safely, returning null for removed legacy keys.
  static AiBotId? tryParse(String? raw) {
    if (raw == null) return null;
    final normalized = raw.trim().toLowerCase();
    for (final value in AiBotId.values) {
      if (value.key == normalized) return value;
    }
    return null;
  }
}

/// Preferred target bot for the 1-tap "Smart Mix (1 Final Answer)" prompt.
enum SmartMixTarget {
  auto('auto'),
  gemini('gemini'),
  chatgpt('chatgpt'),
  perplexity('perplexity');

  const SmartMixTarget(this.key);

  final String key;

  static SmartMixTarget fromKey(String? raw) {
    if (raw == null) return SmartMixTarget.auto;
    for (final value in SmartMixTarget.values) {
      if (value.key == raw) return value;
    }
    return SmartMixTarget.auto;
  }
}

/// Live lifecycle & reply extraction state shown on Mix Reply cards and tabs.
enum BotStatus {
  idle,
  queued,
  sending,
  generating,
  done,
  loginNeeded,
  pasteManually,
  error,
}

/// Configuration for one official AI website running in AjayDX.
class AiBot {
  const AiBot({
    required this.id,
    required this.tabIndex,
    required this.name,
    required this.url,
    required this.accentColor,
    required this.secondaryAccent,
    required this.hostHints,
    required this.submitSelectors,
    required this.assistantSelectors,
  });

  final AiBotId id;
  final int tabIndex;
  final String name;
  final String url;
  final Color accentColor;
  final Color secondaryAccent;
  final List<String> hostHints;
  final List<String> submitSelectors;
  final List<String> assistantSelectors;

  LinearGradient get gradient => LinearGradient(
    begin: Alignment.centerLeft,
    end: Alignment.centerRight,
    colors: <Color>[accentColor, secondaryAccent],
  );
}

/// Single source of truth for the 3 supported bots (tab indices 1, 2, 3).
/// Tab index 0 is always Mix Reply.
const List<AiBot> kAiBots = <AiBot>[
  AiBot(
    id: AiBotId.chatgpt,
    tabIndex: 1,
    name: 'ChatGPT',
    url: 'https://chatgpt.com',
    accentColor: AppColors.chatgpt,
    secondaryAccent: AppColors.perplexity,
    hostHints: <String>['chatgpt.com', 'openai.com'],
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
      'article',
    ],
  ),
  AiBot(
    id: AiBotId.gemini,
    tabIndex: 2,
    name: 'Gemini',
    url: 'https://gemini.google.com',
    accentColor: AppColors.geminiBlue,
    secondaryAccent: AppColors.geminiPurple,
    hostHints: <String>['gemini.google.com', 'google.com'],
    submitSelectors: <String>[
      'button.send-button',
      'button[aria-label*="Send message" i]',
      'button[aria-label*="Send" i]',
      '.send-button-container button',
      'button[mattooltip*="Send" i]',
    ],
    assistantSelectors: <String>[
      'model-response message-content',
      'message-content .markdown',
      'message-content',
      'model-response',
      '.response-content',
    ],
  ),
  AiBot(
    id: AiBotId.perplexity,
    tabIndex: 3,
    name: 'Perplexity',
    url: 'https://www.perplexity.ai',
    accentColor: AppColors.perplexity,
    secondaryAccent: AppColors.geminiBlue,
    hostHints: <String>['perplexity.ai'],
    submitSelectors: <String>[
      'button[aria-label="Submit"]',
      'button[aria-label*="Submit" i]',
      'button[aria-label*="Send" i]',
      'button[type="submit"]',
    ],
    assistantSelectors: <String>[
      '[data-testid*="answer"] .prose',
      '[class*="prose"]',
      'main article',
      '.markdown',
    ],
  ),
];

AiBot botById(AiBotId id) => kAiBots.firstWhere((bot) => bot.id == id);

/// Immutable state snapshot for a single bot WebView & response card.
class BotReplyState {
  const BotReplyState({
    this.status = BotStatus.idle,
    this.text = '',
    this.errorMessage = '',
    this.isLoading = false,
    this.progress = 0.0,
    this.isReady = false,
    this.hasLoadError = false,
    this.updatedAtMs = 0,
  });

  final BotStatus status;
  final String text;
  final String errorMessage;
  final bool isLoading;
  final double progress;
  final bool isReady;
  final bool hasLoadError;
  final int updatedAtMs;

  BotReplyState copyWith({
    BotStatus? status,
    String? text,
    String? errorMessage,
    bool? isLoading,
    double? progress,
    bool? isReady,
    bool? hasLoadError,
    int? updatedAtMs,
  }) {
    return BotReplyState(
      status: status ?? this.status,
      text: text ?? this.text,
      errorMessage: errorMessage ?? this.errorMessage,
      isLoading: isLoading ?? this.isLoading,
      progress: progress ?? this.progress,
      isReady: isReady ?? this.isReady,
      hasLoadError: hasLoadError ?? this.hasLoadError,
      updatedAtMs: updatedAtMs ?? this.updatedAtMs,
    );
  }
}

/// Local prompt history entry stored as JSON in SharedPreferences.
/// Gracefully ignores removed legacy bot keys when decoding older records.
class PromptHistoryItem {
  const PromptHistoryItem({
    required this.id,
    required this.text,
    required this.timestampMs,
    this.replies = const <AiBotId, String>{},
  });

  final String id;
  final String text;
  final int timestampMs;
  final Map<AiBotId, String> replies;

  DateTime get timestamp => DateTime.fromMillisecondsSinceEpoch(timestampMs);

  PromptHistoryItem copyWith({
    String? id,
    String? text,
    int? timestampMs,
    Map<AiBotId, String>? replies,
  }) {
    return PromptHistoryItem(
      id: id ?? this.id,
      text: text ?? this.text,
      timestampMs: timestampMs ?? this.timestampMs,
      replies: replies ?? this.replies,
    );
  }

  Map<String, dynamic> toJson() => <String, dynamic>{
    'id': id,
    'text': text,
    'timestampMs': timestampMs,
    if (replies.isNotEmpty)
      'replies': <String, String>{
        for (final entry in replies.entries) entry.key.key: entry.value,
      },
  };

  static PromptHistoryItem? fromJson(dynamic raw) {
    if (raw is! Map) return null;
    final id = raw['id'];
    final text = raw['text'];
    final ts = raw['timestampMs'];
    if (id is! String || text is! String || ts is! num) return null;
    final cleanedText = text.trim();
    if (cleanedText.isEmpty) return null;

    final parsedReplies = <AiBotId, String>{};
    final rawReplies = raw['replies'];
    if (rawReplies is Map) {
      for (final entry in rawReplies.entries) {
        final botId = AiBotId.tryParse(entry.key?.toString());
        if (botId == null) continue; // Silently ignore removed legacy bots.
        final val = entry.value;
        if (val is String && val.trim().isNotEmpty) {
          parsedReplies[botId] = val.trim();
        }
      }
    }

    return PromptHistoryItem(
      id: id,
      text: cleanedText,
      timestampMs: ts.toInt(),
      replies: parsedReplies,
    );
  }
}
