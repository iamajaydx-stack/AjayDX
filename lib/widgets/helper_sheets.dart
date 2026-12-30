import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../i18n/app_strings.dart';
import '../theme/app_theme.dart';

/// Concise Login Help dialog for embedded Google Sign-In blocks.
Future<void> showLoginHelpDialog({
  required BuildContext context,
  required AppStrings strings,
  required bool isDesktopMode,
  required VoidCallback onOpenInBrowser,
  required VoidCallback onToggleDesktopMode,
}) {
  return showDialog<void>(
    context: context,
    builder: (dialogContext) => AlertDialog(
      title: Row(
        children: <Widget>[
          const Icon(
            Icons.shield_outlined,
            color: AppColors.brightCyan,
            size: 22,
          ),
          const SizedBox(width: 8),
          Expanded(child: Text(strings.loginHelpTitle)),
        ],
      ),
      content: Text(strings.loginHelpBody),
      actionsOverflowButtonSpacing: 6,
      actions: <Widget>[
        TextButton.icon(
          onPressed: () {
            Navigator.of(dialogContext).pop();
            onToggleDesktopMode();
          },
          icon: Icon(
            isDesktopMode
                ? Icons.smartphone_rounded
                : Icons.desktop_windows_rounded,
            size: 17,
            color: AppColors.cyberPurple,
          ),
          label: Text(
            isDesktopMode ? strings.mobileMode : strings.desktopMode,
            style: const TextStyle(color: AppColors.cyberPurple),
          ),
        ),
        TextButton.icon(
          onPressed: () {
            Navigator.of(dialogContext).pop();
            onOpenInBrowser();
          },
          icon: const Icon(
            Icons.open_in_new_rounded,
            size: 17,
            color: AppColors.electricBlue,
          ),
          label: Text(
            strings.openInBrowser,
            style: const TextStyle(color: AppColors.electricBlue),
          ),
        ),
        FilledButton(
          onPressed: () => Navigator.of(dialogContext).pop(),
          style: FilledButton.styleFrom(
            backgroundColor: AppColors.electricBlue,
            foregroundColor: AppColors.bg,
          ),
          child: Text(
            strings.gotIt,
            style: const TextStyle(fontWeight: FontWeight.w700),
          ),
        ),
      ],
    ),
  );
}

/// Confirmation dialog before permanently deleting all prompt history.
Future<bool> showClearHistoryDialog({
  required BuildContext context,
  required AppStrings strings,
}) async {
  final result = await showDialog<bool>(
    context: context,
    builder: (dialogContext) => AlertDialog(
      title: Row(
        children: <Widget>[
          const Icon(
            Icons.warning_amber_rounded,
            color: AppColors.error,
            size: 22,
          ),
          const SizedBox(width: 8),
          Expanded(child: Text(strings.clearHistoryDialogTitle)),
        ],
      ),
      content: Text(strings.clearHistoryDialogBody),
      actions: <Widget>[
        TextButton(
          onPressed: () => Navigator.of(dialogContext).pop(false),
          child: Text(
            strings.cancel,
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
            strings.clearAll,
            style: const TextStyle(fontWeight: FontWeight.w700),
          ),
        ),
      ],
    ),
  );
  return result == true;
}

/// Clean bottom sheet fallback when a reply cannot be auto-extracted.
Future<void> showReplyFallbackSheet({
  required BuildContext context,
  required AppStrings strings,
  required String initialText,
  required ValueChanged<String> onCopy,
  required ValueChanged<String> onShare,
}) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    builder: (sheetContext) => _ReplyFallbackContent(
      strings: strings,
      initialText: initialText,
      onCopy: onCopy,
      onShare: onShare,
    ),
  );
}

class _ReplyFallbackContent extends StatefulWidget {
  const _ReplyFallbackContent({
    required this.strings,
    required this.initialText,
    required this.onCopy,
    required this.onShare,
  });

  final AppStrings strings;
  final String initialText;
  final ValueChanged<String> onCopy;
  final ValueChanged<String> onShare;

  @override
  State<_ReplyFallbackContent> createState() => _ReplyFallbackContentState();
}

class _ReplyFallbackContentState extends State<_ReplyFallbackContent> {
  late final TextEditingController _controller;

  @override
  void initState() {
    super.initState();
    _controller = TextEditingController(text: widget.initialText);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _pasteClipboard() async {
    try {
      final data = await Clipboard.getData(Clipboard.kTextPlain);
      final text = data?.text;
      if (text != null && text.isNotEmpty && mounted) {
        setState(() {
          _controller.text = text;
          _controller.selection = TextSelection.collapsed(offset: text.length);
        });
      }
    } catch (_) {}
  }

  @override
  Widget build(BuildContext context) {
    final bottomInset = MediaQuery.viewInsetsOf(context).bottom;
    final strings = widget.strings;

    return Padding(
      padding: EdgeInsets.fromLTRB(16, 12, 16, 16 + bottomInset),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          Center(
            child: Container(
              width: 38,
              height: 4,
              decoration: BoxDecoration(
                color: AppColors.border,
                borderRadius: BorderRadius.circular(4),
              ),
            ),
          ),
          const SizedBox(height: 14),
          Row(
            children: <Widget>[
              const Icon(
                Icons.content_copy_rounded,
                color: AppColors.brightCyan,
                size: 20,
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  strings.replySheetTitle,
                  style: const TextStyle(
                    color: AppColors.textPrimary,
                    fontSize: 16.5,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              TextButton.icon(
                onPressed: _pasteClipboard,
                icon: const Icon(
                  Icons.content_paste_rounded,
                  size: 16,
                  color: AppColors.electricBlue,
                ),
                label: Text(
                  strings.pasteFromClipboard,
                  style: const TextStyle(
                    color: AppColors.electricBlue,
                    fontSize: 12.5,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 4),
          Text(
            strings.replySheetSubtitle,
            style: const TextStyle(
              color: AppColors.textSecondary,
              fontSize: 12.5,
              height: 1.4,
            ),
          ),
          const SizedBox(height: 12),
          Container(
            decoration: BoxDecoration(
              color: AppColors.bg,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: AppColors.border),
            ),
            child: TextField(
              controller: _controller,
              minLines: 4,
              maxLines: 7,
              style: const TextStyle(
                color: AppColors.textPrimary,
                fontSize: 13.5,
                height: 1.4,
              ),
              cursorColor: AppColors.brightCyan,
              decoration: InputDecoration(
                border: InputBorder.none,
                hintText: strings.replySheetHint,
                hintStyle: const TextStyle(
                  color: AppColors.textSecondary,
                  fontSize: 13,
                ),
                contentPadding: const EdgeInsets.all(12),
              ),
            ),
          ),
          const SizedBox(height: 14),
          Row(
            children: <Widget>[
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: () {
                    final text = _controller.text.trim();
                    if (text.isEmpty) return;
                    Navigator.of(context).pop();
                    widget.onCopy(text);
                  },
                  icon: const Icon(
                    Icons.content_copy_rounded,
                    size: 17,
                    color: AppColors.brightCyan,
                  ),
                  label: Text(
                    strings.copy,
                    style: const TextStyle(
                      color: AppColors.textPrimary,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  style: OutlinedButton.styleFrom(
                    side: BorderSide(
                      color: AppColors.brightCyan.withValues(alpha: 0.45),
                    ),
                    padding: const EdgeInsets.symmetric(vertical: 12),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: FilledButton.icon(
                  onPressed: () {
                    final text = _controller.text.trim();
                    if (text.isEmpty) return;
                    Navigator.of(context).pop();
                    widget.onShare(text);
                  },
                  icon: const Icon(Icons.share_rounded, size: 17),
                  label: Text(
                    strings.share,
                    style: const TextStyle(fontWeight: FontWeight.w700),
                  ),
                  style: FilledButton.styleFrom(
                    backgroundColor: AppColors.electricBlue,
                    foregroundColor: AppColors.bg,
                    padding: const EdgeInsets.symmetric(vertical: 12),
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
    );
  }
}
