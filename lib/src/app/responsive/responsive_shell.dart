import 'package:material_ui/material_ui.dart';
import 'package:systep/src/core/design_system/index.dart';

/// One navigation target of the [ResponsiveShell].
class ShellDestination {
  const ShellDestination({
    required this.label,
    required this.icon,
    required this.selectedIcon,
  });

  final String label;
  final IconData icon;
  final IconData selectedIcon;
}

/// Adaptive scaffold used as the app's home layout.
///
/// - width < [AppBreakpoints.medium] (phones): [NavigationBar] at the bottom
///   with a fixed height of [AppBreakpoints.bottomBarHeight].
/// - width >= [AppBreakpoints.medium] (tablet, desktop, web): [NavigationRail]
///   on the side, extended (with labels) from [AppBreakpoints.expanded].
///
/// The page content is centered and limited to
/// [AppBreakpoints.maxContentWidth] so text and buttons never stretch on wide
/// screens. All pages stay alive (an [IndexedStack] is used), so switching
/// tabs does not lose the state of the chat.
///
/// The rail and the bar follow the ambient text direction, so the rail sits on
/// the right in RTL and on the left in LTR.
class ResponsiveShell extends StatelessWidget {
  const ResponsiveShell({
    super.key,
    required this.currentIndex,
    required this.onSelected,
    required this.destinations,
    required this.pages,
    this.appBar,
  })  : assert(destinations.length >= 2),
        assert(destinations.length == pages.length);

  final int currentIndex;
  final ValueChanged<int> onSelected;
  final List<ShellDestination> destinations;
  final List<Widget> pages;
  final PreferredSizeWidget? appBar;

  @override
  Widget build(BuildContext context) {
    final width = AppBreakpoints.screenWidth(context);
    final wide = AppBreakpoints.isWide(width);
    final extended = width >= AppBreakpoints.expanded;

    // Align alone loosens the width constraint, which made desktop pages
    // collapse into a narrow column. The SizedBox forces every tab to use the
    // available width up to the readable 820px maximum.
    final content = Center(
      child: ConstrainedBox(
        constraints:
            const BoxConstraints(maxWidth: AppBreakpoints.maxContentWidth),
        child: SizedBox(
          width: double.infinity,
          child: IndexedStack(index: currentIndex, children: pages),
        ),
      ),
    );

    if (!wide) {
      return Scaffold(
        appBar: appBar,
        body: content,
        bottomNavigationBar: NavigationBar(
          height: AppBreakpoints.bottomBarHeight,
          selectedIndex: currentIndex,
          onDestinationSelected: onSelected,
          labelBehavior: NavigationDestinationLabelBehavior.alwaysShow,
          destinations: [
            for (final d in destinations)
              NavigationDestination(
                icon: Icon(d.icon),
                selectedIcon: Icon(d.selectedIcon),
                label: d.label,
              ),
          ],
        ),
      );
    }

    return Scaffold(
      appBar: appBar,
      body: Row(
        children: [
          NavigationRail(
            selectedIndex: currentIndex,
            onDestinationSelected: onSelected,
            extended: extended,
            minWidth: 88,
            minExtendedWidth: 196,
            selectedLabelTextStyle: Theme.of(context).textTheme.labelLarge?.copyWith(
                  fontWeight: FontWeight.w700,
                ),
            unselectedLabelTextStyle: Theme.of(context).textTheme.labelMedium?.copyWith(
                  fontSize: 12,
                ),
            // Labels are shown under icons on tablets and beside them on
            // desktop widths.
            labelType:
                extended ? NavigationRailLabelType.none : NavigationRailLabelType.all,
            destinations: [
              for (final d in destinations)
                NavigationRailDestination(
                  icon: Icon(d.icon),
                  selectedIcon: Icon(d.selectedIcon),
                  label: Text(d.label),
                ),
            ],
          ),
          const VerticalDivider(width: 1, thickness: 1),
          Expanded(child: content),
        ],
      ),
    );
  }
}
