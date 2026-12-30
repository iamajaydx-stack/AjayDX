import 'package:material_ui/material_ui.dart';

import '../i18n/app_strings.dart';
import '../models/ai_service.dart';
import '../theme/app_theme.dart';

/// Compact horizontally scrollable pill tab bar for all 6 AI services.
/// Automatically scrolls the active pill into view and avoids BackdropFilter.
class AiTabBar extends StatefulWidget {
  const AiTabBar({
    super.key,
    required this.services,
    required this.activeIndex,
    required this.mountedIndices,
    required this.statuses,
    required this.strings,
    required this.onTabSelected,
  });

  final List<AiService> services;
  final int activeIndex;
  final Set<int> mountedIndices;
  final Map<String, AiDispatchStatus> statuses;
  final AppStrings strings;
  final ValueChanged<int> onTabSelected;

  @override
  State<AiTabBar> createState() => _AiTabBarState();
}

class _AiTabBarState extends State<AiTabBar> {
  late final List<GlobalKey> _tabKeys;

  @override
  void initState() {
    super.initState();
    _tabKeys = List<GlobalKey>.generate(
      widget.services.length,
      (_) => GlobalKey(),
    );
  }

  @override
  void didUpdateWidget(covariant AiTabBar oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.activeIndex != widget.activeIndex) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        _scrollActiveTabIntoView();
      });
    }
  }

  void _scrollActiveTabIntoView() {
    if (!mounted) return;
    if (widget.activeIndex < 0 || widget.activeIndex >= _tabKeys.length) {
      return;
    }
    final ctx = _tabKeys[widget.activeIndex].currentContext;
    if (ctx == null) return;
    Scrollable.ensureVisible(
      ctx,
      duration: const Duration(milliseconds: 240),
      curve: Curves.easeOutCubic,
      alignment: 0.5,
      alignmentPolicy: ScrollPositionAlignmentPolicy.explicit,
    );
  }

  Color _statusColor(AiDispatchStatus status) {
    return switch (status) {
      AiDispatchStatus.filled => AppColors.statusFilled,
      AiDispatchStatus.sent => AppColors.statusSent,
      AiDispatchStatus.queued => AppColors.statusQueued,
      AiDispatchStatus.copied => AppColors.statusCopied,
      AiDispatchStatus.idle => AppColors.textSecondary,
    };
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      decoration: const BoxDecoration(
        color: AppColors.surface,
        border: Border(
          bottom: BorderSide(color: AppColors.border, width: 1),
        ),
      ),
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        physics: const BouncingScrollPhysics(),
        padding: const EdgeInsets.symmetric(horizontal: 10),
        child: Row(
          children: List<Widget>.generate(widget.services.length, (index) {
            final service = widget.services[index];
            final isActive = index == widget.activeIndex;
            final isLoaded = widget.mountedIndices.contains(index);
            final status = widget.statuses[service.id] ?? AiDispatchStatus.idle;
            final statusText = widget.strings.statusLabel(status);
            final dotColor = status == AiDispatchStatus.idle
                ? (isLoaded
                    ? service.accentStart.withValues(alpha: 0.85)
                    : AppColors.textSecondary.withValues(alpha: 0.35))
                : _statusColor(status);

            return Padding(
              key: _tabKeys[index],
              padding: const EdgeInsets.only(right: 8),
              child: _AiTabPill(
                service: service,
                isActive: isActive,
                statusText: statusText,
                dotColor: dotColor,
                hasStatusBadge: status != AiDispatchStatus.idle,
                statusColor: _statusColor(status),
                onTap: () => widget.onTabSelected(index),
              ),
            );
          }),
        ),
      ),
    );
  }
}

class _AiTabPill extends StatelessWidget {
  const _AiTabPill({
    required this.service,
    required this.isActive,
    required this.statusText,
    required this.dotColor,
    required this.hasStatusBadge,
    required this.statusColor,
    required this.onTap,
  });

  final AiService service;
  final bool isActive;
  final String statusText;
  final Color dotColor;
  final bool hasStatusBadge;
  final Color statusColor;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final radius = BorderRadius.circular(24);
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: radius,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 190),
          curve: Curves.easeOutCubic,
          constraints: const BoxConstraints(minHeight: 44),
          padding: const EdgeInsets.all(1.3),
          decoration: BoxDecoration(
            borderRadius: radius,
            gradient: isActive ? service.gradient : null,
            color: isActive ? null : service.accentStart.withValues(alpha: 0.24),
            boxShadow: isActive
                ? <BoxShadow>[
                    BoxShadow(
                      color: service.accentStart.withValues(alpha: 0.28),
                      blurRadius: 10,
                      spreadRadius: 0,
                    ),
                    BoxShadow(
                      color: service.accentEnd.withValues(alpha: 0.20),
                      blurRadius: 10,
                      spreadRadius: 0,
                    ),
                  ]
                : const <BoxShadow>[],
          ),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 6),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(22.5),
              color: isActive ? AppColors.surfaceElevated : AppColors.bg,
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              mainAxisAlignment: MainAxisAlignment.center,
              children: <Widget>[
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: <Widget>[
                    AnimatedContainer(
                      duration: const Duration(milliseconds: 180),
                      width: 7,
                      height: 7,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: dotColor,
                        boxShadow: hasStatusBadge || isActive
                            ? <BoxShadow>[
                                BoxShadow(
                                  color: dotColor.withValues(alpha: 0.7),
                                  blurRadius: 6,
                                ),
                              ]
                            : const <BoxShadow>[],
                      ),
                    ),
                    const SizedBox(width: 6),
                    Text(
                      service.name,
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: isActive ? FontWeight.w700 : FontWeight.w600,
                        color: isActive
                            ? AppColors.textPrimary
                            : AppColors.textSecondary,
                        letterSpacing: 0.15,
                      ),
                    ),
                  ],
                ),
                if (hasStatusBadge && statusText.isNotEmpty) ...<Widget>[
                  const SizedBox(height: 1),
                  Text(
                    statusText,
                    style: TextStyle(
                      fontSize: 9.5,
                      fontWeight: FontWeight.w700,
                      color: statusColor,
                      height: 1.05,
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}
