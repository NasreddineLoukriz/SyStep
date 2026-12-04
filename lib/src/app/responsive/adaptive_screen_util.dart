import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:material_ui/material_ui.dart';
import 'package:systep/src/core/design_system/index.dart';

/// Configures [ScreenUtilInit] so sizes scale on phones but never inflate on
/// tablets, desktop and web.
///
/// ScreenUtil scales every `.w/.h/.sp/.r` value by `screenWidth / designWidth`.
/// With a fixed 375px design width a 1920px window would scale text and
/// padding about 5x. Instead:
///
/// - width < [AppBreakpoints.medium] (phones): design size is 375x812, so
///   values adapt to the phone screen.
/// - width >= [AppBreakpoints.medium]: design size equals the window size,
///   so the scale factor is exactly 1.0 and logical pixels are used as-is.
///
/// The design size follows window resizes.
class AdaptiveScreenUtil extends StatefulWidget {
  const AdaptiveScreenUtil({super.key, required this.builder});

  final Widget Function(BuildContext context) builder;

  /// Phone design size.
  static const Size phoneDesignSize = Size(375, 812);

  /// Design size to use for a window of [windowSize] logical pixels.
  @visibleForTesting
  static Size designSizeFor(Size windowSize) {
    if (windowSize.width >= AppBreakpoints.medium &&
        windowSize.height > 0) {
      return windowSize;
    }
    return phoneDesignSize;
  }

  @override
  State<AdaptiveScreenUtil> createState() => _AdaptiveScreenUtilState();
}

class _AdaptiveScreenUtilState extends State<AdaptiveScreenUtil>
    with WidgetsBindingObserver {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeMetrics() {
    if (mounted) setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    final view = View.of(context);
    final windowSize = view.physicalSize / view.devicePixelRatio;

    return ScreenUtilInit(
      designSize: AdaptiveScreenUtil.designSizeFor(windowSize),
      minTextAdapt: true,
      splitScreenMode: true,
      builder: (context, _) => widget.builder(context),
    );
  }
}
