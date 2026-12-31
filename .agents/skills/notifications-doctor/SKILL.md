---
name: notifications-doctor
description: >-
  Finds why push notifications in a Flutter app do not arrive, do not show, show twice, or open the wrong
  screen: checks the Dart handlers, Android channel and icon, iOS capability and APNs setup, Firebase files,
  device tokens and the server's payload, then fixes the cause and tests every app state. Use when the user
  says notifications-doctor, الإشعارات مش بتوصل, الاشعارات مش شغالة, الإشعار مبيفتحش الشاشة, إشعار مكرر,
  push not working, FCM, APNs, notification icon or channel problems.
---

# notifications-doctor — تشخيص الإشعارات

المدخل: المشروع ووصف المشكلة. الناتج: السبب بدليل، وإصلاحه، وجدول تجربة لكل حالة.

## القواعد

- شخّص الأول. صلّح سبب واحد وجرّب، قبل ما تنقل للي بعده.
- متغيرش باكدج الإشعارات: المشروع ممكن يكون على `awesome_notifications` أو `firebase_messaging` حسب قواعده.
- متخترعش ملفات Firebase ولا تعدل فيها بإيدك.
- التوكن ومفتاح `.p8` وملف service account أسرار: متطبعهمش ومتضيفهمش للـ git. الإرسال من Firebase Console بيعمله المستخدم.
- الإرسال التجريبي لجهاز واحد بس، بتوكن المستخدم. متبعتش لـ topic ولا لكل المستخدمين.
- `simctl push` بيثبت العرض والفتح بس. متقولش «الإشعارات شغالة» غير بعد إشعار حقيقي من السيرفر على جهاز حقيقي.

## الخطوات

1. **حدد المشكلة:** أندرويد ولا iOS ولا الاتنين؟ جهاز حقيقي؟ debug ولا release؟ التطبيق مفتوح ولا في الخلفية ولا مقفول؟ كل الناس ولا جهاز واحد؟ إشعار من Firebase Console بيوصل؟
2. **افحص المشروع:**
   ```bash
   python3 scripts/scan.py <project>
   ```
   راجع كل سطر في الكود. مش بيشوف إعدادات Firebase ولا Apple ولا السيرفر.
3. **اقسم المشكلة:**

   | اللي بيحصل | دوّر هنا |
   |---|---|
   | Console بيوصل والسيرفر لأ | توكن قديم أو مش متسجل، مشروع Firebase تاني، شكل الـ payload |
   | الاتنين مش بيوصلوا على iOS بس | مفتاح APNs في Firebase، والـ capability، والـ provisioning profile |
   | بيوصل في debug ومش في TestFlight | مفتاح APNs للبيئتين، والـ entitlements لكل build configuration |
   | مفيش حاجة والتطبيق مفتوح | `onMessage`، والـ channel على أندرويد، و presentation options على iOS |
   | بيوصل من غير صوت أو banner على أندرويد | الـ channel: أهميته مش بتتغير بعد إنشائه. اعمل id جديد أو امسح التطبيق |
   | data-only مش بيوصل في الخلفية | priority، والـ handler، وتوفير البطارية. وعلى iOS مفيش ضمان للتوصيل |
   | إشعارين لكل رسالة | السيرفر بيبعت `notification` والتطبيق بيعمل local معاه |
   | الضغط مش بيفتح الشاشة | `getInitialMessage` للمقفول، `onMessageOpenedApp` للخلفية، وضغطة الـ local ليها callback لوحدها |
   | أيقونة مربع أبيض أو رمادي | أيقونة بيضا بخلفية شفافة و meta-data في المانيفست |
   | المستخدم الجديد بيستقبل إشعارات القديم | تسجيل الخروج لازم يشيل التوكن من السيرفر |

4. **رد السيرفر:** [references/payloads.md](references/payloads.md) فيه شكل الرسالة ومعنى أخطاء FCM.
5. **صلّح وجرّب** الجدول ده على أندرويد و iOS:

   | الحالة | يظهر | مرة واحدة | الضغط يفتح الشاشة الصح |
   |---|---|---|---|
   | مفتوح | | | |
   | في الخلفية | | | |
   | مقفول | | | |
   | بعد خروج ودخول بحساب تاني | | | |

   للعرض والفتح على محاكي iOS:
   ```bash
   scripts/push_sim.sh <simulator-id> <bundle-id> "العنوان" "النص" type=order order_id=15
   ```
   الـ keys نفس اللي السيرفر بيبعتها.

## التقرير

```
## notifications-doctor — <app>
السبب: <...> — الدليل: <file:line أو رد السيرفر أو التجربة>
الإصلاح: <الملفات>
مطلوب منك أو من الباك إند: <...>
اتجرب: <الجدول، ومنين الإشعار اتبعت>
متجربش: <...>
```
