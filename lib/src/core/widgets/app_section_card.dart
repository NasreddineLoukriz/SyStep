import 'package:material_ui/material_ui.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';

/// بطاقة قسم موحدة - مستوحاة من elfulk
/// تُستخدم لتجميع محتوى ذي صلة
class AppSectionCard extends StatelessWidget {
  final String title;
  final String? eyebrow;
  final Widget child;
  final Color? accentColor;

  const AppSectionCard({
    required this.title,
    required this.child,
    this.eyebrow,
    this.accentColor,
    super.key,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final borderColor = accentColor ?? theme.colorScheme.outlineVariant;

    return Container(
      width: double.infinity,
      padding: EdgeInsets.all(16.w),
      decoration: BoxDecoration(
        color: theme.cardTheme.color,
        borderRadius: BorderRadius.circular(16.r),
        border: Border.all(color: borderColor.withValues(alpha: 0.32)),
        boxShadow: [
          BoxShadow(
            color: theme.shadowColor.withValues(alpha: 0.08),
            blurRadius: 16.r,
            offset: Offset(0, 12.h),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (eyebrow != null) ...[
            Text(
              eyebrow!.toUpperCase(),
              style: theme.textTheme.labelMedium?.copyWith(
                color: borderColor,
                fontWeight: FontWeight.w800,
                letterSpacing: 1.1.w,
              ),
            ),
            SizedBox(height: 8.h),
          ],
          Text(
            title,
            style: theme.textTheme.headlineSmall?.copyWith(
              fontWeight: FontWeight.w800,
            ),
          ),
          SizedBox(height: 12.h),
          child,
        ],
      ),
    );
  }
}
