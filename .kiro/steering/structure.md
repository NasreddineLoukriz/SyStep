# Structure steering

- `lib/src/core/` holds domain entities and ports, the design system, adapters and

  the service locator.

- `lib/src/features/<feature>/` holds `logic/` (cubit, pipeline) and

  `presentation/` (screens, widgets). A feature never imports another feature's

  logic.

- `assets/localization/{ar,en}.json` is the source of truth for copy;

  `lib/src/core/localization/app_localizations_data.dart` is its generated mirror.

  Add a key to both or the string is missing at runtime.

- `test/` mirrors `lib/`; a new port gets a fake in `test/helpers/fakes.dart`.

- `.kiro/specs/` holds one folder per feature or bugfix, `.kiro/steering/` holds

  the rules above, `.kiro/hooks/` holds the analyze-on-stop hook.
