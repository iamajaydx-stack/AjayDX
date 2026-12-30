import 'dart:async';

import 'package:flutter_inappwebview/flutter_inappwebview.dart';
import 'package:material_ui/material_ui.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:url_launcher/url_launcher.dart';

import '../i18n/app_strings.dart';
import '../models/ai_service.dart';
import '../theme/app_theme.dart';

/// Standard desktop Chrome UA used when Desktop Mode is enabled.
const String kDesktopUserAgent =
    'Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 '
    '(KHTML, like Gecko) Chrome/131.0.0.0 Safari/537.36';

/// Single AI WebView pane with neon linear progress bar and Matte Dark
/// offline/error card with Retry and Open in Browser actions.
class AiWebViewPane extends StatefulWidget {
  const AiWebViewPane({
    super.key,
    required this.service,
    required this.strings,
    required this.desktopMode,
    required this.onControllerReady,
    required this.onPageLoaded,
    required this.onOpenInBrowser,
  });

  final AiService service;
  final AppStrings strings;
  final bool desktopMode;
  final ValueChanged<InAppWebViewController> onControllerReady;
  final ValueChanged<AiService> onPageLoaded;
  final VoidCallback onOpenInBrowser;

  @override
  State<AiWebViewPane> createState() => _AiWebViewPaneState();
}

class _AiWebViewPaneState extends State<AiWebViewPane> {
  InAppWebViewController? _controller;
  double _progress = 0.0;
  bool _hasError = false;
  bool _receivedErrorOnCurrentLoad = false;

  InAppWebViewSettings _buildSettings({required bool desktopMode}) {
    return InAppWebViewSettings(
      javaScriptEnabled: true,
      domStorageEnabled: true,
      databaseEnabled: true,
      cacheEnabled: true,
      thirdPartyCookiesEnabled: true,
      hardwareAcceleration: true,
      supportMultipleWindows: false,
      javaScriptCanOpenWindowsAutomatically: true,
      useShouldOverrideUrlLoading: true,
      mediaPlaybackRequiresUserGesture: false,
      allowsInlineMediaPlayback: true,
      preferredContentMode: desktopMode
          ? UserPreferredContentMode.DESKTOP
          : UserPreferredContentMode.MOBILE,
      userAgent: desktopMode ? kDesktopUserAgent : '',
      mixedContentMode: MixedContentMode.MIXED_CONTENT_COMPATIBILITY_MODE,
      supportZoom: true,
      builtInZoomControls: true,
      displayZoomControls: false,
      transparentBackground: false,
      safeBrowsingEnabled: true,
    );
  }

  @override
  void didUpdateWidget(covariant AiWebViewPane oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.desktopMode != widget.desktopMode && _controller != null) {
      unawaited(_applyDesktopMode(widget.desktopMode));
    }
  }

  Future<void> _applyDesktopMode(bool desktopMode) async {
    final controller = _controller;
    if (controller == null) return;
    try {
      await controller.setSettings(
        settings: _buildSettings(desktopMode: desktopMode),
      );
      await controller.reload();
    } catch (_) {}
  }

  Future<void> _retry() async {
    if (!mounted) return;
    setState(() {
      _hasError = false;
      _receivedErrorOnCurrentLoad = false;
      _progress = 0.08;
    });
    final controller = _controller;
    if (controller == null) return;
    try {
      final currentUrl = await controller.getUrl();
      if (currentUrl == null || currentUrl.toString().startsWith('about:')) {
        await controller.loadUrl(
          urlRequest: URLRequest(url: WebUri(widget.service.url)),
        );
      } else {
        await controller.reload();
      }
    } catch (_) {
      try {
        await controller.loadUrl(
          urlRequest: URLRequest(url: WebUri(widget.service.url)),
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

    // Handle external schemes (mailto, tel, sms, etc.) without crashing WebView.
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
    final needsMic = request.resources.contains(PermissionResourceType.MICROPHONE);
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
    return ColoredBox(
      color: AppColors.bg,
      child: Stack(
        children: <Widget>[
          InAppWebView(
            initialUrlRequest: URLRequest(url: WebUri(widget.service.url)),
            initialSettings: _buildSettings(desktopMode: widget.desktopMode),
            onWebViewCreated: (controller) {
              _controller = controller;
              widget.onControllerReady(controller);
            },
            onLoadStart: (controller, url) {
              if (!mounted) return;
              setState(() {
                _receivedErrorOnCurrentLoad = false;
                if (_hasError) _hasError = false;
                _progress = 0.1;
              });
            },
            onProgressChanged: (controller, progress) {
              if (!mounted) return;
              setState(() {
                _progress = (progress / 100.0).clamp(0.0, 1.0);
              });
            },
            onLoadStop: (controller, url) {
              if (!mounted) return;
              setState(() {
                _progress = 1.0;
                if (!_receivedErrorOnCurrentLoad) {
                  _hasError = false;
                }
              });
              if (!_receivedErrorOnCurrentLoad) {
                widget.onPageLoaded(widget.service);
              }
            },
            onReceivedError: (controller, request, error) {
              final isMainFrame = request.isForMainFrame ?? false;
              if (!isMainFrame) return;
              if (error.type == WebResourceErrorType.CANCELLED) return;
              if (!mounted) return;
              setState(() {
                _receivedErrorOnCurrentLoad = true;
                _hasError = true;
                _progress = 0.0;
              });
            },
            shouldOverrideUrlLoading: (controller, navigationAction) {
              return _handleUrlOverride(navigationAction);
            },
            onPermissionRequest: (controller, request) {
              return _handlePermissionRequest(request);
            },
          ),

          // Thin neon linear loading progress bar
          if (_progress > 0.0 && _progress < 1.0 && !_hasError)
            Positioned(
              top: 0,
              left: 0,
              right: 0,
              child: _NeonProgressBar(
                progress: _progress,
                gradient: widget.service.gradient,
              ),
            ),

          // Matte Dark offline/error card
          if (_hasError)
            Positioned.fill(
              child: _OfflineErrorCard(
                service: widget.service,
                strings: widget.strings,
                onRetry: _retry,
                onOpenInBrowser: widget.onOpenInBrowser,
              ),
            ),
        ],
      ),
    );
  }
}

class _NeonProgressBar extends StatelessWidget {
  const _NeonProgressBar({
    required this.progress,
    required this.gradient,
  });

  final double progress;
  final LinearGradient gradient;

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 2.5,
      color: AppColors.bg.withValues(alpha: 0.7),
      alignment: Alignment.centerLeft,
      child: FractionallySizedBox(
        widthFactor: progress.clamp(0.05, 1.0),
        child: Container(
          decoration: BoxDecoration(
            gradient: gradient,
            boxShadow: const <BoxShadow>[
              BoxShadow(
                color: Color(0x9900A3FF),
                blurRadius: 6,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _OfflineErrorCard extends StatelessWidget {
  const _OfflineErrorCard({
    required this.service,
    required this.strings,
    required this.onRetry,
    required this.onOpenInBrowser,
  });

  final AiService service;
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
            constraints: const BoxConstraints(maxWidth: 340),
            padding: const EdgeInsets.all(22),
            decoration: BoxDecoration(
              color: AppColors.surface,
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: AppColors.border, width: 1),
              boxShadow: <BoxShadow>[
                BoxShadow(
                  color: service.accentStart.withValues(alpha: 0.12),
                  blurRadius: 24,
                  spreadRadius: 0,
                ),
              ],
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: <Widget>[
                Container(
                  width: 52,
                  height: 52,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: AppColors.bg,
                    border: Border.all(
                      color: AppColors.error.withValues(alpha: 0.55),
                    ),
                  ),
                  child: const Icon(
                    Icons.wifi_off_rounded,
                    color: AppColors.error,
                    size: 25,
                  ),
                ),
                const SizedBox(height: 14),
                Text(
                  strings.offlineTitle(service.name),
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    color: AppColors.textPrimary,
                    fontSize: 16.5,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  strings.offlineMessage,
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    color: AppColors.textSecondary,
                    fontSize: 13,
                    height: 1.45,
                  ),
                ),
                const SizedBox(height: 18),
                Row(
                  children: <Widget>[
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: onOpenInBrowser,
                        icon: const Icon(
                          Icons.open_in_new_rounded,
                          size: 16,
                          color: AppColors.electricBlue,
                        ),
                        label: Text(
                          strings.openInBrowser,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            color: AppColors.textPrimary,
                            fontSize: 12.5,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        style: OutlinedButton.styleFrom(
                          side: const BorderSide(color: AppColors.border),
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 11,
                          ),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: FilledButton.icon(
                        onPressed: onRetry,
                        icon: const Icon(Icons.refresh_rounded, size: 17),
                        label: Text(
                          strings.retry,
                          style: const TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        style: FilledButton.styleFrom(
                          backgroundColor: AppColors.electricBlue,
                          foregroundColor: AppColors.bg,
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 11,
                          ),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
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
