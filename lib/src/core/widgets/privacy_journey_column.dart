import 'package:material_ui/material_ui.dart';
import 'package:systep/src/core/design_system/index.dart';
import 'package:systep/src/core/localization/index.dart';

/// A stable three-stage privacy journey.
///
/// Desktop uses three equal-height cards. Mobile uses a vertical sequence with
/// flexible text areas, so neither long ciphertext nor short text distorts the
/// visual rhythm.
class PrivacyJourneyColumn extends StatelessWidget {
  const PrivacyJourneyColumn({
    super.key,
    required this.originalText,
    required this.redactedText,
    required this.encryptedText,
    this.encryptionLabel = 'AES-256-GCM',
  });

  final String originalText;
  final String redactedText;
  final String encryptedText;
  final String encryptionLabel;

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    final l10n = context.l10n;
    final stages = [
      _JourneyStage(
        step: l10n.text('privacy.stage_local'),
        title: l10n.text('privacy.original'),
        subtitle: l10n.text('privacy.local_only'),
        badge: l10n.text('privacy.badge_local'),
        text: originalText,
        icon: Icons.phone_android_rounded,
        color: colors.originalColor,
      ),
      _JourneyStage(
        step: l10n.text('privacy.stage_safe'),
        title: l10n.text('privacy.redacted'),
        subtitle: l10n.text('privacy.redacted_safe'),
        badge: l10n.text('privacy.badge_safe'),
        text: redactedText,
        icon: Icons.shield_outlined,
        color: colors.redactionColor,
      ),
      _JourneyStage(
        step: l10n.text('privacy.stage_storage'),
        title: l10n.text('privacy.encrypted'),
        subtitle: encryptionLabel,
        badge: l10n.text('privacy.badge_storage'),
        text: encryptedText,
        icon: Icons.lock_outline_rounded,
        color: colors.encryptionColor,
        footerLabel: l10n.text('privacy.copy'),
      ),
    ];

    if (AppBreakpoints.isWideOf(context)) {
      return SizedBox(
        height: 292,
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Expanded(child: _StageCard(stage: stages[0], desktop: true)),
            _JourneyConnector(color: colors.primary, horizontal: true),
            Expanded(child: _StageCard(stage: stages[1], desktop: true)),
            _JourneyConnector(color: colors.primary, horizontal: true),
            Expanded(child: _StageCard(stage: stages[2], desktop: true)),
          ],
        ),
      );
    }

    return Column(
      children: [
        _StageCard(stage: stages[0]),
        _JourneyConnector(color: colors.primary, horizontal: false),
        _StageCard(stage: stages[1]),
        _JourneyConnector(color: colors.primary, horizontal: false),
        _StageCard(stage: stages[2]),
      ],
    );
  }
}

class _JourneyStage {
  const _JourneyStage({
    required this.step,
    required this.title,
    required this.subtitle,
    required this.badge,
    required this.text,
    required this.icon,
    required this.color,
    this.footerLabel,
  });

  final String step;
  final String title;
  final String subtitle;
  final String badge;
  final String text;
  final IconData icon;
  final Color color;
  final String? footerLabel;
}

class _StageCard extends StatelessWidget {
  const _StageCard({required this.stage, this.desktop = false});

  final _JourneyStage stage;
  final bool desktop;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final compactText = stage.text.length > 92
        ? '${stage.text.substring(0, 92)}…'
        : stage.text;

    return Card(
      clipBehavior: Clip.antiAlias,
      child: Padding(
        padding: EdgeInsets.all(desktop ? 14 : 16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Fixed-height heading keeps all stage content aligned.
            SizedBox(
              height: 68,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    stage.step,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: Theme.of(context).textTheme.labelSmall?.copyWith(
                          color: stage.color,
                          fontWeight: FontWeight.w700,
                        ),
                  ),
                  const SizedBox(height: 7),
                  Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(7),
                        decoration: BoxDecoration(
                          color: stage.color.withValues(alpha: 0.14),
                          shape: BoxShape.circle,
                        ),
                        child: Icon(stage.icon, color: stage.color, size: 17),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              stage.title,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: Theme.of(context).textTheme.titleSmall,
                            ),
                            Text(
                              stage.subtitle,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: Theme.of(context).textTheme.labelSmall?.copyWith(
                                    color: AppColors.of(context).textMuted,
                                  ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            _StageBadge(label: stage.badge, color: stage.color),
            const SizedBox(height: 10),
            if (desktop)
              Expanded(child: _TextSurface(text: compactText, stage: stage))
            else
              ConstrainedBox(
                constraints: const BoxConstraints(minHeight: 90, maxHeight: 180),
                child: _TextSurface(text: stage.text, stage: stage),
              ),
            const SizedBox(height: 8),
            // Every card reserves the same footer height. Only Stored text has
            // an action, so it cannot make that card taller than the others.
            SizedBox(
              height: 32,
              child: stage.footerLabel == null
                  ? const SizedBox.shrink()
                  : Align(
                      alignment: AlignmentDirectional.centerStart,
                      child: TextButton.icon(
                        onPressed: () {
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(content: Text(l10n.text('privacy.copied'))),
                          );
                        },
                        icon: const Icon(Icons.copy_rounded, size: 15),
                        label: Text(stage.footerLabel!),
                        style: TextButton.styleFrom(
                          padding: const EdgeInsets.symmetric(horizontal: 4),
                          visualDensity: VisualDensity.compact,
                        ),
                      ),
                    ),
            ),
          ],
        ),
      ),
    );
  }
}

class _TextSurface extends StatelessWidget {
  const _TextSurface({required this.text, required this.stage});

  final String text;
  final _JourneyStage stage;

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: stage.color.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: stage.color.withValues(alpha: 0.28)),
      ),
      child: SingleChildScrollView(
        child: SelectableText(
          text,
          style: Theme.of(context).textTheme.bodySmall?.copyWith(
                color: colors.text,
                height: 1.4,
              ),
        ),
      ),
    );
  }
}

class _StageBadge extends StatelessWidget {
  const _StageBadge({required this.label, required this.color});
  final String label;
  final Color color;

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
        decoration: BoxDecoration(
          color: color.withValues(alpha: 0.14),
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: color.withValues(alpha: 0.32)),
        ),
        child: Text(
          label,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: Theme.of(context).textTheme.labelSmall?.copyWith(
                color: color,
                fontWeight: FontWeight.w700,
              ),
        ),
      );
}

class _JourneyConnector extends StatelessWidget {
  const _JourneyConnector({required this.color, required this.horizontal});
  final Color color;
  final bool horizontal;

  @override
  Widget build(BuildContext context) => Center(
        child: Padding(
          padding: horizontal
              ? const EdgeInsets.symmetric(horizontal: 7)
              : const EdgeInsets.symmetric(vertical: 8),
          child: Icon(
            horizontal ? Icons.arrow_forward_rounded : Icons.arrow_downward_rounded,
            color: color,
            size: 20,
          ),
        ),
      );
}
