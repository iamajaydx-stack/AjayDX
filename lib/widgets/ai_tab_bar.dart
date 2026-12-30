import 'package:material_ui/material_ui.dart';

import '../i18n/app_strings.dart';
import '../models/ai_bot.dart';
import '../theme/app_theme.dart';

/// Compact segmented tab bar for exactly 4 tabs:
/// 0: Mix Reply, 1: ChatGPT, 2: Gemini, 3: Perplexity.
class AiTabBar extends StatelessWidget {
  const AiTabBar({
    super.key,
    required this.activeTabNotifier,
    required this.botNotifiers,
    required this.strings,
    required this.onSelectTab,
  });

  final ValueNotifier<int> activeTabNotifier;
  final Map<AiBotId, ValueNotifier<BotReplyState>> botNotifiers;
  final AppStrings strings;
  final ValueChanged<int> onSelectTab;

  static Color statusDotColor(BotStatus status, Color botAccent) {
    return switch (status) {
      BotStatus.idle => AppColors.textSecondary.withValues(alpha: 0.45),
      BotStatus.queued => AppColors.warning,
      BotStatus.sending => AppColors.info,
      BotStatus.generating => botAccent,
      BotStatus.done => AppColors.success,
      BotStatus.loginNeeded => AppColors.warning,
      BotStatus.pasteManually => AppColors.geminiPurple,
      BotStatus.error => AppColors.error,
    };
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      color: AppColors.surface,
      padding: const EdgeInsets.fromLTRB(8, 2, 8, 8),
      child: Container(
        height: 38,
        padding: const EdgeInsets.all(3),
        decoration: BoxDecoration(
          color: AppColors.bg,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: AppColors.border, width: 1),
        ),
        child: ValueListenableBuilder<int>(
          valueListenable: activeTabNotifier,
          builder: (context, activeTab, _) {
            return Row(
              children: <Widget>[
                Expanded(
                  child: _SegmentTab(
                    label: strings.mixTab,
                    selected: activeTab == 0,
                    borderColor: AppColors.geminiBlue,
                    dotColor: null,
                    onTap: () => onSelectTab(0),
                  ),
                ),
                for (final bot in kAiBots)
                  Expanded(
                    child: ValueListenableBuilder<BotReplyState>(
                      valueListenable: botNotifiers[bot.id]!,
                      builder: (context, state, _) {
                        return _SegmentTab(
                          label: bot.name,
                          selected: activeTab == bot.tabIndex,
                          borderColor: bot.accentColor,
                          dotColor: statusDotColor(
                            state.status,
                            bot.accentColor,
                          ),
                          onTap: () => onSelectTab(bot.tabIndex),
                        );
                      },
                    ),
                  ),
              ],
            );
          },
        ),
      ),
    );
  }
}

class _SegmentTab extends StatelessWidget {
  const _SegmentTab({
    required this.label,
    required this.selected,
    required this.borderColor,
    required this.dotColor,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final Color borderColor;
  final Color? dotColor;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(9),
        child: Container(
          alignment: Alignment.center,
          padding: const EdgeInsets.symmetric(horizontal: 3),
          decoration: BoxDecoration(
            color: selected ? AppColors.input : Colors.transparent,
            borderRadius: BorderRadius.circular(9),
            border: Border.all(
              color: selected ? borderColor : Colors.transparent,
              width: 1,
            ),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            mainAxisAlignment: MainAxisAlignment.center,
            children: <Widget>[
              if (dotColor != null) ...<Widget>[
                Container(
                  width: 6,
                  height: 6,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: dotColor,
                  ),
                ),
                const SizedBox(width: 4),
              ],
              Flexible(
                child: Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 11.2,
                    fontWeight: selected ? FontWeight.w700 : FontWeight.w600,
                    color: selected
                        ? AppColors.textPrimary
                        : AppColors.textSecondary,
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
