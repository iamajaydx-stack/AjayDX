import 'dart:async';

import 'package:flutter/services.dart';
import 'package:flutter_inappwebview/flutter_inappwebview.dart';
import 'package:material_ui/material_ui.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:share_plus/share_plus.dart';
import 'package:speech_to_text/speech_to_text.dart';
import 'package:url_launcher/url_launcher.dart';

import '../i18n/app_strings.dart';
import '../models/ai_service.dart';
import '../services/js_injector.dart';
import '../services/storage_service.dart';
import '../theme/app_theme.dart';
import '../widgets/ai_tab_bar.dart';
import '../widgets/ai_webview_pane.dart';
import '../widgets/helper_sheets.dart';
import '../widgets/history_drawer.dart';
import '../widgets/neon_wordmark.dart';
import '../widgets/quick_action_bar.dart';
import '../widgets/unified_composer.dart';

enum _OverflowAction {
  reload,
  toggleAutoSend,
  openInBrowser,
  toggleDesktopMode,
  clearCache,
  loginHelp,
}

class HomeScreen extends StatefulWidget {
  const HomeScreen({
    super.key,
    required this.storage,
    required this.initialLanguage,
    required this.initialAutoSend,
    required this.initialDesktopMode,
    required this.initialLastPrompt,
    required this.initialHistory,
  });

  final StorageService storage;
  final AppLanguage initialLanguage;
  final bool initialAutoSend;
  final bool initialDesktopMode;
  final String initialLastPrompt;
  final List<PromptHistoryItem> initialHistory;

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  final GlobalKey<ScaffoldState> _scaffoldKey = GlobalKey<ScaffoldState>();
  final TextEditingController _composerController = TextEditingController();
  final FocusNode _composerFocus = FocusNode();

  final SpeechToText _speech = SpeechToText();
  bool _speechInitialized = false;
  bool _isListening = false;
  String _speechBaseText = '';

  late AppLanguage _language;
  late bool _autoSendEnabled;
  late bool _desktopMode;
  late String _lastPrompt;
  late List<PromptHistoryItem> _history;

  // Lazy-loading WebView state: only ChatGPT (index 0) mounts on cold start.
  int _activeIndex = 0;
  final Set<int> _mountedIndices = <int>{0};
  final Map<String, InAppWebViewController> _controllers =
      <String, InAppWebViewController>{};
  final Map<String, String> _pendingPrompts = <String, String>{};
  final Map<String, AiDispatchStatus> _tabStatuses =
      <String, AiDispatchStatus>{};

  bool _isSending = false;
  DateTime? _lastBackPress;

  AppStrings get _strings => AppStrings.of(_language);
  AiService get _activeService => kAiServices[_activeIndex];

  @override
  void initState() {
    super.initState();
    _language = widget.initialLanguage;
    _autoSendEnabled = widget.initialAutoSend;
    _desktopMode = widget.initialDesktopMode;
    _lastPrompt = widget.initialLastPrompt;
    _history = List<PromptHistoryItem>.from(widget.initialHistory);
  }

  @override
  void dispose() {
    _composerController.dispose();
    _composerFocus.dispose();
    if (_isListening) {
      unawaited(_speech.stop());
    }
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
              isError ? Icons.error_outline_rounded : Icons.check_circle_rounded,
              size: 17,
              color: isError ? AppColors.error : AppColors.brightCyan,
            ),
            const SizedBox(width: 9),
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

  void _selectTab(int index) {
    if (index < 0 || index >= kAiServices.length) return;
    setState(() {
      _activeIndex = index;
      _mountedIndices.add(index);
    });
    final service = kAiServices[index];
    if (_controllers.containsKey(service.id) &&
        _pendingPrompts.containsKey(service.id)) {
      unawaited(_flushPendingPrompt(service));
    }
  }

  void _prevTab() {
    final prev = (_activeIndex - 1 + kAiServices.length) % kAiServices.length;
    _selectTab(prev);
  }

  void _nextTab() {
    final next = (_activeIndex + 1) % kAiServices.length;
    _selectTab(next);
  }

  Future<void> _toggleLanguage() async {
    if (_isListening) {
      await _stopListening();
    }
    final next = _language == AppLanguage.en ? AppLanguage.hi : AppLanguage.en;
    setState(() {
      _language = next;
    });
    await widget.storage.saveLanguage(next);
  }

  Future<void> _toggleAutoSend() async {
    final next = !_autoSendEnabled;
    setState(() {
      _autoSendEnabled = next;
    });
    await widget.storage.saveAutoSend(next);
    _showSnack(_strings.autoSendToggled(next));
  }

  Future<void> _toggleDesktopMode() async {
    final next = !_desktopMode;
    setState(() {
      _desktopMode = next;
    });
    await widget.storage.saveDesktopMode(next);
    _showSnack(_strings.desktopModeToggled(next));
  }

  Future<void> _reloadCurrentAi() async {
    final controller = _controllers[_activeService.id];
    if (controller == null) return;
    try {
      await controller.reload();
    } catch (_) {}
  }

  Future<void> _clearCurrentCache() async {
    try {
      await InAppWebViewController.clearAllCache(includeDiskFiles: true);
    } catch (_) {}
    await _reloadCurrentAi();
    _showSnack(_strings.cacheCleared);
  }

  Future<void> _openCurrentInBrowser() async {
    String urlStr = _activeService.url;
    final controller = _controllers[_activeService.id];
    if (controller != null) {
      try {
        final current = await controller.getUrl();
        if (current != null &&
            (current.scheme == 'http' || current.scheme == 'https')) {
          urlStr = current.toString();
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

  void _openLoginHelp() {
    unawaited(
      showLoginHelpDialog(
        context: context,
        strings: _strings,
        isDesktopMode: _desktopMode,
        onOpenInBrowser: () => unawaited(_openCurrentInBrowser()),
        onToggleDesktopMode: () => unawaited(_toggleDesktopMode()),
      ),
    );
  }

  void _handleOverflowAction(_OverflowAction action) {
    switch (action) {
      case _OverflowAction.reload:
        unawaited(_reloadCurrentAi());
      case _OverflowAction.toggleAutoSend:
        unawaited(_toggleAutoSend());
      case _OverflowAction.openInBrowser:
        unawaited(_openCurrentInBrowser());
      case _OverflowAction.toggleDesktopMode:
        unawaited(_toggleDesktopMode());
      case _OverflowAction.clearCache:
        unawaited(_clearCurrentCache());
      case _OverflowAction.loginHelp:
        _openLoginHelp();
    }
  }

  Future<String> _normalizeEvalResult(dynamic raw) async {
    if (raw == null) return '';
    return raw.toString().replaceAll('"', '').trim().toLowerCase();
  }

  Future<AiDispatchStatus> _injectPromptIntoService(
    AiService service,
    String prompt, {
    required bool allowAutoSend,
  }) async {
    final controller = _controllers[service.id];
    if (controller == null) return AiDispatchStatus.queued;

    try {
      final rawFill = await controller.evaluateJavascript(
        source: JsInjector.buildFillScript(prompt),
      );
      final fillStatus = await _normalizeEvalResult(rawFill);
      if (fillStatus != 'filled') {
        return AiDispatchStatus.copied;
      }

      if (allowAutoSend) {
        await Future<void>.delayed(const Duration(milliseconds: 350));
        if (!mounted) return AiDispatchStatus.filled;
        final activeCtrl = _controllers[service.id];
        if (activeCtrl == null) return AiDispatchStatus.filled;
        final rawSend = await activeCtrl.evaluateJavascript(
          source: JsInjector.buildAutoSendScript(service.submitSelectors),
        );
        final sendStatus = await _normalizeEvalResult(rawSend);
        if (sendStatus == 'sent') {
          return AiDispatchStatus.sent;
        }
      }

      return AiDispatchStatus.filled;
    } catch (_) {
      return AiDispatchStatus.copied;
    }
  }

  Future<void> _flushPendingPrompt(AiService service) async {
    final queued = _pendingPrompts.remove(service.id);
    if (queued == null || queued.trim().isEmpty) return;

    // Give SPAs a brief moment to hydrate their chat input after onLoadStop.
    await Future<void>.delayed(const Duration(milliseconds: 650));
    if (!mounted) return;
    if (!_controllers.containsKey(service.id)) {
      _pendingPrompts[service.id] = queued;
      return;
    }

    final status = await _injectPromptIntoService(
      service,
      queued,
      allowAutoSend: _autoSendEnabled,
    );
    if (!mounted) return;
    setState(() {
      _tabStatuses[service.id] = status;
    });
    if (status == AiDispatchStatus.filled || status == AiDispatchStatus.sent) {
      _showSnack(_strings.promptLoaded(service.name));
    }
  }

  Future<void> _handleSend() async {
    final prompt = _composerController.text.trim();
    if (prompt.isEmpty || _isSending) return;

    if (_isListening) {
      await _stopListening();
    }

    _composerFocus.unfocus();
    setState(() {
      _isSending = true;
      _lastPrompt = prompt;
    });

    // Clear composer immediately for snappy UX.
    _composerController.clear();

    // 1. Copy to clipboard immediately as a universal backup.
    try {
      await Clipboard.setData(ClipboardData(text: prompt));
    } catch (_) {}

    // 2. Save to local history JSON storage safely.
    final updatedHistory = await widget.storage.addHistoryItem(_history, prompt);
    if (mounted) {
      setState(() {
        _history = updatedHistory;
      });
    }

    // 3. Dispatch to all 6 AIs (inject loaded ones, queue unmounted ones).
    int sentCount = 0;
    int filledCount = 0;
    int queuedCount = 0;

    final nextStatuses = Map<String, AiDispatchStatus>.from(_tabStatuses);
    final futures = <Future<void>>[];

    for (var i = 0; i < kAiServices.length; i++) {
      final service = kAiServices[i];
      final isMounted = _mountedIndices.contains(i);
      final hasController = _controllers.containsKey(service.id);

      if (isMounted && hasController) {
        futures.add(() async {
          final status = await _injectPromptIntoService(
            service,
            prompt,
            allowAutoSend: _autoSendEnabled,
          );
          nextStatuses[service.id] = status;
          if (status == AiDispatchStatus.sent) {
            sentCount++;
          } else if (status == AiDispatchStatus.filled) {
            filledCount++;
          }
        }());
      } else {
        _pendingPrompts[service.id] = prompt;
        nextStatuses[service.id] = AiDispatchStatus.queued;
        queuedCount++;
      }
    }

    await Future.wait(futures);
    if (!mounted) return;
    setState(() {
      _tabStatuses
        ..clear()
        ..addAll(nextStatuses);
      _isSending = false;
    });

    if (sentCount > 0) {
      _showSnack(_strings.sentAndCopied);
    } else if (filledCount > 0) {
      _showSnack(_strings.filledAndCopied);
    } else if (queuedCount > 0) {
      _showSnack(_strings.queuedAndCopied);
    } else {
      _showSnack(_strings.rePasteCopiedOnly);
    }
  }

  Future<({String source, String text})> _extractActiveReply() async {
    final controller = _controllers[_activeService.id];
    if (controller == null) return (source: 'none', text: '');
    try {
      final raw = await controller.evaluateJavascript(
        source: JsInjector.buildExtractReplyScript(
          _activeService.assistantSelectors,
        ),
      );
      return JsInjector.parseExtractResult(raw);
    } catch (_) {
      return (source: 'none', text: '');
    }
  }

  Future<void> _copyText(String text, {String? customMessage}) async {
    try {
      await Clipboard.setData(ClipboardData(text: text));
      _showSnack(customMessage ?? _strings.replyCopied);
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

  Future<void> _handleCopyReply() async {
    final extracted = await _extractActiveReply();
    if (!mounted) return;
    if (extracted.text.isNotEmpty) {
      final msg = extracted.source == 'selection'
          ? _strings.selectionCopied
          : _strings.replyCopied;
      await _copyText(extracted.text, customMessage: msg);
      return;
    }

    await showReplyFallbackSheet(
      context: context,
      strings: _strings,
      initialText: '',
      onCopy: (text) => unawaited(_copyText(text)),
      onShare: (text) => unawaited(_shareText(text)),
    );
  }

  Future<void> _handleShare() async {
    final extracted = await _extractActiveReply();
    if (!mounted) return;
    if (extracted.text.isNotEmpty) {
      await _shareText(extracted.text);
      return;
    }

    final composerText = _composerController.text.trim();
    if (composerText.isNotEmpty) {
      await _shareText(composerText);
      return;
    }

    if (_lastPrompt.trim().isNotEmpty) {
      await _shareText(_lastPrompt);
      return;
    }

    await showReplyFallbackSheet(
      context: context,
      strings: _strings,
      initialText: '',
      onCopy: (text) => unawaited(_copyText(text)),
      onShare: (text) => unawaited(_shareText(text)),
    );
  }

  Future<void> _handleRePaste() async {
    final prompt = _lastPrompt.trim().isNotEmpty
        ? _lastPrompt.trim()
        : _composerController.text.trim();
    if (prompt.isEmpty) {
      _showSnack(_strings.noLastPrompt);
      return;
    }

    try {
      await Clipboard.setData(ClipboardData(text: prompt));
    } catch (_) {}

    final service = _activeService;
    if (!_controllers.containsKey(service.id)) {
      _pendingPrompts[service.id] = prompt;
      setState(() {
        _tabStatuses[service.id] = AiDispatchStatus.queued;
      });
      _showSnack(_strings.rePasteCopiedOnly);
      return;
    }

    final status = await _injectPromptIntoService(
      service,
      prompt,
      allowAutoSend: false,
    );
    if (!mounted) return;
    setState(() {
      _tabStatuses[service.id] = status;
    });
    if (status == AiDispatchStatus.filled) {
      _showSnack(_strings.rePasteFilled);
    } else {
      _showSnack(_strings.rePasteCopiedOnly);
    }
  }

  Future<void> _handleMicTap() async {
    if (_isListening) {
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
      setState(() {
        _isListening = false;
      });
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
              setState(() => _isListening = false);
            }
          },
          onError: (error) {
            if (!mounted) return;
            setState(() => _isListening = false);
            _showSnack(_strings.speechError, isError: true);
          },
        );
      }

      if (!_speechInitialized) {
        _showSnack(_strings.speechUnavailable, isError: true);
        return;
      }

      _speechBaseText = _composerController.text.trimRight();
      setState(() => _isListening = true);

      await _speech.listen(
        listenOptions: SpeechListenOptions(
          localeId: _language.speechLocale,
          partialResults: true,
          cancelOnError: true,
          listenMode: ListenMode.dictation,
        ),
        onResult: (result) {
          if (!mounted) return;
          final spoken = result.recognizedWords.trim();
          if (spoken.isEmpty) return;
          final combined =
              _speechBaseText.isEmpty ? spoken : '$_speechBaseText $spoken';
          _composerController.value = TextEditingValue(
            text: combined,
            selection: TextSelection.collapsed(offset: combined.length),
          );
        },
      );
    } catch (_) {
      if (mounted) {
        setState(() => _isListening = false);
      }
      _showSnack(_strings.speechUnavailable, isError: true);
    }
  }

  void _loadPromptFromHistory(String text) {
    Navigator.of(context).pop();
    _composerController.value = TextEditingValue(
      text: text,
      selection: TextSelection.collapsed(offset: text.length),
    );
    _composerFocus.requestFocus();
    _showSnack(_strings.promptLoadedToBox);
  }

  Future<void> _deleteHistoryItem(String id) async {
    final updated = await widget.storage.deleteHistoryItem(_history, id);
    if (!mounted) return;
    setState(() {
      _history = updated;
    });
    _showSnack(_strings.itemDeleted);
  }

  Future<void> _confirmClearHistory() async {
    final confirmed = await showClearHistoryDialog(
      context: context,
      strings: _strings,
    );
    if (!confirmed || !mounted) return;
    await widget.storage.clearHistory();
    if (!mounted) return;
    setState(() {
      _history = <PromptHistoryItem>[];
    });
    _showSnack(_strings.historyCleared);
  }

  Future<void> _handleBackNavigation() async {
    // 1. Close Drawer first if open.
    if (_scaffoldKey.currentState?.isDrawerOpen ?? false) {
      Navigator.of(context).pop();
      return;
    }

    // 2. Navigate back inside the active WebView if history exists.
    final controller = _controllers[_activeService.id];
    if (controller != null) {
      try {
        final canGoBack = await controller.canGoBack();
        if (canGoBack) {
          await controller.goBack();
          return;
        }
      } catch (_) {}
    }

    // 3. Quick double-tap to exit.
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
    final strings = _strings;

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, result) {
        if (!didPop) {
          unawaited(_handleBackNavigation());
        }
      },
      child: Scaffold(
        key: _scaffoldKey,
        backgroundColor: AppColors.bg,
        resizeToAvoidBottomInset: true,
        drawer: HistoryDrawer(
          items: _history,
          strings: strings,
          onSelectPrompt: _loadPromptFromHistory,
          onDeleteItem: (id) => unawaited(_deleteHistoryItem(id)),
          onClearAll: () => unawaited(_confirmClearHistory()),
        ),
        appBar: AppBar(
          automaticallyImplyLeading: false,
          backgroundColor: AppColors.surface,
          toolbarHeight: 54,
          titleSpacing: 14,
          title: const NeonWordmark(),
          bottom: const PreferredSize(
            preferredSize: Size.fromHeight(1),
            child: Divider(height: 1, color: AppColors.border),
          ),
          actions: <Widget>[
            LanguageTogglePill(
              isHindi: _language == AppLanguage.hi,
              onToggle: () => unawaited(_toggleLanguage()),
            ),
            const SizedBox(width: 4),
            IconButton(
              tooltip: strings.historyTooltip,
              onPressed: () => _scaffoldKey.currentState?.openDrawer(),
              icon: const Icon(
                Icons.history_rounded,
                size: 22,
                color: AppColors.textPrimary,
              ),
            ),
            PopupMenuButton<_OverflowAction>(
              tooltip: strings.menuTooltip,
              icon: const Icon(
                Icons.more_vert_rounded,
                size: 22,
                color: AppColors.textPrimary,
              ),
              onSelected: _handleOverflowAction,
              itemBuilder: (context) => <PopupMenuEntry<_OverflowAction>>[
                PopupMenuItem<_OverflowAction>(
                  value: _OverflowAction.reload,
                  child: _MenuRow(
                    icon: Icons.refresh_rounded,
                    label: strings.reloadCurrentAi,
                    color: AppColors.brightCyan,
                  ),
                ),
                PopupMenuItem<_OverflowAction>(
                  value: _OverflowAction.toggleAutoSend,
                  child: _MenuRow(
                    icon: _autoSendEnabled
                        ? Icons.bolt_rounded
                        : Icons.edit_note_rounded,
                    label: _autoSendEnabled
                        ? strings.autoSendLabel
                        : strings.autoFillLabel,
                    color: _autoSendEnabled
                        ? AppColors.statusSent
                        : AppColors.electricBlue,
                    trailingText: _autoSendEnabled ? strings.on : strings.off,
                  ),
                ),
                const PopupMenuDivider(height: 8),
                PopupMenuItem<_OverflowAction>(
                  value: _OverflowAction.openInBrowser,
                  child: _MenuRow(
                    icon: Icons.open_in_new_rounded,
                    label: strings.openInBrowser,
                    color: AppColors.electricBlue,
                  ),
                ),
                PopupMenuItem<_OverflowAction>(
                  value: _OverflowAction.toggleDesktopMode,
                  child: _MenuRow(
                    icon: _desktopMode
                        ? Icons.desktop_windows_rounded
                        : Icons.smartphone_rounded,
                    label: _desktopMode
                        ? strings.desktopMode
                        : strings.mobileMode,
                    color: AppColors.cyberPurple,
                    trailingText: _desktopMode ? strings.on : strings.off,
                  ),
                ),
                PopupMenuItem<_OverflowAction>(
                  value: _OverflowAction.clearCache,
                  child: _MenuRow(
                    icon: Icons.cleaning_services_rounded,
                    label: strings.clearCurrentCache,
                    color: AppColors.statusQueued,
                  ),
                ),
                const PopupMenuDivider(height: 8),
                PopupMenuItem<_OverflowAction>(
                  value: _OverflowAction.loginHelp,
                  child: _MenuRow(
                    icon: Icons.help_outline_rounded,
                    label: strings.loginHelp,
                    color: AppColors.hotPink,
                  ),
                ),
              ],
            ),
            const SizedBox(width: 2),
          ],
        ),
        body: Column(
          children: <Widget>[
            // Compact scrollable AI pill tab bar
            AiTabBar(
              services: kAiServices,
              activeIndex: _activeIndex,
              mountedIndices: _mountedIndices,
              statuses: _tabStatuses,
              strings: strings,
              onTabSelected: _selectTab,
            ),

            // Full-height lazy-loaded IndexedStack (no PageView gesture conflicts)
            Expanded(
              child: IndexedStack(
                index: _activeIndex,
                children: List<Widget>.generate(kAiServices.length, (index) {
                  if (!_mountedIndices.contains(index)) {
                    return const ColoredBox(color: AppColors.bg);
                  }
                  final service = kAiServices[index];
                  return AiWebViewPane(
                    key: ValueKey<String>('webview_${service.id}'),
                    service: service,
                    strings: strings,
                    desktopMode: _desktopMode,
                    onControllerReady: (controller) {
                      _controllers[service.id] = controller;
                    },
                    onPageLoaded: (loadedService) {
                      unawaited(_flushPendingPrompt(loadedService));
                    },
                    onOpenInBrowser: () => unawaited(_openCurrentInBrowser()),
                  );
                }),
              ),
            ),

            // Slim pinned quick-action bar
            QuickActionBar(
              strings: strings,
              onPrev: _prevTab,
              onNext: _nextTab,
              onCopyReply: () => unawaited(_handleCopyReply()),
              onShare: () => unawaited(_handleShare()),
              onRePaste: () => unawaited(_handleRePaste()),
            ),

            // Sticky bottom unified composer
            UnifiedComposer(
              controller: _composerController,
              focusNode: _composerFocus,
              strings: strings,
              isListening: _isListening,
              isSending: _isSending,
              onMicTap: () => unawaited(_handleMicTap()),
              onSendTap: () => unawaited(_handleSend()),
            ),
          ],
        ),
      ),
    );
  }
}

class _MenuRow extends StatelessWidget {
  const _MenuRow({
    required this.icon,
    required this.label,
    required this.color,
    this.trailingText,
  });

  final IconData icon;
  final String label;
  final Color color;
  final String? trailingText;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: <Widget>[
        Icon(icon, size: 19, color: color),
        const SizedBox(width: 11),
        Expanded(
          child: Text(
            label,
            style: const TextStyle(
              color: AppColors.textPrimary,
              fontSize: 13.5,
              fontWeight: FontWeight.w500,
            ),
          ),
        ),
        if (trailingText != null) ...<Widget>[
          const SizedBox(width: 8),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
            decoration: BoxDecoration(
              color: color.withValues(alpha: 0.16),
              borderRadius: BorderRadius.circular(6),
              border: Border.all(color: color.withValues(alpha: 0.4)),
            ),
            child: Text(
              trailingText!,
              style: TextStyle(
                color: color,
                fontSize: 10,
                fontWeight: FontWeight.w800,
              ),
            ),
          ),
        ],
      ],
    );
  }
}
