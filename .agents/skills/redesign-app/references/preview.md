# المعاينة والفيديو

شاشات التطبيق نفسها، وراها سيرفر وهمي، من غير جهاز ولا حساب ولا نت. الأدوات بتتحط في `test/preview` ومش بتدخل git (`.git/info/exclude`).

```bash
"$SKILL_DIR/scripts/setup_preview.sh" <app>
"$SKILL_DIR/scripts/preview.sh" <app> ar-dark            # الكل
"$SKILL_DIR/scripts/preview.sh" <app> ar-dark '^2|login' # جزء
"$SKILL_DIR/scripts/sheet.sh" <app>/build/preview/ar-dark /tmp/a.png 7 0 1
```

الصور في `build/preview/<mode>/`. القوالب مكتوبة لمشاريع `clean_arch_base`. لو أسماء الملفات مختلفة، `dart analyze test/preview` هيقولك.

## التجهيز بالترتيب

1. `hook.dart`: الفلاج بتاع الدارك والثيم. لو التطبيق لسه بالتصميم القديم، `setup_preview.sh` بيحط نسخة بتصوّره زي ما هو. أول ما طبقة التصميم تتكتب: `cp hook_new.txt hook.dart` وظبط اسم الفلاج.
2. `harness.dart`: السطور اللي عليها `ADAPT` (بادئة الـ API، مقاس التصميم، الـ providers) زي `app.dart`.
3. `data.dart`: الردود. الشكل من `fromJson` أو أمثلة Postman. شغّل وكمّل لحد ما `MISSING` تختفي. نصوص طويلة وأسعار بخانات كتير بتكشف القص.
4. `shots.dart`: لكل شاشة: مليانة، وفاضية، وخطأ، وآخرها (`scroll`)، وزائر، وكل شيت وديالوج (`after`).

مشروع على `material_ui`: بدّل import الـ material في ملفات المعاينة، وزوّد `...GlobalMaterialLocalizations.delegates`.
مشروع عنده mock data sources جاهزة: سجّلها في الـ injector بدل `FakeAdapter`. ساعتها `act` محتاج طريقة تانية تسجل بيها الأوامر.

## مشاكل معروفة

| العرض | الحل |
|---|---|
| أيقونات Cupertino مربعات | `cupertino_icons` في `pubspec.yaml`. على الجهاز كمان هتبقى مربعات |
| الإنجليزي أو الأرقام مربعات | خط عربي من غير لاتيني: `merge_latin.py`، والناتج في `test/preview/fonts` بنفس اسم الملف. للمعاينة بس |
| الشاشة التانية في نفس الملف فاضية | الـ `navigatorKey` مشترك: ملف أو process لكل شاشة |
| التست واقف | `pumpAndSettle` مع spinner، أو `await` على ديالوج مستني رد. استخدم `tick` |
| `UniqueKey` ناقص بين تشغيلتين | الشاشة القديمة بتفضل. `openShot` بيقفل الأول |
| شاشة الشات حاولت توصل للسيرفر الحقيقي | حصلت فعلًا: السوكيت بيعدّي من `HttpOverrides`. شغّل من خلال `nonet.sh` دايمًا، والـ scripts هنا بتعمل كده. اتجرّب على macOS، ومسار Linux لسه متجربش |
| كذا `flutter test` في نفس المشروع بيخبطوا في بعض | أمر واحد بكذا ملف، وFlutter بيوزّعهم |
| الزجاج مش بيكسر الضوء أو مكانه غلط | `--enable-impeller`، ودقة الصورة لازم تساوي الـ `devicePixelRatio` |
| `flutter test` بيقول اسم مش موجود في نسخة الأصل | الشاشة اتغير اسمها أو الـ constructor. عدّل `shots.dart` في نسخة الأصل بس |

## الفيديو

اكتب الجولة في `tour_test.dart` بعد ما الصور تخلص، ثم:

```bash
"$SKILL_DIR/scripts/film.sh" <app> <out.mp4> ar-light ar-dark en-light
```

- `ar-light` جولة كاملة، والباقي الشاشات الرئيسية بس. دقيقتين لأربعة كفاية.
- `MISS` = ضغطة على حاجة مش موجودة، والجولة كملت من غيرها. لازم صفر.
- المساحة: الأجزاء والـ build بياخدوا جيجات. فيديو وبناء أندرويد مع بعض خلّصوا الهارد مرة.
- مع التسليم قول إنه ببيانات وهمية ومش تسجيل من جهاز.

**فيديو للعميل** حاجة تانية: بيقدّم المشروع نفسه (بيعمل إيه لكل نوع مستخدم، ورحلة الطلب)، بلوجو وألوان وخط المشروع. من غير كلام عن التصميم أو الزجاج، ومن غير نصوص تجريبية باينة. اسأل عن أسماء ولوجوهات المحلات الحقيقية قبل ما تتبعت.
