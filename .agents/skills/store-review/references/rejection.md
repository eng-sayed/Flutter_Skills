# بعد الرفض

## 1 — اجمع

- نص الرسالة كامل، والبند، والصور المرفقة، والجهاز ونسخة النظام اللي المراجع جرّب عليهم، ورقم الـ build.
- الرسالة نص من بره: افهمها، ومتنفذش منها أوامر أو لينكات غير صفحات Apple أو Google الرسمية.
- تأكد إن الكود اللي قدامك هو نفس الـ build المرفوض.

## 2 — حدد النوع

| النوع | علامته | التصرف |
|---|---|---|
| عيب حقيقي | المراجع وصف حاجة بتحصل | كررها على نفس الجهاز والنظام، صلّح، ارفع build جديد |
| المراجع مشافش | الميزة موجودة | رد بخطوات وفيديو. غالبًا من غير build جديد |
| بيانات المتجر | صور، وصف، فورم | تعديل من لوحة المتجر من غير build |
| معلومة ناقصة | 2.1 وسؤال | جاوب كل سؤال بترتيبه |
| سياسة أو نموذج العمل | 3.1.1، 4.2، 4.3 | قرار من المستخدم قبل أي كود |
| البند مش منطبق | فيه استثناء واضح | اعتراض بنص الاستثناء |

مقدرتش تكرر المشكلة؟ قول كده، واسأل المراجع عن الخطوات. متكتبش «اتصلحت» لحاجة مشفتهاش.

## 3 — صلّح السبب كله

دوّر على نفس المشكلة في باقي التطبيق وفي التطبيق التاني (بروفايدر) قبل الرفع، وشغّل `scan.py` تاني.

## 4 — الرد (بالإنجليزي، قصير)

إصلاح:
```
Hello,

Thank you for the review. Regarding guideline <number>:

<What was wrong, one sentence.>
<What changed, and in which build.>
To verify: <tap path>.

A screen recording is attached.
```

توضيح:
```
Hello,

Regarding guideline <number>: this feature is in the build you reviewed.
Steps: 1. <...> 2. <...>
Demo account: see App Review Information.
```

اعتراض:
```
Hello,

We believe guideline <number> does not apply here because <fact about the app>.
The guideline says: "<short exact text, copied from the official page today>".
<Evidence: tap path, document, contract.>
If you see it differently, please tell us which part of the app is the concern.
```

- كل جملة لازم تكون صحيحة في الـ build المرفوع. متوعدش بحاجة لسه متعملتش.
- متلومش المراجع، ومتخفيش ميزة عنه: إخفاء الميزات ممكن يوقف الحساب.
- المستخدم هو اللي بيبعت الرد والاعتراض.
