import 'package:material_ui/material_ui.dart';
import 'package:systep/src/core/design_system/index.dart';
import 'package:systep/src/core/localization/index.dart';

/// A calm journal of recurring gentle actions, not a productivity dashboard.
class StepsTabScreen extends StatefulWidget {
  const StepsTabScreen({super.key});

  @override
  State<StepsTabScreen> createState() => _StepsTabScreenState();
}

class _StepsTabScreenState extends State<StepsTabScreen> {
  late List<_PatternSeed> _patterns;
  String _sortBy = 'recent';
  bool _showPresentOnly = true;

  @override
  void initState() {
    super.initState();
    _patterns = [
      _PatternSeed(
        id: 'water',
        count: 7,
        firstSeen: DateTime.now().subtract(const Duration(days: 15)),
        lastSeen: DateTime.now().subtract(const Duration(days: 1)),
        icon: Icons.water_drop_outlined,
      ),
      _PatternSeed(
        id: 'smile',
        count: 5,
        firstSeen: DateTime.now().subtract(const Duration(days: 10)),
        lastSeen: DateTime.now(),
        icon: Icons.waving_hand_outlined,
      ),
      _PatternSeed(
        id: 'story',
        count: 4,
        firstSeen: DateTime.now().subtract(const Duration(days: 8)),
        lastSeen: DateTime.now().subtract(const Duration(days: 2)),
        icon: Icons.nightlight_round,
      ),
    ];
  }

  Future<void> _refresh() async {
    await Future<void>.delayed(const Duration(milliseconds: 600));
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(context.l10n.text('patterns.refreshed'))),
      );
    }
  }

  List<_PatternSeed> _visiblePatterns() {
    final cutoff = DateTime.now().subtract(const Duration(days: 14));
    final visible = _patterns
        .where((item) => !_showPresentOnly || item.lastSeen.isAfter(cutoff))
        .toList();
    if (_sortBy == 'frequent') {
      visible.sort((a, b) => b.count.compareTo(a.count));
    } else {
      visible.sort((a, b) => b.lastSeen.compareTo(a.lastSeen));
    }
    return visible;
  }

  String _name(AppLocalizations l10n, _PatternSeed item) =>
      l10n.text('patterns.sample_${item.id}_name');

  String _impact(AppLocalizations l10n, _PatternSeed item) =>
      l10n.text('patterns.sample_${item.id}_impact');

  String _date(BuildContext context, DateTime date) {
    final l10n = context.l10n;
    final days = DateTime.now().difference(date).inDays;
    if (days == 0) return l10n.locale.languageCode == 'en' ? 'today' : 'اليوم';
    if (days == 1) return l10n.locale.languageCode == 'en' ? 'yesterday' : 'أمس';
    return l10n.locale.languageCode == 'en'
        ? '$days days ago'
        : 'قبل $days أيام';
  }

  Future<void> _showPatternMenu(BuildContext context) async {
    final l10n = context.l10n;
    final selected = await showModalBottomSheet<String>(
      context: context,
      showDragHandle: true,
      builder: (sheetContext) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: const EdgeInsets.all(16),
              child: Text(
                l10n.text('patterns.sort'),
                style: Theme.of(context).textTheme.titleMedium,
              ),
            ),
            RadioGroup<String>(
              groupValue: _sortBy,
              onChanged: (value) => Navigator.pop(sheetContext, value),
              child: Column(
                children: [
                  RadioListTile<String>(
                    value: 'recent',
                    title: Text(l10n.text('patterns.sort_recent')),
                  ),
                  RadioListTile<String>(
                    value: 'frequent',
                    title: Text(l10n.text('patterns.sort_frequent')),
                  ),
                ],
              ),
            ),
            const Divider(),
            SwitchListTile.adaptive(
              value: _showPresentOnly,
              onChanged: (value) {
                Navigator.pop(sheetContext, value ? 'present' : 'all');
              },
              title: Text(l10n.text('patterns.filter_present')),
            ),
            const SizedBox(height: 8),
          ],
        ),
      ),
    );
    if (selected == null || !mounted) return;
    setState(() {
      if (selected == 'recent' || selected == 'frequent') {
        _sortBy = selected;
      } else {
        _showPresentOnly = selected == 'present';
      }
    });
  }

  void _deletePattern(_PatternSeed item) {
    final l10n = context.l10n;
    showDialog<void>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(l10n.text('patterns.delete_title')),
        content: Text(
          l10n.text('patterns.delete_confirm', values: {'name': _name(l10n, item)}),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: Text(l10n.text('common.cancel')),
          ),
          FilledButton.tonal(
            onPressed: () {
              setState(() => _patterns.remove(item));
              Navigator.pop(dialogContext);
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(content: Text(l10n.text('patterns.deleted'))),
              );
            },
            child: Text(l10n.text('common.delete')),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    final l10n = context.l10n;
    final patterns = _visiblePatterns();

    return Scaffold(
      body: RefreshIndicator(
        onRefresh: _refresh,
        color: colors.primary,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 20, 16, 28),
          children: [
            _JournalHeader(
              title: l10n.text('patterns.title'),
              subtitle: l10n.text('patterns.subtitle'),
              countLabel: l10n.text(
                'patterns.week_summary',
                values: {'count': '${patterns.length}'},
              ),
              actionLabel: l10n.text('patterns.sort'),
              onAction: () => _showPatternMenu(context),
            ),
            const SizedBox(height: 20),
            if (patterns.isEmpty)
              _JournalEmptyState(
                title: l10n.text('patterns.empty_title'),
                body: l10n.text('patterns.empty_body'),
              )
            else
              for (final pattern in patterns) ...[
                _GentlePatternCard(
                  icon: pattern.icon,
                  title: _name(l10n, pattern),
                  impact: _impact(l10n, pattern),
                  countLabel: l10n.text(
                    'patterns.noticed',
                    values: {'count': '${pattern.count}'},
                  ),
                  lastSeenLabel: l10n.text(
                    'patterns.last_seen',
                    values: {'date': _date(context, pattern.lastSeen)},
                  ),
                  onDelete: () => _deletePattern(pattern),
                  onView: () => ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text(
                        l10n.text('patterns.details_soon', values: {'name': _name(l10n, pattern)}),
                      ),
                    ),
                  ),
                  onHide: () {
                    setState(() => _patterns.remove(pattern));
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(content: Text(l10n.text('patterns.hidden'))),
                    );
                  },
                ),
                const SizedBox(height: 12),
              ],
            const SizedBox(height: 8),
            Text(
              l10n.text('patterns.quiet_note'),
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    color: colors.textMuted,
                  ),
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }
}

class _PatternSeed {
  const _PatternSeed({
    required this.id,
    required this.count,
    required this.firstSeen,
    required this.lastSeen,
    required this.icon,
  });

  final String id;
  final int count;
  final DateTime firstSeen;
  final DateTime lastSeen;
  final IconData icon;
}

class _JournalHeader extends StatelessWidget {
  const _JournalHeader({
    required this.title,
    required this.subtitle,
    required this.countLabel,
    required this.actionLabel,
    required this.onAction,
  });

  final String title;
  final String subtitle;
  final String countLabel;
  final String actionLabel;
  final VoidCallback onAction;

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: colors.primaryContainer.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: colors.primary.withValues(alpha: 0.22)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(Icons.auto_awesome_rounded, color: colors.primary),
              const SizedBox(width: 8),
              Expanded(
                child: Text(title, style: Theme.of(context).textTheme.headlineSmall),
              ),
              IconButton(
                tooltip: actionLabel,
                onPressed: onAction,
                icon: const Icon(Icons.tune_rounded),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(subtitle, style: Theme.of(context).textTheme.bodyMedium),
          const SizedBox(height: 16),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            decoration: BoxDecoration(
              color: colors.surface,
              borderRadius: BorderRadius.circular(16),
            ),
            child: Text(
              countLabel,
              style: Theme.of(context).textTheme.labelLarge?.copyWith(
                    color: colors.primary,
                  ),
            ),
          ),
        ],
      ),
    );
  }
}

class _GentlePatternCard extends StatelessWidget {
  const _GentlePatternCard({
    required this.icon,
    required this.title,
    required this.impact,
    required this.countLabel,
    required this.lastSeenLabel,
    required this.onDelete,
    required this.onView,
    required this.onHide,
  });

  final IconData icon;
  final String title;
  final String impact;
  final String countLabel;
  final String lastSeenLabel;
  final VoidCallback onDelete;
  final VoidCallback onView;
  final VoidCallback onHide;

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(22),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: colors.primary.withValues(alpha: 0.14),
                    shape: BoxShape.circle,
                  ),
                  child: Icon(icon, color: colors.primary),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(title, style: Theme.of(context).textTheme.titleLarge),
                ),
                PopupMenuButton<_PatternMenuAction>(
                  tooltip: context.l10n.text('patterns.sort'),
                  icon: Icon(Icons.more_horiz_rounded, color: colors.textMuted),
                  onSelected: (action) => switch (action) {
                    _PatternMenuAction.view => onView(),
                    _PatternMenuAction.hide => onHide(),
                    _PatternMenuAction.delete => onDelete(),
                  },
                  itemBuilder: (context) => [
                    PopupMenuItem(
                      value: _PatternMenuAction.view,
                      child: Text(context.l10n.text('patterns.view')),
                    ),
                    PopupMenuItem(
                      value: _PatternMenuAction.hide,
                      child: Text(context.l10n.text('patterns.hide')),
                    ),
                    PopupMenuItem(
                      value: _PatternMenuAction.delete,
                      child: Text(context.l10n.text('common.delete')),
                    ),
                  ],
                ),
              ],
            ),
            const SizedBox(height: 16),
            Text(impact, style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                  color: colors.textMuted,
                )),
            const SizedBox(height: 14),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                _PatternPill(icon: Icons.repeat_rounded, text: countLabel),
                _PatternPill(icon: Icons.schedule_rounded, text: lastSeenLabel),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

enum _PatternMenuAction { view, hide, delete }

class _PatternPill extends StatelessWidget {
  const _PatternPill({required this.icon, required this.text});
  final IconData icon;
  final String text;

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: colors.primaryContainer.withValues(alpha: 0.08),
        border: Border.all(color: colors.divider),
        borderRadius: BorderRadius.circular(18),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 14, color: colors.textMuted),
          const SizedBox(width: 5),
          Flexible(
            child: Text(
              text,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: Theme.of(context).textTheme.labelMedium?.copyWith(
                color: colors.textMuted,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _JournalEmptyState extends StatelessWidget {
  const _JournalEmptyState({required this.title, required this.body});
  final String title;
  final String body;

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    return Container(
      padding: const EdgeInsets.all(32),
      decoration: BoxDecoration(
        color: colors.surface,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: colors.divider),
      ),
      child: Column(
        children: [
          Icon(Icons.spa_rounded, size: 52, color: colors.textMuted),
          const SizedBox(height: 14),
          Text(title, style: Theme.of(context).textTheme.titleLarge),
          const SizedBox(height: 8),
          Text(body, textAlign: TextAlign.center, style: Theme.of(context).textTheme.bodySmall),
        ],
      ),
    );
  }
}
