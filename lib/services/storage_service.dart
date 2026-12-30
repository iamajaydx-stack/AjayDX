import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../i18n/app_strings.dart';
import '../models/ai_service.dart';

/// Defensive local persistence layer backed by SharedPreferences.
/// Never throws on corrupted JSON or storage errors.
class StorageService {
  StorageService(this._prefs);

  static const String _keyLanguage = 'ajaydx_language';
  static const String _keyAutoSend = 'ajaydx_auto_send';
  static const String _keyDesktopMode = 'ajaydx_desktop_mode';
  static const String _keyLastPrompt = 'ajaydx_last_prompt';
  static const String _keyHistory = 'ajaydx_history_v1';
  static const int _maxHistoryItems = 120;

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
      return _prefs.getBool(_keyAutoSend) ?? false;
    } catch (_) {
      return false;
    }
  }

  Future<void> saveAutoSend(bool enabled) async {
    try {
      await _prefs.setBool(_keyAutoSend, enabled);
    } catch (_) {}
  }

  bool loadDesktopMode() {
    try {
      return _prefs.getBool(_keyDesktopMode) ?? false;
    } catch (_) {
      return false;
    }
  }

  Future<void> saveDesktopMode(bool enabled) async {
    try {
      await _prefs.setBool(_keyDesktopMode, enabled);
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
      return items;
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
    String text,
  ) async {
    final cleaned = text.trim();
    if (cleaned.isEmpty) return current;
    final nowMs = DateTime.now().millisecondsSinceEpoch;
    final updated = List<PromptHistoryItem>.from(current);
    // Avoid back-to-back exact duplicate spam while keeping timestamp fresh.
    updated.removeWhere((item) => item.text == cleaned);
    updated.insert(
      0,
      PromptHistoryItem(
        id: '${nowMs}_${cleaned.hashCode}',
        text: cleaned,
        timestampMs: nowMs,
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
