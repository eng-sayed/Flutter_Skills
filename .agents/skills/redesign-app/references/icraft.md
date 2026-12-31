# iCraft

على فرع `icraft` بس.

- الريبوهات: مهارة `clone` بتجيب المشروع والـ keystore.
- الفرع: `feature/rayatikum-redesign` لستايل رعايتكم، و `feature/liquid-glass-redesign` لـ Liquid Glass. نفس الاسم في اليوزر والبروفايدر. شوف الأول لو الفرع موجود على GitLab وكمّل عليه.
- الستايل المرجعي: طبقة `lib/src/core/design/` (`rt_tokens` و `rt_widgets` و `rt_frames`) في الفروع اللي خلصت. خدها من آخر مشروع خلص تصميمه على `feature/rayatikum-redesign`، مش من فرع قبل 27 ديسمبر 2026 (زرار صفحة الخطأ كان بيعمل كراش). غيّر `rt_tokens` بس لألوان المشروع:

```bash
git clone --depth 1 -b feature/rayatikum-redesign \
  https://git.aait.cloud/icraftsa/flutter/sayed-ashraf/<slug>.git <temp-dir>/ref
```

- مشروع عنده kit خاص بيه (`core/widgets/kit`): اشتغل جواه، ومتضيفش طبقة تانية.
- ترتيب "كمّل اللي بعده": من الأقدم للأحدث بتاريخ أول commit، واتخطّى اللي عنده فرع التصميم. قول أنهي مشروع قبل ما تبدأ.
- الفيديوهات في `~/Desktop/projects/redesign-videos/<slug>.mp4`. صاحب الشغل بيرفعها على Drive بنفسه.
- مسح نسخة مشروع: بس بعد ما يقول، وبعد ما تتأكد إن الفرع مطابق لـ GitLab ومفيش stash ولا فرع محلي ولا ملف مش مرفوع. انقل `test/preview` لـ `redesign-videos/preview-tools/<slug>/` الأول.
- نسخة أندرويد للتيستر: التوقيع بالمفتاح الموحّد. مشروعين كان الـ release فيهم متوقّع بـ debug من الأصل: راجعه وقول.
