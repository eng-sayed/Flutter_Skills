---
name: flutter-migration
description: ترقية مشروع Flutter لآخر نسخة stable (Android + iOS) وتجهيزه لـ iOS 27 / Xcode 27 (UIScene) وحل مشاكل المايجريشن. استخدمها لما يقول مايجريشن، migration، حدّث المشروع لآخر فلاتر، upgrade flutter، دعم iOS 27، التطبيق مش بيفتح على iOS 27، أو لما pub get / Gradle / Xcode يقعوا بعد ترقية Flutter.
---

# Flutter migration

خبرة من ترقية 25 مشروع لـ Flutter 3.50.3 (ديسمبر 2026). النسخ تحت كانت صح وقتها: **اتأكد من `flutter --version` و minimums في `packages/flutter_tools/gradle/src/main/kotlin/DependencyVersionChecker.kt`** قبل ما تعتمد عليها.

البرومبت الكامل بالمراحل في `references/full-migration-brief.md`. اقراه لو المشروع monorepo أو القفزة كبيرة.

## لأي أداة
الـ skill ملف Markdown وسكريبتات bash/python عادية، بتشتغل مع Claude Code و Cursor و Codex وأي agent عنده terminal. المسارات `scripts/...` و `references/...` نسبةً لفولدر الملف ده. لو الأداة مش بتحمّل skills لوحدها، قولها: "اقرا `.agents/skills/flutter-migration/SKILL.md` ونفّذه".

محتاج: `flutter`، `git`، `python3`، Xcode (macOS) للـ iOS، وFirebase CLI لو هتجيب ملفات Firebase.

## القواعد
قواعد الريبو (`CLAUDE.md` / `AGENTS.md` / `.cursor/rules`) أقوى من الملف ده، والملف ده أقوى من `references/full-migration-brief.md`.

**قبل ما تلمس حاجة**
- الريبو لازم يكون نضيف. لو فيه شغل مش معموله commit، اعرضه على المستخدم واستنى قراره. متعملش stash ولا commit ولا `git checkout .` من نفسك.
- الشغل على فرع `chore/flutter-migration` (`migrate.sh` بيعمله). متعدّلش الفرع الأصلي.
- سجّل الحالة قبل الترقية (analyze + test). عطل قديم يتقال إنه قديم، ومتصلّحوش في السكة من غير ما تقول.

**أثناء الشغل**
- عدّل اللي المايجريشن محتاجه بس. مفيش refactor، ولا تغيير في البيزنس أو التصميم أو الـ bundle id أو الصلاحيات أو أسماء الملفات.
- متكتبش فوق `key.properties` أو أي `*.jks` / `*.keystore` أو `.env` أو ملفات Firebase موجودة، ومتمسحهاش. متطبعش محتواها. دي gitignored ومفيش رجوع ليها.
- ممنوع تخلي خطوة تعدّي بإنك تقفل الفحص: مفيش `--android-skip-build-dependency-validation` ولا `// ignore` ولا مسح تستات. الاستثناءات الوحيدة هي اللي في الجداول تحت، وكل واحدة تتقال للمستخدم مع سببها وامتى تتشال.
- وقف واسأل لو: باكدج مالهاش نسخة متوافقة، أو الحل هيغيّر سلوك التطبيق، أو محتاج تمسح ملفات للمستخدم.

**في الآخر**
- متقولش "اشتغل" على خطوة مشغّلتهاش. اللي متجربش (iOS 27، جهاز حقيقي، Push) يتكتب "متجربش".
- متعملش commit ولا push إلا لما المستخدم يطلب. متمسحش مشروع إلا بطلب صريح، وبعد ما تتأكد إن `HEAD == origin` ومفيش فروع أو stash أو ملفات مش مرفوعة.
- الرجوع: قبل أي commit التعديلات كلها في الـ working tree. المستخدم هو اللي يقرر يرميها، ومتستخدمش `git clean` لأنه ممكن يمسح ملفات مش في git.

## الخطوات
1. `scripts/migrate.sh <project-dir> <log-dir>` مرة واحدة. بيقف (`STOP`) لو الريبو مش نضيف أو المساحة أقل من 12GB. بعدها: فرع، ثم baseline، ثم التعديلات، ثم ملفات Firebase الناقصة، ثم `check.sh`. لو المشروع مش بيعمل `pub get` على الـ SDK الجديد: `BASE_FLUTTER=/path/old/bin/flutter`.
2. اقرا كل سطر `ATTENTION` أو `MANUAL` أو `WORKAROUND` أو `NOT VERIFIED`، والـ log لأي خطوة مش `=0`.
3. صلّح من الجداول تحت، وبعدها `scripts/check.sh <project-dir> <log-dir>` بنفس الـ log-dir عشان يقارن بالـ baseline. متعيدش `migrate.sh`.
4. شغّل التطبيق على السيموليتور وشوف أول شاشة حقيقية (استنى بعد السبلاش، واقفل أي permission dialog متبقّي من تطبيق سابق)، وامشِ الفلو الأساسي.
5. راجع `git diff` كله. أي سطر مش للمايجريشن يرجع زي ما كان. `key.properties` و `*.jks` ممنوع يدخلوا.
6. التقرير: النسخ قبل وبعد، الأخطاء والتستات مقابل الـ baseline، كل workaround أو `skip`، واللي متجربش.

`scripts/apply.py` بينسخ `key.properties` و `key.jks` من `$KEYSTORE_DIR` (الافتراضي `~/Desktop/keys`) لو المشروع مفيهوش الاتنين خالص. لو فيه واحد بس بيسيبه وينبّه. السكريبتات بتعدّل Gradle Kotlin DSL (`.kts`) بس، ملفات Groovy بالإيد.

## iOS 27
التطبيق المبني بـ Xcode 27 (iOS 27 SDK) ومن غير UIScene **مش بيفتح**. النسخ المبنية بـ SDK أقدم مش داخلة في الشرط ده.

- دعم iOS 27 معناه البناء بالـ SDK الجديد مع UIScene. **الـ deployment target يفضل 15** (أو الأعلى لو plugin محتاج). لو خليته 27 كل الأجهزة الأقدم هتتشال.
- `scripts/ios27.py` (جوه `migrate.sh`) بيرفع أي target أقل من 15، ويضيف UIScene. بيتعامل مع `AppDelegate.swift` الأصلي واللي زايد عليه setup بس (`FirebaseApp.configure()`، `GMSServices`، `UNUserNotificationCenter.delegate`). Flutter لوحده بينقل الملف الأصلي بس.
- `MANUAL UIScene` معناها إن السكريبت ملمسش حاجة في UIScene. انقلها بالإيد:

| في `AppDelegate` | يروح فين |
|---|---|
| `GeneratedPluginRegistrant.register(with: self)` | `didInitializeImplicitFlutterEngine(_ engineBridge: FlutterImplicitEngineBridge)` بـ `engineBridge.pluginRegistry`، والكلاس يطبّق `FlutterImplicitEngineDelegate` |
| `FlutterMethodChannel` و `window?.rootViewController as? FlutterViewController` | نفس الدالة، والـ messenger من `engineBridge.applicationRegistrar.messenger()`. الـ `window` بيبقى `nil` وقت الـ launch، فالقناة بتسكت من غير error |
| `applicationDidBecomeActive` وأخواتها، `open url`، `continue userActivity`، shortcuts | `SceneDelegate: FlutterSceneDelegate` بالـ callbacks المقابلة، ومع `super` في كل واحدة. الملف يتضاف لـ target الـ Runner |
| `launchOptions[.url]` وأمثاله | `scene(_:willConnectTo:options:)` |
| `BGTaskScheduler`، `UNUserNotificationCenter.delegate`، Firebase، Maps key | يفضلوا في `didFinishLaunchingWithOptions` |

`Info.plist` محتاج `UIApplicationSceneManifest` بـ `FlutterSceneDelegate` (أو `$(PRODUCT_MODULE_NAME).SceneDelegate` لو عملت كلاس)، و `UISceneConfigurationName = flutter`، و `UISceneStoryboardFile = Main`. الشكل الكامل جوه `ios27.py`، والتفاصيل في القسم 8.3 من الـ brief.

- **التحقق:** Xcode 27 محتاج macOS 26.6 أو أحدث. لو الجهاز عليه أقدم، `check.sh` بيكتب `ios27: NOT VERIFIED`. قولها للمستخدم زي ما هي.
- بعد النقل جرّب: فتح التطبيق، deep link والتطبيق مقفول ومفتوح، الضغط على إشعار في الحالتين، والرجوع من الخلفية.
- قبل الرفع على الاستور راجع https://developer.apple.com/news/upcoming-requirements/ .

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
| كراش `lintVitalAnalyzeRelease` | `scripts/lintfix.py` (workaround، `check.sh` بيطبقه في الكراش بس). لو مكتوب `Lint found errors` يبقى خطأ حقيقي: صلّحه |
| التطبيق بيقفل أول ما يفتح على Xcode 27، أو method channel سكت بعد UIScene | قسم iOS 27 فوق |
| `google-services.json` / `GoogleService-Info.plist` ناقصين | `scripts/fb.py` (من `firebase.json` بـ Firebase CLI). يفضلوا gitignored |
| `flutter-plugin-loader not found` / `CompilerEnvironment` | daemons قديمة: `GRADLE_OPTS="-Dorg.gradle.daemon=false"` |
| `FirebaseApp` unresolved / `NoSuchFileException` في transforms | متمسحش `transforms` لوحده: امسح `~/.gradle/caches/<ver>` كله + `build-cache-1`، بعد ما تقول للمستخدم |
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
