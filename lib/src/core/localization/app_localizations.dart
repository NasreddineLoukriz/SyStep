import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';

import 'app_localizations_data.dart';

/// JSON-backed application strings for Arabic and English.
///
/// Material's own strings still come from [GlobalMaterialLocalizations]; this
/// delegate localizes SyStep's content, which was previously hard-coded in
/// Arabic even when the locale changed to English.
class AppLocalizations {
  const AppLocalizations(this.locale, this._strings);

  final Locale locale;
  final Map<String, dynamic> _strings;

  static const LocalizationsDelegate<AppLocalizations> delegate =
      _AppLocalizationsDelegate();

  static AppLocalizations of(BuildContext context) {
    final result = Localizations.of<AppLocalizations>(context, AppLocalizations);
    assert(result != null, 'AppLocalizations is missing from MaterialApp.');
    return result!;
  }

  /// Reads a dotted key such as `evening.title`. A missing key falls back to
  /// the key itself in debug-safe form rather than crashing the interface.
  String text(String key, {Map<String, String> values = const {}}) {
    dynamic current = _strings;
    for (final part in key.split('.')) {
      if (current is Map<String, dynamic>) {
        current = current[part];
      } else {
        current = null;
        break;
      }
    }
    var result = current is String ? current : key;
    for (final entry in values.entries) {
      result = result.replaceAll('{${entry.key}}', entry.value);
    }
    return result;
  }
}

class _AppLocalizationsDelegate
    extends LocalizationsDelegate<AppLocalizations> {
  const _AppLocalizationsDelegate();

  @override
  bool isSupported(Locale locale) =>
      const {'ar', 'en'}.contains(locale.languageCode);

  @override
  Future<AppLocalizations> load(Locale locale) {
    final language = isSupported(locale) ? locale.languageCode : 'ar';
    // Synchronous data avoids a blank MaterialApp while an asset delegate is
    // resolving, and makes locale changes deterministic in production/tests.
    return SynchronousFuture(
      AppLocalizations(
        Locale(language),
        Map<String, dynamic>.from(appLocalizationData[language]!),
      ),
    );
  }

  @override
  bool shouldReload(_AppLocalizationsDelegate old) => false;
}

extension AppLocalizationsContext on BuildContext {
  AppLocalizations get l10n => AppLocalizations.of(this);
}
