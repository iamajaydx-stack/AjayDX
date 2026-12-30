import 'dart:async';

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:share_plus/share_plus.dart';
import 'package:speech_to_text/speech_to_text.dart';
import 'package:url_launcher/url_launcher.dart';

import '../controllers/ajaydx_controller.dart';
import '../i18n/app_strings.dart';
import '../models/ai_bot.dart';
import '../services/storage_service.dart';
import '../theme/app_theme.dart';
import '../widgets/ai_tab_bar.dart';
import '../widgets/ai_webview_pane.dart';
import '../widgets/history_drawer.dart';
import '../widgets/mix_reply_view.dart';
import '../widgets/neon_wordmark.dart';
import '../widgets/settings_sheet.dart';
import '../widgets/unified_composer.dart';

/// Main shell hosting exactly 4 instant-switch tabs inside one IndexedStack:
/// 0: Mix Reply (default landing screen)
/// 1: ChatGPT, 2: Gemini, 3: Perplexity (3 persistent WebViews).
class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key, required this.storage});

  final StorageService storage;

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> with WidgetsBindingObserver {
  final GlobalKey<ScaffoldState> _scaffoldKey = GlobalKey<ScaffoldState>();
  final TextEditingController _composerController = TextEditingController();
  final FocusNode _composerFocus = FocusNode();
  final ValueNotifier<bool> _isListening = ValueNotifier<bool>(false);

  late final AjaydxController _controller;
  final SpeechToText _speech = SpeechToText();
  bool _speechInitialized = false;
  String _speechBaseText = '';
  DateTime? _lastBackPress;

  AppStrings get _strings => _controller.strings;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _controller = AjaydxController(storage: widget.storage);

    // Paint Frame 1 immediately; hydrate history & stagger WebViews after.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      _controller.bootstrapAfterFirstFrame();
    });
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    _controller.handleAppLifecycle(state);
    if (state == AppLifecycleState.paused ||
        state == AppLifecycleState.detached) {
      if (_isListening.value) {
        unawaited(_stopListening());
      }
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    if (_isListening.value) {
      unawaited(_speech.stop());
    }
    _isListening.dispose();
    _composerController.dispose();
    _composerFocus.dispose();
    _controller.dispose();
    super.dispose();
  }

  void _showSnack(String message, {bool isError = false}) {
    if (!mounted) return;
    final messenger = ScaffoldMessenger.maybeOf(context);
    if (messenger == null) return;
    messenger.hideCurrentSnackBar();
    messenger.showSnackBar(
      SnackBar(
        duration: const Duration(milliseconds: 2200),
        content: Row(
          children: <Widget>[
            Icon(
              isError
                  ? Icons.error_outline_rounded
                  : Icons.check_circle_rounded,
              size: 16,
              color: isError ? AppColors.error : AppColors.chatgpt,
            ),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                message,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _copyText(String text, {String? customMessage}) async {
    final cleaned = text.trim();
    if (cleaned.isEmpty) {
      _showSnack(_strings.nothingToCopy, isError: true);
      return;
    }
    try {
      await Clipboard.setData(ClipboardData(text: cleaned));
      _showSnack(customMessage ?? _strings.copied);
    } catch (_) {}
  }

  Future<void> _shareText(String text) async {
    final cleaned = text.trim();
    if (cleaned.isEmpty) {
      _showSnack(_strings.nothingToShare, isError: true);
      return;
    }
    try {
      await SharePlus.instance.share(ShareParams(text: cleaned));
    } catch (_) {
      await _copyText(cleaned);
    }
  }

  Future<void> _copyMix() async {
    final combined = _controller.buildCombinedMixText();
    await _copyText(combined);
  }

  Future<void> _shareMix() async {
    final combined = _controller.buildCombinedMixText();
    await _shareText(combined);
  }

  Future<void> _refreshExtract() async {
    _showSnack(_strings.refreshingReplies);
    await _controller.refreshAllExtractions();
  }

  Future<void> _handleSmartMix() async {
    final completed = _controller.completedReplies();
    if (completed.isEmpty) {
      _showSnack(_strings.smartMixNeedsReply, isError: true);
      return;
    }
    final result = await _controller.triggerSmartMix();
    if (!mounted) return;
    if (result.sent && result.targetBot != null) {
      _showSnack(_strings.smartMixSent(result.targetBot!.name));
    } else if (result.prompt.isNotEmpty) {
      _showSnack(_strings.smartMixNoBotReady);
    }
  }

  Future<void> _openBotInBrowser(AiBot bot) async {
    var urlStr = bot.url;
    final bridge = _controller.bridgeFor(bot.id);
    if (bridge != null) {
      try {
        final current = await bridge.getCurrentUrl();
        if (current != null &&
            (current.startsWith('http://') || current.startsWith('https://'))) {
          urlStr = current;
        }
      } catch (_) {}
    }

    try {
      final uri = Uri.tryParse(urlStr);
      if (uri == null) {
        _showSnack(_strings.browserLaunchFailed, isError: true);
        return;
      }
      final launched = await launchUrl(
        uri,
        mode: LaunchMode.externalApplication,
      );
      if (!launched) {
        _showSnack(_strings.browserLaunchFailed, isError: true);
      }
    } catch (_) {
      _showSnack(_strings.browserLaunchFailed, isError: true);
    }
  }

  Future<void> _handleSend() async {
    final prompt = _composerController.text.trim();
    if (prompt.isEmpty) return;

    if (_isListening.value) {
      await _stopListening();
    }

    _composerFocus.unfocus();
    final result = await _controller.sendPrompt(prompt);
    if (!result.accepted) return;

    _composerController.clear();
    if (result.hadQueued) {
      _showSnack(_strings.queuedBotsNotice);
    } else if (result.sentMode) {
      _showSnack(_strings.sentToAllBots);
    } else {
      _showSnack(_strings.filledAllBots);
    }
  }

  Future<void> _handlePaste() async {
    try {
      final data = await Clipboard.getData(Clipboard.kTextPlain);
      final text = data?.text;
      if (text == null || text.isEmpty) {
        _showSnack(_strings.clipboardEmpty);
        return;
      }
      final current = _composerController.text;
      final combined = current.trim().isEmpty ? text : '$current\n$text';
      _composerController.value = TextEditingValue(
        text: combined,
        selection: TextSelection.collapsed(offset: combined.length),
      );
      _composerFocus.requestFocus();
    } catch (_) {
      _showSnack(_strings.clipboardEmpty);
    }
  }

  void _handleClearComposer() {
    _composerController.clear();
    _composerFocus.requestFocus();
  }

  Future<void> _toggleAutoSend() async {
    await _controller.toggleAutoSend();
    _showSnack(_strings.autoSendToggled(_controller.autoSend.value));
  }

  Future<void> _handleMicTap() async {
    if (_isListening.value) {
      await _stopListening();
      return;
    }
    await _startListening();
  }

  Future<void> _stopListening() async {
    try {
      await _speech.stop();
    } catch (_) {}
    if (mounted) {
      _isListening.value = false;
    }
  }

  Future<void> _startListening() async {
    try {
      final perm = await Permission.microphone.request();
      if (!perm.isGranted) {
        _showSnack(_strings.micPermissionDenied, isError: true);
        return;
      }
    } catch (_) {
      _showSnack(_strings.micPermissionDenied, isError: true);
      return;
    }

    try {
      if (!_speechInitialized) {
        _speechInitialized = await _speech.initialize(
          onStatus: (status) {
            if (!mounted) return;
            if (status == 'done' || status == 'notListening') {
              _isListening.value = false;
            }
          },
          onError: (_) {
            if (!mounted) return;
            _isListening.value = false;
            _showSnack(_strings.speechError, isError: true);
          },
        );
      }

      if (!_speechInitialized) {
        _showSnack(_strings.speechUnavailable, isError: true);
        return;
      }

      _speechBaseText = _composerController.text.trimRight();
      _isListening.value = true;

      await _speech.listen(
        listenOptions: SpeechListenOptions(
          localeId: _controller.language.value.speechLocale,
          partialResults: true,
          cancelOnError: true,
          listenMode: ListenMode.dictation,
        ),
        onResult: (result) {
          if (!mounted) return;
          final spoken = result.recognizedWords.trim();
          if (spoken.isEmpty) return;
          final combined = _speechBaseText.isEmpty
              ? spoken
              : '$_speechBaseText $spoken';
          _composerController.value = TextEditingValue(
            text: combined,
            selection: TextSelection.collapsed(offset: combined.length),
          );
        },
      );
    } catch (_) {
      if (mounted) {
        _isListening.value = false;
      }
      _showSnack(_strings.speechUnavailable, isError: true);
    }
  }

  void _selectPromptFromHistory(String text) {
    Navigator.of(context).pop();
    _composerController.value = TextEditingValue(
      text: text,
      selection: TextSelection.collapsed(offset: text.length),
    );
    _composerFocus.requestFocus();
    _showSnack(_strings.promptLoadedToBox);
  }

  Future<bool> _showConfirmDialog({
    required String title,
    required String body,
    required String confirmLabel,
  }) async {
    final result = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Row(
          children: <Widget>[
            const Icon(
              Icons.warning_amber_rounded,
              color: AppColors.error,
              size: 21,
            ),
            const SizedBox(width: 8),
            Expanded(child: Text(title)),
          ],
        ),
        content: Text(body),
        actions: <Widget>[
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: Text(
              _strings.cancel,
              style: const TextStyle(color: AppColors.textSecondary),
            ),
          ),
          FilledButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            style: FilledButton.styleFrom(
              backgroundColor: AppColors.error,
              foregroundColor: AppColors.textPrimary,
            ),
            child: Text(
              confirmLabel,
              style: const TextStyle(fontWeight: FontWeight.w700),
            ),
          ),
        ],
      ),
    );
    return result == true;
  }

  Future<void> _confirmClearHistory() async {
    final confirmed = await _showConfirmDialog(
      title: _strings.clearHistoryDialogTitle,
      body: _strings.clearHistoryDialogBody,
      confirmLabel: _strings.clearAll,
    );
    if (!confirmed || !mounted) return;
    await _controller.clearHistory();
    _showSnack(_strings.historyCleared);
  }

  Future<void> _confirmClearCache() async {
    final confirmed = await _showConfirmDialog(
      title: _strings.clearCacheDialogTitle,
      body: _strings.clearCacheDialogBody,
      confirmLabel: _strings.clearConfirm,
    );
    if (!confirmed || !mounted) return;
    await _controller.clearCacheAndCookies();
    _showSnack(_strings.cacheCleared);
  }

  Future<void> _openSettings() async {
    if (_isListening.value) {
      await _stopListening();
    }
    if (!mounted) return;
    await showSettingsSheet(
      context: context,
      controller: _controller,
      onReloadAll: () async {
        await _controller.reloadAllBots();
        _showSnack(_strings.allBotsReloaded);
      },
      onClearHistory: () => unawaited(_confirmClearHistory()),
      onClearCache: () => unawaited(_confirmClearCache()),
    );
  }

  Future<void> _handleBackNavigation() async {
    if (_scaffoldKey.currentState?.isDrawerOpen ?? false) {
      Navigator.of(context).pop();
      return;
    }

    final handledByTab = await _controller.handleBackForActiveTab();
    if (handledByTab) return;

    final now = DateTime.now();
    if (_lastBackPress == null ||
        now.difference(_lastBackPress!) > const Duration(seconds: 2)) {
      _lastBackPress = now;
      _showSnack(_strings.pressBackAgainToExit);
      return;
    }

    await SystemNavigator.pop();
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, result) {
        if (!didPop) {
          unawaited(_handleBackNavigation());
        }
      },
      child: ValueListenableBuilder<AppLanguage>(
        valueListenable: _controller.language,
        builder: (context, lang, _) {
          final strings = AppStrings.of(lang);

          return Scaffold(
            key: _scaffoldKey,
            backgroundColor: AppColors.bg,
            resizeToAvoidBottomInset: true,
            drawer: ValueListenableBuilder<List<PromptHistoryItem>>(
              valueListenable: _controller.history,
              builder: (context, items, _) {
                return HistoryDrawer(
                  items: items,
                  strings: strings,
                  onSelectPrompt: _selectPromptFromHistory,
                  onCopyPrompt: (text) => unawaited(
                    _copyText(text, customMessage: strings.promptCopied),
                  ),
                  onSharePrompt: (text) => unawaited(_shareText(text)),
                  onDeleteItem: (id) async {
                    await _controller.deleteHistoryItem(id);
                    _showSnack(strings.itemDeleted);
                  },
                  onClearAll: () => unawaited(_confirmClearHistory()),
                );
              },
            ),
            appBar: AppBar(
              automaticallyImplyLeading: false,
              backgroundColor: AppColors.surface,
              toolbarHeight: 48,
              titleSpacing: 12,
              title: const NeonWordmark(),
              actions: <Widget>[
                IconButton(
                  tooltip: strings.historyTooltip,
                  onPressed: () => _scaffoldKey.currentState?.openDrawer(),
                  visualDensity: VisualDensity.compact,
                  icon: const Icon(
                    Icons.history_rounded,
                    size: 21,
                    color: AppColors.textPrimary,
                  ),
                ),
                IconButton(
                  tooltip: strings.settingsTooltip,
                  onPressed: () => unawaited(_openSettings()),
                  visualDensity: VisualDensity.compact,
                  icon: const Icon(
                    Icons.settings_outlined,
                    size: 21,
                    color: AppColors.textPrimary,
                  ),
                ),
                const SizedBox(width: 4),
              ],
            ),
            body: Column(
              children: <Widget>[
                // Compact segmented 4-tab bar with live status dots
                AiTabBar(
                  activeTabNotifier: _controller.activeTab,
                  botNotifiers: _controller.botNotifiers,
                  strings: strings,
                  onSelectTab: _controller.selectTab,
                ),
                const Divider(height: 1, color: AppColors.border),

                // Single IndexedStack: Mix Reply (0) + 3 persistent WebViews (1..3)
                Expanded(
                  child: ValueListenableBuilder<int>(
                    valueListenable: _controller.activeTab,
                    builder: (context, activeTab, _) {
                      return ValueListenableBuilder<Set<AiBotId>>(
                        valueListenable: _controller.mountedBots,
                        builder: (context, mountedBots, _) {
                          return IndexedStack(
                            index: activeTab,
                            children: <Widget>[
                              MixReplyView(
                                controller: _controller,
                                strings: strings,
                                onCopyText: (t) => unawaited(_copyText(t)),
                                onShareText: (t) => unawaited(_shareText(t)),
                                onCopyMix: () => unawaited(_copyMix()),
                                onShareMix: () => unawaited(_shareMix()),
                                onRefreshExtract: () =>
                                    unawaited(_refreshExtract()),
                                onSmartMix: () => unawaited(_handleSmartMix()),
                                onOpenBotTab: (bot) =>
                                    _controller.selectTab(bot.tabIndex),
                                onRetryBot: (bot) =>
                                    unawaited(_controller.retryBot(bot.id)),
                                onCopyPrompt: () => unawaited(
                                  _copyText(
                                    _controller.lastPrompt.value,
                                    customMessage: strings.promptCopied,
                                  ),
                                ),
                              ),
                              for (final bot in kAiBots)
                                mountedBots.contains(bot.id)
                                    ? AiWebViewPane(
                                        key: ValueKey<String>(
                                          'bot_webview_${bot.id.key}',
                                        ),
                                        bot: bot,
                                        controller: _controller,
                                        strings: strings,
                                        onOpenInBrowser: () =>
                                            unawaited(_openBotInBrowser(bot)),
                                      )
                                    : const ColoredBox(color: AppColors.bg),
                            ],
                          );
                        },
                      );
                    },
                  ),
                ),

                // Shared bottom prompt composer across all 4 tabs
                UnifiedComposer(
                  controller: _composerController,
                  focusNode: _composerFocus,
                  strings: strings,
                  autoSendNotifier: _controller.autoSend,
                  isListeningNotifier: _isListening,
                  isSendingNotifier: _controller.isSending,
                  onToggleAutoSend: () => unawaited(_toggleAutoSend()),
                  onPasteTap: () => unawaited(_handlePaste()),
                  onClearTap: _handleClearComposer,
                  onMicTap: () => unawaited(_handleMicTap()),
                  onSendTap: () => unawaited(_handleSend()),
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}
