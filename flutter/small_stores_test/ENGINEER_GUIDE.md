# دليل المساهمين الجدد في Dukkani

## 1. ابدأ من هنا

يساعد Dukkani الناس على اكتشاف المتاجر الصغيرة ومنتجاتها وإعلاناتها.
يدير المشرف (`admin`) المستخدمين ويتابع إحصاءات التطبيق.
يدير صاحب المتجر (`store_owner`) متاجره ومنتجاته وإعلاناته.
يتصفح الزائر (`viewer`) المحتوى ويتفاعل معه بحسب صلاحياته.

## 2. البنية

```text
flutter/small_stores_test/
├── lib/
│   ├── main.dart           نقطة الدخول وربط التطبيق بـ Riverpod
│   ├── core/
│   │   ├── constants/      النصوص والثوابت المشتركة في variables.dart
│   │   ├── network/        عميل Dio المشترك وinterceptor المصادقة
│   │   ├── theme/          الأنماط والألوان المشتركة في style.dart
│   │   └── utils/          أدوات مشتركة مثل AppLogger
│   ├── models/             نماذج البيانات وتحويل JSON
│   ├── services/           طلبات API وعمليات التخزين
│   ├── providers/          حالة الميزات وعملياتها عبر Riverpod
│   ├── views/              الشاشات وعناصر التنقل المرتبطة بها
│   └── widgets/            عناصر قابلة لإعادة الاستخدام مثل PermissionGate
├── assets/                 الصور والموارد المضمّنة في التطبيق
└── test/                   اختبارات Flutter
```

يوجد Laravel API في `laravel/small_stores_test/` في المستودع الأب.

## 3. قاعدة الاعتماد

```text
view → provider → service → model
```

تقرأ الشاشة الحالة بـ `ref.watch` وتنفّذ الأوامر عبر `ref.read(provider.notifier)`.
يدير الـ provider التحميل والأخطاء، وتنفّذ الـ service الطلب وتحول الاستجابة إلى model.
هذا الفصل يتيح اختبار تحويل الاستجابة وحالات التحميل بمعزل عن الواجهة، ويجعل إعادة المحاولة تستخدم مسار الطلب نفسه.
اترك التنقل و`BuildContext` داخل الواجهة، واستخدم العميل المشترك داخل الـ service.

## 4. كيف تضيف ميزة

سنضيف مثالاً يعرض **قائمة متاجر صاحب متجر**. المسار موجود، لذا يمكن تطبيق النمط من دون إضافة endpoint.
في العمل الفعلي راجع `mystore_provider.dart` وأعد استخدامه إن كان يلبي المطلوب. الأسماء التالية تعليمية.

### أ. أضف دالة إلى الـ service

أضف الدالة داخل `StoreApi` في `lib/services/store_api.dart`. يستعمل `apiService` عميل Dio المشترك.
الاستجابة الناجحة قد تحمل قائمة أو متجراً واحداً في `data`. اترك خطأ الطلب يصل إلى الـ provider.

```dart
Future<List<StoreModel>> getStoresForOwner(int userId) async {
  final response = await apiService.get('stores/view/user/$userId');
  if (response is! Map<String, dynamic> || response['success'] != true) {
    throw const FormatException('Invalid store response');
  }

  return switch (response['data']) {
    final List<dynamic> rows => [
      for (final row in rows) StoreModel.fromJson(row as Map<String, dynamic>),
    ],
    final Map<String, dynamic> row => [StoreModel.fromJson(row)],
    _ => throw const FormatException('Missing store data'),
  };
}
```

### ب. عرّف الحالة والـ provider

ضع المقطع التالي في `lib/providers/owner_stores_provider.dart`.
يحافظ `copyWith` على الحقول التي لم تتغير، ويبيّن `failure` هل يجوز عرض حالة القائمة الفارغة.

```dart
import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/utils/app_logger.dart';
import '../models/storemodel.dart';
import '../services/api_service.dart';
import '../services/store_api.dart';

typedef OwnerStoresInstance = ({int userId, Object instanceKey});

enum StoreLoadFailure { none, connection, response }

class OwnerStoresState {
  const OwnerStoresState({
    this.stores = const [],
    this.failure = StoreLoadFailure.none,
  });

  final List<StoreModel> stores;
  final StoreLoadFailure failure;

  OwnerStoresState copyWith({
    List<StoreModel>? stores,
    StoreLoadFailure? failure,
  }) {
    return OwnerStoresState(
      stores: stores ?? this.stores,
      failure: failure ?? this.failure,
    );
  }
}

final ownerStoresProvider = AsyncNotifierProvider.autoDispose
    .family<OwnerStoresNotifier, OwnerStoresState, OwnerStoresInstance>(
      OwnerStoresNotifier.new,
    );

class OwnerStoresNotifier extends AsyncNotifier<OwnerStoresState> {
  OwnerStoresNotifier(this.instance);

  final OwnerStoresInstance instance;

  @override
  Future<OwnerStoresState> build() async {
    AppLogger.log('OwnerStoresNotifier.build');
    const initial = OwnerStoresState();
    try {
      final api = StoreApi(apiService: ApiService());
      final stores = await api.getStoresForOwner(instance.userId);
      return initial.copyWith(stores: List.unmodifiable(stores));
    } catch (error) {
      final failure = switch (error) {
        DioException(
          type: DioExceptionType.connectionError ||
              DioExceptionType.connectionTimeout ||
              DioExceptionType.sendTimeout ||
              DioExceptionType.receiveTimeout,
        ) => StoreLoadFailure.connection,
        _ => StoreLoadFailure.response,
      };
      return initial.copyWith(failure: failure);
    }
  }
}
```

### ج. اربط الشاشة بالـ provider

في `lib/views/owner_stores_page.dart`، أنشئ `instanceKey` مرة واحدة داخل `initState`.
استخدم الـ provider نفسه للقراءة وإعادة المحاولة. افحص خطأ الاستجابة قبل فحص القائمة الفارغة.
يعرض المثال مؤشر التحميل داخل `Scaffold.body` ذي الارتفاع المحدد.

```dart
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../providers/owner_stores_provider.dart';

class OwnerStoresPage extends ConsumerStatefulWidget {
  const OwnerStoresPage({super.key, required this.userId});

  final int userId;

  @override
  ConsumerState<OwnerStoresPage> createState() => _OwnerStoresPageState();
}

class _OwnerStoresPageState extends ConsumerState<OwnerStoresPage> {
  late final Object _instanceKey;

  @override
  void initState() {
    super.initState();
    _instanceKey = Object();
  }

  @override
  Widget build(BuildContext context) {
    final provider = ownerStoresProvider((
      userId: widget.userId,
      instanceKey: _instanceKey,
    ));
    final result = ref.watch(provider);

    Widget retry(String message) => Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(message),
          TextButton(
            onPressed: () => ref.invalidate(provider),
            child: const Text('إعادة المحاولة'),
          ),
        ],
      ),
    );

    return Scaffold(
      appBar: AppBar(title: const Text('المتاجر')),
      body: result.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (_, _) => retry('تعذّر تحميل المتاجر'),
        data: (data) {
          if (data.failure == StoreLoadFailure.connection) {
            return retry('تعذّر الاتصال بالخادم');
          }
          if (data.failure == StoreLoadFailure.response) {
            return retry('تعذّر تحميل المتاجر');
          }
          if (data.stores.isEmpty) {
            return const Center(child: Text('لا توجد متاجر'));
          }
          return ListView.builder(
            itemCount: data.stores.length,
            itemBuilder: (_, index) =>
                ListTile(title: Text(data.stores[index].store_name)),
          );
        },
      ),
    );
  }
}
```

### د. اختبر الميزة

افتح القائمة من نقطة التنقل المناسبة. جرّب حساباً لديه متاجر وآخر بلا متاجر.
أوقف Laravel ثم أعد تشغيله واضغط «إعادة المحاولة». تأكد من بقاء حالة كل صفحة مستقلة عند فتح صفحتين.

## 5. الأنماط المتبعة

- **هوية الصفحة.** استخدم سجلاً بمعرّف البيانات و`Object()` ثابت من `initState`. تجنّب استخدام `BuildContext` كمفتاح؛ عمره مرتبط بالشجرة.
- **`.family`.** لكل مجموعة مفاتيح حالة منفصلة. استخدمه للصفحات التي قد تُفتح أكثر من مرة ببيانات أو فلاتر مختلفة.
- **`autoDispose`.** يتخلص Riverpod من الحالة إذا مرّ إطار كامل بعد مغادرة آخر مستمع. قد يزيل تبديل التبويب المستمع، وقد يُبقيه إذا بقيت الصفحة مركّبة؛ تحقق من طريقة بناء التبويبات قبل توقع إعادة الجلب. [مرجع Riverpod](https://riverpod.dev/docs/concepts2/auto_dispose).
- **ثلاث نتائج للطلب.** ميّز فشل الاتصال أو المهلة، وفشل HTTP أو قراءة الاستجابة، والنجاح بقائمة فارغة. اعرض التحميل قبل هذه النتائج، واعرض البيانات عند نجاح الطلب بقائمة غير فارغة.
- **التسجيل.** استخدم `AppLogger.log` في الـ provider أو الـ service. سجّل اسم العملية وحالة الطلب عند توفرها. أبقِ بيانات الحساب والتوكن ومحتوى الاستجابة الحساس خارج السجل.
- **المصادقة.** يقرأ interceptor التوكن من حالة المصادقة ويضيفه إلى الطلب. تبقى تواقيع دوال الميزات خالية من معاملات التوكن.
- **الصلاحيات.** استخدم `PermissionGate` مع `AppPermission` للإجراءات المرتبطة بالدور. تحقق من ملكية العنصر عند الحاجة؛ يتحقق Laravel من صلاحية الطلب.

## 6. أخطاء لا تعيدها

| الخطأ السابق | السبب والبديل |
| --- | --- |
| حفظ نتائج الشبكة في `setState` | يكرر حالات التحميل والخطأ ويجعل إعادة المحاولة أصعب. احفظها في Riverpod واستخدم `setState` للإدخال المحلي مثل إظهار كلمة المرور. |
| تمرير التوكن مع كل طلب | يكرر منطق المصادقة ويزيد فرص كشفه. يضيفه interceptor من مصدر واحد. |
| شاشة مستقلة لكل دور | تتباعد السلوكيات مع كل تعديل. يجمع `MainPage` الأدوار في شاشة واحدة ويختار التبويبات والصلاحيات. |
| تخزين التوكن في SharedPreferences | التوكن مفتاح الجلسة. يستخدم `authProvider` التخزين الآمن عبر خدمة التخزين. |
| تخزين كلمة المرور في SharedPreferences | تبقى قيمة حساسة على الجهاز بعد تسجيل الدخول. تعتمد استعادة الجلسة على التوكن. |
| مؤشر تحميل داخل `SingleChildScrollView` | يمرر التمرير ارتفاعاً غير محدود فينكمش `Center` ويظهر المؤشر في الأعلى. اعرضه في جسم الشاشة، واحتفظ بالتمرير للمحتوى بعد التحميل. |
| تجاهل `state.error` | قد يقرأ المستخدم خطأ الخادم على أنه قائمة فارغة. افحص الخطأ قبل البيانات، مثل فحص `failure` في المثال. |
| استعمال `BuildContext` بعد `await` | قد تكون الصفحة أُغلقت. افحص `mounted` قبل التنقل أو عرض رسالة أو تحديث حالة الواجهة. |

مثال بعد عملية غير متزامنة داخل State:

```dart
await saveChanges();
if (!mounted) return;
Navigator.of(context).pop();
```

## 7. Git workflow

- نفّذ `git status` داخل مستودع Flutter الفرعي قبل البدء، واعمل على `restructuring` وفق قواعد هذا المشروع.
- اكتب رسالة بالنمط `type(scope): description`، مثل `refactor(stores): load owner stores through Riverpod`.
- ضع كل تغيير منطقي في commit مستقل. افحص `git diff --cached` وتأكد من أن الملفات تخص المهمة قبل الحفظ.
- شغّل `dart format` على ملفات Dart المعدّلة و`flutter analyze` قبل حفظ تغييرات الشيفرة. قارن النتائج بآخر baseline موثّق.

## 8. ماذا لا تفعل

- تجنّب `Bloc` و`Cubit`. Riverpod هو نمط إدارة الحالة المعتمد.
- تجنّب طبقات `repositories` و`use cases` ونمط `Either`. استخدم طبقات المشروع الأربع.
- تجنّب `FutureBuilder` و`StreamBuilder` في الواجهة؛ اقرأ `AsyncValue` عبر provider.
- استبدل `print` و`debugPrint` في كود الميزات بـ `AppLogger`.
- خذ الألوان من `Theme.of(context)` أو إعدادات الثيم المشتركة. استخدم `.w` و`.h` و`.r` و`.sp` من ScreenUtil للمقاسات بدلاً من المقاسات الثابتة، في الصفحات التي تهيئ ScreenUtil.

## 9. الاختبار اليدوي

- [ ] شغّل Laravel وFlutter، وتأكد من تحميل البيانات.
- [ ] جرّب `admin` و`store_owner` و`viewer`، وافحص التبويبات والإجراءات لكل دور.
- [ ] أوقف Laravel وتأكد من ظهور رسالة اتصال، ثم شغّله وأعد المحاولة.
- [ ] سجّل الدخول، أغلق التطبيق بالكامل ثم افتحه للتحقق من استعادة الجلسة.
- [ ] سجّل الخروج وأعد فتح التطبيق. تحقق من العودة إلى شاشة الدخول.
- [ ] جرّب شاشة البيانات بحالة نجاح فارغة وبحالة نجاح تحتوي عناصر.

## 10. موارد

- [README.md](README.md) لإعداد المشروع وتشغيله وتاريخ التغييرات.
- [AI_RULES.md](AI_RULES.md) لقواعد الاعتماد والحالة والأمان وسير العمل.
