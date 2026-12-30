import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../i18n/app_strings.dart';
import '../models/ai_bot.dart';

/// Defensive local persistence backed by SharedPreferences.
/// Gracefully handles corrupted JSON and legacy 6-bot entries.
class StorageService {
  StorageService(this._prefs);

  static const String _keyLanguage = 'ajaydx_language';
  static const String _keyAutoSend = 'ajaydx_auto_send';
  static const String _keySmartMixTarget = 'ajaydx_smart_mix_target';
  static const String _keyLastPrompt = 'ajaydx_last_prompt';
  static const String _keyHistory = 'ajaydx_history_v1';
  static const int _maxHistoryItems = 100;

  final SharedPreferences _prefs;

  static Future<StorageService> create() async {
    final prefs = await SharedPreferences.getInstance();
    return StorageService(prefs);
  }

  AppLanguage loadLanguage() {
    try {
      return AppLanguage.fromCode(_prefs.getString(_keyLanguage));
    } catch (_) {
      return AppLanguage.en;
    }
  }

  Future<void> saveLanguage(AppLanguage lang) async {
    try {
      await _prefs.setString(_keyLanguage, lang.code);
    } catch (_) {}
  }

  bool loadAutoSend() {
    try {
      return _prefs.getBool(_keyAutoSend) ?? true;
    } catch (_) {
      return true;
    }
  }

  Future<void> saveAutoSend(bool enabled) async {
    try {
      await _prefs.setBool(_keyAutoSend, enabled);
    } catch (_) {}
  }

  SmartMixTarget loadSmartMixTarget() {
    try {
      return SmartMixTarget.fromKey(_prefs.getString(_keySmartMixTarget));
    } catch (_) {
      return SmartMixTarget.auto;
    }
  }

  Future<void> saveSmartMixTarget(SmartMixTarget target) async {
    try {
      await _prefs.setString(_keySmartMixTarget, target.key);
    } catch (_) {}
  }

  String loadLastPrompt() {
    try {
      return _prefs.getString(_keyLastPrompt) ?? '';
    } catch (_) {
      return '';
    }
  }

  Future<void> saveLastPrompt(String prompt) async {
    try {
      await _prefs.setString(_keyLastPrompt, prompt);
    } catch (_) {}
  }

  List<PromptHistoryItem> loadHistory() {
    try {
      final raw = _prefs.getString(_keyHistory);
      if (raw == null || raw.isEmpty) return <PromptHistoryItem>[];
      final decoded = jsonDecode(raw);
      if (decoded is! List) return <PromptHistoryItem>[];
      final items = <PromptHistoryItem>[];
      for (final entry in decoded) {
        final item = PromptHistoryItem.fromJson(entry);
        if (item != null) items.add(item);
      }
      return items.length > _maxHistoryItems
          ? items.sublist(0, _maxHistoryItems)
          : items;
    } catch (_) {
      return <PromptHistoryItem>[];
    }
  }

  Future<void> saveHistory(List<PromptHistoryItem> items) async {
    try {
      final trimmed = items.length > _maxHistoryItems
          ? items.sublist(0, _maxHistoryItems)
          : items;
      final encoded = jsonEncode(trimmed.map((e) => e.toJson()).toList());
      await _prefs.setString(_keyHistory, encoded);
    } catch (_) {}
  }

  Future<List<PromptHistoryItem>> addHistoryItem(
    List<PromptHistoryItem> current,
    String text, {
    Map<AiBotId, String> replies = const <AiBotId, String>{},
  }) async {
    final cleaned = text.trim();
    if (cleaned.isEmpty) return current;
    final nowMs = DateTime.now().millisecondsSinceEpoch;
    final updated = List<PromptHistoryItem>.from(current)
      ..removeWhere((item) => item.text == cleaned)
      ..insert(
        0,
        PromptHistoryItem(
          id: '${nowMs}_${cleaned.hashCode}',
          text: cleaned,
          timestampMs: nowMs,
          replies: replies,
        ),
      );
    final capped = updated.length > _maxHistoryItems
        ? updated.sublist(0, _maxHistoryItems)
        : updated;
    await saveHistory(capped);
    await saveLastPrompt(cleaned);
    return capped;
  }

  Future<List<PromptHistoryItem>> deleteHistoryItem(
    List<PromptHistoryItem> current,
    String id,
  ) async {
    final updated = current.where((item) => item.id != id).toList();
    await saveHistory(updated);
    return updated;
  }

  Future<void> clearHistory() async {
    try {
      await _prefs.remove(_keyHistory);
    } catch (_) {}
  }
}
