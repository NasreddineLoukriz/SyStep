import 'package:material_ui/material_ui.dart';
import 'package:systep/src/core/design_system/index.dart';
import 'package:systep/src/core/localization/index.dart';

/// What happened to a user message after it stayed on the device.
enum CloudHandoffState { processing, sent, notSent }

/// A transparent, expandable privacy record below a user message.
///
/// This is NOT an AI chain-of-thought view. It only explains the observable
/// pipeline state and, once available, displays the exact redacted copy that
/// was sent to Gemini. The original message is never placed in this card.
class CloudHandoffCard extends StatefulWidget {
  const CloudHandoffCard({
    super.key,
    required this.state,
    this.redactedText,
  });

  final CloudHandoffState state;

  /// The exact egress text that was sent to Gemini. Safe to display only after
  /// local redaction. Null while redaction is still running or no text left.
  final String? redactedText;

  @override
  State<CloudHandoffCard> createState() => _CloudHandoffCardState();
}

class _CloudHandoffCardState extends State<CloudHandoffCard> {
  bool _expanded = false;

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    final l10n = context.l10n;
    final processing = widget.state == CloudHandoffState.processing;
    final sent = widget.state == CloudHandoffState.sent;
    final color = sent
        ? colors.primary
        : processing
            ? colors.textMuted
            : colors.error;

    final title = switch (widget.state) {
      CloudHandoffState.processing => l10n.text('evening.cloud_processing'),
      CloudHandoffState.sent => l10n.text('evening.cloud_sent'),
      CloudHandoffState.notSent => l10n.text('evening.cloud_not_sent'),
    };

    return Align(
      alignment: AlignmentDirectional.centerEnd,
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 440),
        child: Container(
          margin: const EdgeInsetsDirectional.only(start: 48, end: 12, bottom: 8),
          decoration: BoxDecoration(
            color: color.withValues(alpha: 0.08),
            border: Border.all(color: color.withValues(alpha: 0.25)),
            borderRadius: BorderRadius.circular(12),
          ),
          child: Material(
            color: Colors.transparent,
            child: InkWell(
              borderRadius: BorderRadius.circular(12),
              onTap: sent ? () => setState(() => _expanded = !_expanded) : null,
              child: Padding(
                padding: const EdgeInsets.all(10),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        if (processing)
                          SizedBox(
                            width: 16,
                            height: 16,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: color,
                            ),
                          )
                        else
                          Icon(
                            sent
                                ? Icons.cloud_done_rounded
                                : Icons.cloud_off_rounded,
                            size: 18,
                            color: color,
                          ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            title,
                            style: Theme.of(context).textTheme.labelMedium?.copyWith(
                                  color: color,
                                  fontWeight: FontWeight.w600,
                                ),
                          ),
                        ),
                        if (sent)
                          Icon(
                            _expanded
                                ? Icons.expand_less_rounded
                                : Icons.expand_more_rounded,
                            color: color,
                          ),
                      ],
                    ),
                    if (sent && _expanded) ...[
                      const SizedBox(height: 10),
                      Text(
                        l10n.text('evening.cloud_copy'),
                        style: Theme.of(context).textTheme.labelSmall,
                      ),
                      const SizedBox(height: 4),
                      SelectableText(
                        widget.redactedText ?? '',
                        style: Theme.of(context).textTheme.bodySmall?.copyWith(
                              color: colors.text,
                              height: 1.45,
                            ),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        l10n.text('evening.cloud_note'),
                        style: Theme.of(context).textTheme.labelSmall?.copyWith(
                              color: colors.textMuted,
                            ),
                      ),
                    ],
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
