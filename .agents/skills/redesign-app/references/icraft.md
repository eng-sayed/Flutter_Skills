# iCraft

على فرع `icraft` بس.

- الريبوهات: مهارة `clone` بتجيب المشروع والـ keystore.
- الفرع: شوف الأول لو فيه فرع تصميم على GitLab وكمّل عليه بنفس اسمه: `git ls-remote --heads origin 'feature/*redesign*'`. لو مفيش: `feature/redesign`، أو `feature/liquid-glass-redesign` لـ Liquid Glass. نفس الاسم في اليوزر والبروفايدر.
- الستايل المرجعي: طبقة `lib/src/core/design/` (`rt_tokens` و `rt_widgets` و `rt_frames`) من مشروع خلص تجديده. اسأل المستخدم ياخدها من أنهي مشروع. متاخدهاش من فرع قبل 27 ديسمبر 2026 (زرار صفحة الخطأ كان بيعمل كراش). غيّر `rt_tokens` بس لألوان المشروع:

```bash
git clone --depth 1 -b <design-branch> <reference-repo-url> <temp-dir>/ref
```

- مشروع عنده kit خاص بيه (`core/widgets/kit`): اشتغل جواه، ومتضيفش طبقة تانية.
- ترتيب "كمّل اللي بعده": من الأقدم للأحدث بتاريخ أول commit، واتخطّى اللي عنده فرع التصميم. قول أنهي مشروع قبل ما تبدأ.
- الفيديوهات في `~/Desktop/projects/redesign-videos/<slug>.mp4`. صاحب الشغل بيرفعها على Drive بنفسه.
- مسح نسخة مشروع: بس بعد ما يقول، وبعد ما تتأكد إن الفرع مطابق لـ GitLab ومفيش stash ولا فرع محلي ولا ملف مش مرفوع. انقل `test/preview` لـ `redesign-videos/preview-tools/<slug>/` الأول.
- نسخة أندرويد للتيستر: التوقيع بالمفتاح الموحّد. مشروعين كان الـ release فيهم متوقّع بـ debug من الأصل: راجعه وقول.
