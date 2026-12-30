import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter_inappwebview/flutter_inappwebview.dart';
import 'package:material_ui/material_ui.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:url_launcher/url_launcher.dart';

import '../controllers/ajaydx_controller.dart';
import '../i18n/app_strings.dart';
import '../models/ai_bot.dart';
import '../theme/app_theme.dart';

/// Persistent high-speed WebView pane wrapped in RepaintBoundary.
/// Avoids blur shadows and disables zoom chrome for smooth mobile scrolling.
class AiWebViewPane extends StatefulWidget {
  const AiWebViewPane({
    super.key,
    required this.bot,
    required this.controller,
    required this.strings,
    required this.onOpenInBrowser,
  });

  final AiBot bot;
  final AjaydxController controller;
  final AppStrings strings;
  final VoidCallback onOpenInBrowser;

  @override
  State<AiWebViewPane> createState() => _AiWebViewPaneState();
}

class _AiWebViewPaneState extends State<AiWebViewPane> {
  InAppWebViewController? _webController;

  InAppWebViewSettings _buildSettings() {
    return InAppWebViewSettings(
      javaScriptEnabled: true,
      cacheEnabled: true,
      cacheMode: CacheMode.LOAD_DEFAULT,
      domStorageEnabled: true,
      databaseEnabled: true,
      hardwareAcceleration: true,
      transparentBackground: false,
      supportZoom: false,
      builtInZoomControls: false,
      displayZoomControls: false,
      mediaPlaybackRequiresUserGesture: true,
      allowsInlineMediaPlayback: true,
      disableDefaultErrorPage: true,
      isInspectable: kDebugMode,
      thirdPartyCookiesEnabled: true,
      supportMultipleWindows: false,
      javaScriptCanOpenWindowsAutomatically: true,
      useShouldOverrideUrlLoading: true,
      mixedContentMode: MixedContentMode.MIXED_CONTENT_COMPATIBILITY_MODE,
    );
  }

  Future<void> _retry() async {
    final webCtrl = _webController;
    widget.controller.onBotLoadStart(widget.bot.id);
    if (webCtrl == null) return;
    try {
      final currentUrl = await webCtrl.getUrl();
      if (currentUrl == null || currentUrl.toString().startsWith('about:')) {
        await webCtrl.loadUrl(
          urlRequest: URLRequest(url: WebUri(widget.bot.url)),
        );
      } else {
        await webCtrl.reload();
      }
    } catch (_) {
      try {
        await webCtrl.loadUrl(
          urlRequest: URLRequest(url: WebUri(widget.bot.url)),
        );
      } catch (_) {}
    }
  }

  Future<NavigationActionPolicy> _handleUrlOverride(
    NavigationAction navigationAction,
  ) async {
    final uri = navigationAction.request.url;
    if (uri == null) return NavigationActionPolicy.ALLOW;
    final scheme = uri.scheme.toLowerCase();
    if (scheme == 'http' ||
        scheme == 'https' ||
        scheme == 'about' ||
        scheme == 'blob' ||
        scheme == 'data' ||
        scheme == 'javascript') {
      return NavigationActionPolicy.ALLOW;
    }

    try {
      final parsed = Uri.tryParse(uri.toString());
      if (parsed != null && await canLaunchUrl(parsed)) {
        await launchUrl(parsed, mode: LaunchMode.externalApplication);
      }
    } catch (_) {}
    return NavigationActionPolicy.CANCEL;
  }

  Future<PermissionResponse> _handlePermissionRequest(
    PermissionRequest request,
  ) async {
    final needsMic = request.resources.contains(
      PermissionResourceType.MICROPHONE,
    );
    if (!needsMic) {
      return PermissionResponse(
        resources: request.resources,
        action: PermissionResponseAction.DENY,
      );
    }
    try {
      final status = await Permission.microphone.request();
      return PermissionResponse(
        resources: request.resources,
        action: status.isGranted
            ? PermissionResponseAction.GRANT
            : PermissionResponseAction.DENY,
      );
    } catch (_) {
      return PermissionResponse(
        resources: request.resources,
        action: PermissionResponseAction.DENY,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final stateNotifier = widget.controller.botNotifiers[widget.bot.id]!;

    return RepaintBoundary(
      child: ColoredBox(
        color: AppColors.bg,
        child: Stack(
          children: <Widget>[
            InAppWebView(
              initialUrlRequest: URLRequest(url: WebUri(widget.bot.url)),
              initialSettings: _buildSettings(),
              onWebViewCreated: (webController) {
                _webController = webController;
                widget.controller.attachBridge(
                  widget.bot.id,
                  InAppWebViewBridge(webController),
                );
              },
              onLoadStart: (controller, url) {
                widget.controller.onBotLoadStart(widget.bot.id);
              },
              onProgressChanged: (controller, progress) {
                widget.controller.onBotProgress(
                  widget.bot.id,
                  progress / 100.0,
                );
              },
              onLoadStop: (controller, url) {
                unawaited(widget.controller.onBotLoadStop(widget.bot.id));
              },
              onReceivedError: (controller, request, error) {
                final isMainFrame = request.isForMainFrame ?? false;
                if (!isMainFrame) return;
                if (error.type == WebResourceErrorType.CANCELLED) return;
                widget.controller.onBotLoadError(
                  widget.bot.id,
                  error.description,
                );
              },
              shouldOverrideUrlLoading: (controller, navigationAction) {
                return _handleUrlOverride(navigationAction);
              },
              onPermissionRequest: (controller, request) {
                return _handlePermissionRequest(request);
              },
            ),

            // Crisp 2px neon progress bar (zero blur shadows)
            Positioned(
              top: 0,
              left: 0,
              right: 0,
              child: ValueListenableBuilder<BotReplyState>(
                valueListenable: stateNotifier,
                builder: (context, state, _) {
                  if (!state.isLoading ||
                      state.hasLoadError ||
                      state.progress >= 1.0) {
                    return const SizedBox.shrink();
                  }
                  return Container(
                    height: 2,
                    color: AppColors.surface,
                    alignment: Alignment.centerLeft,
                    child: FractionallySizedBox(
                      widthFactor: state.progress.clamp(0.05, 1.0),
                      child: DecoratedBox(
                        decoration: BoxDecoration(
                          gradient: widget.bot.gradient,
                        ),
                        child: const SizedBox.expand(),
                      ),
                    ),
                  );
                },
              ),
            ),

            // Matte dark offline error card
            ValueListenableBuilder<BotReplyState>(
              valueListenable: stateNotifier,
              builder: (context, state, _) {
                if (!state.hasLoadError) return const SizedBox.shrink();
                return Positioned.fill(
                  child: _OfflineErrorCard(
                    bot: widget.bot,
                    strings: widget.strings,
                    onRetry: () => unawaited(_retry()),
                    onOpenInBrowser: widget.onOpenInBrowser,
                  ),
                );
              },
            ),
          ],
        ),
      ),
    );
  }
}

class _OfflineErrorCard extends StatelessWidget {
  const _OfflineErrorCard({
    required this.bot,
    required this.strings,
    required this.onRetry,
    required this.onOpenInBrowser,
  });

  final AiBot bot;
  final AppStrings strings;
  final VoidCallback onRetry;
  final VoidCallback onOpenInBrowser;

  @override
  Widget build(BuildContext context) {
    return ColoredBox(
      color: AppColors.bg,
      child: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: Container(
            constraints: const BoxConstraints(maxWidth: 330),
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              color: AppColors.surface,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(
                color: bot.accentColor.withValues(alpha: 0.45),
                width: 1,
              ),
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: <Widget>[
                Container(
                  width: 48,
                  height: 48,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: AppColors.input,
                    border: Border.all(
                      color: AppColors.error.withValues(alpha: 0.6),
                      width: 1,
                    ),
                  ),
                  child: const Icon(
                    Icons.wifi_off_rounded,
                    color: AppColors.error,
                    size: 23,
                  ),
                ),
                const SizedBox(height: 12),
                Text(
                  strings.offlineTitle(bot.name),
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    color: AppColors.textPrimary,
                    fontSize: 15.5,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  strings.offlineMessage,
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    color: AppColors.textSecondary,
                    fontSize: 12.5,
                    height: 1.4,
                  ),
                ),
                const SizedBox(height: 16),
                Row(
                  children: <Widget>[
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: onOpenInBrowser,
                        icon: Icon(
                          Icons.open_in_new_rounded,
                          size: 15,
                          color: bot.accentColor,
                        ),
                        label: Text(
                          strings.openInBrowser,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            color: AppColors.textPrimary,
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        style: OutlinedButton.styleFrom(
                          side: const BorderSide(color: AppColors.border),
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 10,
                          ),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(11),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: FilledButton.icon(
                        onPressed: onRetry,
                        icon: const Icon(Icons.refresh_rounded, size: 16),
                        label: Text(
                          strings.retry,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontSize: 12.5,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        style: FilledButton.styleFrom(
                          backgroundColor: AppColors.geminiBlue,
                          foregroundColor: AppColors.bg,
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 10,
                          ),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(11),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
