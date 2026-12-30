import 'package:material_ui/material_ui.dart';

import '../controllers/ajaydx_controller.dart';
import '../i18n/app_strings.dart';
import '../models/ai_bot.dart';
import '../theme/app_theme.dart';

/// Default landing tab: shows top Mix actions, Smart Mix CTA,
/// local Quick Common Points highlight card, and 3 crisp bot response cards.
class MixReplyView extends StatelessWidget {
  const MixReplyView({
    super.key,
    required this.controller,
    required this.strings,
    required this.onCopyText,
    required this.onShareText,
    required this.onCopyMix,
    required this.onShareMix,
    required this.onRefreshExtract,
    required this.onSmartMix,
    required this.onOpenBotTab,
    required this.onRetryBot,
    required this.onCopyPrompt,
  });

  final AjaydxController controller;
  final AppStrings strings;
  final ValueChanged<String> onCopyText;
  final ValueChanged<String> onShareText;
  final VoidCallback onCopyMix;
  final VoidCallback onShareMix;
  final VoidCallback onRefreshExtract;
  final VoidCallback onSmartMix;
  final ValueChanged<AiBot> onOpenBotTab;
  final ValueChanged<AiBot> onRetryBot;
  final VoidCallback onCopyPrompt;

  @override
  Widget build(BuildContext context) {
    return RepaintBoundary(
      child: ColoredBox(
        color: AppColors.bg,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(12, 10, 12, 18),
          physics: const BouncingScrollPhysics(),
          children: <Widget>[
            // Top Mix actions row
            _TopMixActions(
              strings: strings,
              isPollingNotifier: controller.isPolling,
              onCopyMix: onCopyMix,
              onShareMix: onShareMix,
              onRefreshExtract: onRefreshExtract,
            ),
            const SizedBox(height: 10),

            // 1-tap Smart Mix (1 Final Answer) button
            _SmartMixButton(label: strings.smartMixButton, onTap: onSmartMix),
            const SizedBox(height: 12),

            // Active question banner or welcome state
            ValueListenableBuilder<String>(
              valueListenable: controller.lastPrompt,
              builder: (context, question, _) {
                if (question.trim().isEmpty) {
                  return _EmptyIntroCard(strings: strings);
                }
                return _QuestionBanner(
                  label: strings.lastQuestionLabel,
                  question: question,
                  copyTooltip: strings.copyPrompt,
                  onCopy: onCopyPrompt,
                );
              },
            ),

            // Auto-generated local Quick Common Points highlight card
            ValueListenableBuilder<List<String>>(
              valueListenable: controller.commonPoints,
              builder: (context, points, _) {
                if (points.isEmpty) return const SizedBox.shrink();
                return Padding(
                  padding: const EdgeInsets.only(top: 12),
                  child: _CommonPointsCard(
                    title: strings.commonPointsTitle,
                    subtitle: strings.commonPointsSubtitle,
                    points: points,
                    copyLabel: strings.copy,
                    onCopy: () => onCopyText(
                      '${strings.commonPointsTitle}\n${points.map((p) => '• $p').join('\n')}',
                    ),
                  ),
                );
              },
            ),

            const SizedBox(height: 12),

            // Exactly 3 lightweight matte dark response cards
            for (var i = 0; i < kAiBots.length; i++) ...<Widget>[
              ValueListenableBuilder<BotReplyState>(
                valueListenable: controller.botNotifiers[kAiBots[i].id]!,
                builder: (context, state, _) {
                  return _BotResponseCard(
                    bot: kAiBots[i],
                    state: state,
                    strings: strings,
                    onCopy: () => onCopyText(state.text),
                    onShare: () => onShareText(state.text),
                    onRetry: () => onRetryBot(kAiBots[i]),
                    onOpenTab: () => onOpenBotTab(kAiBots[i]),
                    onCopyPrompt: onCopyPrompt,
                  );
                },
              ),
              if (i < kAiBots.length - 1) const SizedBox(height: 10),
            ],
          ],
        ),
      ),
    );
  }
}

class _TopMixActions extends StatelessWidget {
  const _TopMixActions({
    required this.strings,
    required this.isPollingNotifier,
    required this.onCopyMix,
    required this.onShareMix,
    required this.onRefreshExtract,
  });

  final AppStrings strings;
  final ValueNotifier<bool> isPollingNotifier;
  final VoidCallback onCopyMix;
  final VoidCallback onShareMix;
  final VoidCallback onRefreshExtract;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: <Widget>[
        Expanded(
          child: _ActionPillButton(
            icon: Icons.content_copy_rounded,
            label: strings.copyMix,
            accent: AppColors.chatgpt,
            onTap: onCopyMix,
          ),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: _ActionPillButton(
            icon: Icons.share_rounded,
            label: strings.shareMix,
            accent: AppColors.geminiBlue,
            onTap: onShareMix,
          ),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: ValueListenableBuilder<bool>(
            valueListenable: isPollingNotifier,
            builder: (context, polling, _) {
              return _ActionPillButton(
                icon: polling ? Icons.sync_rounded : Icons.refresh_rounded,
                label: strings.refreshExtract,
                accent: AppColors.perplexity,
                onTap: onRefreshExtract,
              );
            },
          ),
        ),
      ],
    );
  }
}

class _ActionPillButton extends StatelessWidget {
  const _ActionPillButton({
    required this.icon,
    required this.label,
    required this.accent,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final Color accent;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppColors.surface,
      borderRadius: BorderRadius.circular(11),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(11),
        child: Container(
          height: 36,
          padding: const EdgeInsets.symmetric(horizontal: 8),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(11),
            border: Border.all(color: accent.withValues(alpha: 0.45), width: 1),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: <Widget>[
              Icon(icon, size: 15, color: accent),
              const SizedBox(width: 5),
              Flexible(
                child: Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 11.5,
                    fontWeight: FontWeight.w700,
                    color: AppColors.textPrimary,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _SmartMixButton extends StatelessWidget {
  const _SmartMixButton({required this.label, required this.onTap});

  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(13),
        child: Container(
          height: 44,
          padding: const EdgeInsets.all(1.2),
          decoration: BoxDecoration(
            gradient: AppColors.smartMixGradient,
            borderRadius: BorderRadius.circular(13),
          ),
          child: Container(
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: AppColors.surface,
              borderRadius: BorderRadius.circular(11.8),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: <Widget>[
                const Icon(
                  Icons.auto_awesome_rounded,
                  size: 17,
                  color: AppColors.geminiBlue,
                ),
                const SizedBox(width: 7),
                Flexible(
                  child: Text(
                    label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w700,
                      color: AppColors.textPrimary,
                      letterSpacing: 0.15,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _EmptyIntroCard extends StatelessWidget {
  const _EmptyIntroCard({required this.strings});

  final AppStrings strings;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.border, width: 1),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Container(
            width: 34,
            height: 34,
            decoration: BoxDecoration(
              color: AppColors.input,
              borderRadius: BorderRadius.circular(10),
              border: Border.all(
                color: AppColors.geminiBlue.withValues(alpha: 0.5),
              ),
            ),
            child: const Icon(
              Icons.hub_rounded,
              size: 18,
              color: AppColors.geminiBlue,
            ),
          ),
          const SizedBox(width: 11),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text(
                  strings.mixEmptyPromptTitle,
                  style: const TextStyle(
                    fontSize: 13.5,
                    fontWeight: FontWeight.w700,
                    color: AppColors.textPrimary,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  strings.mixEmptyPromptSubtitle,
                  style: const TextStyle(
                    fontSize: 12,
                    height: 1.4,
                    color: AppColors.textSecondary,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _QuestionBanner extends StatelessWidget {
  const _QuestionBanner({
    required this.label,
    required this.question,
    required this.copyTooltip,
    required this.onCopy,
  });

  final String label;
  final String question;
  final String copyTooltip;
  final VoidCallback onCopy;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(12, 9, 6, 9),
      decoration: BoxDecoration(
        color: AppColors.input,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.border, width: 1),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Expanded(
            child: RichText(
              maxLines: 3,
              overflow: TextOverflow.ellipsis,
              text: TextSpan(
                style: const TextStyle(
                  fontSize: 12.5,
                  height: 1.38,
                  color: AppColors.textPrimary,
                ),
                children: <TextSpan>[
                  TextSpan(
                    text: '$label ',
                    style: const TextStyle(
                      fontWeight: FontWeight.w700,
                      color: AppColors.perplexity,
                    ),
                  ),
                  TextSpan(text: question),
                ],
              ),
            ),
          ),
          IconButton(
            tooltip: copyTooltip,
            onPressed: onCopy,
            visualDensity: VisualDensity.compact,
            icon: const Icon(
              Icons.content_copy_rounded,
              size: 16,
              color: AppColors.textSecondary,
            ),
          ),
        ],
      ),
    );
  }
}

class _CommonPointsCard extends StatelessWidget {
  const _CommonPointsCard({
    required this.title,
    required this.subtitle,
    required this.points,
    required this.copyLabel,
    required this.onCopy,
  });

  final String title;
  final String subtitle;
  final List<String> points;
  final String copyLabel;
  final VoidCallback onCopy;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(1.2),
      decoration: BoxDecoration(
        gradient: AppColors.neonMixGradient,
        borderRadius: BorderRadius.circular(14),
      ),
      child: Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(12.8),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Row(
              children: <Widget>[
                const Icon(
                  Icons.insights_rounded,
                  size: 17,
                  color: AppColors.chatgpt,
                ),
                const SizedBox(width: 7),
                Expanded(
                  child: Text(
                    title,
                    style: const TextStyle(
                      fontSize: 13.5,
                      fontWeight: FontWeight.w700,
                      color: AppColors.textPrimary,
                    ),
                  ),
                ),
                TextButton.icon(
                  onPressed: onCopy,
                  icon: const Icon(
                    Icons.content_copy_rounded,
                    size: 14,
                    color: AppColors.chatgpt,
                  ),
                  label: Text(
                    copyLabel,
                    style: const TextStyle(
                      fontSize: 11.5,
                      fontWeight: FontWeight.w700,
                      color: AppColors.chatgpt,
                    ),
                  ),
                  style: TextButton.styleFrom(
                    visualDensity: VisualDensity.compact,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 2,
                    ),
                  ),
                ),
              ],
            ),
            Text(
              subtitle,
              style: const TextStyle(
                fontSize: 11,
                color: AppColors.textSecondary,
              ),
            ),
            const SizedBox(height: 8),
            for (final point in points)
              Padding(
                padding: const EdgeInsets.only(bottom: 5),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    const Padding(
                      padding: EdgeInsets.only(top: 5, right: 8),
                      child: SizedBox(
                        width: 5,
                        height: 5,
                        child: DecoratedBox(
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: AppColors.chatgpt,
                          ),
                        ),
                      ),
                    ),
                    Expanded(
                      child: Text(
                        point,
                        style: const TextStyle(
                          fontSize: 12.5,
                          height: 1.4,
                          color: AppColors.textPrimary,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _BotResponseCard extends StatelessWidget {
  const _BotResponseCard({
    required this.bot,
    required this.state,
    required this.strings,
    required this.onCopy,
    required this.onShare,
    required this.onRetry,
    required this.onOpenTab,
    required this.onCopyPrompt,
  });

  final AiBot bot;
  final BotReplyState state;
  final AppStrings strings;
  final VoidCallback onCopy;
  final VoidCallback onShare;
  final VoidCallback onRetry;
  final VoidCallback onOpenTab;
  final VoidCallback onCopyPrompt;

  Color _badgeColor() {
    return switch (state.status) {
      BotStatus.idle => AppColors.textSecondary,
      BotStatus.queued => AppColors.warning,
      BotStatus.sending => AppColors.info,
      BotStatus.generating => bot.accentColor,
      BotStatus.done => AppColors.success,
      BotStatus.loginNeeded => AppColors.warning,
      BotStatus.pasteManually => AppColors.geminiPurple,
      BotStatus.error => AppColors.error,
    };
  }

  String _bodyFallbackText() {
    return switch (state.status) {
      BotStatus.idle => strings.cardEmptyIdle,
      BotStatus.queued => strings.cardQueuedNote,
      BotStatus.sending || BotStatus.generating => strings.cardGeneratingNote,
      BotStatus.loginNeeded => strings.cardLoginNote,
      BotStatus.pasteManually => strings.cardPasteManualNote,
      BotStatus.error => strings.cardErrorNote,
      BotStatus.done => strings.cardEmptyIdle,
    };
  }

  @override
  Widget build(BuildContext context) {
    final badgeColor = _badgeColor();
    final hasText = state.text.trim().isNotEmpty;
    final showCopyPromptFallback =
        state.status == BotStatus.loginNeeded ||
        state.status == BotStatus.pasteManually;

    return Container(
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: bot.accentColor.withValues(alpha: hasText ? 0.65 : 0.35),
          width: 1,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          // Card Header
          Padding(
            padding: const EdgeInsets.fromLTRB(12, 10, 10, 8),
            child: Row(
              children: <Widget>[
                Container(
                  width: 8,
                  height: 8,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: bot.accentColor,
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    bot.name,
                    style: const TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w700,
                      color: AppColors.textPrimary,
                    ),
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 3,
                  ),
                  decoration: BoxDecoration(
                    color: AppColors.input,
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(
                      color: badgeColor.withValues(alpha: 0.6),
                      width: 1,
                    ),
                  ),
                  child: Text(
                    strings.statusLabel(state.status),
                    style: TextStyle(
                      fontSize: 10.5,
                      fontWeight: FontWeight.w700,
                      color: badgeColor,
                    ),
                  ),
                ),
              ],
            ),
          ),

          const Divider(height: 1, color: AppColors.border),

          // Body text
          Padding(
            padding: const EdgeInsets.fromLTRB(12, 10, 12, 10),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                if (hasText)
                  SelectableText(
                    state.text,
                    maxLines: 14,
                    style: const TextStyle(
                      fontSize: 13,
                      height: 1.45,
                      color: AppColors.textPrimary,
                    ),
                  )
                else
                  Text(
                    _bodyFallbackText(),
                    style: TextStyle(
                      fontSize: 12.5,
                      height: 1.4,
                      color:
                          showCopyPromptFallback ||
                              state.status == BotStatus.error
                          ? AppColors.textPrimary.withValues(alpha: 0.85)
                          : AppColors.textSecondary,
                    ),
                  ),
                if (showCopyPromptFallback) ...<Widget>[
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 8,
                    runSpacing: 6,
                    children: <Widget>[
                      _SmallCardAction(
                        icon: Icons.open_in_new_rounded,
                        label: strings.openTab,
                        accent: bot.accentColor,
                        onTap: onOpenTab,
                      ),
                      _SmallCardAction(
                        icon: Icons.content_copy_rounded,
                        label: strings.copyPrompt,
                        accent: AppColors.warning,
                        onTap: onCopyPrompt,
                      ),
                    ],
                  ),
                ],
              ],
            ),
          ),

          const Divider(height: 1, color: AppColors.border),

          // Footer card buttons: Copy, Share, Retry, Open Tab
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
            child: Row(
              children: <Widget>[
                Expanded(
                  child: _FooterButton(
                    icon: Icons.content_copy_rounded,
                    label: strings.copy,
                    onTap: onCopy,
                  ),
                ),
                Expanded(
                  child: _FooterButton(
                    icon: Icons.share_rounded,
                    label: strings.share,
                    onTap: onShare,
                  ),
                ),
                Expanded(
                  child: _FooterButton(
                    icon: Icons.refresh_rounded,
                    label: strings.retry,
                    onTap: onRetry,
                  ),
                ),
                Expanded(
                  child: _FooterButton(
                    icon: Icons.open_in_new_rounded,
                    label: strings.openTab,
                    accent: bot.accentColor,
                    onTap: onOpenTab,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _SmallCardAction extends StatelessWidget {
  const _SmallCardAction({
    required this.icon,
    required this.label,
    required this.accent,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final Color accent;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppColors.input,
      borderRadius: BorderRadius.circular(9),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(9),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(9),
            border: Border.all(color: accent.withValues(alpha: 0.6), width: 1),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              Icon(icon, size: 14, color: accent),
              const SizedBox(width: 5),
              Text(
                label,
                style: const TextStyle(
                  fontSize: 11.5,
                  fontWeight: FontWeight.w700,
                  color: AppColors.textPrimary,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _FooterButton extends StatelessWidget {
  const _FooterButton({
    required this.icon,
    required this.label,
    required this.onTap,
    this.accent,
  });

  final IconData icon;
  final String label;
  final VoidCallback onTap;
  final Color? accent;

  @override
  Widget build(BuildContext context) {
    final color = accent ?? AppColors.textSecondary;
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(8),
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 6, horizontal: 2),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: <Widget>[
              Icon(icon, size: 14, color: color),
              const SizedBox(width: 4),
              Flexible(
                child: Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                    color: accent ?? AppColors.textPrimary,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
