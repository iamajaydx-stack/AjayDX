import 'package:material_ui/material_ui.dart';

import '../i18n/app_strings.dart';
import '../theme/app_theme.dart';

/// Slim pinned quick-action bar directly above the unified composer.
class QuickActionBar extends StatelessWidget {
  const QuickActionBar({
    super.key,
    required this.strings,
    required this.onPrev,
    required this.onNext,
    required this.onCopyReply,
    required this.onShare,
    required this.onRePaste,
  });

  final AppStrings strings;
  final VoidCallback onPrev;
  final VoidCallback onNext;
  final VoidCallback onCopyReply;
  final VoidCallback onShare;
  final VoidCallback onRePaste;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      height: 40,
      decoration: const BoxDecoration(
        color: AppColors.surface,
        border: Border(
          top: BorderSide(color: AppColors.border, width: 1),
        ),
      ),
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        physics: const BouncingScrollPhysics(),
        padding: const EdgeInsets.symmetric(horizontal: 8),
        child: Row(
          children: <Widget>[
            _QuickChip(
              icon: Icons.chevron_left_rounded,
              label: strings.prevAi,
              onTap: onPrev,
            ),
            const SizedBox(width: 6),
            _QuickChip(
              icon: Icons.chevron_right_rounded,
              label: strings.nextAi,
              iconTrailing: true,
              onTap: onNext,
            ),
            const _DividerPipe(),
            _QuickChip(
              icon: Icons.content_copy_rounded,
              label: strings.copyReply,
              accent: AppColors.brightCyan,
              onTap: onCopyReply,
            ),
            const SizedBox(width: 6),
            _QuickChip(
              icon: Icons.share_rounded,
              label: strings.share,
              accent: AppColors.electricBlue,
              onTap: onShare,
            ),
            const SizedBox(width: 6),
            _QuickChip(
              icon: Icons.content_paste_go_rounded,
              label: strings.rePaste,
              accent: AppColors.cyberPurple,
              onTap: onRePaste,
            ),
          ],
        ),
      ),
    );
  }
}

class _DividerPipe extends StatelessWidget {
  const _DividerPipe();

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 1,
      height: 18,
      margin: const EdgeInsets.symmetric(horizontal: 8),
      color: AppColors.border,
    );
  }
}

class _QuickChip extends StatelessWidget {
  const _QuickChip({
    required this.icon,
    required this.label,
    required this.onTap,
    this.accent,
    this.iconTrailing = false,
  });

  final IconData icon;
  final String label;
  final VoidCallback onTap;
  final Color? accent;
  final bool iconTrailing;

  @override
  Widget build(BuildContext context) {
    final tint = accent ?? AppColors.textPrimary;
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(14),
        child: Container(
          height: 28,
          padding: const EdgeInsets.symmetric(horizontal: 9),
          decoration: BoxDecoration(
            color: AppColors.bg,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(
              color: accent != null
                  ? accent!.withValues(alpha: 0.35)
                  : AppColors.border,
              width: 1,
            ),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              if (!iconTrailing) ...<Widget>[
                Icon(icon, size: 14, color: tint),
                const SizedBox(width: 4),
              ],
              Text(
                label,
                style: const TextStyle(
                  fontSize: 11.5,
                  fontWeight: FontWeight.w600,
                  color: AppColors.textPrimary,
                ),
              ),
              if (iconTrailing) ...<Widget>[
                const SizedBox(width: 4),
                Icon(icon, size: 14, color: tint),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
