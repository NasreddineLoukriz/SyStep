import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';
import 'package:systep/src/core/design_system/index.dart';
import 'package:systep/src/core/infrastructure/config/service_locator.dart';
import 'package:systep/src/core/localization/index.dart';
import 'package:systep/src/core/widgets/privacy_journey_column.dart';
import 'package:systep/src/features/privacy/logic/cubit/privacy_cubit.dart';
import 'package:systep/src/features/privacy/logic/cubit/reflection_deletion_cubit.dart';
import 'package:systep/src/features/privacy/logic/cubit/reflection_deletion_state.dart';

/// A calm, user-readable view of the privacy boundary.
///
/// The screen renders Cubit state and forwards commands only. Encrypted
/// session access and deletion stay behind the Cubit and SessionRecorder.
class PrivacyShieldTabScreen extends StatefulWidget {
  const PrivacyShieldTabScreen({
    super.key,
    this.cubit,
    this.privacyCubit,
    this.isActive = false,
  });

  final ReflectionDeletionCubit? cubit;
  final PrivacyCubit? privacyCubit;
  final bool isActive;

  @override
  State<PrivacyShieldTabScreen> createState() => _PrivacyShieldTabScreenState();
}

class _PrivacyShieldTabScreenState extends State<PrivacyShieldTabScreen> {
  late final ReflectionDeletionCubit _cubit;
  late final PrivacyCubit _privacyCubit;
  bool _showExamples = false;
  int _exampleIndex = 0;

  @override
  void initState() {
    super.initState();
    _cubit = widget.cubit ?? getIt<ReflectionDeletionCubit>();
    _privacyCubit = widget.privacyCubit ?? getIt<PrivacyCubit>();
    _cubit.load();
    _privacyCubit.loadPrivacyData();
  }

  @override
  void didUpdateWidget(covariant PrivacyShieldTabScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!oldWidget.isActive && widget.isActive) {
      _cubit.load();
      _privacyCubit.loadPrivacyData();
    }
  }

  List<_PrivacyExample> _examples(AppLocalizations l10n) => [
    _PrivacyExample(
      title: l10n.text('privacy.session_sample', values: {'number': '1'}),
      original: l10n.locale.languageCode == 'en'
          ? 'My sister has diabetes. My name is Ahmed and I live in Riyadh.'
          : 'أختي مريم عندها سكري، اسمي أحمد وأسكن في الرياض.',
      redacted: l10n.locale.languageCode == 'en'
          ? 'My sister [PERSON_1] has [HEALTH_1]. My name is [PERSON_2] and I live in [LOCATION_1].'
          : 'أختي [PERSON_1] عندها [HEALTH_1]، اسمي [PERSON_2] وأسكن في [LOCATION_1].',
      encrypted: 'YWthdXIzdWpkZkp6ZXN0aW5nQWVzMjU2R2Nt...',
    ),
    _PrivacyExample(
      title: l10n.text('privacy.session_sample', values: {'number': '2'}),
      original: l10n.locale.languageCode == 'en'
          ? 'I called my friend yesterday. Their phone number is 0550123456.'
          : 'قابلت صديقي أمس ورقم هاتفه 0550123456.',
      redacted: l10n.locale.languageCode == 'en'
          ? 'I called my friend [PERSON_1] yesterday. Their phone number is [CONTACT_1].'
          : 'قابلت صديقي [PERSON_1] أمس ورقم هاتفه [CONTACT_1].',
      encrypted: 'cXdlcnR5dWlvcGFzZGZnaGprbHp4Y3Zibm0...',
    ),
  ];

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final colors = AppColors.of(context);
    final examples = _examples(l10n);
    final example = examples[_exampleIndex.clamp(0, examples.length - 1)];

    return BlocConsumer<ReflectionDeletionCubit, ReflectionDeletionState>(
      bloc: _cubit,
      listener: (context, state) {
        if (state is ReflectionDeletionAwaitingConfirmation) {
          showDialog<void>(
            context: context,
            barrierDismissible: false,
            builder: (dialogContext) => AlertDialog(
              title: Text(l10n.text('privacy.delete_reflection_title')),
              content: Text(l10n.text('privacy.delete_reflection_body')),
              actions: [
                TextButton(
                  onPressed: () {
                    _cubit.cancelConfirmation();
                    Navigator.of(dialogContext).pop();
                  },
                  child: Text(l10n.text('privacy.delete_reflection_cancel')),
                ),
                FilledButton(
                  onPressed: () {
                    _cubit.confirmDeletion();
                    Navigator.of(dialogContext).pop();
                  },
                  child: Text(l10n.text('privacy.delete_reflection_confirm')),
                ),
              ],
            ),
          );
        }
      },
      builder: (context, deletionState) {
        final real = switch (deletionState) {
          ReflectionDeletionReady(:final session) => session,
          ReflectionDeletionAwaitingConfirmation(:final session) => session,
          ReflectionDeletionInProgress(:final session) => session,
          ReflectionDeletionFailed(:final session) => session,
          ReflectionDeletionSucceeded(:final nextSession) => nextSession,
          _ => null,
        };
        final deleting = deletionState is ReflectionDeletionInProgress;
        final failed = deletionState is ReflectionDeletionFailed;
        final provenanceCleanupFailed = switch (deletionState) {
          ReflectionDeletionFailed(:final acceptedReflectionId) =>
            acceptedReflectionId != null,
          _ => false,
        };

        return Scaffold(
          body: ListView(
            padding: const EdgeInsets.fromLTRB(16, 20, 16, 28),
            children: [
              _PrivacyHeader(
                title: l10n.text('privacy.title'),
                subtitle: l10n.text('privacy.subtitle'),
              ),
              const SizedBox(height: 16),
              BlocBuilder<PrivacyCubit, PrivacyState>(
                bloc: _privacyCubit,
                builder: (_, privacyState) {
                  final connected = privacyState.maybeWhen(
                    loaded: (isServerConnected, _, _) => isServerConnected,
                    orElse: () => false,
                  );
                  final url = privacyState.maybeWhen(
                    loaded: (_, serverUrl, _) => serverUrl,
                    orElse: () => '',
                  );
                  return _ConnectionCard(
                    connected: connected,
                    url: url,
                    l10n: l10n,
                  );
                },
              ),
              const SizedBox(height: 24),
              if (real != null) ...[
                _SessionHeading(
                  title: l10n.text('privacy.latest'),
                  subtitle: l10n.text('privacy.latest_subtitle'),
                  icon: Icons.auto_awesome_rounded,
                ),
                const SizedBox(height: 12),
                PrivacyJourneyColumn(
                  originalText: real.original,
                  redactedText: real.redacted,
                  encryptedText: real.encryptedText,
                  encryptionLabel: l10n.text('privacy.storage_local'),
                ),
                const SizedBox(height: 12),
                if (failed)
                  Text(
                    provenanceCleanupFailed
                        ? l10n.text(
                            'privacy.delete_reflection_provenance_error',
                          )
                        : l10n.text('privacy.delete_reflection_error'),
                    style: Theme.of(
                      context,
                    ).textTheme.bodyMedium?.copyWith(color: colors.textMuted),
                  ),
                if (failed)
                  Align(
                    alignment: AlignmentDirectional.centerStart,
                    child: TextButton.icon(
                      onPressed: _cubit.retry,
                      icon: const Icon(Icons.refresh_rounded),
                      label: Text(l10n.text('privacy.delete_reflection_retry')),
                    ),
                  )
                else
                  Align(
                    alignment: AlignmentDirectional.centerStart,
                    child: TextButton.icon(
                      onPressed: deleting ? null : _cubit.requestConfirmation,
                      icon: deleting
                          ? const SizedBox(
                              height: 18,
                              width: 18,
                              child: CircularProgressIndicator(strokeWidth: 2),
                            )
                          : const Icon(Icons.delete_outline_rounded),
                      label: Text(
                        deleting
                            ? l10n.text('privacy.delete_reflection_deleting')
                            : l10n.text('privacy.delete_reflection_action'),
                      ),
                    ),
                  ),
              ] else
                _PrivacyEmptyState(
                  title: l10n.text('privacy.empty_title'),
                  body: l10n.text('privacy.empty_body'),
                ),
              const SizedBox(height: 20),
              OutlinedButton.icon(
                onPressed: () => setState(() => _showExamples = !_showExamples),
                icon: Icon(
                  _showExamples
                      ? Icons.visibility_off_outlined
                      : Icons.visibility_outlined,
                ),
                label: Text(
                  _showExamples
                      ? l10n.text('privacy.hide_examples')
                      : l10n.text('privacy.examples'),
                ),
              ),
              if (_showExamples) ...[
                const SizedBox(height: 16),
                Text(
                  l10n.text('privacy.examples_intro'),
                  style: Theme.of(
                    context,
                  ).textTheme.bodySmall?.copyWith(color: colors.textMuted),
                ),
                const SizedBox(height: 10),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    for (var index = 0; index < examples.length; index++)
                      ChoiceChip(
                        label: Text(examples[index].title),
                        selected: _exampleIndex == index,
                        onSelected: (_) =>
                            setState(() => _exampleIndex = index),
                      ),
                  ],
                ),
                const SizedBox(height: 12),
                PrivacyJourneyColumn(
                  originalText: example.original,
                  redactedText: example.redacted,
                  encryptedText: example.encrypted,
                  encryptionLabel: l10n.text('privacy.storage_sycore'),
                ),
              ],
              const SizedBox(height: 20),
              _TransparencyNote(text: l10n.text('privacy.transparency_note')),
            ],
          ),
        );
      },
    );
  }
}

class _PrivacyExample {
  const _PrivacyExample({
    required this.title,
    required this.original,
    required this.redacted,
    required this.encrypted,
  });
  final String title;
  final String original;
  final String redacted;
  final String encrypted;
}

class _PrivacyHeader extends StatelessWidget {
  const _PrivacyHeader({required this.title, required this.subtitle});
  final String title;
  final String subtitle;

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
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: colors.primary.withValues(alpha: 0.15),
              shape: BoxShape.circle,
            ),
            child: Icon(Icons.shield_outlined, color: colors.primary),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: Theme.of(context).textTheme.headlineSmall),
                const SizedBox(height: 6),
                Text(subtitle, style: Theme.of(context).textTheme.bodyMedium),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _ConnectionCard extends StatelessWidget {
  const _ConnectionCard({
    required this.connected,
    required this.url,
    required this.l10n,
  });
  final bool connected;
  final String url;
  final AppLocalizations l10n;

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    final color = connected ? colors.successColor : colors.redactionColor;
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.10),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: color.withValues(alpha: 0.30)),
      ),
      child: Row(
        children: [
          Icon(
            connected ? Icons.cloud_done_rounded : Icons.devices_rounded,
            color: color,
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  connected
                      ? l10n.text('privacy.connected')
                      : l10n.text('privacy.local'),
                  style: Theme.of(
                    context,
                  ).textTheme.labelLarge?.copyWith(color: color),
                ),
                const SizedBox(height: 2),
                Text(
                  url,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: Theme.of(
                    context,
                  ).textTheme.labelSmall?.copyWith(color: colors.textMuted),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _SessionHeading extends StatelessWidget {
  const _SessionHeading({
    required this.title,
    required this.subtitle,
    required this.icon,
  });
  final String title;
  final String subtitle;
  final IconData icon;

  @override
  Widget build(BuildContext context) => Row(
    children: [
      Icon(icon, color: AppColors.of(context).primary),
      const SizedBox(width: 8),
      Expanded(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(title, style: Theme.of(context).textTheme.titleMedium),
            Text(subtitle, style: Theme.of(context).textTheme.bodySmall),
          ],
        ),
      ),
    ],
  );
}

class _PrivacyEmptyState extends StatelessWidget {
  const _PrivacyEmptyState({required this.title, required this.body});
  final String title;
  final String body;

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    return Container(
      padding: const EdgeInsets.all(28),
      decoration: BoxDecoration(
        color: colors.surface,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: colors.divider),
      ),
      child: Column(
        children: [
          Icon(Icons.lock_outline_rounded, color: colors.primary, size: 48),
          const SizedBox(height: 14),
          Text(title, style: Theme.of(context).textTheme.titleMedium),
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

class _TransparencyNote extends StatelessWidget {
  const _TransparencyNote({required this.text});
  final String text;

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: colors.surfaceVariant,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(Icons.info_outline_rounded, color: colors.textMuted, size: 18),
          const SizedBox(width: 8),
          Expanded(
            child: Text(text, style: Theme.of(context).textTheme.bodySmall),
          ),
        ],
      ),
    );
  }
}
