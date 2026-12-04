# Requirements Document

## Introduction

### Project Context

SyStep is a privacy-first Flutter application for habit discovery through evening reflections. The application was built using Kiro IDE and follows Clean Architecture principles with BLoC state management. Currently, the codebase faces multiple compilation and documentation issues that prevent successful execution.

### Purpose

This document specifies requirements to fix systematic compilation errors, deprecated imports, and missing documentation while preserving 100% of existing application functionality. All fixes are non-functional (syntactic only) to ensure zero behavioral changes.

## Glossary

- **material_ui package**: The Flutter 3.50+ replacement for the deprecated `flutter/material.dart` import
- **Service Locator**: Dependency injection configuration using GetIt for managing app-wide dependencies
- **BLoC Pattern**: Business Logic Component pattern using Cubits for state management
- **SyCore**: Zero-knowledge blind server for privacy-preserving backend operations
- **Gemini**: Google's AI model used for natural language dialogue processing

## Requirements

### 1. Problem Statement

The SyStep Flutter application currently fails to compile and cannot be executed due to multiple systematic issues introduced during development or migration:

1. **Deprecated Material Imports**: Nine Dart files use the deprecated `package:flutter/material.dart` import instead of the Flutter 3.50+-required `package:material_ui/material_ui.dart`
2. **Malformed Import Statement**: The service locator configuration file contains an empty import statement (`import '';`) on line 18
3. **Theme Type Incompatibility**: The main.dart file has type assignment errors when passing theme data to MaterialApp
4. **Missing Project Documentation**: The repository lacks a LICENSE file and comprehensive README.md

These issues prevent:
- Successful compilation (`flutter analyze` reports 2 errors)
- Application execution (`flutter run` fails)
- Clean code analysis (32 warnings reported)
- Proper open-source project setup

The goal is to systematically fix all issues with **zero functional changes** to application behavior, ensuring the app compiles cleanly and runs successfully while maintaining all existing functionality.

### 2. Expected Behavior

#### 2.1 Import Modernization
The application SHALL replace all occurrences of `import 'package:flutter/material.dart';` with `import 'package:material_ui/material_ui.dart';` across the following files:
- `lib/src/core/widgets/app_badge.dart`
- `lib/src/core/widgets/dialogue_bubble.dart`
- `lib/src/core/widgets/app_error_card.dart`
- `lib/src/core/widgets/app_section_card.dart`
- `lib/src/core/widgets/privacy_indicator.dart`
- `lib/src/core/widgets/redaction_badge.dart`
- `lib/src/core/design_system/constants/app_radius.dart`
- `lib/src/core/design_system/theme/app_colors.dart`
- `lib/src/core/design_system/theme/app_theme.dart`

#### 2.2 Service Locator Import Cleanup
The application SHALL remove the empty import statement on line 18 of `lib/src/core/infrastructure/config/service_locator.dart`, ensuring all remaining imports are valid and functional.

#### 2.3 Theme Type Resolution
The application SHALL resolve type incompatibility errors in `lib/main.dart` lines 37-38 where `buildLightTheme()` and `buildDarkTheme()` return values are assigned to `MaterialApp.theme` and `MaterialApp.darkTheme` parameters.

### 2.4 Project Documentation
The application SHALL include:
- A `LICENSE` file at the project root containing an MIT License with copyright attribution to Nasreddine Loukriz (2024)
- A comprehensive `README.md` file at the project root documenting:
  - Project overview and privacy architecture
  - Key features with emoji indicators
  - Setup instructions with prerequisites
  - Kiro IDE development workflow details
  - Architecture and technology stack
  - Development commands (test, analyze, build)

## 3. Unchanged Behavior

### 3.1 UI Rendering Preservation
All UI components SHALL render identically to their current intended appearance, including:
- BottomNavigationBar with 3 tabs (مساء 🌙, خطوات 👣, خصوصية 🛡️)
- TabBarView with EveningTabScreen, StepsTabScreen, PrivacyShieldTabScreen
- All custom widgets (badges, cards, dialogue bubbles, privacy indicators)
- Arabic RTL layout and text display
- Material 3 design system styling

### 3.2 State Management Preservation
All BLoC Cubits SHALL function identically, including:
- DialogueCubit state transitions and event handling
- HabitsCubit habit loading and discovery logic
- PrivacyCubit privacy guard status management
- Freezed state classes and emissions

### 3.3 Service Locator Configuration
The dependency injection setup SHALL maintain all current registrations:
- GetIt instance (`getIt`) remains accessible globally
- All adapters (Gemini, SyCore, Local Fallback) register correctly
- All Cubits are injectable via service locator
- Hive initialization opens all 5 boxes unchanged

### 3.4 Data Persistence
Hive local storage SHALL function identically:
- `systep_vault` box for encrypted storage
- `systep_actions` box for user actions
- `systep_settings` box for configuration
- `systep_dialogues` box for chat history
- `gemini_dialogues` box for AI responses

### 3.5 Gemini Integration
The Gemini AI dialogue adapter SHALL continue to:
- Accept user messages
- Call Gemini API with correct configuration
- Parse and return AI responses
- Handle errors and fallbacks

### 3.6 Privacy Architecture
The privacy guard system SHALL maintain:
- SyCore blind server adapter functionality
- Local fallback guard adapter
- Encryption/decryption flows
- Zero-knowledge guarantees

### 3.7 Theme System
Material 3 theming SHALL function identically:
- Light theme application via `buildLightTheme()`
- Dark theme application via `buildDarkTheme()`
- System theme mode switching
- Color tokens and typography unchanged

### 3.8 Localization
Arabic-first localization SHALL remain functional:
- Arabic primary locale (`ar`)
- English secondary locale (`en`)
- GlobalMaterialLocalizations delegates
- RTL text direction

### 3.9 Responsive Layout
The flutter_screenutil responsive design system SHALL function identically:
- Design size remains 375x812
- ScreenUtilInit wrapper unchanged
- All .w, .h, .sp extensions work correctly

## 4. Constraints

### 4.1 Zero Functional Changes
The fix MUST NOT alter any application logic, UI behavior, or runtime functionality. All changes are limited to:
- Import statement text replacement
- Removal of one malformed line
- Type compatibility adjustments (if required)
- Addition of documentation files only

### 4.2 Compilation Requirement
After all fixes, `flutter analyze` MUST report:
- Zero errors
- Elimination of all `deprecated_member_use` warnings related to material.dart
- Elimination of `unused_import` warning for empty import

### 4.3 Backward Compatibility
The fixed codebase MUST:
- Compile with Flutter 3.50.0 or higher
- Run on all previously supported platforms (Linux, Android, iOS)
- Maintain compatibility with all pubspec.yaml dependencies

### 4.4 Phased Implementation
Fixes MUST be applied in sequential phases with verification after each:
1. Phase 1: Import replacements (9 files)
2. Phase 2: Service locator fix (1 file)
3. Phase 3: Theme type resolution (if needed)
4. Phase 4: Documentation generation (2 files)
5. Phase 5: Final verification

### 4.5 Documentation Standards
- LICENSE MUST follow standard MIT License format
- README MUST be markdown formatted
- README MUST include all specified sections
- README MUST accurately reflect Kiro IDE usage in development

## 5. Acceptance Criteria

### 5.1 Compilation Success
✅ `flutter analyze` reports 0 errors
✅ `flutter build apk --debug` completes successfully
✅ No deprecated_member_use warnings for material.dart imports

### 5.2 Application Execution
✅ `flutter run` launches the application without exceptions
✅ All 3 tabs load and render correctly
✅ No runtime type errors occur

### 5.3 Code Quality
✅ All import statements are valid and non-empty
✅ No unused imports remain (except intentional development imports)
✅ Type assignments are compatible

### 5.4 Functionality Verification
✅ Evening dialogue tab accepts input and displays UI
✅ Steps/habits tab renders habit data
✅ Privacy shield tab displays privacy status
✅ BottomNavigationBar navigation works correctly
✅ Theme switching (light/dark) functions identically

### 5.5 Documentation Completeness
✅ LICENSE file exists at project root
✅ LICENSE contains MIT License with correct copyright
✅ README.md exists at project root
✅ README includes all specified sections
✅ README accurately describes Kiro IDE workflow

### 5.6 Preservation Validation
✅ BLoC state management produces identical state transitions
✅ Service locator provides all expected dependencies
✅ Hive boxes open and persist data correctly
✅ Gemini API integration works unchanged
✅ UI renders identically to pre-fix intended appearance
