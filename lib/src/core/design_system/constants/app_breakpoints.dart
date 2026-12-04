import 'package:material_ui/material_ui.dart';

/// Responsive layout breakpoints (logical pixels of the screen width).
///
/// - compact: phones (< 768)
/// - medium / expanded: tablets, desktop and web (>= 768)
class AppBreakpoints {
  const AppBreakpoints._();

  /// Below this width the app uses a bottom navigation bar.
  static const double medium = 768;

  /// From this width the navigation rail is shown extended (with labels).
  static const double expanded = 960;

  /// Maximum width of the tab content, so text and buttons do not stretch.
  static const double maxContentWidth = 820;

  /// Fixed height of the bottom navigation bar on phones.
  static const double bottomBarHeight = 64;

  static bool isWide(double width) => width >= medium;

  /// Screen width of the current view (not the width left for a subtree).
  static double screenWidth(BuildContext context) =>
      MediaQuery.sizeOf(context).width;

  static bool isWideOf(BuildContext context) =>
      isWide(screenWidth(context));
}
