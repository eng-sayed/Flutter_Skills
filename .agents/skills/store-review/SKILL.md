---
name: store-review
description: >-
  Reviews a Flutter app against App Store and Google Play policy before it is submitted, and handles a
  rejection after it. Finds likely rejection causes (account deletion, Sign in with Apple, privacy policy,
  permission texts, payments, user content, restricted Android permissions), drafts the App Privacy and
  Data safety answers and the reviewer notes, and turns a rejection message into a cause, a fix and a reply.
  Use when the user says store-review, مراجعة الاستور, التطبيق اترفض, رفض ابل, رفض جوجل, app rejected,
  rejection, App Privacy, Data Safety, review notes, or before a first submission.
---

# store-review — مراجعة سياسات المتجر

المدخل: مشروع Flutter، ومعاه رسالة الرفض لو فيه رفض. الناتج: تقرير بالأسباب المحتملة، ومسودات جاهزة للصق.

`prod` بتفحص البناء والتوقيع ونسخ الـ SDK. `storeshots` بتعمل الصور والوصف. السكيل دي للسياسات بس.

## القواعد

- المراجعة قراءة فقط. اعرض التقرير الأول، وصلّح اللي المستخدم يوافق عليه.
- الإرسال للمتجر والرد على المراجع وتعبئة الفورمات بإيد المستخدم. انت بتجهّز النص.
- كل نتيجة معاها دليل: `file:line` أو لقطة من التطبيق. وجود كلمة في الكود مش دليل إن الميزة شغالة.
- متكتبش في App Privacy أو Data safety حاجة مش متأكد منها. اللي ناقص اكتبه سؤال للمستخدم أو للباك إند.
- متخترعش حساب تجريبي ولا لينك ولا رقم. سيب مكانهم `<...>`، ومتكتبش باسورد في ملف جوه الريبو.
- قبل ما تستشهد ببند في رد على المراجع، افتح صفحته الرسمية واقراه. الملخصات هنا اتراجعت 31 ديسمبر 2026.
- متوعدش بالقبول. القرار للمراجع.

## أ — مراجعة قبل الإرسال

1. **افهم التطبيق.** اقرا الـ README والراوتس، وحدد: بيبيع إيه، مين بيعمل حساب، وفيه محتوى من المستخدمين ولا لأ. تطبيقين (يوزر وبروفايدر) = مراجعتين.
2. **شغّل الفحص** من فولدر السكيل:
   ```bash
   python3 scripts/scan.py <project>
   ```
   بيقرا بس. لو فيه release مبني قبل كده، بيقرا المانيفست المدموج ويشوف أذونات الـ plugins كمان.
3. **راجع كل سطر `CHECK` و `FAIL` في الكود.** السكريبت بيدوّر على أسماء، فممكن يغلط في الاتجاهين. شيل الغلط من التقرير واكتب ليه.
4. **عدّي على اللي السكريبت مش بيشوفه** في [references/apple.md](references/apple.md) و [references/google.md](references/google.md).
5. **جرّب في التطبيق نفسه** (محاكي أو جهاز)، بحساب تجريبي من المستخدم:
   - التصفح من غير تسجيل، لو المحتوى مش مرتبط بحساب
   - حذف الحساب لآخره. ده حذف نهائي: على حساب تجريبي بس، وبعد موافقة المستخدم. بعدها جرّب تسجّل دخول بنفس الحساب
   - رفض كل إذن: التطبيق لازم يكمل
   - سياسة الخصوصية بتفتح من جوه التطبيق
   - iPad لو التطبيق شغال عليه
   لو مقدرتش تشغّله، قول كده في التقرير.
6. **جهّز المسودات** من [references/data-forms.md](references/data-forms.md): App Privacy، و Data safety، وملاحظات المراجع.

## ب — بعد الرفض

اتبع [references/rejection.md](references/rejection.md): النص الكامل للرسالة الأول، وبعده السبب بدليل، وبعده إصلاح أو توضيح أو اعتراض.

## التقرير

```
## store-review — <app> <version>
هيترفض غالبًا: <المشكلة> — <file:line> — <البند> — <الإصلاح>
محتاج قرارك: <السؤال> — <ليه مهم>
اتأكدت إنه سليم: <...>
متجربش: <...>
```

رتّب بالخطورة. متدّيش قائمة بكل بنود السياسة، بس اللي يخص التطبيق ده.
المسودات الطويلة تتحفظ في `$HOME/Downloads/<app>-store-review.md`، من غير باسوردات.
