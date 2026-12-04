import 'package:material_ui/material_ui.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:systep/src/core/design_system/index.dart';

/// شارة لعرض حالة البيانات (أصلية، محررة، مشفرة)
class RedactionBadge extends StatelessWidget {
  final String label;
  final RedactionStatus status;

  const RedactionBadge({
    super.key,
    required this.label,
    required this.status,
  });

  Color _getColor(BuildContext context) {
    final colors = AppColors.of(context);
    switch (status) {
      case RedactionStatus.original:
        return colors.originalColor;
      case RedactionStatus.redacted:
        return colors.redactionColor;
      case RedactionStatus.encrypted:
        return colors.encryptionColor;
    }
  }

  IconData _getIcon() {
    switch (status) {
      case RedactionStatus.original:
        return Icons.check_circle;
      case RedactionStatus.redacted:
        return Icons.shield;
      case RedactionStatus.encrypted:
        return Icons.lock;
    }
  }

  @override
  Widget build(BuildContext context) {
    final color = _getColor(context);
    final theme = Theme.of(context);

    return Container(
      padding: EdgeInsets.symmetric(
        horizontal: 12.w,
        vertical: 6.h,
      ),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.15),
        borderRadius: BorderRadius.circular(20.r),
        border: Border.all(color: color.withValues(alpha: 0.3)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(_getIcon(), size: 14.sp, color: color),
          SizedBox(width: 6.w),
          Text(
            label,
            style: theme.textTheme.labelSmall?.copyWith(
              color: color,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }
}

enum RedactionStatus { original, redacted, encrypted }
