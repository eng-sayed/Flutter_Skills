# Liquid Glass

بس لما يتطلب بالاسم. قوالب مجرّبة على تطبيقين في `templates/glass/`، من غير باكدج.

## التركيب

1. انسخ `templates/glass/*.dart` لـ `lib/src/core/widgets/glass/`، ما عدا `appearance.dart` (`lib/src/config/themes/`) و `glass_test.dart` (`test/core/widgets/glass/`، وبدّل `<pkg>`).
2. `liquid_glass.frag` في `shaders/`، وفي `pubspec.yaml` تحت `flutter:`:

```yaml
  shaders:
    - shaders/liquid_glass.frag
```

3. زوّد في `AppColors` الأسماء دي. القيم مثال لهوية كحلي/بنفسجي: غيّر الألوان لهوية المشروع وسيب الشفافية (أول رقمين) قريبة منها:

```dart
static bool isDark = false;
static Color _c(int light, int dark) => Color(isDark ? dark : light);

static Color get glass => _c(0x70FFFFFF, 0x66202644);
static Color get glassSheet => _c(0xD6F8F9FD, 0xD1141829);
static Color get glassCard => _c(0xC7FFFFFF, 0xB31C2139);
static Color get glassCardRim => _c(0xF2FFFFFF, 0x24FFFFFF);
static Color get glassShadow => _c(0x2E1C2654, 0x73000000);
static Color get cardShadow => _c(0x141C2654, 0x40000000);
static Color get glowBrand => _c(0x4D8C9BF0, 0x8C3A4BB0);
static Color get glowAccent => _c(0x33B08CF0, 0x59562AA6);
static Color get glowGold => _c(0x1FFFD700, 0x14FFD700);
static Color get textCaption => _c(0xFF6B7280, 0xFFA3A8C2);
static Color get shade5 => _c(0xFFCCCCCC, 0xFF474D6C); // مقبض الشيت
```

و `brand` و `card` و `scaffoldBackground` و `gradient` يبقوا getters فاتح/داكن. وكمان `AppTheme.radius` (نص القطر الموحّد، مثلًا `AppCircular.r18`) و `AppCircular.r30` و `AppCircular.r36` لو ناقصين.

4. في `app.dart`: `WidgetsBindingObserver`، و `Appearance.init()` في `initState`، و `Appearance.refresh(context)` في `didChangePlatformBrightness`.

## القواعد

- **الزجاج للي عايم بس:** tab bar، هيدر، زرار دائري، شيت. الكروت جوه القوايم `GlassCard` (شكل زجاج من غير blur). blur لكل صف بيبطّأ، وزجاج فوق زجاج بيبوّظ الشكل.
- لازم حاجة وراه تتكسر: `GlassBackground`، والمحتوى يعدّي تحت البار (`extendBody: true`).
- المحتوى بقى تحت الهيدر، فكل `ListView` / `SingleChildScrollView` محتاج `context.topInset` و `context.bottomInset`. دي أكتر حاجة بتتنسي: راجع أول وآخر عنصر في كل شاشة، و`RefreshIndicator` يبقى `GlassRefresh`.
- الكسر الحقيقي مع Impeller بس. غيره بيرسم زجاج مصنفر، وده مقبول. اتأكد إن التطبيق كويس بالاتنين.
- الـ shader بيشتغل بإحداثيات الشاشة، فبيتابع حركة الـ route. لو حطيته جوه أنيميشن تاني، اتأكد إنه بيتحرك معاه.
- النص فوق الزجاج: `GlassEdge` وراه، والتباين يتراجع على محتوى فاتح وغامق.
- `highContrast` بيقلل الشفافية، و `disableAnimations` بيوقف الحركة. سيبهم.
- جرّبه على جهاز أندرويد متوسط قبل ما تقول الأداء كويس.
