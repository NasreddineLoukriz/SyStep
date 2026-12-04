import 'package:material_ui/material_ui.dart';
import 'package:systep/src/core/design_system/index.dart';
import 'package:systep/src/core/localization/index.dart';

class HabitCard extends StatelessWidget {
  final String habitName;
  final int occurrenceCount;
  final DateTime? firstDetected;
  final DateTime? lastOccurrence;
  final String? impact;
  final VoidCallback? onDelete;
  final VoidCallback? onTap;

  const HabitCard({
    super.key,
    required this.habitName,
    required this.occurrenceCount,
    this.firstDetected,
    this.lastOccurrence,
    this.impact,
    this.onDelete,
    this.onTap,
  });

  String _formatDate(DateTime? date) {
    if (date == null) return '-';
    final now = DateTime.now();
    final difference = now.difference(date);

    if (difference.inDays == 0) {
      return 'اليوم';
    } else if (difference.inDays == 1) {
      return 'أمس';
    } else if (difference.inDays < 7) {
      return 'قبل ${difference.inDays} أيام';
    } else {
      return '${date.day}/${date.month}/${date.year}';
    }
  }

  String _getImpactIcon(String? impact) {
    if (impact == null) return '✨';
    final lower = impact.toLowerCase();
    if (lower.contains('تحسين') || lower.contains('إيجابي')) {
      return '💚';
    } else if (lower.contains('راحة') || lower.contains('هدوء')) {
      return '😊';
    } else if (lower.contains('قوة') || lower.contains('شجاعة')) {
      return '💪';
    }
    return '✨';
  }

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    final textDirection = Directionality.of(context);

    return GestureDetector(
      onTap: onTap,
      child: Card(
        margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            textDirection: textDirection,
            children: [
              // Header: Habit name and delete button
              Row(
                textDirection: textDirection,
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Expanded(
                    child: Row(
                      textDirection: textDirection,
                      children: [
                        Text(
                          _getImpactIcon(impact),
                          style: const TextStyle(fontSize: 24),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Text(
                            habitName,
                            style: Theme.of(context)
                                .textTheme
                                .bodyLarge
                                ?.copyWith(fontWeight: FontWeight.w600),
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      ],
                    ),
                  ),
                  if (onDelete != null)
                    IconButton(
                      onPressed: onDelete,
                      icon: Icon(
                        Icons.close_rounded,
                        color: colors.error.withValues(alpha: 0.7),
                      ),
                      tooltip: context.l10n.text('common.delete'),
                      iconSize: 20,
                      constraints: const BoxConstraints(
                        minWidth: 32,
                        minHeight: 32,
                      ),
                      padding: const EdgeInsets.all(4),
                    ),
                ],
              ),
              const SizedBox(height: 10),
              // Occurrence count with indicator
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 6,
                ),
                decoration: BoxDecoration(
                  color: colors.primary.withValues(alpha: 0.2),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Row(
                  textDirection: textDirection,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      Icons.show_chart_rounded,
                      size: 14,
                      color: colors.primary,
                    ),
                    const SizedBox(width: 6),
                    Text(
                      context.l10n.text('patterns.observations', values: {'count': '$occurrenceCount'}),
                      style: Theme.of(context).textTheme.labelMedium?.copyWith(
                            color: colors.primary,
                            fontWeight: FontWeight.w600,
                          ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 10),
              // Dates info
              Row(
                textDirection: textDirection,
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      textDirection: textDirection,
                      children: [
                        Text(
                          context.l10n.text('patterns.first_seen'),
                          style: Theme.of(context).textTheme.labelMedium,
                        ),
                        const SizedBox(height: 2),
                        Text(
                          _formatDate(firstDetected),
                          style: Theme.of(context).textTheme.bodySmall,
                        ),
                      ],
                    ),
                  ),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      textDirection: textDirection,
                      children: [
                        Text(
                          context.l10n.text('patterns.last_seen'),
                          style: Theme.of(context).textTheme.labelMedium,
                        ),
                        const SizedBox(height: 2),
                        Text(
                          _formatDate(lastOccurrence),
                          style: Theme.of(context).textTheme.bodySmall,
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              if (impact != null) ...[
                const SizedBox(height: 10),
                Text(
                  context.l10n.text('patterns.gentle_impact', values: {'impact': '$impact'}),
                  style: Theme.of(context).textTheme.bodySmall,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
