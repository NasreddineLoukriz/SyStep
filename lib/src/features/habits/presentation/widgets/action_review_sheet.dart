import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';
import 'package:systep/src/core/design_system/index.dart';
import 'package:systep/src/core/domain/entities/extracted_action.dart';
import 'package:systep/src/core/infrastructure/config/service_locator.dart';
import 'package:systep/src/core/localization/index.dart';
import 'package:systep/src/features/habits/logic/cubit/action_review_cubit.dart';

/// Lets a person choose which locally extracted actions to keep.
///
/// The sheet only renders and forwards choices to [ActionReviewCubit]. It does
/// not inspect encrypted storage or invoke a detection adapter.
class ActionReviewSheet extends StatefulWidget {
  const ActionReviewSheet({
    super.key,
    required this.cubit,
    required this.actions,
  });

  final ActionReviewCubit cubit;
  final List<ExtractedAction> actions;

  /// Starts local extraction after a reflection has been recorded, then opens
  /// this sheet only when there are actions to review.
  static Future<void> present(
    BuildContext context, {
    required String reflectionId,
    required String reflection,
    required DateTime reflectedAt,
    ActionReviewCubit? cubit,
  }) async {
    if (cubit == null && !getIt.isRegistered<ActionReviewCubit>()) {
      return;
    }
    final reviewCubit = cubit ?? getIt<ActionReviewCubit>();
    await reviewCubit.beginReview(
      reflectionId: reflectionId,
      reflection: reflection,
      reflectedAt: reflectedAt,
    );
    if (!context.mounted) return;

    final actions = reviewCubit.state.maybeWhen(
      reviewing: (_, _, actions) => actions,
      orElse: () => null,
    );
    if (actions != null) {
      await showModalBottomSheet<void>(
        context: context,
        isScrollControlled: true,
        showDragHandle: true,
        builder: (_) => SafeArea(
          top: false,
          child: ActionReviewSheet(cubit: reviewCubit, actions: actions),
        ),
      );
      return;
    }

    final failed = reviewCubit.state.maybeWhen(
      error: (_, _) => true,
      orElse: () => false,
    );
    if (failed) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(context.l10n.text('action_review.error'))),
      );
    }
  }

  @override
  State<ActionReviewSheet> createState() => _ActionReviewSheetState();
}

class _ActionReviewSheetState extends State<ActionReviewSheet> {
  late Set<String> _selectedActionIds;

  @override
  void initState() {
    super.initState();
    _selectedActionIds = <String>{};
  }

  void _setSelected(ExtractedAction action, bool selected) {
    setState(() {
      if (selected) {
        _selectedActionIds.add(action.id);
      } else {
        _selectedActionIds.remove(action.id);
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    final l10n = context.l10n;

    return BlocConsumer<ActionReviewCubit, ActionReviewState>(
      bloc: widget.cubit,
      listener: (context, state) {
        state.maybeWhen(
          complete: () => Navigator.of(context).maybePop(),
          error: (_, selectedActionIds) {
            if (selectedActionIds.isNotEmpty) {
              setState(() {
                _selectedActionIds = Set<String>.from(selectedActionIds);
              });
            }
          },
          orElse: () {},
        );
      },
      builder: (context, state) {
        final isSaving = state.maybeWhen(
          saving: () => true,
          orElse: () => false,
        );
        final hasError = state.maybeWhen(
          error: (_, _) => true,
          orElse: () => false,
        );

        return ConstrainedBox(
          constraints: BoxConstraints(
            maxHeight: MediaQuery.sizeOf(context).height * 0.82,
          ),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  l10n.text('action_review.title'),
                  style: Theme.of(context).textTheme.titleLarge,
                ),
                const SizedBox(height: 8),
                Text(
                  l10n.text('action_review.intro'),
                  style: Theme.of(
                    context,
                  ).textTheme.bodyMedium?.copyWith(color: colors.textMuted),
                ),
                const SizedBox(height: 12),
                Flexible(
                  child: ListView.separated(
                    shrinkWrap: true,
                    itemCount: widget.actions.length,
                    separatorBuilder: (_, _) => const SizedBox(height: 8),
                    itemBuilder: (context, index) {
                      final action = widget.actions[index];
                      final selected = _selectedActionIds.contains(action.id);
                      return _ActionChoice(
                        action: action,
                        selected: selected,
                        enabled: !isSaving,
                        selectedLabel: l10n.text('action_review.selected'),
                        unselectedLabel: l10n.text('action_review.unselected'),
                        onChanged: (value) => _setSelected(action, value),
                      );
                    },
                  ),
                ),
                if (hasError) ...[
                  const SizedBox(height: 12),
                  Text(
                    l10n.text('action_review.error'),
                    style: Theme.of(
                      context,
                    ).textTheme.bodyMedium?.copyWith(color: colors.textMuted),
                  ),
                  Align(
                    alignment: AlignmentDirectional.centerStart,
                    child: TextButton.icon(
                      onPressed: isSaving ? null : widget.cubit.retry,
                      icon: const Icon(Icons.refresh_rounded),
                      label: Text(l10n.text('action_review.retry')),
                    ),
                  ),
                ],
                const SizedBox(height: 12),
                SizedBox(
                  width: double.infinity,
                  child: FilledButton(
                    onPressed: isSaving
                        ? null
                        : () => widget.cubit.confirm(_selectedActionIds),
                    child: isSaving
                        ? Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              const SizedBox(
                                height: 18,
                                width: 18,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                ),
                              ),
                              const SizedBox(width: 10),
                              Text(l10n.text('action_review.saving')),
                            ],
                          )
                        : Text(l10n.text('action_review.confirm')),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}

class _ActionChoice extends StatelessWidget {
  const _ActionChoice({
    required this.action,
    required this.selected,
    required this.enabled,
    required this.selectedLabel,
    required this.unselectedLabel,
    required this.onChanged,
  });

  final ExtractedAction action;
  final bool selected;
  final bool enabled;
  final String selectedLabel;
  final String unselectedLabel;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    final choiceLabel = selected ? selectedLabel : unselectedLabel;
    return Semantics(
      label: '${action.description}: $choiceLabel',
      toggled: selected,
      child: Material(
        color: selected
            ? colors.primaryContainer.withValues(alpha: 0.12)
            : colors.surface,
        borderRadius: BorderRadius.circular(16),
        child: InkWell(
          borderRadius: BorderRadius.circular(16),
          onTap: enabled ? () => onChanged(!selected) : null,
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            decoration: BoxDecoration(
              border: Border.all(
                color: selected ? colors.primary : colors.divider,
              ),
              borderRadius: BorderRadius.circular(16),
            ),
            child: Row(
              children: [
                Checkbox(
                  value: selected,
                  onChanged: enabled
                      ? (value) => onChanged(value ?? false)
                      : null,
                ),
                const SizedBox(width: 4),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        action.description,
                        style: Theme.of(context).textTheme.bodyLarge,
                      ),
                      const SizedBox(height: 2),
                      Text(
                        choiceLabel,
                        style: Theme.of(context).textTheme.bodySmall?.copyWith(
                          color: colors.textMuted,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
