import 'package:material_ui/material_ui.dart';

import '../i18n/app_strings.dart';
import '../theme/app_theme.dart';

/// Sticky bottom unified prompt composer with glowing Voice Mic and Send buttons.
class UnifiedComposer extends StatefulWidget {
  const UnifiedComposer({
    super.key,
    required this.controller,
    required this.focusNode,
    required this.strings,
    required this.isListening,
    required this.isSending,
    required this.onMicTap,
    required this.onSendTap,
  });

  final TextEditingController controller;
  final FocusNode focusNode;
  final AppStrings strings;
  final bool isListening;
  final bool isSending;
  final VoidCallback onMicTap;
  final VoidCallback onSendTap;

  @override
  State<UnifiedComposer> createState() => _UnifiedComposerState();
}

class _UnifiedComposerState extends State<UnifiedComposer>
    with SingleTickerProviderStateMixin {
  late final AnimationController _pulseController;
  bool _hasFocus = false;

  @override
  void initState() {
    super.initState();
    _pulseController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 900),
      lowerBound: 0.92,
      upperBound: 1.08,
    );
    _hasFocus = widget.focusNode.hasFocus;
    widget.focusNode.addListener(_onFocusChange);
    if (widget.isListening) {
      _pulseController.repeat(reverse: true);
    }
  }

  @override
  void didUpdateWidget(covariant UnifiedComposer oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.focusNode != widget.focusNode) {
      oldWidget.focusNode.removeListener(_onFocusChange);
      widget.focusNode.addListener(_onFocusChange);
      _hasFocus = widget.focusNode.hasFocus;
    }
    if (widget.isListening && !_pulseController.isAnimating) {
      _pulseController.repeat(reverse: true);
    } else if (!widget.isListening && _pulseController.isAnimating) {
      _pulseController.stop();
      _pulseController.value = 1.0;
    }
  }

  void _onFocusChange() {
    if (!mounted) return;
    setState(() {
      _hasFocus = widget.focusNode.hasFocus;
    });
  }

  @override
  void dispose() {
    widget.focusNode.removeListener(_onFocusChange);
    _pulseController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final activeBorder = widget.isListening || _hasFocus;
    return Container(
      decoration: const BoxDecoration(
        color: AppColors.surface,
        border: Border(
          top: BorderSide(color: AppColors.border, width: 1),
        ),
      ),
      child: SafeArea(
        top: false,
        minimum: const EdgeInsets.fromLTRB(10, 8, 10, 8),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.end,
          children: <Widget>[
            // Auto-growing prompt box (1 to 4 lines)
            Expanded(
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 180),
                curve: Curves.easeOutCubic,
                padding: const EdgeInsets.all(1.2),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(22),
                  gradient: activeBorder
                      ? (widget.isListening
                          ? AppColors.micActiveGradient
                          : AppColors.brandGradient)
                      : null,
                  color: activeBorder ? null : AppColors.border,
                  boxShadow: activeBorder
                      ? <BoxShadow>[
                          BoxShadow(
                            color: (widget.isListening
                                    ? AppColors.hotPink
                                    : AppColors.electricBlue)
                                .withValues(alpha: 0.22),
                            blurRadius: 10,
                          ),
                        ]
                      : const <BoxShadow>[],
                ),
                child: Container(
                  decoration: BoxDecoration(
                    color: AppColors.bg,
                    borderRadius: BorderRadius.circular(20.8),
                  ),
                  child: TextField(
                    controller: widget.controller,
                    focusNode: widget.focusNode,
                    minLines: 1,
                    maxLines: 4,
                    keyboardType: TextInputType.multiline,
                    textInputAction: TextInputAction.newline,
                    textCapitalization: TextCapitalization.sentences,
                    style: const TextStyle(
                      color: AppColors.textPrimary,
                      fontSize: 14.5,
                      height: 1.35,
                    ),
                    cursorColor: AppColors.brightCyan,
                    decoration: InputDecoration(
                      isDense: true,
                      border: InputBorder.none,
                      hintText: widget.isListening
                          ? widget.strings.micListeningHint
                          : widget.strings.composerHint,
                      hintStyle: TextStyle(
                        color: widget.isListening
                            ? AppColors.hotPink.withValues(alpha: 0.9)
                            : AppColors.textSecondary,
                        fontSize: 13.5,
                      ),
                      contentPadding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 11,
                      ),
                    ),
                  ),
                ),
              ),
            ),
            const SizedBox(width: 8),
            // Glowing Voice Typing Mic Button
            Tooltip(
              message: widget.strings.micTooltip,
              child: ScaleTransition(
                scale: widget.isListening
                    ? _pulseController
                    : const AlwaysStoppedAnimation<double>(1.0),
                child: _NeonCircleButton(
                  icon: widget.isListening
                      ? Icons.stop_rounded
                      : Icons.mic_rounded,
                  gradient: widget.isListening
                      ? AppColors.micActiveGradient
                      : null,
                  fillColor: widget.isListening ? null : AppColors.bg,
                  borderColor: widget.isListening
                      ? Colors.transparent
                      : AppColors.brightCyan.withValues(alpha: 0.55),
                  glowColor: widget.isListening
                      ? AppColors.hotPink
                      : AppColors.brightCyan,
                  iconColor: widget.isListening
                      ? AppColors.textPrimary
                      : AppColors.brightCyan,
                  onTap: widget.onMicTap,
                ),
              ),
            ),
            const SizedBox(width: 8),
            // Glowing Send Button
            Tooltip(
              message: widget.strings.sendTooltip,
              child: _NeonCircleButton(
                icon: Icons.send_rounded,
                gradient: AppColors.sendGradient,
                glowColor: AppColors.cyberPurple,
                iconColor: AppColors.textPrimary,
                isBusy: widget.isSending,
                onTap: widget.isSending ? null : widget.onSendTap,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _NeonCircleButton extends StatelessWidget {
  const _NeonCircleButton({
    required this.icon,
    required this.glowColor,
    required this.iconColor,
    required this.onTap,
    this.gradient,
    this.fillColor,
    this.borderColor,
    this.isBusy = false,
  });

  final IconData icon;
  final Color glowColor;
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
          width: 44,
          height: 44,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            gradient: gradient,
            color: fillColor,
            border: borderColor != null ? Border.all(color: borderColor!) : null,
            boxShadow: <BoxShadow>[
              BoxShadow(
                color: glowColor.withValues(alpha: 0.34),
                blurRadius: 12,
                spreadRadius: 0,
              ),
            ],
          ),
          child: isBusy
              ? const SizedBox(
                  width: 18,
                  height: 18,
                  child: CircularProgressIndicator(
                    strokeWidth: 2,
                    color: AppColors.textPrimary,
                  ),
                )
              : Icon(icon, size: 20, color: iconColor),
        ),
      ),
    );
  }
}
