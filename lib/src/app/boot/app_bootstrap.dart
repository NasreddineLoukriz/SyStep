import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';
import 'package:systep/src/app/responsive/responsive_shell.dart';
import 'package:systep/src/app/settings/settings_cubit.dart';
import 'package:systep/src/app/settings/settings_dialog.dart';
import 'package:systep/src/core/localization/index.dart';
import 'package:systep/src/features/dialogue/presentation/screens/evening_tab_screen.dart';
import 'package:systep/src/features/habits/presentation/screens/steps_tab_screen.dart';
import 'package:systep/src/features/privacy/presentation/screens/privacy_shield_tab_screen.dart';

/// AppBootstrap - Main home screen.
///
/// Composes the [ResponsiveShell] (bottom bar on phones, side rail on wider
/// screens) with a single top AppBar and the three tabs.
///
/// Requires a [SettingsCubit] above it in the widget tree.
class AppBootstrap extends StatefulWidget {
  const AppBootstrap({super.key});

  @override
  State<AppBootstrap> createState() => _AppBootstrapState();
}

class _AppBootstrapState extends State<AppBootstrap> {
  int _currentTab = 0;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final destinations = [
      ShellDestination(
        label: l10n.text('navigation.evening'),
        icon: Icons.chat_bubble_outline_rounded,
        selectedIcon: Icons.chat_bubble_rounded,
      ),
      ShellDestination(
        label: l10n.text('navigation.patterns'),
        icon: Icons.explore_outlined,
        selectedIcon: Icons.explore_rounded,
      ),
      ShellDestination(
        label: l10n.text('navigation.privacy'),
        icon: Icons.shield_outlined,
        selectedIcon: Icons.shield_rounded,
      ),
    ];
    return ResponsiveShell(
      currentIndex: _currentTab,
      onSelected: (index) => setState(() => _currentTab = index),
      destinations: destinations,
      pages: [
        const EveningTabScreen(),
        const StepsTabScreen(),
        PrivacyShieldTabScreen(isActive: _currentTab == 2),
      ],
      appBar: const _SyStepAppBar(),
    );
  }
}

/// Top bar: logo and exactly three icon actions (language, theme, settings).
class _SyStepAppBar extends StatelessWidget implements PreferredSizeWidget {
  const _SyStepAppBar();

  @override
  Size get preferredSize => const Size.fromHeight(kToolbarHeight);

  @override
  Widget build(BuildContext context) {
    final settings = context.watch<SettingsCubit>().state;
    final cubit = context.read<SettingsCubit>();
    final isDark = Theme.of(context).brightness == Brightness.dark;
    // The language the button will switch to.
    final targetLanguage = settings.languageCode == 'ar' ? 'EN' : 'AR';
    final l10n = context.l10n;

    return AppBar(
      automaticallyImplyLeading: false,
      // A compact text title keeps all three accessible action buttons
      // reachable on a 320px phone without overflowing the toolbar.
      title: const Text(
        'SyStep',
        style: TextStyle(
          fontSize: 18,
          fontWeight: FontWeight.w700,
          letterSpacing: 0.3,
        ),
      ),
      actions: [
        IconButton(
          tooltip: l10n.text(
            'navigation.language',
            values: {'target': targetLanguage},
          ),
          icon: const Icon(Icons.translate_rounded),
          onPressed: cubit.toggleLanguage,
        ),
        IconButton(
          tooltip: isDark
              ? l10n.text('navigation.light')
              : l10n.text('navigation.dark'),
          icon: Icon(
            isDark ? Icons.light_mode_rounded : Icons.dark_mode_rounded,
          ),
          onPressed: () =>
              cubit.setThemeMode(isDark ? ThemeMode.light : ThemeMode.dark),
        ),
        IconButton(
          tooltip: l10n.text('navigation.settings'),
          icon: const Icon(Icons.settings_rounded),
          onPressed: () => showDialog<void>(
            context: context,
            builder: (_) => const SettingsDialog(),
          ),
        ),
        const SizedBox(width: 4),
      ],
    );
  }
}
