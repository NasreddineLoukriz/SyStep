# Migration Checklist - SyStep Architecture Refactoring

## ✅ Completed Tasks

- [x] Created new directory structure (lib/src/)
- [x] Created unified design system (colors, fonts, theme, constants)
- [x] Created BLoC Cubits (Dialogue, Habits, Privacy)
- [x] Copied all existing code to new structure
- [x] Updated imports across all files
- [x] Created service locator with BLoC registration
- [x] Created new main.dart with ScreenUtil
- [x] Updated pubspec.yaml with new dependencies

## 🔄 Next Steps (Immediate)

### Step 1: Generate Freezed Files
```bash
cd /home/nasreddineloukriz/WorkFlow/products/SyStep
flutter pub get
flutter pub run build_runner build --delete-conflicting-outputs
```

**Expected output:**
- `dialogue_cubit.freezed.dart`
- `dialogue_state.freezed.dart`
- `habits_cubit.freezed.dart`
- `habits_state.freezed.dart`
- `privacy_cubit.freezed.dart`
- `privacy_state.freezed.dart`

### Step 2: Run Build Analysis
```bash
flutter analyze
```

**Expected:**
- 0 errors
- 0 warnings
- May have some deprecation infos (OK)

### Step 3: Try Building
```bash
flutter pub get
flutter build apk --debug
# OR
flutter run
```

## 📋 Manual Fixes Required

### 1. Import Errors in Screens

If you see import errors like:
```
"The import 'package:systep/core/...' is not found"
```

**Fix:** Update the import paths:
```dart
// OLD
import 'package:systep/core/infrastructure/...';

// NEW  
import 'package:systep/src/core/infrastructure/...';
```

### 2. Widget Constructor Issues

Old code might use deprecated Flutter patterns. Update like:
```dart
// OLD
withOpacity(0.5)

// NEW
withValues(alpha: 0.5)
```

### 3. Theme References

If screens reference old theme directly:
```dart
// OLD
ThemeProvider.lightTheme

// NEW
buildLightTheme()
```

## 🧪 Testing Checklist

- [ ] App compiles without errors
- [ ] App runs on Android
- [ ] App runs on iOS
- [ ] Light theme displays correctly
- [ ] Dark theme displays correctly
- [ ] All screens load
- [ ] Navigation works
- [ ] Dialogue tab loads
- [ ] Habits tab loads
- [ ] Privacy Shield tab loads
- [ ] Settings screen works
- [ ] Localization (AR/EN) works
- [ ] Privacy redaction works
- [ ] Encryption works
- [ ] Server connection displays correctly

## 🐛 Common Issues & Solutions

### Issue: "package:systep/src/..." not found

**Solution:** Make sure all files are in correct directories
```bash
# Check file exists
find lib/src -name "privacy_cubit.dart"
```

### Issue: Freezed files not generated

**Solution:** Run build_runner with clean
```bash
flutter clean
flutter pub get
flutter pub run build_runner build --delete-conflicting-outputs
```

### Issue: App crashes on startup

**Check:**
1. .env file exists in project root
2. SYCORE_SERVER_URL is set
3. GEMINI_API_KEY is set
4. Service locator initialized correctly

### Issue: Screens not rendering

**Solution:** Check that old lib/ files aren't conflicting
```bash
# Remove old files if migration complete
rm -rf lib/core lib/features
# Keep only lib/main.dart and lib/src/
```

## 📊 File Structure Verification

Run this to verify correct structure:
```bash
# Should show 36 directories in src
find lib/src -type d | wc -l

# Should show Freezed files after build
find lib/src -name "*.freezed.dart" | wc -l  # Should be 6
```

## 🎯 Final Steps

Once everything works:

1. **Update documentation** in code comments
2. **Test all features** thoroughly
3. **Performance profiling** with DevTools
4. **Build for release** when confident
5. **Create deployment plan** for production

## 📞 Support

If you encounter issues:

1. Check **ARCHITECTURE_REFACTORING.md** for details
2. Run `flutter doctor` to verify setup
3. Check console output for specific errors
4. Verify all files copied correctly

## ✨ Success Criteria

You'll know the migration is successful when:
- ✅ App runs without crashing
- ✅ All screens display correctly
- ✅ BLoC states work properly
- ✅ Dark/light themes work
- ✅ Localization works (AR/EN)
- ✅ Privacy features work
- ✅ No console errors
- ✅ No import warnings

---

**Start with:** `flutter pub get && flutter pub run build_runner build`
