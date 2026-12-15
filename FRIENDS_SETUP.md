# إعداد «رفقاء الرحلة» (Firebase)

الميزة اختيارية: ما دام Firebase غير مضبوط يعمل التطبيق كله كما هو، وتظهر في شاشة «رفقاء الرحلة» رسالة بأن الميزة غير مفعّلة.

## 1) إنشاء المشروع
1. افتح https://console.firebase.google.com وأنشئ مشروعاً (أو استخدم مشروعاً موجوداً).
2. **Build → Authentication → Sign-in method** ثم فعّل **Anonymous**.
3. **Build → Firestore Database → Create database** (اختر أقرب منطقة، ابدأ بوضع الإنتاج).
4. من تبويب **Rules** في Firestore الصق محتوى `firebase/firestore.rules` واضغط Publish.

## 2) ربط التطبيق
1. **Project settings → Your apps → Add app → Android**، واسم الحزمة (package name) هو `applicationId` الموجود في `android/app/build.gradle.kts`.
2. من نفس الصفحة انسخ القيم إلى `lib/firebase_options.dart`:
   - `apiKey` (Current Key)
   - `appId` (App ID)
   - `messagingSenderId` (Project number)
   - `projectId`
   (لا حاجة لملف google-services.json ولا لإضافة plugin، فالتهيئة تتم من Dart.)
3. لـ iOS (اختياري): أضف تطبيق iOS وانسخ قيمه إلى `ios` في نفس الملف، وغيّر `iosBundleId`.
4. نفّذ: `flutter pub get` ثم `flutter clean` ثم `flutter run`.

## 3) الأذونات
- Android: `INTERNET` و`ACCESS_NETWORK_STATE` (أُضيفا في AndroidManifest)، و`minSdk = 23` (غُيّر في build.gradle.kts).
- iOS: لا أذونات إضافية.

## 4) هيكل Firestore
```
users/{uid}                      displayName, avatar, code, createdAt, totalPoints, currentStreak, lastActiveAt, userId
users/{uid}/progress/{yyyy-MM-dd} userId, date, completedTasks, totalTasks, completionPercentage,
                                  currentStreak, totalPoints, updatedAt, tasks[{id,title,count,target,done}]
users/{uid}/cheers/{auto}        from, fromName, at
codes/{ZAD-12345}                uid               (للبحث بالكود فقط)
friendRequests/{from_to}         from, to, fromName, fromAvatar, status, createdAt
friendships/{from_to}            members[2], requestId, createdAt
```
يُرفع فقط: الاسم والصورة والنقاط وأيام الاستمرار وقائمة عبادات اليوم (اسم/عدد/هدف). لا يُرفع أي شيء آخر (لا القرآن المقروء بالتفصيل ولا التحديات ولا الإعدادات).

## 5) اختبار بجهازين
1. ثبّت التطبيق على جهازين (أو جهاز ومحاكي) بعد ضبط Firebase.
2. افتح «رفقاء الرحلة» على كليهما، وانتظر ظهور **كود الصداقة** (مثل ZAD-83921).
3. من الجهاز الأول: «أضف صديقاً» ← اكتب كود الجهاز الثاني ← إرسال.
4. على الجهاز الثاني: ستظهر الطلبات تحت «طلبات الصداقة» ← قبول.
5. سجّل عبادة على أحد الجهازين؛ بعد ثوانٍ يظهر التقدّم على الآخر.
6. جرّب وضع الطيران: يعمل التطبيق، وتظهر لافتة «غير متصل»، وعند عودة الإنترنت تُرفع المزامنة تلقائياً.
7. «شجع صديقك ❤️» يرسل تشجيعاً يظهر للطرف الآخر عند فتح التطبيق.

## ملاحظات
- مسح QR (الكاميرا) غير مضمّن لتجنّب أذونات وحزم إضافية؛ يُعرض QR للكود، وإضافة الصديق تتم بكتابة/لصق الكود.
- الهوية الفعلية هي Firebase Anonymous UID. إن مُسحت بيانات التطبيق أو أُلغي تثبيته يُنشأ حساب جديد بكود جديد.

## صحبة الخير (المجموعات)
انسخ محتوى firebase/firestore.rules كاملاً إلى Firebase Console ← Firestore ← Rules ثم Publish. لا حاجة لأي فهارس إضافية.
