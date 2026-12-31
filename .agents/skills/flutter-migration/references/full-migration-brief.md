# Flutter Full Migration Brief — Upgrade to the Latest Stable Flutter (Android + iOS)

> **How to use this file:** give it to an AI coding agent (Claude Code, Cursor, Codex, Gemini CLI, Copilot agent, etc.) that has access to the project folder and a terminal. Say: *"Read `Flutter_Migration_Prompt.md` fully and execute it phase by phase."*
>
> Facts in this file were verified against docs.flutter.dev on **16 Dec 2026**. The agent MUST re-verify the "latest stable" version at run time (Section 1) because newer releases may exist by then.

---

## 0. Your role and non-negotiable rules

You are a senior Flutter/Android/iOS engineer. Your job: migrate this project (it may be a **monorepo with several apps and shared packages**) from the Flutter version it uses today to the **latest stable Flutter**, so that **both Android and iOS build, launch and behave correctly**, with **zero functional or visual regressions**.

> **Precedence:** the project's own rules win, then `SKILL.md`, then this file. In particular: commit, tag or push **only when the user asks** (read every "Commit" below as "ready to commit"), the branch is `chore/flutter-migration`, and the only signing files you may add are a missing pair through `scripts/apply.py`.

**Rules**

1. **Evidence over claims.** Never say "done / works / fixed" unless you ran the command and saw it pass. Paste the real command and the key lines of its output in your log.
2. **Verify, don't guess.** For any breaking change, API rename or tool version, open the official guide (links in Section 12) instead of relying on memory. Your training data is older than this release.
3. **No feature work.** Do not refactor architecture, rename things, change business logic, change UI design, or "improve" code beyond what the migration requires.
4. **Work on a branch** (`chore/flutter-<target-version>-migration`). **One commit per phase** (small, reviewable, revertable). Never force-push, never rewrite history, never touch the main branch.
5. **Never bypass safety checks.** Do not use `--android-skip-build-dependency-validation`, `--no-verify`, `dependency_overrides` as a permanent fix, or `// ignore` to silence real deprecations — unless you document why, where, and the removal plan.
6. **Never touch secrets or signing.** Do not read, print, commit or change keystores, `key.properties`, provisioning profiles, `.env` files, `google-services.json` / `GoogleService-Info.plist` contents. Keep their paths and wiring intact.
7. **Be honest about environment limits.** If you cannot run something (for example: no macOS/Xcode, no Android SDK, no device), say so explicitly, do everything that can be done statically, and hand the user an exact checklist for the remaining verification. **Never claim iOS was verified if you did not build it on macOS.**
8. **Ask once, batched.** If you truly need information you cannot detect from the repo (signing setup, which flavors ship, minimum OS policy), ask all questions in one message before changing anything that depends on it. Otherwise proceed.
9. **Communication:** talk to the user in Arabic (Egyptian is fine) unless they write to you in another language; keep code, commands, file contents and commit messages in English.
10. **Stop and report** (don't improvise) when: a required plugin has no compatible version, a fix would change behavior, or you need to delete user data/files.

---

## 1. Target version (determine it first)

1. Find the latest stable release: `https://docs.flutter.dev/release/archive` and `https://docs.flutter.dev/release/whats-new`. Also check the breaking-changes index (Section 12).
2. **Snapshot at the time this file was written (16 Dec 2026):**
   - Latest stable: **Flutter 3.50** (released 11 Nov 2026) with **Dart 3.14**.
   - Use **3.50.1 or later** (3.50.0 has Android regressions; 3.50.2+ also fixes `gen-l10n` with the new design packages).
   - 2026 cadence: 3.41 (Feb) → 3.44 (May) → 3.47 (Aug) → 3.50 (Nov). If a newer stable exists, target **that**, and read its breaking-changes section too.
3. Platform support in 3.50: **Android API 24–37**, **iOS 15–27** (iOS 14 and older unsupported).
4. Record the exact target in `MIGRATION_LOG.md`.

---

## 2. Deliverables

Create and keep updated in the repo root:

- `MIGRATION_LOG.md` — baseline, decisions, every phase's commands + results, problems and how they were solved.
- `MIGRATION_REPORT.md` (at the end) — final summary: versions before/after, what changed per app/package, test results, remaining risks, manual steps for the user, rollback plan.
- One commit per phase on the migration branch.

---

## 3. Phase 0 — Discovery and baseline (change nothing yet)

### 3.1 Detect the project shape
- Flutter version in use: check `.fvmrc` / `.fvm/fvm_config.json`, `fvm` config, CI files, `pubspec.yaml` (`environment`), `flutter --version`, `.tool-versions`, `.github/workflows/*`, `codemagic.yaml`, `bitrise.yml`, `Fastfile`, `Dockerfile`.
- Monorepo tooling: **Melos** (`melos.yaml`), **Dart pub workspaces** (`workspace:` in root `pubspec.yaml`), or plain folders. List every **app** (has `android/` + `ios/`) and every **shared package**; draw the dependency graph (who depends on whom).
- Per app: flavors/schemes, `applicationId` / bundle id, `minSdk`/`compileSdk`/`targetSdk`, iOS deployment target, Kotlin vs Java, Swift vs Objective-C, `Podfile`, whether it already has `SceneDelegate`, custom `AppDelegate` / `MainActivity` code, custom Gradle scripts (`applicationVariants`, version-code logic, APK renaming).
- State management / routing / DI / codegen used (`build_runner`, `freezed`, `json_serializable`, `riverpod_generator`, `injectable`, `auto_route`, `flutter_gen`, `gen-l10n`…).
- Native SDKs: Firebase, Google Maps, push (FCM/APNs), payments, deep links/universal links, background tasks, notifications, in-app purchases, WebView, camera/location/permissions.
- Does the app support **RTL / Arabic**? If yes, include RTL checks in all UI verification (Section 10) — one of the 3.50 changes affects `WidgetSpan` order in RTL text.

### 3.2 Capture a baseline (on the OLD version, before any change)
Run and save results in `MIGRATION_LOG.md`:
```bash
flutter --version && flutter doctor -v
flutter pub get          # per app/package, or: melos bootstrap
flutter analyze          # count of errors/warnings/infos per package
flutter test             # pass/fail counts (+ coverage if configured)
flutter build apk --debug
flutter build ios --debug --no-codesign     # macOS only
```
If the baseline is already red, record exactly what fails — you must not blame the migration for old failures, and you must not "fix" unrelated things silently.

### 3.3 Create the safety net
- `git status` must be clean; create the migration branch; tag the starting point (`pre-flutter-migration`).
- Take reference screenshots/recordings of the key flows from the old build **if a device/emulator is available** (login, home, lists, forms, payment, maps, RTL screens, dark mode). They are your visual regression baseline.

**Gate 0:** baseline recorded, branch created. Commit `MIGRATION_LOG.md`.

---

## 4. Phase 1 — Choose the upgrade path

`dart fix` can only fix APIs that are still *deprecated but present*. APIs that were already **removed** in the newer SDK cannot be auto-fixed. Therefore:

1. **While still on the OLD Flutter**, run `dart fix --dry-run` then `dart fix --apply` and clear current deprecation warnings (`flutter analyze`). Commit.
2. **Small gap (≤ 3 stable releases):** upgrade directly to the target.
3. **Large gap:** upgrade in hops, running `flutter pub upgrade`, `dart fix --apply`, `flutter analyze`, `flutter test` and a debug build on **each** hop. Suggested waypoints: Dart 3 baseline (3.10) → 3.19 → 3.27 → 3.35 → 3.41 → 3.47 → **target (3.50.x)**. Skip waypoints that are older than the current version. Commit every hop.
4. Because Flutter's tool does **not** update Android/iOS tool versions inside your project folders, use the **fresh-scaffold diff** technique at the end of each hop (Section 7.1).

Pin the Flutter version for the whole repo in one place (FVM: `.fvmrc`; or CI + README) so every app/package and every developer uses the same version.

---

## 5. Phase 2 — Toolchain

| Tool | Requirement for Flutter 3.50 |
|---|---|
| Flutter | latest stable (3.50.1+) |
| Dart | bundled with Flutter (3.14 for 3.50) |
| JDK | **17 or newer** (`flutter doctor -v`; set with `flutter config --jdk-dir=<path>` if needed) |
| Android Gradle Plugin | **min 9.1.1**, template default 9.3.1 — **AGP 10 is NOT supported** |
| Gradle | **min 9.3.1**, template default 9.5.0 (AGP 9.3.x needs Gradle ≥ 9.5.0) |
| Kotlin Gradle Plugin (only if still applied) | **min 2.4.10**, template default 2.4.20 |
| Android SDK / `compileSdk` | AGP 9.1.1+ supports compileSdk 37 (Android 17). Prefer Flutter's `flutter.compileSdkVersion` / `flutter.minSdkVersion` / `flutter.targetSdkVersion` unless a plugin needs higher |
| Xcode | latest stable Xcode (3.50 documents readiness for iOS 27 / Xcode 27) |
| iOS deployment target | **≥ 15.0** (iOS 14 and older unsupported); raise further only if a plugin demands it |
| CocoaPods | maintenance mode only — see Section 8.2 |

Also update **CI/CD**: Flutter version, JDK 17+, Xcode version / macOS runner image, Gradle caches, Fastlane/Codemagic/Bitrise/GitHub Actions config.

**Gate 2:** `flutter doctor -v` is green (or the remaining issues are explained). Commit.

---

## 6. Phase 3 — Dart, pub and monorepo

1. Bump SDK constraints to the new toolchain, e.g. `environment: sdk: ^3.14.0` and `flutter: ">=3.50.0"` for apps (use whatever `flutter --version` reports; keep **all** packages in the monorepo consistent).
2. Work **bottom-up in the dependency graph**: shared/core packages first, then feature packages, then apps.
   - Melos: `melos bootstrap`, `melos exec -- flutter pub upgrade --major-versions`, `melos exec -- flutter analyze`.
   - Pub workspaces: run `flutter pub get` / `flutter pub upgrade --major-versions` from the workspace root.
3. Upgrade dependencies deliberately:
   - `flutter pub outdated` → upgrade to the newest versions that support the target SDK; read the changelog of every **major** bump.
   - Prefer maintained alternatives for discontinued packages; list any you replaced and why.
   - Fix constraint conflicts properly. Do not leave `dependency_overrides` unless unavoidable and documented.
4. Run `dart fix --dry-run`, review, then `dart fix --apply`; re-run until stable. Run `dart format` only if the repo already enforces it (avoid massive unrelated diffs).
5. Re-run all **code generation** and commit generated files if the repo tracks them:
   `dart run build_runner build --delete-conflicting-outputs`, `flutter gen-l10n`, `flutter_gen`, `flutter_launcher_icons`, `flutter_native_splash`, etc.
6. Fix remaining compile errors/warnings using the official guides for each breaking change between *old* and *target* (Section 11). Fix the **cause**, not the symptom.

**Gate 3:** `flutter analyze` has **no new errors/warnings vs baseline** in every package; `flutter test` is at least as green as baseline. Commit per package group.

---

## 7. Phase 4 — Android

### 7.1 Fresh-scaffold diff (do this first)
In a **temporary directory outside the repo**, create a throwaway app with the **new** SDK and the same org/name/language choices (`flutter create --platforms=android,ios --org <same-org> --project-name <same-name> -a kotlin -i swift tmp_scaffold`). Diff its `android/` and `ios/` against the project's, port only the *infrastructure* differences (Gradle files, wrapper, manifest defaults, Xcode project settings), and keep every project-specific customization (flavors, signing, permissions, native code). Delete the scaffold afterwards. Repeat per app in the monorepo.

### 7.2 Gradle / AGP / Kotlin versions (Flutter 3.50)
- `android/settings.gradle(.kts)` → `plugins { id("com.android.application") version "9.3.1" apply false … }` (minimum 9.1.1).
- `android/gradle/wrapper/gradle-wrapper.properties` → `distributionUrl=…gradle-9.5.0-all.zip` (minimum 9.3.1 with AGP 9.1.1).
- JDK 17+.
- If KGP is still applied: `org.jetbrains.kotlin.android` version **2.4.20** (min 2.4.10).
- Neither `flutter upgrade` nor `flutter build` updates these files in an existing project — you must edit them.

### 7.3 Built-in Kotlin and the new DSL (only if the app/plugins apply `kotlin-android`)
- `android/gradle.properties` should contain (the Flutter tool adds them on `flutter run`/`flutter build`; direct Gradle runs, Android Studio's native project, `flutter build aar` and add-to-app hosts do **not** add them):
  ```properties
  android.builtInKotlin=false
  android.newDsl=false
  ```
- Target state (migrate when the app **and all its plugins** are ready): remove `id("kotlin-android")` and the `kotlinOptions { … }` block from `android/app/build.gradle(.kts)`, add
  ```kotlin
  kotlin { compilerOptions { jvmTarget = org.jetbrains.kotlin.gradle.dsl.JvmTarget.JVM_17 } }
  ```
  then set `android.builtInKotlin=true`. Do **not** migrate if the app doesn't apply KGP at all (then just keep `android.newDsl=false`).
- If a plugin still applies KGP and blocks `builtInKotlin=true`: keep `false`, list the plugin, and tell the user which plugin authors need to migrate (guide: `migrate-to-built-in-kotlin`).

### 7.4 Other Android changes to check
- **Custom Gradle scripts** that use `android.applicationVariants`, rename APKs, compute custom `versionCode` (especially with `--split-per-abi`), or look up Flutter tasks (`copyFlutterAssets<Variant>`): follow `flutter-gradle-plugin-variant-api`. Set `versionCode = flutter.versionCode` in `defaultConfig` if split-per-ABI is used. Verify the real version codes with `apkanalyzer manifest version-code <apk>`.
- **Intent extras** (`route`, `dart_entrypoint`, `cached_engine_id`…) passed to exported `FlutterActivity` are ignored in release builds unless verified — see `stricter-android-entrypoint-intent-verification`. Deep links keep working if declared in `<intent-filter>`. Release builds also ignore engine flags (e.g. `--dart-flags`) passed via Intent — see `restrict-android-engine-flags-release-mode`.
- **Android 17 / large screens:** orientation and resizability restrictions are ignored on large screens (`android-large-screens-restrictions-ignored`) — test tablet/foldable layouts.
- **Edge-to-edge** is the default system UI mode (since 3.27) → check `SafeArea`, status/navigation bar colors and bottom insets on API 35+.
- **Predictive back:** default Android page transition is `PredictiveBackPageTransitionBuilder` (3.38). Replace `WillPopScope` with `PopScope`; check `android:enableOnBackInvokedCallback` in the manifest.
- **ABI filters** default changed in 3.35 (`default-abi-filters-android`); confirm the APK/AAB still contains the ABIs you ship.
- **16 KB memory page size:** check native `.so` libraries (plugins, NDK code) per current Google Play policy for apps targeting recent Android versions. **Also check Google Play's current target-API requirement** and set `targetSdk` accordingly (verify the deadline; do not assume).
- Notifications/permissions/foreground services/exact alarms/media permissions may need manifest updates for the new `targetSdk` — verify against Android developer docs.
- **Renderer:** Impeller is the modern default renderer; test visuals/animations/shaders/custom painters on a **low-end** device and a modern one. Report differences; don't disable Impeller without a documented reason.
- Update ProGuard/R8 rules if release builds crash or lose reflection-based classes (Firebase, Gson, Retrofit, etc.).

### 7.5 Android verification
```bash
cd android && ./gradlew --stop && cd ..
flutter clean && flutter pub get
flutter build apk --debug
flutter build apk --release            # + --split-per-abi if used; + each --flavor
flutter build appbundle --release      # each flavor
flutter run -d <android-device-or-emulator>
```
Test on at least: **API 24–26 (oldest supported), API 34/35, and the newest API (36/37)** if emulators are available; a physical device if possible.

**Gate 4:** release APK/AAB build for every app and flavor; app launches; core flows pass. Commit.

---

## 8. Phase 5 — iOS (requires macOS + Xcode; if unavailable, see Rule 7)

### 8.1 Project settings
- Use the latest stable Xcode. Xcode 27 (iOS 27 SDK) needs macOS 26.6 or later; with an older Xcode, report iOS 27 as NOT VERIFIED. Supporting iOS 27 does **not** mean a deployment target of 27: that would drop every older device. Set **iOS Deployment Target ≥ 15.0** in the Runner project, all targets (extensions, widgets, notification service) and `Podfile` (`platform :ios, '15.0'` if a Podfile still exists).
- Apply infrastructure changes from the fresh-scaffold diff (7.1) to `ios/Runner.xcodeproj`, `ios/Flutter/*.xcconfig`, `AppFrameworkInfo.plist`, `Info.plist`.
- Verify: signing & capabilities (Push, Background Modes, Sign in with Apple, Associated Domains), entitlements, `GoogleService-Info.plist` wiring, URL schemes, `PrivacyInfo.xcprivacy` (privacy manifest) and required-reason API declarations for the SDKs/plugins you ship (verify against Apple's current rules).

### 8.2 Swift Package Manager vs CocoaPods
- **Since Flutter 3.44, SwiftPM is on by default** — the first `flutter run`/`flutter build ios` after upgrading adds the integration automatically. Flutter falls back to CocoaPods for plugins that don't support SwiftPM yet.
- **The CocoaPods trunk became permanently read-only on 2 Dec 2026**: pods that did not publish before then can't receive new versions, so plugin updates must come through SwiftPM-capable versions. Do not disable SwiftPM (`enable-swift-package-manager: false`) except as a short documented workaround.
- If **all** plugins support SwiftPM, remove CocoaPods: `cd ios && pod deintegrate`, delete `ios/Podfile`, `ios/Podfile.lock`, `ios/Pods/`, `ios/.symlinks/`, remove leftover `#include` lines for `Pods/Target Support Files` in `ios/Flutter/Debug.xcconfig` and `Release.xcconfig`, then `flutter clean && flutter pub get && flutter run`. If you edited the Podfile for non-Flutter pods, port that logic manually.
- If SwiftPM complains about a plugin's minimum OS (`requires minimum platform version X`): raise the Runner target's Minimum Deployments, then `flutter build ios --config-only`.
- If auto-migration fails, check that `FlutterGeneratedPluginSwiftPackage` is a package dependency of Runner and that the scheme has the pre-action "Run Prepare Flutter Framework Script" (**per flavor/scheme**).

### 8.3 UIScene lifecycle (mandatory with Xcode 27 / iOS 27 SDK)
Apps that don't adopt UIScene **fail to launch** when built with Xcode 27. `scripts/ios27.py` handles the stock `AppDelegate` and ones that only add setup calls; it reports `MANUAL` for the rest.
- Unmodified `AppDelegate` → auto-migrated by Flutter ≥ 3.41 when you run `flutter run` / `flutter build ios`; look for the log line `Finished migration to UIScene lifecycle`.
- **Custom `AppDelegate` (manual migration):**
  - Make `AppDelegate` conform to `FlutterImplicitEngineDelegate`.
  - **Remove** `GeneratedPluginRegistrant.register(with: self)` from `application(_:didFinishLaunchingWithOptions:)`.
  - Add:
    ```swift
    func didInitializeImplicitFlutterEngine(_ engineBridge: FlutterImplicitEngineBridge) {
      GeneratedPluginRegistrant.register(with: engineBridge.pluginRegistry)
      // Create method channels / platform views here using engineBridge.applicationRegistrar.messenger()
    }
    ```
  - Do **not** access `FlutterViewController` inside `didFinishLaunchingWithOptions` (can crash). If the app builds one from a storyboard there, move the logic to a `FlutterViewController` subclass `awakeFromNib` or to `scene(_:willConnectTo:options:)`.
  - Move UI-lifecycle logic (`applicationDidBecomeActive`, `openURL`, `continueUserActivity`, shortcut items, etc.) to scene callbacks. If you add your own `SceneDelegate`, subclass `FlutterSceneDelegate` and **always call `super`**.
  - `Info.plist` must contain `UIApplicationSceneManifest` with `UISceneDelegateClassName = FlutterSceneDelegate` (or `$(PRODUCT_MODULE_NAME).SceneDelegate` for your subclass), `UISceneConfigurationName = flutter`, `UISceneStoryboardFile = Main`, `UIApplicationSupportsMultipleScenes = false`.
- APIs that must be registered before launch finishes (`BGTaskScheduler`, `UNUserNotificationCenterDelegate`, HealthKit background delivery) still belong in `application(_:didFinishLaunchingWithOptions:)`.
- Replace deprecated `UIScreen.main`, `UIApplication.shared.keyWindow/windows`, `delegate.window` usages in custom native code with the window-scene equivalents.
- Deep links / universal links / push-notification taps: re-test cold start **and** warm start.

### 8.4 iOS verification
```bash
flutter clean && flutter pub get
flutter build ios --debug --no-codesign
flutter build ios --release --no-codesign     # each flavor/scheme
flutter run -d <ios-simulator-or-device>
# If signing is configured:  flutter build ipa --release
```
Test on the **oldest supported iOS (15) simulator, iOS 18/26, and the newest (27) if available**, plus one physical device. Check: launch, keyboard/safe areas (notch, Dynamic Island), push permission prompt, deep links, camera/photos/location permissions, background/foreground transitions, Apple Sign-In, payments.

**Gate 5:** release build for every iOS app/scheme succeeds; app launches on newest simulator; UIScene migration confirmed. Commit.

---

## 9. Phase 6 — Framework/Dart code migrations

Work through the guides for every version between the **old** and **target** Flutter (Section 11 table). Most important recurring items:

**Deprecations / removals** — `WillPopScope`→`PopScope`; `MaterialState`→`WidgetState`; `textScaleFactor`→`TextScaler`; `ButtonBar`→`OverflowBar`; `ThemeData.dialogBackgroundColor`/`indicatorColor`/accent* → component themes; `DropdownButtonFormField(value:)`→`initialValue`; `ReorderableListView.onReorder` deprecated (use the replacement named in the `deprecate-onreorder-callback` guide); `cacheExtent` / `cacheExtentStyle` deprecated (`scroll-cache-extent`); `describeEnum` removed (3.47); `IconData` is `final` (3.44); `Radio` redesigned (3.35); `SnackBar` with action no longer auto-dismisses (3.38); `Form` can't be a sliver (3.35); `Visibility` focus behavior (3.35).
**Theming** — Material 3 is default (3.16+); component theme normalization (`CardTheme`→`CardThemeData`, `DialogTheme`→`DialogThemeData`, `TabBarTheme`→`TabBarThemeData`, etc.); new `ColorScheme` roles. Check dark mode and RTL after every theme change.
**Platform behaviour** — edge-to-edge default; predictive back default; wide-gamut `Color` (3.27: `Color.value`/`.red/.green/.blue` deprecated → `.toARGB32()` / component getters, `withOpacity`→`withValues(alpha:)`).
**Localization** — `flutter gen-l10n` output is generated into source (3.32); re-run after dependency changes.
**3.50 specifics** — `WidgetSpan` order in RTL text changed; soft hyphens render at line breaks; `DropdownButtonFormField` gained `enabled`.

### 9.1 Material / Cupertino decoupling (formally deprecated in 3.50)
`package:flutter/material.dart` and `cupertino.dart` are **deprecated (not removed)** in 3.50 in favor of `package:material_ui` and `package:cupertino_ui`.
- Treat it as its **own gated step, after everything else is green**, in its own commit(s).
- Run `dart fix --apply --code=migrate_design_widgets`; then `flutter pub add material_ui` / `cupertino_ui` if not added automatically; run `dart fix --apply` again for import sorting/lints.
- **Localizations:** remove stale `flutter_localizations` imports that cause `ambiguous_import`; use `GlobalMaterialLocalizations.delegates` (it already includes Cupertino + Widgets delegates). With `gen-l10n` use Flutter **3.50.2+** so generated delegates use the new packages; re-run `flutter gen-l10n`.
- **Third-party packages that still import the legacy libraries** break in subtle ways (no `Material` ancestor → "No Material widget found", `Scaffold.of` / `ScaffoldMessenger.of` failing, API types mismatched). Options, in order: upgrade the dependency to a version that uses `material_ui`; temporarily wrap with `MaterialUiCompatibilityBridge` inside `MaterialApp.builder` (deprecated by design, `// ignore: deprecated_member_use`) and wrap offending widgets in a transparent legacy `Material`; or postpone this step and keep the deprecation warnings documented.
- **Test in debug mode** (many failures are debug-only assertions; in release they show up as `Null check operator used on a null value` on tap).
- If too many dependencies aren't ready, it is acceptable to **defer 9.1** — state it clearly in the report with the list of blocking packages.

**Gate 6:** analyzer clean (or only documented, intentional deprecation infos), all tests pass, no runtime assertions in debug sessions across main flows. Commit.

---

## 10. Phase 7 — Full verification matrix

Run for **every app and flavor** in the monorepo and record results in a table (app × platform × result).

**Automated**
```bash
flutter analyze
flutter test                     # + integration_test if present
flutter build apk --release      # Android
flutter build appbundle --release
flutter build ios --release --no-codesign   # iOS (macOS only)
```
Also compare release artifact sizes (APK/AAB/IPA) with the baseline; flag increases > ~10 %.

**Manual smoke (device/emulator/simulator)** — cold start, login/logout, onboarding, main navigation, lists + pagination, forms + keyboard, images/caching, maps, push notifications (foreground/background/terminated), deep links, payments/in-app purchases, file/camera/gallery pickers, permissions, background tasks, offline mode, app update over old version (data/migration), dark mode, **RTL/Arabic layout** and text scaling (large font), orientation change, tablets/foldables, low-end device performance (jank, startup time), crash-free run for 10+ minutes (watch `flutter run` logs and `adb logcat` / Xcode console for exceptions).

**Gate 7:** every cell of the matrix is ✅, or ❌/⚠️ with an explanation and owner.

---

## 11. Breaking-changes quick map (guide slugs)

Each guide lives at `https://docs.flutter.dev/release/breaking-changes/<slug>`. Read **only** the rows between the project's old version and the target, but confirm against the live index (Section 12), which is authoritative.

| Release | Notable breaking changes → slug |
|---|---|
| **3.50** | Standalone Material/Cupertino → `material-ui-and-cupertino-ui` · Raised Android tool minimums → `android-build-tool-minimum-versions` · FGP uses AGP Variant API → `flutter-gradle-plugin-variant-api` · Restricted Android engine flags in release → `restrict-android-engine-flags-release-mode` · Stricter Intent verification → `stricter-android-entrypoint-intent-verification` · `WidgetSpan` RTL order → `widgetspan-rtl-bidi-order` · Soft hyphens → `soft-hyphen-rendering` · Web SafeArea → `viewport-fit-cover-safe-area` · `DropdownButtonFormField.enabled` → `dropdownbuttonformfield-enabled-parameter` |
| **3.47** | `describeEnum` removed → `remove-describeEnum` · Semantics header/heading level (iOS/Android) → `semantics-header-heading-level` · OpenGL ES render-to-texture top-down → `opengles-render-to-texture-top-down` |
| **3.44** | Built-in Kotlin → `migrate-to-built-in-kotlin` · Large-screen restrictions ignored on Android 17 → `android-large-screens-restrictions-ignored` · `IconData` final → `icondata-class-marked-final` · `onReorder` → `deprecate-onreorder-callback` · `cacheExtent` → `scroll-cache-extent` · `TextInputConnection.setStyle` → `deprecate-text-input-connection-set-style` · Page transition builders → `decouple-page-transition-builders` · `RawMenuAnchor` close order → `raw-menu-anchor-close-order` · `ListTile` colored-wrapper error → `list-tile-color-warning` |
| **3.41** | Material 3 tokens → `material-color-utilities` · `FontWeight` + variable fonts → `font-weight-variation` · `findChildIndexCallback` → `separated-builder-find-child-index-callback` · `containsSemantics` → `deprecate-contains-semantics` · UIScene default (see 3.38) |
| **3.38** | UIScene adoption → `uiscenedelegate` · Predictive-back default transition → `default-android-page-transition` · `SnackBar` with action → `snackbar-with-action-behavior-update` · `OverlayPortal.targetsRootOverlay` → `deprecate-overlay-portal-targets-root` · `focusable` semantics → `deprecate-focusable` · Wide-gamut Cupertino colors → `wide-gamut-cupertino-dynamic-color` |
| **3.35** | Component theme normalization → `component-theme-normalization-updates` · `Radio` redesign → `radio-api-redesign` · `DropdownButtonFormField.value` → `deprecate-dropdownbuttonformfield-value` · App bar color → `appbar-theme-color` · `Form` no longer a sliver → `form-semantics` · Default ABI filters → `default-abi-filters-android` · `Visibility` focus → `visibility-maintainfocusability` · Semantics elevation/thickness → `remove-semantics-elevation-and-thickness` · `$FLUTTER_ROOT/version` file → `flutter-root-version-file` |
| **3.32** | `.flutter-plugins-dependencies` → `flutter-plugins-configuration` · l10n generated into source → `flutter-generate-i10n-source` · Material theme system updates → `material-theme-system-updates` · `ExpansionTileController` → `expansion-tile-controller` · `ThemeData.indicatorColor` → `deprecate-themedata-indicatorcolor` · Navigator `markForRemove` → `navigator-complete-route` · Golden comparator → `integration-test-default-golden-comparator` · `maintainHintHeight` → `deprecate-inputdecoration-maintainhintheight` |
| **3.29** | v1 Android embedding Java APIs removed → `v1-android-embedding` · `dialogBackgroundColor` → `deprecate-themedata-dialogbackgroundcolor` · Material 3 `Slider` / progress indicators → `updated-material-3-slider`, `updated-material-3-progress-indicators` · Blur tile mode → `image-filter-blur-tilemode` |
| **3.27** | Wide-gamut `Color` → `wide-gamut-framework` · Edge-to-edge default → `default-systemuimode-edge-to-edge` · Component themes → `component-theme-normalization` · M3 tokens → `material-design-3-token-update` · Deep-links flag → `deep-links-flag-change` |
| **3.24** | Navigator page APIs → `navigator-and-page-api` · `PopScope` generics → `popscope-with-result` · `ButtonBar` → `deprecate-buttonbar` · Android surface plugins → `android-surface-plugins` |
| **3.22** | `MaterialState`→`WidgetState` → `material-state` · New `ColorScheme` roles → `new-color-scheme-roles` · Deprecated APIs removed after 3.19 → `3-19-deprecations` · KitKat dropped → `android-kitkat-deprecation` |
| **3.19** | Removed after 3.16 → `3-16-deprecations` · Imperative apply of Flutter Gradle plugins → `flutter-gradle-plugin-apply` · `RawKeyEvent`→`KeyEvent` → `key-event-migration` · `AssetManifest.json` → `asset-manifest-dot-json` |
| **3.16** | Material 3 default → `material-3-default` · `textScaleFactor`→`TextScaler` → `deprecate-textscalefactor` · Predictive back APIs → `android-predictive-back` · Android 14 font scaling → `android-14-nonlinear-text-scaling-migration` |
| **3.10 and older** | Dart 3 → https://dart.dev/resources/dart-3-migration · Android Java/Gradle error → `android-java-gradle-migration-guide` |

---

## 12. Official references (open these; do not rely on memory)

- Breaking changes index: https://docs.flutter.dev/release/breaking-changes
- What's new / releases: https://docs.flutter.dev/release/whats-new · https://docs.flutter.dev/release/archive
- Release notes: https://docs.flutter.dev/release/release-notes
- Supported platforms: https://docs.flutter.dev/reference/supported-platforms
- Android build tool minimums: https://docs.flutter.dev/release/breaking-changes/android-build-tool-minimum-versions
- Built-in Kotlin (apps): https://docs.flutter.dev/release/breaking-changes/migrate-to-built-in-kotlin/for-app-developers
- UIScene: https://docs.flutter.dev/release/breaking-changes/uiscenedelegate
- Swift Package Manager (apps): https://docs.flutter.dev/packages-and-plugins/swift-package-manager/for-app-developers
- Material/Cupertino standalone packages: https://docs.flutter.dev/release/breaking-changes/material-ui-and-cupertino-ui
- Flutter fix tool: https://docs.flutter.dev/tools/flutter-fix
- AGP ↔ Gradle compatibility: https://developer.android.com/build/releases/about-agp#updating-gradle
- Dart changelog: https://github.com/dart-lang/sdk/blob/main/CHANGELOG.md

---

## 13. Troubleshooting playbook

- **Gradle/AGP errors:** `cd android && ./gradlew --stop`, delete `android/.gradle`, `android/build`, `build/`, then `flutter clean && flutter pub get`. Read the *first* error, not the last. A message like "AGP version X is lower than Flutter's minimum" means fix Section 7.2 — never bypass validation.
- **"kotlin-android … not supported" / AGP 9 Kotlin errors:** Section 7.3 (`android.builtInKotlin=false` temporarily, then migrate; identify which plugin applies KGP with `./gradlew :<plugin>:dependencies` or the error stack).
- **iOS build fails after upgrade:** `flutter clean`, delete `ios/Pods`, `ios/Podfile.lock`, `ios/.symlinks`, `~/Library/Developer/Xcode/DerivedData/*` (only that cache), `flutter pub get`, `flutter build ios --config-only`, then rebuild in Xcode. Check deployment target mismatches between Runner, extensions and plugins.
- **App crashes at launch on iOS with Xcode 27:** UIScene not adopted → Section 8.3.
- **Plugin incompatible with new SDK:** check pub.dev "Versions"/changelog/issues; upgrade → alternative package → (last resort) pinned git fork with a documented removal plan. Never silently drop the feature.
- **Debug OK but release broken:** R8/ProGuard, tree-shaken icons, obfuscation, `--split-debug-info`, Impeller differences, deep-link verification — test the *release* build on a real device.
- **A fix would change app behavior:** stop, describe the options and the trade-off to the user, wait.

---

## 14. Definition of Done

- [ ] Project builds and runs on the **latest stable Flutter** with a single pinned version for the whole repo (and CI updated).
- [ ] **Android:** release APK/AAB build for every app/flavor; AGP ≥ 9.1.1, Gradle ≥ 9.3.1, JDK ≥ 17; smoke-tested on old + new API levels.
- [ ] **iOS:** release build for every app/scheme with the latest Xcode; deployment target ≥ 15; UIScene adopted; SwiftPM integrated (CocoaPods removed where possible); smoke-tested on old + new iOS. *(If macOS was unavailable: explicitly marked "NOT VERIFIED" with a manual checklist for the user.)*
- [ ] `flutter analyze`: no new issues vs baseline; `flutter test`: no regressions.
- [ ] Generated code, l10n, icons and splash regenerated.
- [ ] No leftover `dependency_overrides`, bypass flags or undocumented `// ignore`.
- [ ] Material/Cupertino decoupling done, or deferred with a clear list of blockers.
- [ ] `MIGRATION_LOG.md` + `MIGRATION_REPORT.md` complete, with versions before/after, risk list, manual steps, and rollback instructions (`git revert` the phase commits or reset to tag `pre-flutter-migration`).

---

## 15. Start now

1. Read this whole file.
2. Do **Phase 0** and reply with a short report: detected project shape (apps, packages, tooling), current Flutter/Dart/AGP/Gradle/Kotlin/Xcode/iOS-target versions, the target version you will use, the baseline results, the planned hop strategy, and any questions (all in one message).
3. After the user confirms (or if there are no blocking questions), continue Phase 1 → Phase 7 in order, respecting the gates, and finish with `MIGRATION_REPORT.md`.
