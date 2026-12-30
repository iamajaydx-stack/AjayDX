import 'package:material_ui/material_ui.dart';

import '../i18n/app_strings.dart';
import '../models/ai_bot.dart';
import '../theme/app_theme.dart';

/// Slide-over local prompt history drawer with search, tap-to-reuse,
/// Copy, Share, delete single item, and Clear All with confirmation.
class HistoryDrawer extends StatefulWidget {
  const HistoryDrawer({
    super.key,
    required this.items,
    required this.strings,
    required this.onSelectPrompt,
    required this.onCopyPrompt,
    required this.onSharePrompt,
    required this.onDeleteItem,
    required this.onClearAll,
  });

  final List<PromptHistoryItem> items;
  final AppStrings strings;
  final ValueChanged<String> onSelectPrompt;
  final ValueChanged<String> onCopyPrompt;
  final ValueChanged<String> onSharePrompt;
  final ValueChanged<String> onDeleteItem;
  final VoidCallback onClearAll;

  @override
  State<HistoryDrawer> createState() => _HistoryDrawerState();
}

class _HistoryDrawerState extends State<HistoryDrawer> {
  final TextEditingController _searchController = TextEditingController();
  String _query = '';

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  List<PromptHistoryItem> get _filteredItems {
    final q = _query.trim().toLowerCase();
    if (q.isEmpty) return widget.items;
    return widget.items
        .where((item) => item.text.toLowerCase().contains(q))
        .toList();
  }

  @override
  Widget build(BuildContext context) {
    final strings = widget.strings;
    final filtered = _filteredItems;

    return Drawer(
      width: (MediaQuery.sizeOf(context).width * 0.86).clamp(280.0, 380.0),
      backgroundColor: AppColors.bg,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.horizontal(right: Radius.circular(18)),
        side: BorderSide(color: AppColors.border, width: 1),
      ),
      child: SafeArea(
        child: Column(
          children: <Widget>[
            // Header
            Padding(
              padding: const EdgeInsets.fromLTRB(14, 12, 8, 8),
              child: Row(
                children: <Widget>[
                  Container(
                    width: 32,
                    height: 32,
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(9),
                      color: AppColors.surface,
                      border: Border.all(
                        color: AppColors.geminiBlue.withValues(alpha: 0.5),
                      ),
                    ),
                    child: const Icon(
                      Icons.history_rounded,
                      color: AppColors.geminiBlue,
                      size: 18,
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: <Widget>[
                        Text(
                          strings.historyTitle,
                          style: const TextStyle(
                            color: AppColors.textPrimary,
                            fontSize: 16,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        Text(
                          strings.historyCount(widget.items.length),
                          style: const TextStyle(
                            color: AppColors.textSecondary,
                            fontSize: 11,
                          ),
                        ),
                      ],
                    ),
                  ),
                  if (widget.items.isNotEmpty)
                    TextButton.icon(
                      onPressed: widget.onClearAll,
                      icon: const Icon(
                        Icons.delete_sweep_rounded,
                        size: 16,
                        color: AppColors.error,
                      ),
                      label: Text(
                        strings.clearAll,
                        style: const TextStyle(
                          color: AppColors.error,
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                ],
              ),
            ),

            // Search box
            Padding(
              padding: const EdgeInsets.fromLTRB(12, 0, 12, 10),
              child: Container(
                decoration: BoxDecoration(
                  color: AppColors.input,
                  borderRadius: BorderRadius.circular(11),
                  border: Border.all(color: AppColors.border, width: 1),
                ),
                child: TextField(
                  controller: _searchController,
                  onChanged: (value) => setState(() => _query = value),
                  style: const TextStyle(
                    color: AppColors.textPrimary,
                    fontSize: 13,
                  ),
                  cursorColor: AppColors.perplexity,
                  decoration: InputDecoration(
                    isDense: true,
                    border: InputBorder.none,
                    hintText: strings.searchHistoryHint,
                    hintStyle: const TextStyle(
                      color: AppColors.textSecondary,
                      fontSize: 12.5,
                    ),
                    prefixIcon: const Icon(
                      Icons.search_rounded,
                      size: 17,
                      color: AppColors.textSecondary,
                    ),
                    suffixIcon: _query.isNotEmpty
                        ? IconButton(
                            icon: const Icon(
                              Icons.close_rounded,
                              size: 16,
                              color: AppColors.textSecondary,
                            ),
                            onPressed: () {
                              _searchController.clear();
                              setState(() => _query = '');
                            },
                          )
                        : null,
                    contentPadding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 10,
                    ),
                  ),
                ),
              ),
            ),

            const Divider(height: 1, color: AppColors.border),

            // List or empty state
            Expanded(
              child: widget.items.isEmpty
                  ? _EmptyState(
                      icon: Icons.forum_outlined,
                      title: strings.historyEmptyTitle,
                      subtitle: strings.historyEmptySubtitle,
                    )
                  : filtered.isEmpty
                  ? _EmptyState(
                      icon: Icons.search_off_rounded,
                      title: strings.noSearchMatches,
                    )
                  : ListView.separated(
                      padding: const EdgeInsets.all(10),
                      itemCount: filtered.length,
                      separatorBuilder: (context, index) =>
                          const SizedBox(height: 8),
                      itemBuilder: (context, index) {
                        final item = filtered[index];
                        return _HistoryTile(
                          item: item,
                          strings: strings,
                          onTap: () => widget.onSelectPrompt(item.text),
                          onCopy: () => widget.onCopyPrompt(item.text),
                          onShare: () => widget.onSharePrompt(item.text),
                          onDelete: () => widget.onDeleteItem(item.id),
                        );
                      },
                    ),
            ),
          ],
        ),
      ),
    );
  }
}

class _HistoryTile extends StatelessWidget {
  const _HistoryTile({
    required this.item,
    required this.strings,
    required this.onTap,
    required this.onCopy,
    required this.onShare,
    required this.onDelete,
  });

  final PromptHistoryItem item;
  final AppStrings strings;
  final VoidCallback onTap;
  final VoidCallback onCopy;
  final VoidCallback onShare;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppColors.surface,
      borderRadius: BorderRadius.circular(12),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(12),
        child: Container(
          padding: const EdgeInsets.fromLTRB(12, 10, 6, 6),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: AppColors.border, width: 1),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Text(
                item.text,
                maxLines: 3,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  color: AppColors.textPrimary,
                  fontSize: 13,
                  height: 1.38,
                  fontWeight: FontWeight.w500,
                ),
              ),
              const SizedBox(height: 6),
              Row(
                children: <Widget>[
                  const Icon(
                    Icons.schedule_rounded,
                    size: 12,
                    color: AppColors.textSecondary,
                  ),
                  const SizedBox(width: 4),
                  Expanded(
                    child: Text(
                      strings.formatTimestamp(item.timestamp),
                      style: const TextStyle(
                        color: AppColors.textSecondary,
                        fontSize: 10.8,
                      ),
                    ),
                  ),
                  IconButton(
                    tooltip: strings.copy,
                    onPressed: onCopy,
                    visualDensity: VisualDensity.compact,
                    icon: const Icon(
                      Icons.content_copy_rounded,
                      size: 16,
                      color: AppColors.chatgpt,
                    ),
                  ),
                  IconButton(
                    tooltip: strings.share,
                    onPressed: onShare,
                    visualDensity: VisualDensity.compact,
                    icon: const Icon(
                      Icons.share_rounded,
                      size: 16,
                      color: AppColors.geminiBlue,
                    ),
                  ),
                  IconButton(
                    tooltip: strings.delete,
                    onPressed: onDelete,
                    visualDensity: VisualDensity.compact,
                    icon: const Icon(
                      Icons.delete_outline_rounded,
                      size: 17,
                      color: AppColors.textSecondary,
                    ),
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

class _EmptyState extends StatelessWidget {
  const _EmptyState({required this.icon, required this.title, this.subtitle});

  final IconData icon;
  final String title;
  final String? subtitle;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            Icon(
              icon,
              size: 38,
              color: AppColors.textSecondary.withValues(alpha: 0.5),
            ),
            const SizedBox(height: 10),
            Text(
              title,
              textAlign: TextAlign.center,
              style: const TextStyle(
                color: AppColors.textPrimary,
                fontSize: 14,
                fontWeight: FontWeight.w600,
              ),
            ),
            if (subtitle != null) ...<Widget>[
              const SizedBox(height: 5),
              Text(
                subtitle!,
                textAlign: TextAlign.center,
                style: const TextStyle(
                  color: AppColors.textSecondary,
                  fontSize: 12,
                  height: 1.4,
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
