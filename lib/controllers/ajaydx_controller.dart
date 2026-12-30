import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart' show AppLifecycleState;
import 'package:flutter_inappwebview/flutter_inappwebview.dart';

import '../i18n/app_strings.dart';
import '../models/ai_bot.dart';
import '../services/js_injector.dart';
import '../services/mix_engine.dart';
import '../services/storage_service.dart';

/// Abstraction over WebView operations so core dispatch, queue, and polling
/// logic can be unit-tested cleanly without platform channels.
abstract class BotWebBridge {
  Future<dynamic> evaluateJs(String script);
  Future<void> reload();
  Future<bool> canGoBack();
  Future<void> goBack();
  Future<String?> getCurrentUrl();
}

/// Production implementation backed by [InAppWebViewController].
class InAppWebViewBridge implements BotWebBridge {
  InAppWebViewBridge(this.controller);

  final InAppWebViewController controller;

  @override
  Future<dynamic> evaluateJs(String script) {
    return controller.evaluateJavascript(source: script);
  }

  @override
  Future<void> reload() => controller.reload();

  @override
  Future<bool> canGoBack() => controller.canGoBack();

  @override
  Future<void> goBack() => controller.goBack();

  @override
  Future<String?> getCurrentUrl() async {
    final uri = await controller.getUrl();
    return uri?.toString();
  }
}

/// Central controller using granular [ValueNotifier]s so WebView loads,
/// parallel broadcasts, and DOM polls never rebuild the entire Scaffold.
class AjaydxController {
  AjaydxController({
    required this.storage,
    this.enableStaggeredBoot = true,
    this.pollInterval = const Duration(milliseconds: 900),
    this.pollTimeout = const Duration(seconds: 45),
    this.stableChecksRequired = 3,
    this.submitDelay = const Duration(milliseconds: 220),
    this.flushSettleDelay = const Duration(milliseconds: 550),
    Future<void> Function(String text)? clipboardWriter,
    Future<void> Function()? cacheCleaner,
  }) : _clipboardWriter = clipboardWriter ?? _defaultClipboardWriter,
       _cacheCleaner = cacheCleaner ?? _defaultCacheCleaner {
    for (final bot in kAiBots) {
      botNotifiers[bot.id] = ValueNotifier<BotReplyState>(
        const BotReplyState(),
      );
    }
  }

  final StorageService storage;
  final bool enableStaggeredBoot;
  final Duration pollInterval;
  final Duration pollTimeout;
  final int stableChecksRequired;
  final Duration submitDelay;
  final Duration flushSettleDelay;
  final Future<void> Function(String text) _clipboardWriter;
  final Future<void> Function() _cacheCleaner;

  static Future<void> _defaultClipboardWriter(String text) async {
    try {
      await Clipboard.setData(ClipboardData(text: text));
    } catch (_) {}
  }

  static Future<void> _defaultCacheCleaner() async {
    try {
      await InAppWebViewController.clearAllCache(includeDiskFiles: true);
    } catch (_) {}
    try {
      await CookieManager.instance().deleteAllCookies();
    } catch (_) {}
  }

  // Granular reactive state
  final ValueNotifier<int> activeTab = ValueNotifier<int>(0); // 0 = Mix Reply
  final ValueNotifier<AppLanguage> language = ValueNotifier<AppLanguage>(
    AppLanguage.en,
  );
  final ValueNotifier<bool> autoSend = ValueNotifier<bool>(true);
  final ValueNotifier<SmartMixTarget> smartMixTarget =
      ValueNotifier<SmartMixTarget>(SmartMixTarget.auto);
  final ValueNotifier<String> lastPrompt = ValueNotifier<String>('');
  final ValueNotifier<List<PromptHistoryItem>> history =
      ValueNotifier<List<PromptHistoryItem>>(const <PromptHistoryItem>[]);
  final ValueNotifier<bool> isSending = ValueNotifier<bool>(false);
  final ValueNotifier<bool> isPolling = ValueNotifier<bool>(false);
  final ValueNotifier<Set<AiBotId>> mountedBots = ValueNotifier<Set<AiBotId>>(
    const <AiBotId>{},
  );
  final ValueNotifier<List<String>> commonPoints = ValueNotifier<List<String>>(
    const <String>[],
  );
  final Map<AiBotId, ValueNotifier<BotReplyState>> botNotifiers =
      <AiBotId, ValueNotifier<BotReplyState>>{};

  final Map<AiBotId, BotWebBridge> _bridges = <AiBotId, BotWebBridge>{};
  final Map<AiBotId, String> _pendingPrompts = <AiBotId, String>{};
  final Map<AiBotId, bool> _pendingAutoSend = <AiBotId, bool>{};
  final Map<AiBotId, int> _stableCounts = <AiBotId, int>{};
  final Map<AiBotId, String> _lastPolledText = <AiBotId, String>{};
  final List<Timer> _bootTimers = <Timer>[];

  Timer? _pollTimer;
  DateTime? _pollStartedAt;
  bool _pollWasActiveBeforePause = false;
  bool _isPollTickRunning = false;
  bool _disposed = false;
  String? _lastSentText;
  DateTime? _lastSentAt;

  AppStrings get strings => AppStrings.of(language.value);

  bool get isDisposed => _disposed;

  BotWebBridge? bridgeFor(AiBotId id) => _bridges[id];

  String? pendingPromptFor(AiBotId id) => _pendingPrompts[id];

  /// Loads preferences and history asynchronously after Frame 1, and schedules
  /// staggered WebView mounting at 250ms, 550ms, and 850ms.
  void bootstrapAfterFirstFrame() {
    if (_disposed) return;

    // Load preferences synchronously/fast from cached SharedPreferences.
    language.value = storage.loadLanguage();
    autoSend.value = storage.loadAutoSend();
    smartMixTarget.value = storage.loadSmartMixTarget();
    lastPrompt.value = storage.loadLastPrompt();

    // Load history asynchronously so Frame 1 renders with zero hitch.
    scheduleMicrotask(() {
      if (_disposed) return;
      history.value = storage.loadHistory();
    });

    if (!enableStaggeredBoot) return;

    const offsetsMs = <int>[250, 550, 850];
    for (var i = 0; i < kAiBots.length; i++) {
      final bot = kAiBots[i];
      final timer = Timer(Duration(milliseconds: offsetsMs[i]), () {
        if (_disposed) return;
        mountBot(bot.id);
      });
      _bootTimers.add(timer);
    }
  }

  void mountBot(AiBotId id) {
    if (_disposed) return;
    if (mountedBots.value.contains(id)) return;
    mountedBots.value = <AiBotId>{...mountedBots.value, id};
  }

  void selectTab(int tabIndex) {
    if (_disposed) return;
    if (tabIndex < 0 || tabIndex > kAiBots.length) return;
    activeTab.value = tabIndex;
    if (tabIndex > 0) {
      final bot = kAiBots[tabIndex - 1];
      mountBot(bot.id);
    }
  }

  Future<void> setLanguage(AppLanguage next) async {
    if (_disposed) return;
    language.value = next;
    await storage.saveLanguage(next);
  }

  Future<void> toggleAutoSend() async {
    if (_disposed) return;
    final next = !autoSend.value;
    autoSend.value = next;
    await storage.saveAutoSend(next);
  }

  Future<void> setAutoSend(bool enabled) async {
    if (_disposed) return;
    autoSend.value = enabled;
    await storage.saveAutoSend(enabled);
  }

  Future<void> setSmartMixTarget(SmartMixTarget target) async {
    if (_disposed) return;
    smartMixTarget.value = target;
    await storage.saveSmartMixTarget(target);
  }

  void attachBridge(AiBotId id, BotWebBridge bridge) {
    if (_disposed) return;
    _bridges[id] = bridge;
  }

  void onBotLoadStart(AiBotId id) {
    if (_disposed) return;
    _updateBot(
      id,
      (s) => s.copyWith(isLoading: true, progress: 0.08, hasLoadError: false),
    );
  }

  void onBotProgress(AiBotId id, double progress) {
    if (_disposed) return;
    _updateBot(id, (s) => s.copyWith(progress: progress.clamp(0.0, 1.0)));
  }

  void onBotLoadError(AiBotId id, String message) {
    if (_disposed) return;
    _updateBot(
      id,
      (s) => s.copyWith(
        isLoading: false,
        progress: 0.0,
        hasLoadError: true,
        isReady: false,
        status: s.text.isEmpty ? BotStatus.error : s.status,
        errorMessage: message,
      ),
    );
  }

  /// Marks bot ready and automatically flushes any queued pending prompt.
  Future<void> onBotLoadStop(AiBotId id) async {
    if (_disposed) return;
    _updateBot(
      id,
      (s) => s.copyWith(
        isLoading: false,
        progress: 1.0,
        isReady: true,
        hasLoadError: false,
      ),
    );

    if (_pendingPrompts.containsKey(id)) {
      await _flushPendingPrompt(id);
    }
  }

  /// Broadcasts prompt simultaneously to all 3 bots via [Future.wait].
  /// Returns a compact summary message key for Snackbar display.
  Future<({bool accepted, bool hadQueued, bool sentMode})> sendPrompt(
    String rawPrompt,
  ) async {
    final prompt = rawPrompt.trim();
    if (_disposed || prompt.isEmpty || isSending.value) {
      return (accepted: false, hadQueued: false, sentMode: autoSend.value);
    }

    // Prevent accidental double-tap duplicate sends within 600ms.
    final now = DateTime.now();
    if (_lastSentText == prompt &&
        _lastSentAt != null &&
        now.difference(_lastSentAt!) < const Duration(milliseconds: 600)) {
      return (accepted: false, hadQueued: false, sentMode: autoSend.value);
    }

    _lastSentText = prompt;
    _lastSentAt = now;
    final shouldAutoSend = autoSend.value;
    isSending.value = true;
    lastPrompt.value = prompt;

    // Copy universal backup & persist history once.
    unawaited(_clipboardWriter(prompt));
    final updatedHistory = await storage.addHistoryItem(history.value, prompt);
    if (!_disposed) {
      history.value = updatedHistory;
    }

    // Ensure all 3 bot slots are mounted so queued ones boot & auto-flush.
    var hadQueued = false;
    final dispatchFutures = <Future<void>>[];

    for (final bot in kAiBots) {
      mountBot(bot.id);
      final bridge = _bridges[bot.id];
      final state = botNotifiers[bot.id]!.value;

      if (bridge == null || !state.isReady || state.hasLoadError) {
        hadQueued = true;
        _pendingPrompts[bot.id] = prompt;
        _pendingAutoSend[bot.id] = shouldAutoSend;
        _updateBot(
          bot.id,
          (s) => s.copyWith(
            status: BotStatus.queued,
            text: '',
            errorMessage: '',
            updatedAtMs: DateTime.now().millisecondsSinceEpoch,
          ),
        );
      } else {
        dispatchFutures.add(
          _dispatchToBot(bot, bridge, prompt, shouldAutoSend: shouldAutoSend),
        );
      }
    }

    _recomputeCommonPoints();

    if (dispatchFutures.isNotEmpty) {
      await Future.wait(dispatchFutures);
    }

    if (!_disposed) {
      isSending.value = false;
      if (shouldAutoSend && dispatchFutures.isNotEmpty) {
        startPolling();
      }
    }

    return (accepted: true, hadQueued: hadQueued, sentMode: shouldAutoSend);
  }

  Future<void> _flushPendingPrompt(AiBotId id) async {
    final prompt = _pendingPrompts.remove(id);
    final shouldAutoSend = _pendingAutoSend.remove(id) ?? autoSend.value;
    if (prompt == null || prompt.trim().isEmpty) return;

    if (flushSettleDelay > Duration.zero) {
      await Future<void>.delayed(flushSettleDelay);
    }
    if (_disposed) return;

    final bridge = _bridges[id];
    if (bridge == null) {
      _pendingPrompts[id] = prompt;
      _pendingAutoSend[id] = shouldAutoSend;
      return;
    }

    final bot = botById(id);
    await _dispatchToBot(bot, bridge, prompt, shouldAutoSend: shouldAutoSend);
    if (!_disposed && shouldAutoSend) {
      startPolling();
    }
  }

  Future<void> _dispatchToBot(
    AiBot bot,
    BotWebBridge bridge,
    String prompt, {
    required bool shouldAutoSend,
  }) async {
    _updateBot(
      bot.id,
      (s) => s.copyWith(
        status: BotStatus.sending,
        text: '',
        errorMessage: '',
        updatedAtMs: DateTime.now().millisecondsSinceEpoch,
      ),
    );

    try {
      final fillRaw = await bridge.evaluateJs(
        JsInjector.buildFillScript(prompt),
      );
      if (!JsInjector.isFillSuccess(fillRaw)) {
        // Distinguish login/captcha walls from generic input selector changes.
        final inspectRaw = await bridge.evaluateJs(
          JsInjector.buildInspectAndExtractScript(bot.assistantSelectors),
        );
        final inspect = JsInjector.parseInspectResult(inspectRaw);
        _updateBot(
          bot.id,
          (s) => s.copyWith(
            status: inspect.state == 'login'
                ? BotStatus.loginNeeded
                : BotStatus.pasteManually,
            updatedAtMs: DateTime.now().millisecondsSinceEpoch,
          ),
        );
        return;
      }

      if (!shouldAutoSend) {
        _updateBot(
          bot.id,
          (s) => s.copyWith(
            status: BotStatus.done,
            text: '',
            updatedAtMs: DateTime.now().millisecondsSinceEpoch,
          ),
        );
        return;
      }

      if (submitDelay > Duration.zero) {
        await Future<void>.delayed(submitDelay);
      }
      if (_disposed) return;

      final submitRaw = await bridge.evaluateJs(
        JsInjector.buildSubmitScript(bot.submitSelectors),
      );
      if (JsInjector.isSubmitSuccess(submitRaw)) {
        _stableCounts[bot.id] = 0;
        _lastPolledText[bot.id] = '';
        _updateBot(
          bot.id,
          (s) => s.copyWith(
            status: BotStatus.generating,
            updatedAtMs: DateTime.now().millisecondsSinceEpoch,
          ),
        );
      } else {
        _updateBot(
          bot.id,
          (s) => s.copyWith(
            status: BotStatus.pasteManually,
            updatedAtMs: DateTime.now().millisecondsSinceEpoch,
          ),
        );
      }
    } catch (e) {
      if (kDebugMode) {
        debugPrint('AjayDX dispatch error on ${bot.name}: $e');
      }
      _updateBot(
        bot.id,
        (s) => s.copyWith(
          status: BotStatus.pasteManually,
          updatedAtMs: DateTime.now().millisecondsSinceEpoch,
        ),
      );
    }
  }

  /// Retries filling/sending the latest prompt into one specific bot.
  Future<void> retryBot(AiBotId id) async {
    if (_disposed) return;
    mountBot(id);
    final prompt = lastPrompt.value.trim();
    final bridge = _bridges[id];
    final state = botNotifiers[id]!.value;

    if (bridge == null || state.hasLoadError) {
      if (prompt.isNotEmpty) {
        _pendingPrompts[id] = prompt;
        _pendingAutoSend[id] = autoSend.value;
        _updateBot(id, (s) => s.copyWith(status: BotStatus.queued));
      }
      await bridge?.reload();
      return;
    }

    if (prompt.isEmpty) {
      await bridge.reload();
      return;
    }

    await _dispatchToBot(
      botById(id),
      bridge,
      prompt,
      shouldAutoSend: autoSend.value,
    );
    if (autoSend.value) {
      startPolling();
    }
  }

  /// Refreshes DOM extraction for all ready bots immediately and restarts polling.
  Future<void> refreshAllExtractions() async {
    if (_disposed) return;
    await Future.wait(
      kAiBots.map((bot) => _extractBotReply(bot, forceRefresh: true)),
    );
    _recomputeCommonPoints();
    startPolling();
  }

  Future<void> _extractBotReply(AiBot bot, {bool forceRefresh = false}) async {
    if (_disposed) return;
    final bridge = _bridges[bot.id];
    final state = botNotifiers[bot.id]!.value;
    if (bridge == null || !state.isReady || state.hasLoadError) return;

    if (!forceRefresh &&
        state.status != BotStatus.generating &&
        state.status != BotStatus.sending) {
      return;
    }

    try {
      final raw = await bridge.evaluateJs(
        JsInjector.buildInspectAndExtractScript(bot.assistantSelectors),
      );
      final parsed = JsInjector.parseInspectResult(raw);

      if (parsed.state == 'login') {
        _updateBot(
          bot.id,
          (s) => s.copyWith(
            status: BotStatus.loginNeeded,
            updatedAtMs: DateTime.now().millisecondsSinceEpoch,
          ),
        );
        return;
      }

      final cleaned = MixEngine.cleanExtractedText(parsed.text);
      if (cleaned.isEmpty) return;

      final previous = _lastPolledText[bot.id] ?? '';
      if (cleaned == previous) {
        final nextStable = (_stableCounts[bot.id] ?? 0) + 1;
        _stableCounts[bot.id] = nextStable;
        if (nextStable >= stableChecksRequired &&
            state.status != BotStatus.done) {
          _updateBot(
            bot.id,
            (s) => s.copyWith(
              status: BotStatus.done,
              text: cleaned,
              updatedAtMs: DateTime.now().millisecondsSinceEpoch,
            ),
          );
          _persistLatestRepliesToHistory();
        }
      } else {
        _lastPolledText[bot.id] = cleaned;
        _stableCounts[bot.id] = 0;
        _updateBot(
          bot.id,
          (s) => s.copyWith(
            status: forceRefresh ? BotStatus.done : BotStatus.generating,
            text: cleaned,
            updatedAtMs: DateTime.now().millisecondsSinceEpoch,
          ),
        );
      }
    } catch (e) {
      if (kDebugMode) {
        debugPrint('AjayDX extract error on ${bot.name}: $e');
      }
    }
  }

  /// Smart throttled 900ms polling with 3-check stability stop and 45s cap.
  void startPolling() {
    if (_disposed) return;
    _pollStartedAt = DateTime.now();
    _pollTimer?.cancel();
    isPolling.value = true;
    _pollTimer = Timer.periodic(pollInterval, (_) {
      unawaited(_runPollTick());
    });
  }

  void stopPolling() {
    _pollTimer?.cancel();
    _pollTimer = null;
    if (!_disposed && isPolling.value) {
      isPolling.value = false;
    }
  }

  Future<void> _runPollTick() async {
    if (_disposed || _isPollTickRunning) return;
    _isPollTickRunning = true;

    try {
      final started = _pollStartedAt;
      if (started != null &&
          DateTime.now().difference(started) >= pollTimeout) {
        // Finalize any bots that already produced text before stopping.
        for (final bot in kAiBots) {
          final s = botNotifiers[bot.id]!.value;
          if (s.status == BotStatus.generating && s.text.isNotEmpty) {
            _updateBot(bot.id, (cur) => cur.copyWith(status: BotStatus.done));
          }
        }
        _recomputeCommonPoints();
        _persistLatestRepliesToHistory();
        stopPolling();
        return;
      }

      final activeBots = kAiBots.where((bot) {
        final st = botNotifiers[bot.id]!.value.status;
        return st == BotStatus.generating || st == BotStatus.sending;
      }).toList();

      if (activeBots.isEmpty) {
        _recomputeCommonPoints();
        stopPolling();
        return;
      }

      await Future.wait(activeBots.map((bot) => _extractBotReply(bot)));
      _recomputeCommonPoints();

      final stillActive = kAiBots.any((bot) {
        final st = botNotifiers[bot.id]!.value.status;
        return st == BotStatus.generating || st == BotStatus.sending;
      });
      if (!stillActive) {
        stopPolling();
      }
    } finally {
      _isPollTickRunning = false;
    }
  }

  void handleAppLifecycle(AppLifecycleState state) {
    if (_disposed) return;
    switch (state) {
      case AppLifecycleState.paused:
      case AppLifecycleState.detached:
      case AppLifecycleState.hidden:
        _pollWasActiveBeforePause = isPolling.value;
        _pollTimer?.cancel();
        _pollTimer = null;
        isPolling.value = false;
      case AppLifecycleState.resumed:
        if (_pollWasActiveBeforePause) {
          _pollWasActiveBeforePause = false;
          startPolling();
        }
      case AppLifecycleState.inactive:
        break;
    }
  }

  /// Resolves the target bot for 1-tap Smart Mix and fires the synthesis prompt.
  Future<({bool sent, AiBot? targetBot, String prompt})>
  triggerSmartMix() async {
    final completed = completedReplies();
    if (completed.isEmpty) {
      return (sent: false, targetBot: null, prompt: '');
    }

    final mixPrompt = MixEngine.buildSmartMixPrompt(
      question: lastPrompt.value,
      replies: completed,
      isHindi: language.value == AppLanguage.hi,
    );

    unawaited(_clipboardWriter(mixPrompt));

    final target = _resolveSmartMixBot();
    if (target == null) {
      return (sent: false, targetBot: null, prompt: mixPrompt);
    }

    final bridge = _bridges[target.id];
    if (bridge == null) {
      return (sent: false, targetBot: null, prompt: mixPrompt);
    }

    await _dispatchToBot(target, bridge, mixPrompt, shouldAutoSend: true);
    selectTab(target.tabIndex);
    startPolling();
    return (sent: true, targetBot: target, prompt: mixPrompt);
  }

  AiBot? _resolveSmartMixBot() {
    final pref = smartMixTarget.value;
    final candidates = switch (pref) {
      SmartMixTarget.gemini => <AiBotId>[AiBotId.gemini],
      SmartMixTarget.chatgpt => <AiBotId>[AiBotId.chatgpt],
      SmartMixTarget.perplexity => <AiBotId>[AiBotId.perplexity],
      SmartMixTarget.auto => <AiBotId>[
        AiBotId.gemini,
        AiBotId.chatgpt,
        AiBotId.perplexity,
      ],
    };

    for (final id in candidates) {
      final state = botNotifiers[id]!.value;
      if (_bridges.containsKey(id) &&
          state.isReady &&
          !state.hasLoadError &&
          state.status != BotStatus.loginNeeded) {
        return botById(id);
      }
    }
    return null;
  }

  Map<AiBotId, String> completedReplies() {
    final map = <AiBotId, String>{};
    for (final bot in kAiBots) {
      final s = botNotifiers[bot.id]!.value;
      if (s.text.trim().isNotEmpty) {
        map[bot.id] = s.text.trim();
      }
    }
    return map;
  }

  String buildCombinedMixText() {
    return MixEngine.buildCombinedMixText(
      question: lastPrompt.value,
      commonPoints: commonPoints.value,
      replies: completedReplies(),
      commonTitle: strings.commonPointsTitle,
      questionLabel: strings.lastQuestionLabel,
    );
  }

  void _recomputeCommonPoints() {
    if (_disposed) return;
    final doneReplies = <AiBotId, String>{};
    for (final bot in kAiBots) {
      final s = botNotifiers[bot.id]!.value;
      if (s.status == BotStatus.done && s.text.trim().isNotEmpty) {
        doneReplies[bot.id] = s.text.trim();
      }
    }
    commonPoints.value = MixEngine.extractCommonPoints(doneReplies);
  }

  void _persistLatestRepliesToHistory() {
    if (_disposed) return;
    final currentPrompt = lastPrompt.value.trim();
    if (currentPrompt.isEmpty || history.value.isEmpty) return;
    final top = history.value.first;
    if (top.text != currentPrompt) return;
    final replies = completedReplies();
    if (replies.isEmpty) return;
    final updated = List<PromptHistoryItem>.from(history.value);
    updated[0] = top.copyWith(replies: replies);
    history.value = updated;
    unawaited(storage.saveHistory(updated));
  }

  Future<void> reloadAllBots() async {
    if (_disposed) return;
    stopPolling();
    for (final bot in kAiBots) {
      mountBot(bot.id);
      final bridge = _bridges[bot.id];
      if (bridge != null) {
        try {
          await bridge.reload();
        } catch (_) {}
      }
    }
  }

  Future<void> clearCacheAndCookies() async {
    if (_disposed) return;
    stopPolling();
    await _cacheCleaner();
    await reloadAllBots();
  }

  Future<void> deleteHistoryItem(String id) async {
    if (_disposed) return;
    history.value = await storage.deleteHistoryItem(history.value, id);
  }

  Future<void> clearHistory() async {
    if (_disposed) return;
    await storage.clearHistory();
    history.value = const <PromptHistoryItem>[];
  }

  Future<bool> handleBackForActiveTab() async {
    if (_disposed) return false;
    final tab = activeTab.value;
    if (tab > 0) {
      final bot = kAiBots[tab - 1];
      final bridge = _bridges[bot.id];
      if (bridge != null) {
        try {
          if (await bridge.canGoBack()) {
            await bridge.goBack();
            return true;
          }
        } catch (_) {}
      }
      selectTab(0);
      return true;
    }
    return false;
  }

  void _updateBot(AiBotId id, BotReplyState Function(BotReplyState) transform) {
    if (_disposed) return;
    final notifier = botNotifiers[id];
    if (notifier == null) return;
    notifier.value = transform(notifier.value);
  }

  void dispose() {
    if (_disposed) return;
    _disposed = true;
    stopPolling();
    for (final timer in _bootTimers) {
      timer.cancel();
    }
    _bootTimers.clear();
    _bridges.clear();
    _pendingPrompts.clear();
    _pendingAutoSend.clear();

    activeTab.dispose();
    language.dispose();
    autoSend.dispose();
    smartMixTarget.dispose();
    lastPrompt.dispose();
    history.dispose();
    isSending.dispose();
    isPolling.dispose();
    mountedBots.dispose();
    commonPoints.dispose();
    for (final notifier in botNotifiers.values) {
      notifier.dispose();
    }
  }
}
