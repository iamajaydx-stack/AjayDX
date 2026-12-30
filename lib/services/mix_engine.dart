import '../models/ai_bot.dart';

/// Pure local on-device text cleaning, Common Points overlap extractor,
/// and Smart Mix prompt builder (zero API/network calls).
class MixEngine {
  MixEngine._();

  static final RegExp _chromeLineRegex = RegExp(
    r'^(copy|copy code|copied|share|regenerate|retry|good response|bad response|'
    r'read aloud|listen|sources|citations|stop generating|edit|like|dislike|'
    r'thumb up|thumb down|more|show drafts|view other drafts|search web|'
    r'कॉपी|शेयर|फिर कोशिश करें|\d+\s*(sources?|स्रोत))$',
    caseSensitive: false,
  );

  static final RegExp _bulletPrefixRegex = RegExp(
    r'^[\s•\-*–—►▸‣·]+|\s*^\d+[.)]\s+',
  );

  static final RegExp _citationRegex = RegExp(r'\[\d+\]');
  static final RegExp _markdownDecorRegex = RegExp(r'[*_`#]+');
  static final RegExp _multiSpaceRegex = RegExp(r'[ \t]{2,}');
  static final RegExp _multiNewlineRegex = RegExp(r'\n{3,}');
  static final RegExp _sentenceSplitRegex = RegExp(r'(?<=[.!?।])\s+|\n+');
  static final RegExp _tokenRegex = RegExp(r'[\p{L}\p{N}]+', unicode: true);

  static const Set<String> _stopWords = <String>{
    // English stopwords
    'the', 'is', 'are', 'was', 'were', 'be', 'been', 'being', 'a', 'an', 'and',
    'or', 'but', 'if', 'then', 'else', 'when', 'at', 'by', 'for', 'with',
    'about', 'against', 'between', 'into', 'through', 'during', 'before',
    'after', 'above', 'below', 'to', 'from', 'up', 'down', 'in', 'out', 'on',
    'off', 'over', 'under', 'again', 'further', 'once', 'here', 'there', 'all',
    'any', 'both', 'each', 'few', 'more', 'most', 'other', 'some', 'such', 'no',
    'nor', 'not', 'only', 'own', 'same', 'so', 'than', 'too', 'very', 'can',
    'will', 'just', 'should', 'now', 'this', 'that', 'these', 'those', 'it',
    'its', 'they', 'them', 'their', 'you', 'your', 'we', 'our', 'he', 'she',
    'his', 'her', 'as', 'of', 'has', 'have', 'had', 'do', 'does', 'did',
    'would', 'could', 'may', 'might', 'also', 'like', 'use', 'using', 'used',
    // Hindi stopwords
    'का', 'की', 'के', 'को', 'में', 'से', 'पर', 'है', 'हैं', 'था', 'थे', 'थी',
    'और', 'या', 'यह', 'वह', 'इस', 'उस', 'कि', 'जो', 'तो', 'भी', 'ही', 'ने',
    'एक', 'लिए', 'कर', 'करें', 'करना', 'करते', 'होता', 'होती', 'होते', 'गया',
    'गई', 'सकता', 'सकते', 'नहीं', 'अपने', 'आप', 'हम', 'वे', 'तथा', 'एवं',
    'साथ', 'बहुत', 'अधिक', 'कुछ',
  };

  /// Strips duplicate whitespace, citation clutter, and UI chrome lines.
  static String cleanExtractedText(String raw) {
    if (raw.trim().isEmpty) return '';
    final normalizedLines = raw.replaceAll('\r\n', '\n').split('\n');
    final cleaned = <String>[];
    String? prevLine;

    for (final line in normalizedLines) {
      var trimmed = line.replaceAll(_multiSpaceRegex, ' ').trim();
      if (trimmed.isEmpty) {
        if (cleaned.isNotEmpty && cleaned.last.isNotEmpty) {
          cleaned.add('');
        }
        continue;
      }
      if (_chromeLineRegex.hasMatch(trimmed)) continue;
      if (prevLine == trimmed) continue;
      cleaned.add(trimmed);
      prevLine = trimmed;
    }

    return cleaned.join('\n').replaceAll(_multiNewlineRegex, '\n\n').trim();
  }

  /// Extracts overlapping key points shared by at least 2 bots locally.
  static List<String> extractCommonPoints(
    Map<AiBotId, String> completedReplies, {
    int maxPoints = 5,
  }) {
    final validBots = completedReplies.entries
        .where((entry) => entry.value.trim().length >= 12)
        .toList();
    if (validBots.length < 2) return const <String>[];

    final candidates = <_CandidateLine>[];
    for (final entry in validBots) {
      final rawLines = entry.value.split(_sentenceSplitRegex);
      final seenForBot = <String>{};
      for (final raw in rawLines) {
        final display = _normalizeDisplayLine(raw);
        if (display.length < 18 || display.length > 220) continue;
        final tokens = _tokenize(display);
        if (tokens.length < 3) continue;
        final sig = tokens.take(6).join(' ');
        if (!seenForBot.add(sig)) continue;
        candidates.add(
          _CandidateLine(botId: entry.key, display: display, tokens: tokens),
        );
      }
    }

    if (candidates.length < 2) return const <String>[];

    final scored = <_ScoredPoint>[];
    for (var i = 0; i < candidates.length; i++) {
      final base = candidates[i];
      final matchedBots = <AiBotId>{base.botId};
      var totalScore = 0.0;

      for (var j = 0; j < candidates.length; j++) {
        if (i == j) continue;
        final other = candidates[j];
        if (matchedBots.contains(other.botId)) continue;
        final sim = _overlapSimilarity(base.tokens, other.tokens);
        if (sim.shared >= 2 && sim.jaccard >= 0.28) {
          matchedBots.add(other.botId);
          totalScore += sim.jaccard;
        }
      }

      if (matchedBots.length >= 2) {
        scored.add(
          _ScoredPoint(
            text: base.display,
            tokens: base.tokens,
            botCount: matchedBots.length,
            score: totalScore,
          ),
        );
      }
    }

    scored.sort((a, b) {
      final countCmp = b.botCount.compareTo(a.botCount);
      if (countCmp != 0) return countCmp;
      final scoreCmp = b.score.compareTo(a.score);
      if (scoreCmp != 0) return scoreCmp;
      return a.text.length.compareTo(b.text.length);
    });

    final winners = <String>[];
    final winnerTokens = <Set<String>>[];

    for (final item in scored) {
      if (winners.length >= maxPoints) break;
      final isDuplicate = winnerTokens.any((existing) {
        final sim = _overlapSimilarity(existing, item.tokens);
        return sim.jaccard >= 0.50;
      });
      if (isDuplicate) continue;
      winners.add(item.text);
      winnerTokens.add(item.tokens);
    }

    return winners;
  }

  /// Builds a concise 1-tap synthesis prompt combining question + bot replies.
  static String buildSmartMixPrompt({
    required String question,
    required Map<AiBotId, String> replies,
    required bool isHindi,
  }) {
    final buffer = StringBuffer();
    if (isHindi) {
      buffer.writeln(
        'इन सभी जवाबों को मिलाकर एक साफ़, सटीक और संक्षिप्त फ़ाइनल जवाब दो (उसी भाषा में जिसमें सवाल है)। दोहराव हटा दो और सिर्फ सबसे सही व काम के बिंदु रखो।',
      );
      if (question.trim().isNotEmpty) {
        buffer.writeln('\nसवाल: ${question.trim()}');
      }
    } else {
      buffer.writeln(
        'Combine these answers into one clear, accurate, concise final reply in the same language as the question. Remove duplicates and keep only the most helpful verified points.',
      );
      if (question.trim().isNotEmpty) {
        buffer.writeln('\nQuestion: ${question.trim()}');
      }
    }

    for (final bot in kAiBots) {
      final reply = replies[bot.id]?.trim() ?? '';
      if (reply.isEmpty) continue;
      final capped = reply.length > 2200
          ? '${reply.substring(0, 2200)}...'
          : reply;
      buffer.writeln('\n--- ${bot.name} ---\n$capped');
    }

    return buffer.toString().trim();
  }

  /// Builds a clean formatted text bundle for Copy Mix and Share Mix.
  static String buildCombinedMixText({
    required String question,
    required List<String> commonPoints,
    required Map<AiBotId, String> replies,
    required String commonTitle,
    required String questionLabel,
  }) {
    final buffer = StringBuffer();
    if (question.trim().isNotEmpty) {
      buffer.writeln('$questionLabel ${question.trim()}');
      buffer.writeln();
    }
    if (commonPoints.isNotEmpty) {
      buffer.writeln('★ $commonTitle');
      for (final point in commonPoints) {
        buffer.writeln('• $point');
      }
      buffer.writeln();
    }
    for (final bot in kAiBots) {
      final text = replies[bot.id]?.trim() ?? '';
      if (text.isEmpty) continue;
      buffer.writeln('[${bot.name}]');
      buffer.writeln(text);
      buffer.writeln();
    }
    return buffer.toString().trim();
  }

  static String _normalizeDisplayLine(String raw) {
    var line = raw.replaceAll(_citationRegex, '');
    line = line.replaceAll(_markdownDecorRegex, '');
    line = line.replaceFirst(_bulletPrefixRegex, '');
    line = line.replaceAll(_multiSpaceRegex, ' ').trim();
    if (_chromeLineRegex.hasMatch(line)) return '';
    return line;
  }

  static Set<String> _tokenize(String line) {
    final tokens = <String>{};
    for (final match in _tokenRegex.allMatches(line.toLowerCase())) {
      final word = match.group(0);
      if (word == null || word.length < 2) continue;
      if (_stopWords.contains(word)) continue;
      tokens.add(word);
    }
    return tokens;
  }

  static ({int shared, double jaccard}) _overlapSimilarity(
    Set<String> a,
    Set<String> b,
  ) {
    if (a.isEmpty || b.isEmpty) return (shared: 0, jaccard: 0.0);
    var shared = 0;
    for (final token in a) {
      if (b.contains(token)) shared++;
    }
    final union = a.length + b.length - shared;
    if (union == 0) return (shared: 0, jaccard: 0.0);
    return (shared: shared, jaccard: shared / union);
  }
}

class _CandidateLine {
  const _CandidateLine({
    required this.botId,
    required this.display,
    required this.tokens,
  });

  final AiBotId botId;
  final String display;
  final Set<String> tokens;
}

class _ScoredPoint {
  const _ScoredPoint({
    required this.text,
    required this.tokens,
    required this.botCount,
    required this.score,
  });

  final String text;
  final Set<String> tokens;
  final int botCount;
  final double score;
}
