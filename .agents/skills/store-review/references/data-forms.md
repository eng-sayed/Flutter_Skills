# App Privacy و Data safety وملاحظات المراجع

## الطريقة

1. ابدأ من سطور `data` في آخر `scan.py`: كل SDK وكل حقل بيتبعت.
2. راجع الـ API: موديلز الـ request، والملفات اللي بتترفع، والـ headers.
3. لكل SDK افتح صفحة الإفصاح بتاعته. الوصف اللي في السكريبت بداية بس.
4. اسأل الباك إند: بيتخزن إيه؟ لمدة قد إيه؟ بيتبعت لمين؟ الحذف بيمسح إيه؟
5. الفورمين والسياسة لازم يقولوا نفس الكلام.

## التعريفات

| | Apple | Google |
|---|---|---|
| اتجمعت | خرجت من الجهاز واتحفظت أكتر من وقت الرد على الطلب | خرجت من الجهاز، ومنها اللي بيبعته SDK أو WebView بتتحكم فيه |
| مش محسوبة | اللي بيتعالج على الجهاز بس | اللي على الجهاز بس، والمتشفر end-to-end. اللي في الذاكرة وقت الطلب بس (ephemeral) بيتكتب في الفورم |
| لطرف تالت | بتشمل الشركا والـ SDKs | «Shared». مزوّد خدمة بيشتغل لحسابك مش مشاركة |
| مرتبطة بالمستخدم | Linked: الأصل إنها مرتبطة لو فيه حساب | مفيش سؤال مقابل |
| تتبع | ربط ببيانات شركات تانية للإعلانات أو قياسها، أو data broker. محتاج إذن ATT | مفيش سؤال مقابل |

المصادر: https://developer.apple.com/app-store/app-privacy-details/ و
https://support.google.com/googleplay/android-developer/answer/10787469

الفئات:
- **Apple:** Contact Info، Health & Fitness، Financial Info، Location، Sensitive Info، Contacts، User Content، Browsing History، Search History، Identifiers، Purchases، Usage Data، Diagnostics، Surroundings، Body، Other Data.
- **Google:** Location، Personal info، Financial info، Health and fitness، Messages، Photos and videos، Audio files، Files and docs، Calendar، Contacts، App activity، Web browsing، App info and performance، Device or other IDs.

## شكل المسودة

| البيانات | الدليل | Apple: الفئة | Linked | Tracking | Google: الفئة | Shared | إجباري | الغرض |
|---|---|---|---|---|---|---|---|---|

أي خانة من غير دليل: `؟` وسؤال تحت الجدول. وبعدها إجابات Google: تشفير أثناء النقل، وطريقة طلب الحذف، ولينك الحذف.

## ملاحظات المراجع (بالإنجليزي)

```
What the app does: <one or two sentences, who it is for, which countries>

Demo account
  Phone or email: <...>
  Password / fixed OTP: <the user types it in the store console>

How to reach the main features
  1. <tap path>

Account deletion: <tap path>. It deletes <what>, within <time>.
Payments: <physical goods or services, delivered outside the app, so no in-app purchase>
Permissions: <permission> is used in <screen> to <reason>
Background modes: <mode> is used when <case>. To see it: <steps>
New in this version: <specific changes>
```

احذف السطور اللي متخصش التطبيق. لو الخدمة شغالة في بلد واحد، اكتب للمراجع يشوف محتوى إزاي من بره البلد دي.
