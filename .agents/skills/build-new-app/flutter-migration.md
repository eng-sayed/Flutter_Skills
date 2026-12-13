# flutter-migration.md — Newest Flutter stable + base fixes while scaffolding

Read this right after [scaffold.md](scaffold.md) §1 (duplicate). It lists every break the base `flutter_clean_arch_base` hits on a new Flutter, and every base bug found on real projects. Apply them **in the duplicated project only**. Never edit the base.

Verified on **Flutter 3.50.2 / Dart 3.14.2** (Dec 2026), project 2383 Tawazun. When a newer stable is out, run the same steps and add any new break here.

---

## 1 — Toolchain

```bash
flutter upgrade            # or install the newest stable into ~/sdk/flutter
flutter --version          # record it in .cursor/prompt/tasks/_schedule.md
```

- Cloud container / CI: `git config --global --add safe.directory '*'` (Flutter SDK is a git checkout owned by another user). Running as root works; ignore the root warning.
- No `rsync` in some containers: duplicate with `cp -r` then delete `.git`.
- Get a reference project for platform files: `flutter create --org <org> --platforms=android,ios /tmp/ref_app`. Copy versions from it, not from memory.

## 2 — Material / Cupertino split (Flutter 3.50+)

Material and Cupertino moved to packages: `material_ui` and `cupertino_ui`.

- `pubspec.yaml`: add `material_ui` and `cupertino_ui` (versions from `flutter pub add`).
- Replace `package:flutter/material.dart` → `package:material_ui/material_ui.dart` and `package:flutter/cupertino.dart` → `package:cupertino_ui/cupertino_ui.dart` (`grep -rl` + `sed`).
- `MaterialApp.localizationsDelegates` **must** include `...GlobalMaterialLocalizations.delegates` from material_ui. Without it, any Arabic `TextField` throws `No MaterialLocalizations found`.
- Files that used `ValueListenable` only via material now need `import 'package:flutter/foundation.dart';`.
- Run `dart fix --apply` after the import swap.

## 3 — Android build files

Match `flutter create` (do not guess):

| Item | Value on 3.50.2 |
|------|-----------------|
| AGP | 9.3.1 |
| Kotlin | 2.4.20 |
| Gradle wrapper | 9.5.0 — copy `gradle/wrapper/*` from the reference app |
| `gradle.properties` | add `android.newDsl=false` and `android.builtInKotlin=false` (same as `flutter create`) |
| JVM | `kotlin { compilerOptions { jvmTarget = JvmTarget.JVM_17 } }` (old `kotlinOptions` is removed) |
| Desugaring | `coreLibraryDesugaring("com.android.tools:desugar_jdk_libs:2.1.5")` |

- Apply `com.google.gms.google-services` **only when** `android/app/google-services.json` exists (`if (file("google-services.json").exists()) apply(plugin = ...)`), so the app builds before the Firebase gate.
- Release signing: `signingConfigs.findByName("release")` when `key.properties` exists, otherwise fall back to debug **with a printed warning** (never silently ship debug).
- Move `MainActivity.kt` into the folder that matches the new package (`kotlin/com/x/y/z/`).

## 4 — iOS

- Deployment target **15.0** in `Podfile` (`platform :ios, '15.0'`) and all 3 configs in `project.pbxproj`.
- Delete `ios/Podfile.lock` from the copy (it pins base pods). Fix any stale comment in the Podfile.

## 5 — Base bugs to fix while scaffolding

| Bug in base | Fix |
|-------------|-----|
| Uppercase folders under navigation (`Navigation/`, …) | Rename to lowercase + fix imports. They break on Linux / case-sensitive CI. |
| No `.gitignore` in the copy | Write a full Flutter `.gitignore` + `android/key.properties`, `*.jks`, `*.keystore`, `test/screenshots/out/`. |
| Copy may lack `.cursor/` / `.claude/` | Create the rules from [infrastructure.md](infrastructure.md) §8 instead of patching. |
| Theme `primary` wired to a slate `AppColors.primary` placeholder | Point `ColorScheme.primary` at the brand token. |
| `FontWeightManager.medium` / `regular` values swapped | Regular = w400, Medium = w500. |
| `themeMode: ThemeMode.system` with no dark design | `ThemeMode.light` unless Figma has a dark page. |
| `@visibleForTesting` on offline queue `clearAll` (called from logout) | Remove the annotation. |
| Route generator returns `Route<dynamic>` | Never call `Go.toNamed<String>(…)`; read results as `dynamic` and cast. |
| `CustomHtmlWidget` has no style override | Add `Map<String, Style>? style` and spread `...?style` after defaults. Use it for static pages so links stay tappable. |
| `lang.json` keys whose English text has no letters (`"•"`, `"%"`, `"+"`) are rejected by `generate/strings` | Put glyphs in `lib/src/config/res/app_symbols.dart` (template: `templates/config/app_symbols.dart`). `{}` placeholders are fine. |

## 6 — `flutter pub upgrade --major-versions` API breaks

| Package | Fix |
|---------|-----|
| `dio_cache_interceptor` 4 | `hitCacheOnErrorExcept` → `hitCacheOnErrorCodes: [...]` + `hitCacheOnNetworkFailure: true` |
| `dio` | handle new `DioExceptionType.transformTimeout` in the error mapper switch |
| `file_picker` 13 | `FilePicker.platform.pickFiles` → static `FilePicker.pickFiles` |
| `SizeTransition` | `axisAlignment` → `alignment` |
| `app_dropdown` | private named initializer fix; keep `sheetMinHeightFactor` 1/3 |
| `flutter_html` 3.0.0 | add `dependency_overrides: html: 0.15.6` (newer `html` breaks compile) |
| `firebase_messaging` 17 | `getToken` / `onTokenRefresh` deprecated — keep with `// ignore: deprecated_member_use` while the API expects FCM tokens |
| `flutter_local_notifications` 23 | named args: `initialize(settings: …)`, `show(id:, title:, body:, notificationDetails:, payload:)` |

## 7 — Gate

```bash
flutter pub get && dart run build_runner build --delete-conflicting-outputs
flutter analyze            # must be "No issues found!"
flutter test
```

Record the Flutter version and every extra break you hit in the project's `_handoff.md` and add new rows to this file.
