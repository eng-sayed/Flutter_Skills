---
name: flutter-migration
description: ترقية مشروع Flutter لآخر نسخة stable (Android + iOS) وحل مشاكل المايجريشن. استخدمها لما يقول مايجريشن، migration، حدّث المشروع لآخر فلاتر، upgrade flutter، أو لما pub get / Gradle / Xcode يقعوا بعد ترقية Flutter.
---

# Flutter migration

خبرة من ترقية 25 مشروع لـ Flutter 3.50.3 (ديسمبر 2026). النسخ تحت كانت صح وقتها: **اتأكد من `flutter --version` و minimums في `packages/flutter_tools/gradle/src/main/kotlin/DependencyVersionChecker.kt`** قبل ما تعتمد عليها.

البرومبت الكامل بالمراحل في `references/full-migration-brief.md`. اقراه لو المشروع monorepo أو القفزة كبيرة.

## لأي أداة
الـ skill ملف Markdown وسكريبتات bash/python عادية، بتشتغل مع Claude Code و Cursor و Codex وأي agent عنده terminal. المسارات `scripts/...` و `references/...` نسبةً لفولدر الملف ده. لو الأداة مش بتحمّل skills لوحدها، قولها: "اقرا `.agents/skills/flutter-migration/SKILL.md` ونفّذه".

محتاج: `flutter`، `git`، `python3`، Xcode (macOS) للـ iOS، وFirebase CLI لو هتجيب ملفات Firebase.

## القواعد
- متعملش commit ولا push إلا لما المستخدم يطلب. متمسحش مشروع إلا بطلب صريح، وبعد ما تتأكد إن `HEAD == origin` ومفيش فروع أو stash أو ملفات مش مرفوعة.
- قواعد الريبو (`CLAUDE.md`) أقوى من الملف ده.
- أي تست بتعلّمه `skip` أو workaround بتضيفه، قوله للمستخدم.

## الخطوات
1. `df -h .` — محتاج 12GB متاحين.
2. `scripts/migrate.sh <project-dir> <log-dir>` — بيعدّل، ويجيب ملفات Firebase، ويحلل، ويختبر، ويبني APK release و iOS simulator. اقرا الـ logs لأي خطوة مش `=0`.
3. صلّح من الجدول تحت وأعد البناء.
4. شغّل التطبيق على السيموليتور وشوف أول شاشة حقيقية (استنى بعد السبلاش، واقفل أي permission dialog متبقّي من تطبيق سابق).
5. `git diff` وراجعه قبل أي commit. `key.properties` و `*.jks` ممنوع يدخلوا.

`scripts/apply.py` بينسخ `key.properties` و `key.jks` من `$KEYSTORE_DIR` (الافتراضي `~/Desktop/keys`) لو المشروع ناقصه.

## التغييرات القياسية (3.50)
| الملف | التغيير |
|---|---|
| `pubspec.yaml` | `intl: ^0.20.3` |
| `settings.gradle.kts` | AGP `9.3.1`، Kotlin `2.4.20` |
| wrapper | `gradle-9.5.0` |
| `gradle.properties` | `android.builtInKotlin=false`، `android.newDsl=false` |
| `app/build.gradle.kts` | `kotlin { compilerOptions { jvmTarget = JVM_17 } }` بدل `kotlinOptions`، `compileSdk = 37`، `ndkVersion = flutter.ndkVersion` |
| `android/build.gradle.kts` | `compileSdk = 37` للـ plugin libraries (قبل `evaluationDependsOn`) |
| iOS | SwiftPM بيتضاف لوحده أول build. اعمل commit لـ `Package.resolved` |

## المشاكل وحلولها
| العرض | الحل |
|---|---|
| `flutter_localizations ... requires intl ^0.20.3` | `intl: ^0.20.3` |
| `TOCropViewController` متعارض بين `image_cropper` و `dkimagepickercontroller` | `file_picker: ^13` + `share_plus: ^13`. الـ API: `FilePicker.pickFile()` → `PlatformFile?`، `pickFiles()` → `List<PlatformFile>` |
| `flutter_html`: `Method not found: 'matches'` | `dependency_overrides: html: 0.15.6` |
| `Unresolved reference` جوه كود plugin بعد ترقيته | `flutter clean` |
| `FirebaseRemoteConfigPlugin: cannot find symbol` | `flutter pub upgrade firebase_core firebase_remote_config firebase_messaging` |
| `checkReleaseAarMetadata` | `compileSdk = 37` في الـ app والـ libraries |
| كراش `lintVitalAnalyzeRelease` | `scripts/lintfix.py` (workaround، بيتطبق تلقائي من `check.sh`) |
| `google-services.json` / `GoogleService-Info.plist` ناقصين | `scripts/fb.py` (من `firebase.json` بـ Firebase CLI). يفضلوا gitignored |
| `flutter-plugin-loader not found` / `CompilerEnvironment` | daemons قديمة: `GRADLE_OPTS="-Dorg.gradle.daemon=false"` |
| `FirebaseApp` unresolved / `NoSuchFileException` في transforms | متمسحش `transforms` لوحده: امسح `~/.gradle/caches/<ver>` كله + `build-cache-1` |
| `redefinition of module 'Firebase'` مع `awesome_notifications` | **لسه متحلش.** مسار مقترح: `flutter: config: enable-swift-package-manager: false` + توليد `Podfile.lock` من الأول |
| `SizeTransition.axisAlignment` deprecated | `alignment: AlignmentDirectional(-1, a)` للرأسي، `(a, -1)` للأفقي |

## تستات القالب (واقعة من قبل المايجريشن)
- `Counter increments smoke test` → placeholder (`apply.py`).
- `package:clean_arch_base/` في التستات → اسم الباكدج من `pubspec.yaml`.
- تستات refresh token والباك اند مالوش refresh → `skip:` بالسبب (`fixtests.py`). متغيّرش الـ interceptor.
- `php_envelope_test` (`Binding has not yet been initialized`) → mock للـ secure storage (`fixtests.py`).
- widget test تاني تست فيه مش لاقي حاجة مع easy_localization → `rootBundle.clear()` ثم `pumpAndSettle()` في الـ helper.

## المساحة
بين المشاريع: امسح `build/` و `~/Library/Developer/Xcode/DerivedData/*`. لو أقل من 12GB: `~/.gradle/caches/<ver>` و `build-cache-1` (بيتولدوا تاني). قول للمستخدم قبل أي مسح برّه المشروع.

## متأجل
`material_ui` / `cupertino_ui`: تحذيرات deprecation بس، ومكتبات كتير لسه على القديم. خطوة لوحدها.
