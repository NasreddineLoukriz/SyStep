import 'package:material_ui/material_ui.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';

/// شارة عدّاد/وسم صغيرة - مستوحاة من elfulk
/// أمثلة: `جديد`، `مشفرة`، `محررة`
class AppBadge extends StatelessWidget {
  final String label;
  final Color? color;

  const AppBadge({
    super.key,
    required this.label,
    this.color,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final base = color ?? theme.colorScheme.primary;

    return Container(
      padding: EdgeInsets.symmetric(
        horizontal: 8.w,
        vertical: 2.h,
      ),
      decoration: BoxDecoration(
        color: base.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(100.r),
      ),
      child: Text(
        label,
        style: theme.textTheme.labelSmall?.copyWith(
              fontSize: 11.sp,
              fontWeight: FontWeight.w700,
              color: base,
            ) ??
            TextStyle(
              fontSize: 11.sp,
              fontWeight: FontWeight.w700,
              color: base,
            ),
      ),
    );
  }
}
