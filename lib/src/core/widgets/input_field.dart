import 'package:material_ui/material_ui.dart';
import 'package:systep/src/core/design_system/index.dart';
import 'package:systep/src/core/localization/index.dart';

/// Chat input bar pinned at the bottom of the evening tab.
///
/// Layout (follows the ambient text direction):
/// [voice] [ rounded text field ............ ] [send]
/// In RTL the voice button is on the right and send on the left, in LTR the
/// opposite. A small character counter sits above the field.
class InputField extends StatefulWidget {
  final TextEditingController controller;
  final VoidCallback onSend;
  final VoidCallback? onVoicePressed;
  final String? hintText;
  final int maxCharacters;

  const InputField({
    super.key,
    required this.controller,
    required this.onSend,
    this.onVoicePressed,
    this.hintText,
    this.maxCharacters = 500,
  });

  @override
  State<InputField> createState() => _InputFieldState();
}

class _InputFieldState extends State<InputField> {
  late int _characterCount;

  @override
  void initState() {
    super.initState();
    _characterCount = widget.controller.text.length;
    widget.controller.addListener(_updateCharacterCount);
  }

  @override
  void dispose() {
    widget.controller.removeListener(_updateCharacterCount);
    super.dispose();
  }

  void _updateCharacterCount() {
    final length = widget.controller.text.length;
    if (length != _characterCount) {
      setState(() => _characterCount = length);
    }
  }

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    final canSend = _characterCount > 0;
    final nearLimit = _characterCount > widget.maxCharacters * 0.9;

    return Material(
      color: colors.scaffoldBackground,
      child: SafeArea(
        top: false,
        child: Container(
          padding: const EdgeInsetsDirectional.fromSTEB(12, 8, 12, 12),
          decoration: BoxDecoration(
            border: Border(
              top: BorderSide(color: colors.divider, width: 1),
            ),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Padding(
                padding: const EdgeInsetsDirectional.only(
                  start: 8,
                  bottom: 4,
                ),
                child: Align(
                  alignment: AlignmentDirectional.centerStart,
                  child: Text(
                    '$_characterCount/${widget.maxCharacters}',
                    style: Theme.of(context).textTheme.labelSmall?.copyWith(
                          color: nearLimit ? colors.error : colors.textMuted,
                        ),
                  ),
                ),
              ),
              Row(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  if (widget.onVoicePressed != null)
                    IconButton(
                      onPressed: widget.onVoicePressed,
                      icon: Icon(Icons.mic_rounded, color: colors.primary),
                      tooltip: context.l10n.text('evening.voice_button'),
                    ),
                  Expanded(
                    child: TextField(
                      controller: widget.controller,
                      minLines: 1,
                      maxLines: 5,
                      maxLength: widget.maxCharacters,
                      textInputAction: TextInputAction.newline,
                      buildCounter: (context,
                              {required currentLength,
                              required isFocused,
                              required maxLength}) =>
                          null, // The counter is drawn above the field.
                      decoration: InputDecoration(
                        hintText: widget.hintText ?? context.l10n.text('evening.hint'),
                        hintStyle: TextStyle(color: colors.textLight),
                        filled: true,
                        fillColor: colors.surface,
                        isDense: true,
                        contentPadding: const EdgeInsetsDirectional.symmetric(
                          horizontal: 18,
                          vertical: 12,
                        ),
                        border: _pill(colors.divider),
                        enabledBorder: _pill(colors.divider),
                        focusedBorder: _pill(colors.primary, width: 2),
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  IconButton.filled(
                    onPressed: canSend ? widget.onSend : null,
                    icon: const Icon(Icons.send_rounded),
                    tooltip: context.l10n.text('evening.send_button'),
                    style: IconButton.styleFrom(
                      backgroundColor: colors.primary,
                      foregroundColor: Colors.white,
                      disabledBackgroundColor:
                          colors.disabled.withValues(alpha: 0.25),
                      disabledForegroundColor: colors.disabled,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  OutlineInputBorder _pill(Color color, {double width = 1}) {
    return OutlineInputBorder(
      borderRadius: BorderRadius.circular(24),
      borderSide: BorderSide(color: color, width: width),
    );
  }
}
