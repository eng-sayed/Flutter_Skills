# الرسالة وأخطاء FCM

المصادر (اتراجعت 31 ديسمبر 2026):
[استقبال الرسائل في Flutter](https://firebase.google.com/docs/cloud-messaging/flutter/receive-messages)،
[أكواد الأخطاء](https://firebase.google.com/docs/cloud-messaging/error-codes)،
[الأولوية](https://firebase.google.com/docs/cloud-messaging/android/message-priority).

## شكل الرسالة (HTTP v1)

إشعار ظاهر، ومعاه بيانات للفتح:
```json
{
  "message": {
    "token": "<device token>",
    "notification": { "title": "طلب جديد", "body": "وصلك طلب رقم 15" },
    "data": { "type": "order", "order_id": "15" },
    "android": { "priority": "high", "notification": { "channel_id": "<نفس id في Dart>" } },
    "apns": { "payload": { "aps": { "sound": "default" } } }
  }
}
```

- كل القيم في `data` نصوص. رقم أو object جواها بيرجّع خطأ.
- الـ payload أقصاه 4096 بايت. ابعت الـ id، والتطبيق يجيب الباقي.
- لغة النص من لغة المستخدم المحفوظة على السيرفر: التطبيق المقفول مش بيترجم إشعار النظام.

## مين بيعرض الإشعار

| الحالة | فيه `notification` | `data` بس |
|---|---|---|
| مفتوح | التطبيق: `onMessage` + local على أندرويد، أو presentation options على iOS | التطبيق |
| خلفية أو مقفول | النظام | الـ background handler، ومن غير ضمان على iOS |

- الـ handler بيشتغل على أندرويد في isolate لوحده: مفيش وصول للـ state ولا لـ get_it، و `Firebase.initializeApp()` لازم تتنادى جواه لو هيستخدم Firebase. والنظام ممكن يقفله لو طوّل عن 30 ثانية.
- المستخدم قفل التطبيق من الـ app switcher على iOS، أو force stop على أندرويد: رسائل الخلفية بتقف لحد ما يفتحه.
- أندرويد: `high` لإشعار بيظهر للمستخدم بس. FCM بينزّل أولوية التطبيق اللي بيبعت `high` من غير ما يعرض حاجة.
- iOS: رسالة data بس تتبعت بـ `apns-priority: 5`.

## أخطاء FCM

| الخطأ | المعنى | التصرف |
|---|---|---|
| `UNREGISTERED` 404 | التوكن مبقاش شغال | امسحه من السيرفر |
| `INVALID_ARGUMENT` 400 | توكن غلط، أو payload كبير، أو key محجوز | راجع الرسالة نفسها |
| `SENDER_ID_MISMATCH` 403 | التوكن من مشروع Firebase تاني | طابق ملفات التطبيق مع service account السيرفر |
| `THIRD_PARTY_AUTH_ERROR` 401 | مفتاح APNs ناقص أو غلط | Firebase Console ثم Cloud Messaging |
| `QUOTA_EXCEEDED` 429 | إرسال كتير | إعادة بعد دقيقة على الأقل، والمدة تزيد |
| `UNAVAILABLE` 503 | ضغط على الخدمة | إعادة، مع احترام `Retry-After` |

رد 200 من FCM معناه إنه استلم الرسالة، مش إن الجهاز عرضها.

## التوكن

- على iOS استنى `getAPNSToken()` يرجع قيمة قبل `getToken()`.
- ابعته للسيرفر بعد الدخول، ومع كل تغيير، ومعاه لغة المستخدم. وامسحه عند الخروج.
- النسخ الجديدة من `firebase_messaging` معلّمة `getToken` كـ deprecated لصالح Firebase Installation ID. متنقلش قبل ما السيرفر يدعمه.
