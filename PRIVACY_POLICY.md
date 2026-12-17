# سياسة الخصوصية — تطبيق زاد (Zad)

**تاريخ السريان:** 17 ديسمبر 2026  
**اسم التطبيق:** زاد (Zad - زاد)  
**المعرّف:** `com.mahmoudahmed.zad`

يحترم تطبيق **زاد** خصوصيتك بالكامل. يوضح هذا المستند كيفية تعامل التطبيق مع بياناتك:

## 1. البيانات المحفوظة محلياً على جهازك
- جميع بيانات عباداتك اليومية، الأذكار، التسبيح، التحديات الشخصية، ورد القرآن الكريم، والإعدادات (مثل المدينة وطريقة حساب مواقيت الصلاة) تُحفظ **محلياً على جهازك فقط** باستخدام التخزين المحلي (`Hive` و`SharedPreferences`).
- لا يجمع التطبيق أي بيانات حساسة أو مالية، ولا يتطلب إنشاء حساب بالبريد الإلكتروني أو كلمة مرور.

## 2. الإشعارات المحلية
- يطلب التطبيق إذن الإشعارات لإرسال تذكيرات مواقيت الصلاة والأذكار وورد القرآن محلياً على جهازك دون إرسال بياناتك إلى خوادم خارجية.

## 3. تشغيل تلاوة القرآن الكريم
- عند اختيار الاستماع لتلاوة آية أو سورة، يقوم التطبيق ببث الملفات الصوتية عبر الإنترنت من خدمة التلاوات (`everyayah.com`) دون إرسال أي بيانات شخصية عنك.
- لا يقوم التطبيق بتسجيل أي صوت أو استخدام الميكروفون إطلاقاً.

## 4. الميزات الاختيارية للمزامنة مع الأصدقاء والمجموعات
- في حال استخدامك الاختياري لميزات «رفقاء الرحلة» أو «صحبة الخير»، يتم إنشاء معرّف مجهول عبر Firebase Anonymous Authentication ومزامنة اسم العرض المختار والرمز ونسبة الإنجاز عبر Cloud Firestore.
- لا يجمع التطبيق أسماء حقيقية إلزامية أو بريدك الإلكتروني أو رقم هاتفك أو موقعك الجغرافي الدقيق (GPS).

## 5. حذف البيانات
- يمكنك تصفير أو حذف جميع بياناتك المحلية في أي وقت من شاشة الإعدادات داخل التطبيق أو بحذف التطبيق من جهازك.

## 6. التواصل والدعم
لأي استفسار بخصوص الخصوصية، يُرجى التواصل عبر صفحة الدعم:
- [صفحة الدعم الفني](https://github.com/Mahmoud-ahmed10/.zad/blob/main/SUPPORT.md)
- أو فتح تذكرة (Issue) في المستودع: [github.com/Mahmoud-ahmed10/.zad/issues](https://github.com/Mahmoud-ahmed10/.zad/issues)

---

# Privacy Policy — Zad App

**Effective Date:** December 17, 2026  
**App Name:** Zad (زاد)  
**Bundle Identifier:** `com.mahmoudahmed.zad`

1. **Local-First Storage:** Your daily worship tracker, Quran reading progress, Tasbeeh counts, Adhkar, personal challenges, and prayer calculation settings are stored **locally on your device** (`Hive` and `SharedPreferences`).
2. **No Mandatory Account:** Zad works completely offline without requiring registration, email, phone number, or precise GPS location.
3. **Local Notifications:** Notification permission is used strictly to schedule local reminders for prayer times, Adhkar, and Quran reading on your device.
4. **Audio Streaming & Microphone:** Quran recitations are streamed from `everyayah.com`. Zad does **not** record audio or access your microphone; `NSMicrophoneUsageDescription` is included solely to satisfy iOS audio framework metadata requirements.
5. **Optional Social Features:** If you opt into Friends/Groups sync, an anonymous identifier (Firebase Anonymous Auth) and your chosen display nickname/progress are stored in Cloud Firestore.
6. **Support & Contact:** Please reach us via [Support Page](https://github.com/Mahmoud-ahmed10/.zad/blob/main/SUPPORT.md) or [GitHub Issues](https://github.com/Mahmoud-ahmed10/.zad/issues).
