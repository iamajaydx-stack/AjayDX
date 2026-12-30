import 'package:material_ui/material_ui.dart';

import '../controllers/ajaydx_controller.dart';
import '../i18n/app_strings.dart';
import '../models/ai_bot.dart';
import '../theme/app_theme.dart';

/// Clean Settings bottom sheet with language, send mode, Smart Mix target,
/// reload all, clear history (confirm), clear cache/cookies (confirm), and app info.
Future<void> showSettingsSheet({
  required BuildContext context,
  required AjaydxController controller,
  required VoidCallback onReloadAll,
  required VoidCallback onClearHistory,
  required VoidCallback onClearCache,
}) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    backgroundColor: AppColors.surface,
    builder: (sheetContext) {
      return _SettingsSheetBody(
        controller: controller,
        onReloadAll: () {
          Navigator.of(sheetContext).pop();
          onReloadAll();
        },
        onClearHistory: () {
          Navigator.of(sheetContext).pop();
          onClearHistory();
        },
        onClearCache: () {
          Navigator.of(sheetContext).pop();
          onClearCache();
        },
      );
    },
  );
}

class _SettingsSheetBody extends StatelessWidget {
  const _SettingsSheetBody({
    required this.controller,
    required this.onReloadAll,
    required this.onClearHistory,
    required this.onClearCache,
  });

  final AjaydxController controller;
  final VoidCallback onReloadAll;
  final VoidCallback onClearHistory;
  final VoidCallback onClearCache;

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<AppLanguage>(
      valueListenable: controller.language,
      builder: (context, lang, _) {
        final strings = AppStrings.of(lang);
        return SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(16, 10, 16, 20),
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
                    Icons.tune_rounded,
                    size: 20,
                    color: AppColors.geminiBlue,
                  ),
                  const SizedBox(width: 8),
                  Text(
                    strings.settingsTitle,
                    style: const TextStyle(
                      fontSize: 17,
                      fontWeight: FontWeight.w700,
                      color: AppColors.textPrimary,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 14),

              // Language Toggle
              _SectionLabel(label: strings.languageLabel),
              const SizedBox(height: 6),
              Row(
                children: <Widget>[
                  Expanded(
                    child: _ChoicePill(
                      label: strings.englishOption,
                      selected: lang == AppLanguage.en,
                      accent: AppColors.geminiBlue,
                      onTap: () => controller.setLanguage(AppLanguage.en),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: _ChoicePill(
                      label: strings.hindiOption,
                      selected: lang == AppLanguage.hi,
                      accent: AppColors.chatgpt,
                      onTap: () => controller.setLanguage(AppLanguage.hi),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 14),

              // Default Send Mode
              _SectionLabel(label: strings.defaultSendModeLabel),
              const SizedBox(height: 6),
              ValueListenableBuilder<bool>(
                valueListenable: controller.autoSend,
                builder: (context, isAutoSend, _) {
                  return Column(
                    children: <Widget>[
                      Row(
                        children: <Widget>[
                          Expanded(
                            child: _ChoicePill(
                              label: strings.autoSendPill,
                              selected: isAutoSend,
                              accent: AppColors.chatgpt,
                              onTap: () => controller.setAutoSend(true),
                            ),
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: _ChoicePill(
                              label: strings.autoFillPill,
                              selected: !isAutoSend,
                              accent: AppColors.geminiPurple,
                              onTap: () => controller.setAutoSend(false),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 5),
                      Align(
                        alignment: Alignment.centerLeft,
                        child: Text(
                          isAutoSend
                              ? strings.sendModeAutoSendDesc
                              : strings.sendModeAutoFillDesc,
                          style: const TextStyle(
                            fontSize: 11.5,
                            color: AppColors.textSecondary,
                          ),
                        ),
                      ),
                    ],
                  );
                },
              ),
              const SizedBox(height: 14),

              // Smart Mix Target Bot
              _SectionLabel(label: strings.smartMixTargetLabel),
              const SizedBox(height: 6),
              ValueListenableBuilder<SmartMixTarget>(
                valueListenable: controller.smartMixTarget,
                builder: (context, target, _) {
                  return Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: SmartMixTarget.values.map((option) {
                      return _ChoicePill(
                        label: strings.targetLabel(option),
                        selected: target == option,
                        accent: AppColors.perplexity,
                        compact: true,
                        onTap: () => controller.setSmartMixTarget(option),
                      );
                    }).toList(),
                  );
                },
              ),

              const SizedBox(height: 16),
              const Divider(height: 1, color: AppColors.border),
              const SizedBox(height: 8),

              _SettingsTile(
                icon: Icons.refresh_rounded,
                iconColor: AppColors.perplexity,
                title: strings.reloadAllBots,
                onTap: onReloadAll,
              ),
              _SettingsTile(
                icon: Icons.delete_sweep_rounded,
                iconColor: AppColors.warning,
                title: strings.clearAll,
                onTap: onClearHistory,
              ),
              _SettingsTile(
                icon: Icons.cleaning_services_rounded,
                iconColor: AppColors.error,
                title: strings.clearCacheCookies,
                onTap: onClearCache,
              ),

              const SizedBox(height: 8),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 10,
                ),
                decoration: BoxDecoration(
                  color: AppColors.bg,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: AppColors.border, width: 1),
                ),
                child: Row(
                  children: <Widget>[
                    const Icon(
                      Icons.info_outline_rounded,
                      size: 17,
                      color: AppColors.textSecondary,
                    ),
                    const SizedBox(width: 10),
                    Text(
                      strings.appInfoTitle,
                      style: const TextStyle(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w600,
                        color: AppColors.textSecondary,
                      ),
                    ),
                    const Spacer(),
                    Text(
                      strings.appInfoValue,
                      style: const TextStyle(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w700,
                        color: AppColors.textPrimary,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

class _SectionLabel extends StatelessWidget {
  const _SectionLabel({required this.label});

  final String label;

  @override
  Widget build(BuildContext context) {
    return Text(
      label,
      style: const TextStyle(
        fontSize: 12,
        fontWeight: FontWeight.w700,
        color: AppColors.textSecondary,
      ),
    );
  }
}

class _ChoicePill extends StatelessWidget {
  const _ChoicePill({
    required this.label,
    required this.selected,
    required this.accent,
    required this.onTap,
    this.compact = false,
  });

  final String label;
  final bool selected;
  final Color accent;
  final VoidCallback onTap;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: selected ? AppColors.input : AppColors.bg,
      borderRadius: BorderRadius.circular(10),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(10),
        child: Container(
          padding: EdgeInsets.symmetric(
            horizontal: compact ? 12 : 10,
            vertical: compact ? 8 : 10,
          ),
          alignment: compact ? null : Alignment.center,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(10),
            border: Border.all(
              color: selected ? accent : AppColors.border,
              width: 1,
            ),
          ),
          child: Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontSize: 12.5,
              fontWeight: selected ? FontWeight.w700 : FontWeight.w600,
              color: selected ? AppColors.textPrimary : AppColors.textSecondary,
            ),
          ),
        ),
      ),
    );
  }
}

class _SettingsTile extends StatelessWidget {
  const _SettingsTile({
    required this.icon,
    required this.iconColor,
    required this.title,
    required this.onTap,
  });

  final IconData icon;
  final Color iconColor;
  final String title;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return ListTile(
      dense: true,
      contentPadding: const EdgeInsets.symmetric(horizontal: 4),
      leading: Icon(icon, size: 20, color: iconColor),
      title: Text(
        title,
        style: const TextStyle(
          fontSize: 13.5,
          fontWeight: FontWeight.w600,
          color: AppColors.textPrimary,
        ),
      ),
      trailing: const Icon(
        Icons.chevron_right_rounded,
        size: 19,
        color: AppColors.textSecondary,
      ),
      onTap: onTap,
    );
  }
}
