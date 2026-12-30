import 'package:material_ui/material_ui.dart';

import '../i18n/app_strings.dart';
import '../theme/app_theme.dart';

/// Shared bottom prompt composer wrapped in RepaintBoundary.
/// Includes auto-expanding input, Voice Typing mic, quick Paste/Clear,
/// compact Auto-Send / Auto-Fill toggle pill, and neon Send button.
class UnifiedComposer extends StatefulWidget {
  const UnifiedComposer({
    super.key,
    required this.controller,
    required this.focusNode,
    required this.strings,
    required this.autoSendNotifier,
    required this.isListeningNotifier,
    required this.isSendingNotifier,
    required this.onToggleAutoSend,
    required this.onPasteTap,
    required this.onClearTap,
    required this.onMicTap,
    required this.onSendTap,
  });

  final TextEditingController controller;
  final FocusNode focusNode;
  final AppStrings strings;
  final ValueNotifier<bool> autoSendNotifier;
  final ValueNotifier<bool> isListeningNotifier;
  final ValueNotifier<bool> isSendingNotifier;
  final VoidCallback onToggleAutoSend;
  final VoidCallback onPasteTap;
  final VoidCallback onClearTap;
  final VoidCallback onMicTap;
  final VoidCallback onSendTap;

  @override
  State<UnifiedComposer> createState() => _UnifiedComposerState();
}

class _UnifiedComposerState extends State<UnifiedComposer> {
  final ValueNotifier<bool> _hasFocus = ValueNotifier<bool>(false);
  final ValueNotifier<bool> _hasText = ValueNotifier<bool>(false);

  @override
  void initState() {
    super.initState();
    _hasFocus.value = widget.focusNode.hasFocus;
    _hasText.value = widget.controller.text.isNotEmpty;
    widget.focusNode.addListener(_syncFocus);
    widget.controller.addListener(_syncText);
  }

  @override
  void didUpdateWidget(covariant UnifiedComposer oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.focusNode != widget.focusNode) {
      oldWidget.focusNode.removeListener(_syncFocus);
      widget.focusNode.addListener(_syncFocus);
      _hasFocus.value = widget.focusNode.hasFocus;
    }
    if (oldWidget.controller != widget.controller) {
      oldWidget.controller.removeListener(_syncText);
      widget.controller.addListener(_syncText);
      _hasText.value = widget.controller.text.isNotEmpty;
    }
  }

  void _syncFocus() {
    _hasFocus.value = widget.focusNode.hasFocus;
  }

  void _syncText() {
    _hasText.value = widget.controller.text.isNotEmpty;
  }

  @override
  void dispose() {
    widget.focusNode.removeListener(_syncFocus);
    widget.controller.removeListener(_syncText);
    _hasFocus.dispose();
    _hasText.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final strings = widget.strings;

    return RepaintBoundary(
      child: Container(
        decoration: const BoxDecoration(
          color: AppColors.surface,
          border: Border(top: BorderSide(color: AppColors.border, width: 1)),
        ),
        child: SafeArea(
          top: false,
          minimum: const EdgeInsets.fromLTRB(10, 6, 10, 8),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              // Compact utility strip: Auto-Send / Auto-Fill toggle + Paste / Clear
              Row(
                children: <Widget>[
                  ValueListenableBuilder<bool>(
                    valueListenable: widget.autoSendNotifier,
                    builder: (context, isAutoSend, _) {
                      final color = isAutoSend
                          ? AppColors.chatgpt
                          : AppColors.geminiPurple;
                      return Material(
                        color: AppColors.input,
                        borderRadius: BorderRadius.circular(14),
                        child: InkWell(
                          onTap: widget.onToggleAutoSend,
                          borderRadius: BorderRadius.circular(14),
                          child: Container(
                            height: 26,
                            padding: const EdgeInsets.symmetric(horizontal: 9),
                            decoration: BoxDecoration(
                              borderRadius: BorderRadius.circular(14),
                              border: Border.all(
                                color: color.withValues(alpha: 0.6),
                                width: 1,
                              ),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: <Widget>[
                                Icon(
                                  isAutoSend
                                      ? Icons.bolt_rounded
                                      : Icons.edit_note_rounded,
                                  size: 13.5,
                                  color: color,
                                ),
                                const SizedBox(width: 4),
                                Text(
                                  isAutoSend
                                      ? strings.autoSendPill
                                      : strings.autoFillPill,
                                  style: TextStyle(
                                    fontSize: 11,
                                    fontWeight: FontWeight.w700,
                                    color: color,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      );
                    },
                  ),
                  const Spacer(),
                  _TinyUtilityButton(
                    icon: Icons.content_paste_rounded,
                    label: strings.pasteTooltip,
                    onTap: widget.onPasteTap,
                  ),
                  const SizedBox(width: 6),
                  ValueListenableBuilder<bool>(
                    valueListenable: _hasText,
                    builder: (context, hasText, _) {
                      return _TinyUtilityButton(
                        icon: Icons.close_rounded,
                        label: strings.clearTooltip,
                        enabled: hasText,
                        onTap: hasText ? widget.onClearTap : null,
                      );
                    },
                  ),
                ],
              ),
              const SizedBox(height: 6),

              // Prompt input + Voice Mic + Neon Send
              Row(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: <Widget>[
                  Expanded(
                    child: ValueListenableBuilder<bool>(
                      valueListenable: _hasFocus,
                      builder: (context, hasFocus, child) {
                        return ValueListenableBuilder<bool>(
                          valueListenable: widget.isListeningNotifier,
                          builder: (context, listening, _) {
                            final borderGradient = listening
                                ? AppColors.micActiveGradient
                                : (hasFocus ? AppColors.neonMixGradient : null);
                            return Container(
                              padding: const EdgeInsets.all(1),
                              decoration: BoxDecoration(
                                borderRadius: BorderRadius.circular(18),
                                gradient: borderGradient,
                                color: borderGradient == null
                                    ? AppColors.border
                                    : null,
                              ),
                              child: Container(
                                decoration: BoxDecoration(
                                  color: AppColors.input,
                                  borderRadius: BorderRadius.circular(17),
                                ),
                                child: TextField(
                                  controller: widget.controller,
                                  focusNode: widget.focusNode,
                                  minLines: 1,
                                  maxLines: 4,
                                  keyboardType: TextInputType.multiline,
                                  textInputAction: TextInputAction.newline,
                                  textCapitalization:
                                      TextCapitalization.sentences,
                                  style: const TextStyle(
                                    color: AppColors.textPrimary,
                                    fontSize: 14,
                                    height: 1.35,
                                  ),
                                  cursorColor: AppColors.perplexity,
                                  decoration: InputDecoration(
                                    isDense: true,
                                    border: InputBorder.none,
                                    hintText: listening
                                        ? strings.micListeningHint
                                        : strings.composerHint,
                                    hintStyle: TextStyle(
                                      color: listening
                                          ? AppColors.error
                                          : AppColors.textSecondary,
                                      fontSize: 13,
                                    ),
                                    contentPadding: const EdgeInsets.symmetric(
                                      horizontal: 13,
                                      vertical: 10,
                                    ),
                                  ),
                                ),
                              ),
                            );
                          },
                        );
                      },
                    ),
                  ),
                  const SizedBox(width: 7),

                  // Voice Mic Button
                  ValueListenableBuilder<bool>(
                    valueListenable: widget.isListeningNotifier,
                    builder: (context, listening, _) {
                      return Tooltip(
                        message: strings.micTooltip,
                        child: _CircleActionButton(
                          icon: listening
                              ? Icons.stop_rounded
                              : Icons.mic_rounded,
                          gradient: listening
                              ? AppColors.micActiveGradient
                              : null,
                          fillColor: listening ? null : AppColors.input,
                          borderColor: listening
                              ? Colors.transparent
                              : AppColors.perplexity.withValues(alpha: 0.6),
                          iconColor: listening
                              ? AppColors.textPrimary
                              : AppColors.perplexity,
                          onTap: widget.onMicTap,
                        ),
                      );
                    },
                  ),
                  const SizedBox(width: 7),

                  // Neon Send Button
                  ValueListenableBuilder<bool>(
                    valueListenable: widget.isSendingNotifier,
                    builder: (context, sending, _) {
                      return Tooltip(
                        message: strings.sendTooltip,
                        child: _CircleActionButton(
                          icon: Icons.send_rounded,
                          gradient: AppColors.sendGradient,
                          iconColor: AppColors.textPrimary,
                          isBusy: sending,
                          onTap: sending ? null : widget.onSendTap,
                        ),
                      );
                    },
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _TinyUtilityButton extends StatelessWidget {
  const _TinyUtilityButton({
    required this.icon,
    required this.label,
    required this.onTap,
    this.enabled = true,
  });

  final IconData icon;
  final String label;
  final VoidCallback? onTap;
  final bool enabled;

  @override
  Widget build(BuildContext context) {
    final fg = enabled
        ? AppColors.textSecondary
        : AppColors.textSecondary.withValues(alpha: 0.4);
    return Material(
      color: AppColors.input,
      borderRadius: BorderRadius.circular(12),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(12),
        child: Container(
          height: 26,
          padding: const EdgeInsets.symmetric(horizontal: 8),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: AppColors.border, width: 1),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              Icon(icon, size: 13, color: fg),
              const SizedBox(width: 4),
              Text(
                label,
                style: TextStyle(
                  fontSize: 10.8,
                  fontWeight: FontWeight.w600,
                  color: fg,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _CircleActionButton extends StatelessWidget {
  const _CircleActionButton({
    required this.icon,
    required this.iconColor,
    required this.onTap,
    this.gradient,
    this.fillColor,
    this.borderColor,
    this.isBusy = false,
  });

  final IconData icon;
  final Color iconColor;
  final VoidCallback? onTap;
  final Gradient? gradient;
  final Color? fillColor;
  final Color? borderColor;
  final bool isBusy;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        customBorder: const CircleBorder(),
        child: Container(
          width: 42,
          height: 42,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            gradient: gradient,
            color: fillColor,
            border: borderColor != null
                ? Border.all(color: borderColor!, width: 1)
                : null,
          ),
          child: isBusy
              ? const SizedBox(
                  width: 17,
                  height: 17,
                  child: CircularProgressIndicator(
                    strokeWidth: 2,
                    color: AppColors.textPrimary,
                  ),
                )
              : Icon(icon, size: 19, color: iconColor),
        ),
      ),
    );
  }
}
