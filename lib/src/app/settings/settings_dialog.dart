import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';
import 'package:systep/src/app/settings/settings_cubit.dart';
import 'package:systep/src/core/infrastructure/config/service_locator.dart';
import 'package:systep/src/core/infrastructure/decima/decima_controller.dart';
import 'package:systep/src/core/domain/entities/gemini_api_status.dart';
import 'package:systep/src/core/design_system/index.dart';
import 'package:systep/src/core/localization/index.dart';

/// Validates a SyCore server URL. An empty value resets to the default.
String? validateServerUrl(String? value, [AppLocalizations? l10n]) {
  final text = value?.trim() ?? '';
  if (text.isEmpty) return null;
  final uri = Uri.tryParse(text);
  if (uri == null ||
      !(uri.scheme == 'http' || uri.scheme == 'https') ||
      uri.host.isEmpty) {
    return l10n?.text('settings_ui.invalid_url') ?? 'أدخل رابطًا صحيحًا يبدأ بـ http:// أو https://';
  }
  return null;
}

String geminiValidationMessage(
  GeminiApiValidation validation,
  AppLocalizations l10n,
) => switch (validation.status) {
  GeminiApiStatus.ready => l10n.text('settings.gemini_ready'),
  GeminiApiStatus.missing => l10n.text('settings_ui.api_missing'),
  GeminiApiStatus.invalidOrUnavailable =>
    l10n.text('settings.gemini_invalid'),
};

/// Short message about what was applied, or null when nothing changed.
String? describeSaveResult(SettingsSaveResult result, [AppLocalizations? l10n]) {
  final parts = <String>[];
  final geminiValidation = result.geminiValidation;
  if (geminiValidation != null) {
    parts.add(l10n == null ? geminiValidation.localizedMessage : geminiValidationMessage(geminiValidation, l10n));
  }
  if (result.geminiKeyChanged && geminiValidation?.isReady == true) {
    parts.add(l10n?.text('settings_ui.key_applied') ?? 'تم تطبيق المفتاح فورًا');
  }
  if (result.sycoreUrlChanged) {
    parts.add(result.sycoreConnected == true
        ? (l10n?.text('settings_ui.sycore_connected') ?? 'تم الاتصال بخادم SyCore')
        : (l10n?.text('settings_ui.sycore_local') ?? 'تعذّر الاتصال بخادم SyCore، يُستخدم التخزين المحلي'));
  }
  return parts.isEmpty ? null : parts.join(' · ');
}

/// Dialog for entering GEMINI_API_KEY and SYCORE_SERVER_URL.
///
/// Requires a [SettingsCubit] above it in the widget tree. The saved API key
/// is never shown or pre-filled.
class SettingsDialog extends StatefulWidget {
  const SettingsDialog({super.key});

  @override
  State<SettingsDialog> createState() => _SettingsDialogState();
}

class _SettingsDialogState extends State<SettingsDialog> {
  final _formKey = GlobalKey<FormState>();
  final _keyController = TextEditingController();
  late final TextEditingController _urlController;

  bool _obscureKey = true;
  bool _clearKey = false;
  bool _saving = false;
  bool _checkingGemini = false;
  GeminiApiValidation? _geminiValidation;
  String? _saveError;
  bool _decimaActionBusy = false;

  @override
  void initState() {
    super.initState();
    _urlController = TextEditingController(
      text: context.read<SettingsCubit>().state.sycoreServerUrl,
    );
  }

  @override
  void dispose() {
    _keyController.dispose();
    _urlController.dispose();
    super.dispose();
  }

  Future<void> _validateGemini() async {
    if (_checkingGemini || _saving) return;
    setState(() {
      _checkingGemini = true;
      _saveError = null;
    });
    try {
      final draft = _keyController.text.trim();
      final validation = await context
          .read<SettingsCubit>()
          .validateGeminiKey(draft.isEmpty ? null : draft);
      if (mounted) setState(() => _geminiValidation = validation);
    } catch (_) {
      if (mounted) {
        setState(() {
          _geminiValidation =
              const GeminiApiValidation(GeminiApiStatus.invalidOrUnavailable);
        });
      }
    } finally {
      if (mounted) setState(() => _checkingGemini = false);
    }
  }

  Future<void> _save() async {
    if (_saving || !(_formKey.currentState?.validate() ?? false)) return;
    final l10n = context.l10n;
    setState(() {
      _saving = true;
      _saveError = null;
    });
    // Grab these before the dialog closes.
    final messenger = ScaffoldMessenger.of(context);
    final navigator = Navigator.of(context);
    try {
      final result = await context.read<SettingsCubit>().saveSettings(
            // Pasted keys often carry spaces or line breaks around them.
            geminiKey: _clearKey ? null : _keyController.text.trim(),
            clearGeminiKey: _clearKey,
            sycoreUrl: _urlController.text.trim(),
          );
      final validation = result.geminiValidation;
      if (validation != null &&
          !validation.isReady &&
          _keyController.text.trim().isNotEmpty) {
        if (mounted) {
          setState(() {
            _geminiValidation = validation;
            _saving = false;
            _saveError = geminiValidationMessage(validation, l10n);
          });
        }
        return;
      }
      final message = describeSaveResult(result, l10n);
      if (message != null) {
        messenger.showSnackBar(SnackBar(content: Text(message)));
      }
      if (mounted) navigator.pop();
    } catch (_) {
      // Do not surface exception text: it could contain sensitive details.
      if (mounted) {
        setState(() {
          _saving = false;
          _saveError = l10n.text('settings_ui.save_failed');
        });
      }
    }
  }

  Future<void> _setDecimaEnabled(DecimaController decima, bool enabled) async {
    if (_decimaActionBusy) return;
    setState(() => _decimaActionBusy = true);
    try {
      await decima.setEnabled(enabled);
    } catch (_) {
      if (mounted) {
        setState(() => _saveError = 'تعذّر تغيير حالة Decima.');
      }
    } finally {
      if (mounted) setState(() => _decimaActionBusy = false);
    }
  }

  Future<void> _downloadDecima(DecimaController decima) async {
    if (_decimaActionBusy) return;
    setState(() => _decimaActionBusy = true);
    try {
      await decima.downloadAndEnable();
    } catch (_) {
      if (mounted) {
        setState(() => _saveError = 'تعذّر تنزيل Decima. حاول لاحقًا.');
      }
    } finally {
      if (mounted) setState(() => _decimaActionBusy = false);
    }
  }

  Widget _appearanceSection(BuildContext context) {
    final l10n = context.l10n;
    final settings = context.watch<SettingsCubit>().state;
    final cubit = context.read<SettingsCubit>();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Divider(height: 28),
        Text(l10n.text('appearance.title'),
            style: Theme.of(context).textTheme.titleSmall),
        const SizedBox(height: 4),
        Text(l10n.text('settings.theme'),
            style: Theme.of(context).textTheme.labelMedium),
        RadioGroup<ThemeMode>(
          groupValue: settings.themeMode,
          onChanged: (mode) {
            if (mode != null) cubit.setThemeMode(mode);
          },
          child: Column(
            children: [
              RadioListTile<ThemeMode>(
                dense: true,
                contentPadding: EdgeInsets.zero,
                value: ThemeMode.system,
                title: Text(l10n.text('appearance.system')),
              ),
              RadioListTile<ThemeMode>(
                dense: true,
                contentPadding: EdgeInsets.zero,
                value: ThemeMode.light,
                title: Text(l10n.text('appearance.light')),
              ),
              RadioListTile<ThemeMode>(
                dense: true,
                contentPadding: EdgeInsets.zero,
                value: ThemeMode.dark,
                title: Text(l10n.text('appearance.dark')),
              ),
            ],
          ),
        ),
        const SizedBox(height: 4),
        Text(l10n.text('appearance.palette'),
            style: Theme.of(context).textTheme.labelMedium),
        RadioGroup<AppColorProfile>(
          groupValue: settings.colorProfile,
          onChanged: (profile) {
            if (profile != null) cubit.setColorProfile(profile);
          },
          child: Column(
            children: [
              RadioListTile<AppColorProfile>(
                dense: true,
                contentPadding: EdgeInsets.zero,
                value: AppColorProfile.standard,
                title: Text(l10n.text('appearance.standard')),
                secondary: const _PaletteSwatches(
                  colors: [Color(0xFF6BB3D6), Color(0xFF4CAF50), Color(0xFFFFB74D)],
                ),
              ),
              RadioListTile<AppColorProfile>(
                dense: true,
                contentPadding: EdgeInsets.zero,
                value: AppColorProfile.highContrast,
                title: Text(l10n.text('appearance.high_contrast')),
                secondary: const _PaletteSwatches(
                  colors: [Colors.black, Colors.white, Color(0xFF003C6E)],
                ),
              ),
              RadioListTile<AppColorProfile>(
                dense: true,
                contentPadding: EdgeInsets.zero,
                value: AppColorProfile.colorVisionFriendly,
                title: Text(l10n.text('appearance.color_blind')),
                secondary: const _PaletteSwatches(
                  colors: [Color(0xFF0072B2), Color(0xFFE69F00), Color(0xFF009E73)],
                ),
              ),
            ],
          ),
        ),
        Padding(
          padding: const EdgeInsetsDirectional.only(start: 8, top: 4),
          child: Text(
            l10n.text('appearance.help'),
            style: Theme.of(context).textTheme.bodySmall,
          ),
        ),
      ],
    );
  }

  Widget _decimaSection(BuildContext context) {
    if (!getIt.isRegistered<DecimaController>()) return const SizedBox.shrink();
    final decima = getIt<DecimaController>();
    final l10n = context.l10n;

    return ValueListenableBuilder<DecimaState>(
      valueListenable: decima.state,
      builder: (context, state, _) {
        if (!state.supported) return const SizedBox.shrink();
        final enabled = state.phase != DecimaPhase.disabled;
        final phaseText = switch (state.phase) {
          DecimaPhase.disabled => l10n.text('settings_ui.disabled'),
          DecimaPhase.missingFiles => l10n.text('settings_ui.decima_missing'),
          DecimaPhase.downloading => l10n.text('settings_ui.decima_downloading'),
          DecimaPhase.warming => l10n.text('settings_ui.decima_warming'),
          DecimaPhase.ready => l10n.text('settings_ui.decima_ready'),
          DecimaPhase.error => l10n.text('settings_ui.decima_error'),
          DecimaPhase.unsupported => l10n.text('settings_ui.decima_unsupported'),
        };
        final percent = state.progress == null
            ? null
            : (state.progress! * 100).clamp(0, 100).round();

        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Divider(height: 28),
            Text(
              l10n.text('settings_ui.decima_title'),
              style: Theme.of(context).textTheme.titleSmall,
            ),
            const SizedBox(height: 4),
            Text(
              l10n.text('settings_ui.decima_subtitle'),
              style: Theme.of(context).textTheme.bodySmall,
            ),
            SwitchListTile.adaptive(
              contentPadding: EdgeInsets.zero,
              title: Text(enabled ? l10n.text('settings_ui.enabled') : l10n.text('settings_ui.disabled')),
              subtitle: Text(phaseText),
              value: enabled,
              onChanged: state.isBusy || _decimaActionBusy
                  ? null
                  : (value) => _setDecimaEnabled(decima, value),
            ),
            if (state.phase == DecimaPhase.missingFiles ||
                (state.phase == DecimaPhase.disabled && enabled))
              FilledButton.icon(
                onPressed: state.isBusy || _decimaActionBusy
                    ? null
                    : () => _downloadDecima(decima),
                icon: const Icon(Icons.download_rounded),
                label: Text(l10n.text('settings_ui.download_model')),
              ),
            if (state.phase == DecimaPhase.downloading) ...[
              const SizedBox(height: 8),
              LinearProgressIndicator(value: state.progress),
              const SizedBox(height: 4),
              Text(
                percent == null
                    ? l10n.text('settings_ui.downloading_short')
                    : l10n.text('settings_ui.download_progress', values: {'percent': '$percent'}),
                style: Theme.of(context).textTheme.labelSmall,
              ),
            ],
            if (state.phase == DecimaPhase.ready ||
                state.phase == DecimaPhase.missingFiles ||
                state.phase == DecimaPhase.error)
              TextButton.icon(
                onPressed: state.isBusy || _decimaActionBusy
                    ? null
                    : () async {
                        setState(() => _decimaActionBusy = true);
                        try {
                          await decima.deleteModel();
                        } finally {
                          if (mounted) setState(() => _decimaActionBusy = false);
                        }
                      },
                icon: const Icon(Icons.delete_outline_rounded),
                label: Text(l10n.text('settings_ui.delete_model')),
              ),
            const SizedBox(height: 6),
            Text(
              l10n.text('settings_ui.performance_note'),
              style: Theme.of(context).textTheme.bodySmall,
            ),
          ],
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final settings = context.watch<SettingsCubit>().state;
    final textTheme = Theme.of(context).textTheme;

    return AlertDialog(
      title: Text(context.l10n.text('navigation.settings')), 
      content: SingleChildScrollView(
        child: Form(
          key: _formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              TextFormField(
                controller: _keyController,
                obscureText: _obscureKey,
                enabled: !_clearKey,
                autocorrect: false,
                enableSuggestions: false,
                decoration: InputDecoration(
                  labelText: 'GEMINI_API_KEY',
                  helperText: settings.hasGeminiKey
                      ? context.l10n.text('settings_ui.api_saved')
                      : context.l10n.text('settings_ui.api_missing'),
                  suffixIcon: IconButton(
                    tooltip: _obscureKey ? context.l10n.text('settings_ui.show') : context.l10n.text('settings_ui.hide'),
                    icon: Icon(
                      _obscureKey ? Icons.visibility : Icons.visibility_off,
                    ),
                    onPressed: () =>
                        setState(() => _obscureKey = !_obscureKey),
                  ),
                ),
              ),
              if (settings.hasGeminiKey)
                Align(
                  alignment: AlignmentDirectional.centerStart,
                  child: TextButton(
                    onPressed: _saving
                        ? null
                        : () => setState(() => _clearKey = !_clearKey),
                    child: Text(
                      _clearKey ? context.l10n.text('settings_ui.undo_clear') : context.l10n.text('settings_ui.clear_saved'),
                    ),
                  ),
                ),
              Align(
                alignment: AlignmentDirectional.centerStart,
                child: TextButton.icon(
                  onPressed: _checkingGemini || _saving || _clearKey
                      ? null
                      : _validateGemini,
                  icon: _checkingGemini
                      ? const SizedBox(
                          width: 16,
                          height: 16,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : Icon(
                          _geminiValidation?.isReady == true
                              ? Icons.check_circle_outline_rounded
                              : Icons.key_outlined,
                        ),
                  label: Text(
                    _checkingGemini
                        ? context.l10n.text('settings_ui.checking')
                        : context.l10n.text('settings_ui.test_gemini'),
                  ),
                ),
              ),
              if (_geminiValidation != null)
                Padding(
                  padding: const EdgeInsetsDirectional.only(start: 8, bottom: 4),
                  child: Text(
                    geminiValidationMessage(_geminiValidation!, context.l10n),
                    style: Theme.of(context).textTheme.bodySmall?.copyWith(
                          color: _geminiValidation!.isReady
                              ? Colors.green
                              : Theme.of(context).colorScheme.error,
                        ),
                  ),
                ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _urlController,
                keyboardType: TextInputType.url,
                autocorrect: false,
                decoration: InputDecoration(
                  labelText: 'SYCORE_SERVER_URL',
                  helperText:
                      context.l10n.text('settings_ui.url_help'),
                  helperMaxLines: 3,
                ),
                validator: (value) => validateServerUrl(value, context.l10n),
              ),
              const SizedBox(height: 12),
              _appearanceSection(context),
              const SizedBox(height: 12),
              _decimaSection(context),
              const SizedBox(height: 12),
              Text(
                context.l10n.text('settings_ui.key_storage'),
                style: textTheme.bodySmall,
              ),
              if (_saveError != null) ...[
                const SizedBox(height: 8),
                Text(
                  _saveError!,
                  style: textTheme.bodySmall?.copyWith(
                    color: Theme.of(context).colorScheme.error,
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: _saving ? null : () => Navigator.of(context).pop(),
          child: Text(context.l10n.text('common.cancel')), 
        ),
        FilledButton(
          onPressed: _saving ? null : _save,
          child: Text(context.l10n.text('common.save')), 
        ),
      ],
    );
  }
}


class _PaletteSwatches extends StatelessWidget {
  const _PaletteSwatches({required this.colors});

  final List<Color> colors;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: 'Color palette preview',
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          for (final color in colors)
            Container(
              width: 10,
              height: 18,
              margin: const EdgeInsetsDirectional.only(end: 2),
              decoration: BoxDecoration(
                color: color,
                border: Border.all(color: Theme.of(context).dividerColor),
                borderRadius: BorderRadius.circular(2),
              ),
            ),
        ],
      ),
    );
  }
}
