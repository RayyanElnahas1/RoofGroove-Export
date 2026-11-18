# Roof Groove 1.1.2 — إصلاحات وملاحظات

- إصلاح خطأ GDScript كان يمنع تحميل إعداد Firebase.
- إزالة سر Google OAuth القديم من النسخة وإبقاؤه كقيمة إعداد فارغة/بديلة.
- تجهيز بديل Discord يعمل مع Firebase Spark: API Node.js داخل `vercel_discord_auth` يصدر Firebase Custom Token بعد التحقق من Discord.
- ضبط خادم Vercel على Node.js 26.
- بعد فحص سجلات أول نشر، إزالة تعارض تحميل Firebase Admin مع Node 26؛ الخادم الآن يوقع Firebase custom token باستخدام `node:crypto` دون Firebase Admin dependency.
- فصل فحص إعداد Firebase عن إعدادات Google في شاشة الحساب، حتى لا يمنع غياب Google تسجيل Discord.
- ربط `DISCORD_LOGIN_URL` في إعدادات اللعبة بعنوان Production الناجح على Vercel.
- مفتاح خدمة Firebase لا يوضع داخل اللعبة أو ZIP؛ خزّنه كمتغير بيئة سري في Vercel فقط.

## التحقق

- فحص JavaScript لخادم Vercel باستخدام `node --check`.
- مراجع الموارد الثابتة موجودة؛ المسارات الخاصة بـ Android وiOS مجلدات تولدها الإضافات حسب منصة التصدير.
- Godot غير متوفر في بيئة الفحص، لذلك لم يتم تشغيل المشروع أو تصديره.

## الخطوات

راجع `vercel_discord_auth/README_AR.md` لإعداد Vercel المجاني للمشاريع الشخصية، إضافة الأسرار، والنشر. مجلد `firebase_functions` هو المسار السابق ويتطلب Blaze؛ لا تستخدمه مع Spark.

## تحديث: الإشعارات + حركة الواجهة + الصوت المصري

- الإشعارات: إصلاح خطأ في `NotificationScheduler.gd` (كان بيقارن بدل ما يعيّن كود الخطأ)، نقل أيقونات الإشعار لمكان اللي الإضافة بتدوّر فيه (`assets/NotificationSchedulerPlugin/android`)، وإعادة كتابة `hourly_notifier.gd`: جدولة 16 رسالة قدّام (بدل 4)، إعادة الجدولة تلقائي كل ما اللعبة تتفتح أو ترجع من الخلفية، عدم تكرار طلب الإذن، وتأجيل أي إشعار يقع بين 12 بالليل و9 الصبح.
- **مهم:** ملفات الإضافة الأصلية لأندرويد (`NotificationSchedulerPlugin-release.aar` و`-debug.aar` داخل `res://NotificationSchedulerPlugin/bin/`) مش موجودة في الـ ZIP. من غيرها الإشعارات مش هتشتغل على الموبايل مهما كان الكود. نزّلها من صفحة إصدارات إضافة Godot Notification Scheduler وحطها في المسار ده.
- الحركة بالجيروسكوب: `scripts/gyro_tilt.gd` (Autoload اسمه GyroTilt). السما والسحاب والمباني في الخلفية + الفارس وقايمة القائمة الرئيسية بيتحركوا لما الموبايل يميل. على الكمبيوتر بتتحرك بالماوس عشان تجرّبها. فيه خيار في الإعدادات لإيقافها. لو الاتجاه طلع معكوس على الموبايل بدّل `INVERT_X` / `INVERT_Y` في أول الملف.
- الصوت المصري: الجمل العربية كانت مصرية أصلاً، عدّلت 5 كلمات فصحى. ملفات الصوت العربي القديمة (70) ما كانتش مطابقة لأي جملة حالية فاتشالت. شغّل `python tools/gen_arabic_voice.py` يولّد الملفات بصوت مصري (edge-tts مجاني، أو ElevenLabs بصوت مصري تختاره).
- لم أقدر أشغّل Godot هنا، فكل ده لم يُجرَّب فعلياً.

## تحديث: مراجعة شاملة (ثابتة، بدون تشغيل Godot)

- **GitHub Actions:** `PROJECT_DIR` كان `RoofGroove_1.1.2_fixed_project/RoofGroove` والمجلد ده مش موجود في الريبو (project.godot في `RoofGroove/`). اتصلّح لـ `RoofGroove`، ومسارات `tools/` والصوت المصري اتصلّحت كمان. من غير ده كل الـ builds كانت بتفشل في أول `cd`.
- **إشعارات أندرويد:** فولدر `assets/NotificationSchedulerPlugin/android/` كان غلط: الإضافة بتنسخ المجلد كله جوه `android/build/res`، فكانت بتطلع `res/android/drawable-*` ودي مسارات مش صالحة لـ aapt2 وممكن تكسر بناء Gradle. اتشال، وأيقونات اللعبة (`branding/notification`) اتنقلت مباشرة لـ `drawable-*`، واتشال ملف `drawable-anydpi-v24/*.xml` اللي كان بيغطي على الأيقونة على أندرويد 7+.
- ملفات `.aar` موجودة فعلاً في `addons/NotificationSchedulerPlugin/bin/`؛ الملاحظة القديمة اللي بتقول إنها ناقصة مبقتش صحيحة.
