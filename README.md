# Dukkani 🏪

منصة إعلان عن مشاريع صغيرة ومتوسطة — تطبيق متعدد المنصات (Flutter + Laravel) يجمع أصحاب المشاريع الصغيرة والمتوسطة في مكان واحد للإعلان عن منتجاتهم وزيادة أرباحهم.

---

## 💡 فكرة المشروع

تأتي فكرة التطبيق من الزيادة الملحوظة في عدد المشاريع الصغيرة والمتوسطة، حيث تفتقر هذه الفئة إلى منصة رسمية تروّج لهم وتحتويهم بشكل فعّال. يهدف **Dukkani** إلى:

- تسليط الضوء على أهمية الإعلان الرقمي وزيادة وعي أصحاب المشاريع بالاستراتيجيات التسويقية الفعّالة.
- تقديم نصائح قيمة في مجال التسويق.
- توفير واجهة سهلة الاستخدام لا تحتاج خبرة تقنية متقدمة.
- دعم هذه الشريحة المجتمعية الكبيرة نسبياً من الناحية التسويقية.

---

## 💡 ملاحظة

الكود الأصلي كُتب يدوياً بالكامل كمشروع تخرج (2025). في مرحلة لاحقة (2026-12) أُجري **Refactor معماري شامل (Phase 1 + Phase 2)** لترقية المشروع إلى `Riverpod` + `Dio` + `Secure Storage` + `PermissionGate` — بقيادة المطوّرة مع استخدام أدوات AI للمساعدة في الكود والمراجعة.

---

## 🚀 التقنيات المستخدمة (Tech Stack)

### Flutter (Client)

| التقنية | الإصدار / الاستخدام |
|---|---|
| Flutter | 3.47.1 / Dart 3.13.1 |
| `flutter_riverpod` | 3.3.2 — `AsyncNotifierProvider.autoDispose.family` |
| `dio` | 5.11.1 — HTTP client مع auth interceptor + 401 مركزي |
| `flutter_secure_storage` | تخزين التوكن بشكل آمن |
| `flutter_screenutil` | 5.9.3 — أحجام متجاوبة |
| `shared_preferences` | تفضيلات غير حساسة فقط |

### Laravel (Server)

| التقنية | الإصدار |
|---|---|
| Laravel | 12.20.0 |
| Sanctum | 4.2.0 — توثيق بالـ Tokens |
| MySQL | قاعدة البيانات |

### المعمارية

```
views → providers → services → models
```

- `views` لا تستدعي `services` مباشرة.
- `services` لا ترى التوكن (الـ `interceptor` يتكفّل بإضافته).
- `providers` لا تلمس `BuildContext` أبداً.

---

## 📱 تدفقات التطبيق الرئيسية (Flows)

- **User Session** — تسجيل دخول → تخزين التوكن في `flutter_secure_storage` → استعادة تلقائية عند إعادة التشغيل → معالجة `401` مركزياً (logout + عودة لشاشة الدخول).
- **Home** — المتاجر والتصنيفات مع بحث + فلترة.
- **Favorites** — المفضلة للمستخدم مع بحث.
- **Profile** — عرض/تعديل الملف الشخصي + إعدادات المظهر واللغة.
- **Product Detail** — تفاصيل المنتج، تبديل التوفّر (للتاجر)، إضافة/إزالة من المفضلة (للمستخدم)، التعليقات.
- **Comments** — عرض وإضافة التعليقات.
- **Store / My Store** — تفاصيل المتجر + إدارة متجر التاجر.
- **Announcements** — صفحة الإعلانات + "إعلاناتي" + تفاصيل إعلان.
- **Permissions** — تحكم بالواجهة حسب الدور عبر `PermissionGate`.
- **Error Handling** — تمييز بين ثلاث حالات في كل شاشة:
  - انقطاع الاتصال (`a_connection_error` — "لا يوجد اتصال").
  - خطأ HTTP / Parsing (`a_error_loading_data`).
  - فراغ حقيقي ("لا توجد بيانات").

---

## 🔒 الأدوار والصلاحيات

| الدور | الصلاحيات |
|---|---|
| `admin` | `add`, `edit`, `delete`, `viewAdmin`, `manageUsers` |
| `store_owner` | `add`, `edit`, `delete` للعناصر التي يملكها |
| `viewer` / `user` | بدون صلاحيات إدارية |

---

## 🔧 الـ Refactor (Phase 1 + Phase 2)

### Phase 1 — Foundation

- `Dio` client مع `auth interceptor` + معالجة `401` مركزياً.
- `flutter_secure_storage` للتوكن (مع migration تلقائي من `SharedPreferences`).
- `AuthNotifier` (`AsyncNotifier`) لجلسة المستخدم.
- `ApiService` انتقل من `http` إلى `Dio` مشترك — 58 موضع استدعاء بقيت تعمل عبر `appContainer` انتقالي.
- `PermissionGate` widget للصلاحيات.
- `AppLogger` (debug-only).

### Phase 2 — State Migration & UI Consolidation

- دمج 3 شاشات `MainPage` حسب الدور في `MainPage` واحدة بإعدادات أدوار.
- 10 مزوّدات (`AsyncNotifierProvider.autoDispose.family`):
  `home`, `favorites`, `profile`, `product`, `product_favorite`, `comments`, `store`, `mystore`, `announcement`, `myannouncement`.
- حالات الخطأ موحّدة في جميع الشاشات (اتصال vs HTTP/Parsing vs فراغ).
- نقل الشاشات إلى `lib/views/` (48 `git mv` — التاريخ محفوظ).
- نقل `style.dart` → `lib/core/theme/` و `variables.dart` → `lib/core/constants/`.
- إعادة تسمية ملفين PascalCase → snake_case.

### Bonus Fixes (اكتُشفت أثناء الـ Refactor)

- **Auth**: لم يعد `userPassword` يُخزّن في `SharedPreferences`.
- **Profile / Product**: `LateInitializationError` عند فشل الجلب → حالة فارغة آمنة.
- **Profile**: لا تحديث بعد `EditProfile` → `ref.invalidate`.
- **Product / Profile**: الـ spinner كان يظهر في الأعلى (داخل `SingleChildScrollView` بارتفاع غير محدود) → نُقل إلى `Scaffold.body`.
- **Comments**: `addComment` كان يقرأ `response['comment']` بدل `['data']`.
- **Comments**: `fetchComments` كان يرمي exception على مصفوفة JSON مباشرة → parser دفاعي.
- **Comments**: التمييز بين الخطأ والفراغ.
- **Laravel**: إضافة `Comment` model + `CommentController` + `/comments/*` routes.
- **Laravel**: إصلاح `403` على `/storage/*` (signed `storage.local` route كان يتغلّب على الـ public route).

---

## 📊 قبل / بعد (Static Analysis)

| | errors | warnings | info |
|---|---:|---:|---:|
| قبل | 2 | 169 | 813 |
| بعد | **0** | **134** | **690** |

---

## 📁 هيكلية المجلدات

```
small_projects_announcement/
├── flutter/
│   └── small_stores_test/          ← تطبيق Flutter
│       ├── lib/
│       │   ├── core/               ← dio_client, app_logger, theme, constants
│       │   ├── models/             ← نماذج البيانات (Dart خالص)
│       │   ├── services/           ← طبقة الـ API (Dio)
│       │   ├── providers/          ← Riverpod AsyncNotifier
│       │   ├── widgets/            ← widgets مشتركة (PermissionGate)
│       │   └── views/              ← جميع الشاشات
│       ├── AI_RULES.md             ← قواعد المشروع التقنية
│       ├── README.md               ← المعمارية + سجل الـ Refactor + الاختبار
│       └── ENGINEER_GUIDE.md       ← دليل onboarding (بالعربية)
├── laravel/
│   └── small_stores_test/          ← الـ REST API (Sanctum)
├── Dukkani_report_v2.pdf           ← تقرير التخرج (محدّث — 29 صفحة)
├── Dukkani_report_v2.docx          ← نسخة Word قابلة للتعديل
├── Dukkani_report.pdf              ← النسخة الأصلية (2025)
└── Dukkani_presentation.pdf        ← عرض المشروع
```

---

## 📄 التوثيق

- **[`flutter/small_stores_test/README.md`](flutter/small_stores_test/README.md)** — المعمارية، سجل الـ Refactor، الاختبار، وملاحظات CORS.
- **[`flutter/small_stores_test/ENGINEER_GUIDE.md`](flutter/small_stores_test/ENGINEER_GUIDE.md)** — دليل المهندس الجديد (بالعربية): البنية، كيف تضيف ميزة، أنماط الكود، أخطاء لا تعيدها.
- **[`flutter/small_stores_test/AI_RULES.md`](flutter/small_stores_test/AI_RULES.md)** — قواعد المساهمة التقنية.
- **`Dukkani_report_v2.pdf`** — تقرير التخرج (29 صفحة — محدّث بتفاصيل الـ Refactor).

---

## 🔗 الروابط والمستودعات

- **المستودع الكامل** (Flutter + Laravel + الأطروحة): [small_projects_announcement](https://github.com/alkhadraaman-IT/small_projects_announcement)
- **الـ Backend**: مجلد `laravel/small_stores_test/` داخل نفس المستودع (Laravel 12 + Sanctum + MySQL)
- **الـ Frontend**: مجلد `flutter/small_stores_test/` داخل نفس المستودع (Flutter 3.47)

---

## ⚙️ طريقة التشغيل (Getting Started)

### 1. Laravel (Backend)

```bash
cd laravel/small_stores_test

composer install
cp .env.example .env
php artisan key:generate

# عدّل .env حسب إعدادات MySQL (XAMPP افتراضياً: root / بدون password)
# DB_DATABASE=small_projects

php artisan migrate
php artisan db:seed
php artisan serve              # http://127.0.0.1:8000
```

### 2. Flutter (Client)

```bash
cd flutter/small_stores_test

flutter pub get
flutter run
```
