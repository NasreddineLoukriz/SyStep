import 'package:material_ui/material_ui.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:systep/src/core/localization/index.dart';

/// فقاعة حوار لعرض رسائل الحوار
class DialogueBubble extends StatelessWidget {
  final String role;
  final String message;
  final bool isRedacted;
  final DateTime? timestamp;
  final List<String> detectedActions;
  final String? reflection;
  final String? impact;
  final String? question;

  const DialogueBubble({
    super.key,
    required this.role,
    required this.message,
    this.isRedacted = false,
    this.timestamp,
    this.detectedActions = const [],
    this.reflection,
    this.impact,
    this.question,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isUser = role.toLowerCase() == 'user';

    return Align(
      alignment: isUser ? Alignment.centerRight : Alignment.centerLeft,
      child: Container(
        margin: EdgeInsets.symmetric(vertical: 8.h, horizontal: 12.w),
        padding: EdgeInsets.symmetric(
          horizontal: 12.w,
          vertical: 10.h,
        ),
        decoration: BoxDecoration(
          color: isUser
              ? theme.colorScheme.primary
              : theme.colorScheme.surfaceContainer,
          borderRadius: BorderRadius.circular(12.r),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (isRedacted)
              Padding(
                padding: EdgeInsets.only(bottom: 4.h),
                child: Container(
                  padding: EdgeInsets.symmetric(horizontal: 6.w, vertical: 2.h),
                  decoration: BoxDecoration(
                    color: Colors.orange.withValues(alpha: 0.2),
                    borderRadius: BorderRadius.circular(4.r),
                  ),
                  child: Text(
                    context.l10n.text('evening.local_only'),
                    style: theme.textTheme.labelSmall?.copyWith(
                      fontSize: 10.sp,
                      color: Colors.orange,
                    ),
                  ),
                ),
              ),
            if (!_hasCompanionSections)
              Text(
                message,
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: isUser
                      ? theme.colorScheme.onPrimary
                      : theme.colorScheme.onSurface,
                ),
              )
            else ...[
              if (_text(reflection).isNotEmpty)
                Text(
                  _text(reflection),
                  style: theme.textTheme.bodyMedium?.copyWith(
                    color: theme.colorScheme.onSurface,
                    fontWeight: FontWeight.w600,
                    height: 1.45,
                  ),
                ),
              if (_text(impact).isNotEmpty) ...[
                SizedBox(height: 10.h),
                _CompanionSection(
                  icon: Icons.auto_awesome_rounded,
                  label: context.l10n.text('evening.gentle_impact'),
                  text: _text(impact),
                ),
              ],
              if (_text(question).isNotEmpty) ...[
                SizedBox(height: 10.h),
                _CompanionSection(
                  icon: Icons.chat_bubble_outline_rounded,
                  label: context.l10n.text('evening.optional_question'),
                  text: _text(question),
                ),
              ],
            ],
            if (detectedActions.isNotEmpty) ...[
              SizedBox(height: 8.h),
              Text(
                context.l10n.text('evening.actions'),
                style: theme.textTheme.labelSmall?.copyWith(
                  color: isUser
                      ? theme.colorScheme.onPrimary.withValues(alpha: 0.8)
                      : theme.colorScheme.onSurfaceVariant,
                ),
              ),
              SizedBox(height: 4.h),
              Wrap(
                spacing: 6.w,
                runSpacing: 4.h,
                children: [
                  for (final action in detectedActions)
                    Chip(
                      visualDensity: VisualDensity.compact,
                      label: Text(action),
                    ),
                ],
              ),
            ],
            if (timestamp != null) ...[
              SizedBox(height: 4.h),
              Text(
                '${timestamp!.hour}:${timestamp!.minute}',
                style: theme.textTheme.labelSmall?.copyWith(
                  fontSize: 10.sp,
                  color: isUser
                      ? theme.colorScheme.onPrimary.withValues(alpha: 0.7)
                      : theme.colorScheme.onSurfaceVariant,
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  String _text(String? value) => value?.trim() ?? '';

  bool get _hasCompanionSections =>
      _text(reflection).isNotEmpty ||
      _text(impact).isNotEmpty ||
      _text(question).isNotEmpty;

}


class _CompanionSection extends StatelessWidget {
  const _CompanionSection({
    required this.icon,
    required this.label,
    required this.text,
  });

  final IconData icon;
  final String label;
  final String text;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Container(
      padding: const EdgeInsets.all(8),
      decoration: BoxDecoration(
        color: theme.colorScheme.primaryContainer.withValues(alpha: 0.35),
        borderRadius: BorderRadius.circular(10),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 16, color: theme.colorScheme.primary),
          const SizedBox(width: 7),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  style: theme.textTheme.labelSmall?.copyWith(
                    color: theme.colorScheme.primary,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 2),
                Text(text, style: theme.textTheme.bodySmall),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
