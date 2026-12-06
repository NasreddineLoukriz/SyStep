import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';
import 'package:systep/src/core/design_system/index.dart';
import 'package:systep/src/core/infrastructure/config/service_locator.dart';
import 'package:systep/src/core/localization/index.dart';
import 'package:systep/src/features/habits/logic/cubit/gentle_patterns_cubit.dart';

/// A calm journal of observations derived from locally saved actions.
class StepsTabScreen extends StatefulWidget {
  const StepsTabScreen({super.key, this.cubit});

  /// Allows focused presentation tests to supply an isolated cubit.
  final GentlePatternsCubit? cubit;

  @override
  State<StepsTabScreen> createState() => _StepsTabScreenState();
}

class _StepsTabScreenState extends State<StepsTabScreen> {
  late final GentlePatternsCubit _cubit;

  @override
  void initState() {
    super.initState();
    _cubit = widget.cubit ?? getIt<GentlePatternsCubit>();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _cubit.loadPatterns();
    });
  }

  Future<void> _hide(GentlePatternViewModel observation) async {
    await _cubit.hide(observation.id);
    if (!mounted || _hasError(_cubit.state)) return;

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(context.l10n.text('patterns.hidden_observation')),
        action: SnackBarAction(
          label: context.l10n.text('patterns.restore_observation'),
          onPressed: () => _restore(observation),
        ),
      ),
    );
  }

  Future<void> _restore(GentlePatternViewModel observation) async {
    await _cubit.restore(observation.id);
    if (!mounted || _hasError(_cubit.state)) return;
  }

  Future<void> _showHiddenObservations() async {
    final observations = await _cubit.loadHiddenObservations();
    if (!mounted) return;

    final l10n = context.l10n;
    await showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      builder: (sheetContext) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                l10n.text('patterns.hidden_observations_title'),
                style: Theme.of(context).textTheme.titleLarge,
              ),
              const SizedBox(height: 12),
              if (observations.isEmpty)
                Text(
                  l10n.text('patterns.hidden_observations_empty'),
                  style: Theme.of(context).textTheme.bodyMedium,
                )
              else
                for (final observation in observations)
                  ListTile(
                    contentPadding: EdgeInsets.zero,
                    title: Text(
                      l10n.text('patterns.${observation.observationKey}'),
                    ),
                    trailing: TextButton(
                      onPressed: () {
                        Navigator.of(sheetContext).pop();
                        _restore(observation);
                      },
                      child: Text(l10n.text('patterns.restore_observation')),
                    ),
                  ),
            ],
          ),
        ),
      ),
    );
  }

  static bool _hasError(GentlePatternsState state) =>
      state.maybeWhen(error: (_) => true, orElse: () => false);

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    final l10n = context.l10n;

    return Scaffold(
      body: BlocBuilder<GentlePatternsCubit, GentlePatternsState>(
        bloc: _cubit,
        builder: (context, state) {
          final patterns = state.maybeWhen(
            loading: (patterns) => patterns,
            loaded: (patterns) => patterns,
            error: (patterns) => patterns,
            orElse: () => const <GentlePatternViewModel>[],
          );
          final isLoading = state.maybeWhen(
            loading: (_) => true,
            orElse: () => false,
          );
          final hasError = _hasError(state);

          return RefreshIndicator(
            color: colors.primary,
            onRefresh: _cubit.refresh,
            child: ListView(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: const EdgeInsets.fromLTRB(16, 20, 16, 28),
              children: [
                _JournalHeader(
                  title: l10n.text('patterns.title'),
                  subtitle: l10n.text('patterns.subtitle'),
                  refreshLabel: l10n.text('patterns.retry'),
                  hiddenLabel: l10n.text('patterns.hidden_observations_title'),
                  onRefresh: _cubit.refresh,
                  onShowHidden: _showHiddenObservations,
                ),
                const SizedBox(height: 20),
                if (isLoading && patterns.isEmpty)
                  const Padding(
                    padding: EdgeInsets.symmetric(vertical: 48),
                    child: Center(child: CircularProgressIndicator()),
                  )
                else if (patterns.isEmpty)
                  _JournalEmptyState(
                    title: l10n.text('patterns.empty_title'),
                    body: l10n.text('patterns.empty_body'),
                  )
                else
                  for (final pattern in patterns) ...[
                    _GentlePatternCard(
                      observation: l10n.text(
                        'patterns.${pattern.observationKey}',
                      ),
                      hideLabel: l10n.text('patterns.hide_observation'),
                      onHide: () => _hide(pattern),
                    ),
                    const SizedBox(height: 12),
                  ],
                if (hasError) ...[
                  const SizedBox(height: 16),
                  _PatternRetry(
                    message: l10n.text('patterns.retry_message'),
                    label: l10n.text('patterns.retry'),
                    onRetry: _cubit.retry,
                  ),
                ],
              ],
            ),
          );
        },
      ),
    );
  }
}

class _JournalHeader extends StatelessWidget {
  const _JournalHeader({
    required this.title,
    required this.subtitle,
    required this.refreshLabel,
    required this.hiddenLabel,
    required this.onRefresh,
    required this.onShowHidden,
  });

  final String title;
  final String subtitle;
  final String refreshLabel;
  final String hiddenLabel;
  final VoidCallback onRefresh;
  final VoidCallback onShowHidden;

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
                child: Text(
                  title,
                  style: Theme.of(context).textTheme.headlineSmall,
                ),
              ),
              IconButton(
                tooltip: refreshLabel,
                onPressed: onRefresh,
                icon: const Icon(Icons.refresh_rounded),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(subtitle, style: Theme.of(context).textTheme.bodyMedium),
          Align(
            alignment: AlignmentDirectional.centerStart,
            child: TextButton.icon(
              onPressed: onShowHidden,
              icon: const Icon(Icons.visibility_off_outlined),
              label: Text(hiddenLabel),
            ),
          ),
        ],
      ),
    );
  }
}

class _GentlePatternCard extends StatelessWidget {
  const _GentlePatternCard({
    required this.observation,
    required this.hideLabel,
    required this.onHide,
  });

  final String observation;
  final String hideLabel;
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
            Text(
              observation,
              style: Theme.of(
                context,
              ).textTheme.bodyLarge?.copyWith(color: colors.textMuted),
            ),
            const SizedBox(height: 12),
            Align(
              alignment: AlignmentDirectional.centerEnd,
              child: TextButton.icon(
                onPressed: onHide,
                icon: const Icon(Icons.visibility_off_outlined),
                label: Text(hideLabel),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _PatternRetry extends StatelessWidget {
  const _PatternRetry({
    required this.message,
    required this.label,
    required this.onRetry,
  });

  final String message;
  final String label;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) => Center(
    child: Column(
      children: [
        Text(message, textAlign: TextAlign.center),
        const SizedBox(height: 4),
        TextButton.icon(
          onPressed: onRetry,
          icon: const Icon(Icons.refresh_rounded),
          label: Text(label),
        ),
      ],
    ),
  );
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
          Text(
            body,
            textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.bodySmall,
          ),
        ],
      ),
    );
  }
}
