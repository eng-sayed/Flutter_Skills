---
name: prod
description: >-
  Universal Flutter production release workflow for ANY Flutter project (new or existing).
  Pre-release checks (Xcode, iOS 27 / UIScene, target API, signing), version bump,
  tests, Xcode analyze/archive, permissions audit,
  then Android appbundle on explicit separate request. Resolves a unified Android
  keystore (sibling projects or ~/Downloads) and wires signingConfigs.release.
  Use when the user says "prod",
  "استخدم prod", "release", "رفع production", or prepares any Flutter app for store upload.
---

# Skill: prod — Flutter Production Release (أي مشروع)

## النطاق (Scope)

- **عالمي:** يعمل على **أي** مشروع Flutter — جديد، قديم، مشروع تاني، workspace مختلف.
- **مش مربوط** بمشروع معين، ولا بقواعد coding خاصة بريبو معين.
- **نقطة البداية:** جذر الـ workspace اللي فيه `pubspec.yaml` (مجلد المشروع الحالي في Cursor).
- **لو مش Flutter project** (مفيش `pubspec.yaml`) → أوقف وبلّغ المستخدم.

```bash
# تحقق سريع من جذر المشروع
test -f pubspec.yaml && echo "Flutter project OK" || echo "NOT a Flutter project"
```

---

## Overview

سير عمل رفع إنتاج على مرحلتين **منفصلتين**:

| المرحلة | متى تبدأ | الهدف |
|---------|----------|--------|
| **A — iOS** | عند طلب `prod` / `استخدم prod` | تجهيز + Archive + Upload يدوي |
| **B — Android** | طلب **منفصل صريح** من المستخدم فقط | `flutter build appbundle` بعد ما iOS يخلص |

> **قاعدة ذهبية:** لا تبدأ مرحلة Android تلقائياً أثناء Archive iOS. انتظر المستخدم يقول صراحة (مثلاً: "اعمل appbundle" / "ابدأ أندرويد" / "prod android").

---

## اكتشاف هيكل المشروع (أي مشروع)

قبل التنفيذ، اكتشف تلقائياً:

| المسار | لو موجود | لو مش موجود |
|--------|----------|-------------|
| `pubspec.yaml` | مطلوب — جذر المشروع | **أوقف** — مش Flutter |
| `ios/` | نفّذ خطوات iOS (Phase A) | **تخطّى iOS** — أبلغ المستخدم (Android-only أو لسه ما اتعملش `flutter create` platforms) |
| `android/` | نفّذ Phase B لما يُطلب | **تخطّى Android** — iOS-only |
| `ios/Podfile` | نفّذ `pod install` في A3 | المشروع على Swift Package Manager: تخطّى `pod install` |
| `pubspec.lock` و `ios/Podfile.lock` | سيبهم (A1) | طبيعي في مشروع جديد |

**اسم Xcode scheme (مش دايماً `Runner`):**
```bash
xcodebuild -workspace ios/*.xcworkspace -list 2>/dev/null | grep -A5 'Schemes:'
```
استخدم أول scheme تطبيقي (غالباً `Runner`) — لو مش واضح، اسأل المستخدم.

**ملف Gradle Android (أي مشروع):**
```bash
ls android/app/build.gradle.kts android/app/build.gradle 2>/dev/null
```
ادعم الاتنين — `.kts` أو `.gradle`.

---

## Phase A — iOS Release

> **لو مفيش `ios/`:** اعرض "المشروع Android-only" واقترح Phase B مباشرة **بعد موافقة المستخدم**.

### A0 — Pre-flight

```bash
pwd
test -f pubspec.yaml || exit 1
git status --short 2>/dev/null || true
grep '^version:' pubspec.yaml
flutter --version
```

```bash
"$SKILL_DIR/scripts/preflight.sh" . ios   # SKILL_DIR = فولدر الملف ده. قراءة بس
```

- [ ] أي `FAIL` يتصلّح قبل ما تكمّل، وكل `WARN` يتقال للمستخدم
- [ ] `not ready for iOS 27`: التطبيق من غير UIScene مش بيفتح لو اتبنى بـ Xcode 27. الحل في مهارة `flutter-migration` (قسم iOS 27)، بموافقة المستخدم ومع اختبار، مش في نص الرفع
- [ ] متخليش الـ deployment target 27: ده بيشيل الأجهزة الأقدم. دعم iOS 27 = بناء بـ Xcode 27 + UIScene
- [ ] اعرض: مسار المشروع، الإصدار الحالي، حالة git
- [ ] تغييرات غير مُلتزَم بها → **اسأل** قبل المتابعة

### A1 — ملفات القفل

سيب `pubspec.lock` و `ios/Podfile.lock` زي ما هم: النسخة اللي بترفعها لازم تبقى بنفس الباكدجات اللي اتجربت.

لو المستخدم طلب تحديث الباكدجات صراحة، أو قواعده أو قواعد الريبو بتقول امسح الـ locks: امسحهم، وبعدها التستات وتجربة التطبيق إلزامي، واعرض `git diff pubspec.lock`.

### A2 — رفع الإصدار في `pubspec.yaml`

**الصيغة:** `MAJOR.MINOR.PATCH+BUILD`

**الافتراضي:** `1.0.0+1` → `1.0.1+2` (PATCH +1, BUILD +1)

| طلب المستخدم | التحويل |
|--------------|---------|
| minor | `1.0.0+1` → `1.1.0+2` |
| major | `1.0.0+1` → `2.0.0+2` |
| build فقط | `1.0.0+1` → `1.0.0+2` |
| إصدار محدد | حرفياً كما قال |

عدّل `version:` في `pubspec.yaml` فقط.

### A3 — Clean + Dependencies + Pods

```bash
flutter clean && flutter pub get --enforce-lockfile   # من غير الفلاج لو مفيش lock أو اتمسح في A1
[ -f ios/Podfile ] && (cd ios && pod install)
flutter build ios --config-only --release             # بيجهّز مشروع Xcode من غير بناء
git status --short
```

- `--enforce-lockfile` فشل: الـ lock مش مطابق لـ `pubspec.yaml`. قول للمستخدم قبل ما تغيّره.
- `pod install` مش لاقي نسخة: `pod install --repo-update`.
- المسار `ios` lowercase — مش `iOS`.
- Flutter ممكن يعدّل ملفات iOS هنا (UIScene أو SwiftPM). راجع أي ملف جديد في `git status`.

### A4 — Flutter Analyze

```bash
flutter analyze
flutter test        # لو فيه فولدر test
```

- لا تكمل Archive مع errors حرجة، ولا مع تستات واقعة من غير ما المستخدم يعرف ويوافق.

### A5 — فحص Permissions

اقرأ من المشروع الحالي (مش assumptions):
- `ios/Runner/Info.plist`
- `android/app/src/main/AndroidManifest.xml`
- `pubspec.yaml` dependencies

جدول الربط: [reference.md](reference.md)

### A6 — فحص Signing (iOS)

```bash
grep -E 'DEVELOPMENT_TEAM|PRODUCT_BUNDLE_IDENTIFIER|CODE_SIGN' ios/Runner.xcodeproj/project.pbxproj 2>/dev/null | head -20
```

- مشروع جديد: غالباً محتاج ضبط Team في Xcode أول مرة.

### A7 — Xcode Analyze

```bash
# عدّل SCHEME لو مش Runner
SCHEME=Runner
xcodebuild \
  -workspace ios/Runner.xcworkspace \
  -scheme "$SCHEME" \
  -destination 'generic/platform=iOS' \
  analyze
```

### A8 — Xcode + Archive

```bash
open ios/Runner.xcworkspace
```

**يدوياً:** Any iOS Device → Product → Archive → Organizer → Upload

قبل الـ Upload: شغّل نسخة release على جهاز حقيقي (`flutter run --release -d <device>`، السيموليتور مش بيشغّل release) وافتح أول شاشة وتسجيل الدخول. لو مفيش جهاز، اكتب في التقرير إنها متجربتش.

**CLI (اختياري):**
```bash
xcodebuild -workspace ios/Runner.xcworkspace -scheme "$SCHEME" \
  -configuration Release -destination 'generic/platform=iOS' \
  -archivePath build/Runner.xcarchive archive
```

### A9 — تقرير Phase A

اعرض الإصدار الجديد، نسخة Xcode والـ SDK، نتايج preflight و analyze والتستات، permissions، حالة Archive، واللي متجربش.

**Android:** لما تخلص iOS، قول "اعمل appbundle" أو "prod android".

---

## Phase B — Android (طلب منفصل فقط)

> **لو مفيش `android/`:** أوقف وأبلغ.

### B0 — Pre-flight + Release signing (إلزامي)

```bash
"$SKILL_DIR/scripts/preflight.sh" . android
grep '^version:' pubspec.yaml
ls android/key.properties android/app/key.jks 2>/dev/null
grep -A20 'signingConfigs\|signingConfig\|release' android/app/build.gradle.kts android/app/build.gradle 2>/dev/null | head -40
```

**قبل أي `appbundle` / `apk --release`:** الـ `buildTypes.release` لازم يستخدم `signingConfigs.release` من `android/key.properties` + `android/app/key.jks` — **ممنوع** توقيع الـ release بـ debug keys.

الـ keystore **موحّد** عبر كل المشاريع. لا تُنشئ keystore جديد.

#### Resolve keystore (انسخ للمشروع الحالي قبل البناء)

المسارات المطلوبة داخل المشروع:

| ملف | المسار |
|-----|--------|
| properties | `android/key.properties` |
| keystore | `android/app/key.jks` |

لو **الاتنين موجودين** في المشروع الحالي → استخدمهم. لو **واحد بس موجود** (أو فيه `*.jks` / `*.keystore` باسم تاني): **أوقف واسأل**. ممكن يكون مفتاح التطبيق نفسه، وهو gitignored فلو اتكتب فوقه مش هيرجع. لو **الاتنين ناقصين**، انسخ الزوج من أول مصدر يلاقي الاتنين مع بعض، بالترتيب:

1. **المشروع الحالي** — `android/key.properties` + `android/app/key.jks`
2. **أي مشروع Flutter تاني** (الـ keys موحّدة):
   ```bash
   # أول مشروع شقيق فيه الملفين
   find "$HOME/Desktop/projects" -path '*/android/key.properties' -o -path '*/android/app/key.jks' 2>/dev/null
   ```
   خد الزوج من نفس المشروع (`android/key.properties` + `android/app/key.jks` لنفس الـ app).
3. **Downloads (المصدر الاحتياطي الثابت):**
   - `$HOME/Downloads/key.properties`
   - `$HOME/Downloads/key.jks`
4. **مجلد المفاتيح الموحّد (لو موجود):**
   - `$HOME/Desktop/keys/key.properties`
   - `$HOME/Desktop/keys/key.jks`

انسخ للمشروع الحالي (لا تشِر لملف برّه المشروع — Gradle `file("key.jks")` نسبي لـ `android/app`):

```bash
cp -n "$SRC_PROPS" android/key.properties
cp -n "$SRC_JKS" android/app/key.jks
```

تأكد إن `android/.gitignore` فيه `key.properties` و `**/*.jks` / `**/*.keystore`.

لو كل المصادر فاضية: **أوقف** واطلب الملفين — لا تبني AAB بتوقيع debug، ولا تعمل `keytool -genkey`.

#### اربط Gradle على `signingConfigs.release`

لو الـ Gradle لسه على `signingConfigs.debug` (أو مفيش `signingConfigs { create("release") }`):
- اقرأ `key.properties` من `rootProject.file("key.properties")` (`android/key.properties`)
- `storeFile = file("key.jks")` → `android/app/key.jks`
- `buildTypes.release.signingConfig = signingConfigs.getByName("release")`

قالب Kotlin DSL: [reference.md](reference.md) — قسم Release signing.

### B1 — Build

```bash
flutter clean && flutter pub get && flutter build appbundle --release
```

**المخرج:** `build/app/outputs/bundle/release/app-release.aab`

جوجل بلاي بيقبل `targetSdk` 36 أو أعلى بس (من 31 أغسطس 2026). `preflight.sh` بيراجعه.

---

## ما لا تفعله

- ❌ لا تفترض اسم مشروع أو bundle id معين
- ❌ لا تبدأ Android بدون طلب صريح
- ❌ لا تبني appbundle / apk --release بتوقيع `signingConfigs.debug`
- ❌ لا تُنشئ keystore جديد — انسخ الموحّد من مشروع تاني أو من `~/Downloads`
- ❌ لا `git commit` إلا بطلب
- ❌ لا `cd iOS` — استخدم `ios`
- ❌ لا تمسح `pubspec.lock` ولا `Podfile.lock` إلا لو المستخدم طلب تحديث الباكدجات
- ❌ لا تكتب فوق `key.properties` أو أي keystore موجود
- ❌ لا تتخطى `flutter analyze`

---

## Trigger Phrases

| العبارة | المرحلة |
|---------|---------|
| prod / استخدم prod / release | Phase A (أو B لو مفيش ios) |
| اعمل appbundle / prod android | Phase B |
| prod كامل | A ثم **اسأل** قبل B |

---

## Additional Resources

- [reference.md](reference.md) — permissions، xcodebuild، troubleshooting
