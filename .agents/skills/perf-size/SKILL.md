---
name: perf-size
description: >-
  Measures and improves a Flutter app's download size, start time, scrolling smoothness and memory, one
  change at a time with numbers before and after: large, repeated or unused assets, fonts, packages,
  rebuilds, image decoding, work on the main thread. Use when the user says perf-size, حجم التطبيق كبير,
  صغّر الـ APK, التطبيق تقيل, بيهنج, بيقطّع, بطيء في الفتح, app size, performance, jank, slow startup.
---

# perf-size — الحجم والسرعة بالأرقام

المدخل: المشروع والشكوى (حجم، فتح، تقطيع، ذاكرة). الناتج: أرقام قبل وبعد لكل تغيير.

## القواعد

- قيس، غيّر حاجة واحدة، قيس تاني. تغيير ملوش فرق في الأرقام يرجع.
- الأداء بيتقاس على **جهاز حقيقي** وبـ `--profile`. أرقام debug أو المحاكي متتكتبش كنتيجة.
- قارن نفس النوع: APK بـ APK بنفس الـ ABI، ونفس الجهاز ونفس الشاشة.
- متمسحش asset قبل ما تدوّر على اسمه في المشروع كله، ويوافق المستخدم.
- ضغط الصور بيغيّر الشكل: ورّي المستخدم قبل وبعد للصور الكبيرة، واحتفظ بالأصل بره `assets`.
- متحدثش باكدجات ومتغيرش معمارية عشان الأداء من غير موافقة.
- المساحة أقل من 5GB فاضية: قول قبل ما تبني.

## الحجم

1. **المشروع:** `python3 scripts/size.py <project>` بيطلع أكبر الملفات، والمتكرر، واللي ملوش استخدام، والصور اللي أبعادها كبيرة.
2. **البناء:**
   ```bash
   flutter build apk --release --target-platform android-arm64
   python3 scripts/size.py build/app/outputs/flutter-apk/app-release.apk
   ```
   احفظ نسخة منه كـ «قبل». كود Dart كبير؟ `flutter build apk --analyze-size --target-platform android-arm64` بيقسمه على الباكدجات.
3. **الترتيب حسب المكسب:**

   | السبب | الحل |
   |---|---|
   | نفس الصورة بكذا اسم | نسخة واحدة، والمسارات تشاور عليها |
   | صورة أبعادها أكبر من مكانها | تصغير لأكبر عرض هتظهر بيه × 3 |
   | صور فوتوغرافية PNG | WebP أو JPEG |
   | asset ملوش استخدام | مسحه من الفولدر |
   | خطوط بأوزان مش مستخدمة | شيل الوزن من `pubspec.yaml` والملف |
   | باكدج كبيرة لميزة صغيرة | اعرض البديل على المستخدم |
   | APK فيه كل الـ ABIs | `--split-per-abi` للتجربة، و appbundle للمتجر |
   | R8 مقفول | فعّله، وجرّب الـ release كله: الـ plugins ممكن تحتاج keep rules |

4. **قارن:** `python3 scripts/size.py before.apk after.apk`، وافتح الشاشات اللي صورها اتغيرت.

حجم الملف مش حجم التحميل: Google Play بيبعت ABI واحد. الرقم النهائي من Play Console و App Store Connect.

## الفتح

```bash
flutter run --profile --trace-startup -d <device>
```
النتيجة في `build/start_up_info.json`: `timeToFirstFrameMicros`. خد وسيط 5 مرات من فتح بارد.

دوّر في `main()` قبل `runApp`: كل `await` بيأخر أول شاشة. اللي ميلزمش أول شاشة (إشعارات، تحليلات، remote config، تحميل صور) يتنقل بعد أول frame. و splash بمدة ثابتة بتزود الوقت على الفاضي.

## التقطيع

1. `flutter run --profile`، وافتح الشاشة المشكو منها، وسجّل من DevTools ثم Performance. الهدف 16ms للـ frame، و 8ms لشاشات 120Hz.
2. **UI thread** عالي = كود Dart. **Raster thread** عالي = رسم.

   | العلامة | السبب الشائع | الحل |
   |---|---|---|
   | UI عالي مع السكرول | `ListView(children:)` طويلة، أو `shrinkWrap` جوه سكرول | `ListView.builder` أو slivers |
   | UI عالي مع كل حرف أو حدث | `setState` أو `BlocBuilder` حوالين الشاشة كلها | صغّره، و `buildWhen` أو `BlocSelector`، و `const` |
   | قفزة وقت الرد | JSON كبير | `compute` |
   | Raster عالي | `BackdropFilter`، `Opacity` كبيرة، ظلال، `ClipPath` | أقل عدد، و `RepaintBoundary` حوالين اللي بيتحرك |
   | أول ظهور لصور | صورة كبيرة بتتفك بأبعادها كاملة | `cacheWidth` أو `memCacheWidth` بعرض المكان × `devicePixelRatio` |

3. لرقم ثابت قبل وبعد: `integration_test` مع `traceAction` بيسكرول نفس الشاشة، وقارن `90th_percentile_frame_build_time_millis` و `missed_frame_build_budget_count`.

## الذاكرة

DevTools ثم Memory: افتح الشاشة واقفلها 10 مرات. لو عدد نسخ الـ State أو الـ Cubit بيزيد، فيه `StreamSubscription` أو `Timer` أو controller ملوش `dispose`.

## التقرير

```
## perf-size — <app> — <الجهاز، ونوع البناء>
| التغيير | القياس | قبل | بعد |
محتاج موافقتك: <مسح، ضغط، باكدجات>
متقاسش: <إيه وليه>
```
