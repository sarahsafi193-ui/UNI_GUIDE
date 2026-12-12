# 10 — اصطلاحات الكود (Coding Conventions)

> الأساس: [Effective Dart](https://dart.dev/effective-dart) + `flutter_lints` + `riverpod_lint`. ما يلي قرارات إضافية خاصة بالمشروع.

## 1. التسمية

| العنصر | الصيغة | مثال |
|---|---|---|
| الملفات والمجلدات | `snake_case` | `live_qr_screen.dart` |
| الكلاسات، الـ Enums، الـ Typedefs | `UpperCamelCase` | `AttendanceSession` |
| المتغيرات، الدوال، قيم الـ Enum | `lowerCamelCase` | `qrExpiresAt`, `RequestStatus.underReview` |
| الثوابت | `lowerCamelCase` (وليس SCREAMING_CASE) | `const maxAttachments = 3;` |
| الخاص (Private) | بادئة `_` | `_buildHeader()` |
| Providers (مولّدة) | اسم الدالة + `Provider` تلقائياً | `myCourses` → `myCoursesProvider` |
| Notifiers | `<Feature><Purpose>Controller` | `GradeSheetController` |
| مفاتيح الترجمة | `lowerCamelCase` مع بادئة الميزة | `attendanceScanSuccessTitle` |

### لواحق إلزامية حسب الدور

| الدور | اللاحقة | مثال |
|---|---|---|
| شاشة كاملة (Route) | `Screen` | `RequestDetailsScreen` |
| مكوّن واجهة | (اسم وصفي) أو `Tile`/`Card`/`View`/`Sheet`/`Dialog` | `RequestStatusChip`, `RosterTile`, `MarkAttendanceSheet` |
| واجهة مستودع | `Repository` | `GradesRepository` |
| تطبيق مستودع | `Mock` / `Api` / `Firebase` + `Repository` | `MockGradesRepository` |
| DTO | `Dto` | `GradeEntryDto` |
| حالة استثناء | `Exception` | `BusinessRuleException` |
| حالة استخدام | `UseCase` | `CheckInWithQrUseCase` |
| قواعد/حسابات | `Calculator` / `Validator` / `Parser` | `AttendanceCalculator` |

## 2. تنظيم الملفات

- **ملف واحد = كلاس عام واحد** (مع كلاساته الخاصة الصغيرة). استثناء: الـ sealed hierarchies الصغيرة (مثل `AppException`).
- **لا ملفات Barrel** (`index.dart`) داخل الميزات؛ الاستيراد المباشر أوضح ويقلل الاعتماديات الدائرية.
- استيراد **مطلق** بصيغة `package:uni_guide/...` (وليس نسبي `../../`).
- ترتيب الاستيراد: `dart:` ← `package:flutter` ← حزم خارجية ← `package:uni_guide` (يرتبه `dart fix` تلقائياً).
- **الميزة لا تستورد من داخل `data/` أو `presentation/` لميزة أخرى**. المشاركة عبر `domain/` (الكيانات والواجهات) أو عبر `core/`. مثال: `grades` تحتاج `Course` ← تستورد `features/academics/domain/entities/course.dart`.

## 3. الـ Widgets

| القاعدة | التفصيل |
|---|---|
| تقسيم الشاشات | الشاشة تجمع، والأقسام في Widgets مستقلة. إن تجاوز `build` ~80 سطراً → قسّمه. |
| Widget كلاس وليس دالة | استخدم `class _Header extends StatelessWidget` بدل `Widget _buildHeader()` للأقسام الكبيرة (إعادة بناء أدق وأداء أفضل). الدوال مقبولة للأجزاء الصغيرة جداً. |
| `const` | في كل مكان ممكن (`prefer_const_constructors` مفعّل). |
| Riverpod في الـ Widgets | `ConsumerWidget` / `ConsumerStatefulWidget`. `ref.watch` في `build` فقط، و`ref.read` في الـ Callbacks. |
| الـ Widgets المشتركة | لا تعرف الـ Providers؛ تستقبل بيانات و Callbacks (`core/widgets/`). |
| لا منطق عمل في الـ Widgets | حساب نسبة الغياب أو المجموع ← `domain/rules`. الـ Widget يعرض فقط. |
| حالات البيانات | كل قراءة غير متزامنة تُعرض عبر `AsyncValueWidget` (تحميل/خطأ/بيانات) لتوحيد الشكل. |
| الاتجاه | `EdgeInsetsDirectional`, `AlignmentDirectional`, `PositionedDirectional`, `TextAlign.start` — **ممنوع** `left/right` (Lint مخصص أو مراجعة). |
| الأبعاد | المسافات من `AppSpacing` (`xs=4, sm=8, md=12, lg=16, xl=24, xxl=32`) والزوايا من `AppRadius` (`card=16, control=12, header=24, pill`)؛ لا أرقام سحرية. |
| الألوان والخطوط | **ممنوعة مباشرة داخل الشاشات والـ Widgets** — انظر [§7](#7-الثيم-theme). |
| المكوّنات الجاهزة | استخدم مكوّنات [نظام التصميم](13-design-system.md#5-المكوّنات) (`AppHeader`, `StatusChip`, `StatCard`, `AttendanceRing`, `EmptyState`, `Skeleton`…) بدل إعادة بنائها. |
| النصوص | من `context.l10n` فقط. |
| الوصول | `Semantics`/`tooltip` لكل `IconButton`؛ أهداف لمس ≥ 48×48. |

مثال هيكل شاشة:

```dart
class RequestDetailsScreen extends ConsumerWidget {
  const RequestDetailsScreen({super.key, required this.requestId});
  final String requestId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final request = ref.watch(requestDetailsProvider(requestId));
    return AppScaffold(
      title: context.l10n.requestDetailsTitle,
      body: AsyncValueWidget(
        value: request,
        onRetry: () => ref.invalidate(requestDetailsProvider(requestId)),
        data: (r) => ListView(
          padding: const EdgeInsetsDirectional.all(AppSpacing.lg),
          children: [
            _RequestHeader(request: r),
            const SizedBox(height: AppSpacing.xl),
            RequestTimeline(history: r.statusHistory),
            if (r.attachments.isNotEmpty) AttachmentsSection(attachments: r.attachments),
          ],
        ),
      ),
    );
  }
}
```

## 4. النماذج (Models)

- الكيانات (`domain`) و الـ DTOs (`data`) بـ `freezed`، غير قابلة للتعديل.
- **فصل DTO عن Entity**: الـ DTO يطابق JSON حرفياً؛ الـ Entity يناسب التطبيق (مثلاً `DateTime` بدل `String`، `AcademicTerm` بدل حقلين). التحويل في `extension GradeEntryDtoX on GradeEntryDto { GradeEntry toDomain() }`.
- الـ Enums في JSON بـ `@JsonEnum(fieldRename: FieldRename.none)` + `unknownEnumValue: X.unknown`.
- لا `dynamic` إلا في `payload` الخام قبل تحويله لـ `RequestPayload`.

## 5. معالجة الأخطاء

| الطبقة | المسؤولية |
|---|---|
| `data` | تلتقط `DioException` / `FormatException` / أخطاء الملفات وتحوّلها إلى `AppException` المناسب. **لا يخرج من الـ Repository أي استثناء آخر.** |
| `domain` | ترمي `BusinessRuleException` / `ValidationException` عند خرق قاعدة. |
| `presentation` | `AsyncValue.guard` في الـ Notifiers؛ العرض عبر `ErrorView` أو `SnackBar` مع رسالة مترجمة. |

قواعد:
- **لا `catch (e) {}` فارغ** أبداً. إن كان التجاهل مقصوداً، اكتب السبب في تعليق وسجّل في الـ Logger.
- الرسالة للمستخدم من `exception.localizedMessage(context)`؛ رموز `BusinessRuleException.code` تُطابق مفاتيح ARB بالتحويل `ATTENDANCE_QR_EXPIRED` → `errorAttendanceQrExpired`، مع رسالة عامة إن لم يوجد المفتاح.
- أخطاء العمليات (حفظ، إرسال) → `SnackBar` مع إمكانية إعادة المحاولة؛ أخطاء التحميل → `ErrorView` بملء المساحة.
- الأخطاء غير المتوقعة تُلتقط عالمياً (`FlutterError.onError`, `PlatformDispatcher.instance.onError`) وتُرسل لاحقاً لـ Crashlytics.
- Logging عبر `AppLogger` (غلاف لـ `dart:developer log`)؛ **ممنوع** `print`. لا تُسجّل Tokens أو كلمات مرور أو بيانات شخصية.

## 6. الترجمة (l10n — عربي/إنكليزي)

- الإعداد في `l10n.yaml`:
  ```yaml
  arb-dir: lib/l10n
  template-arb-file: app_ar.arb
  output-localization-file: app_localizations.dart
  nullable-getter: false
  ```
- **العربية هي ملف القالب** (`app_ar.arb`) واللغة الافتراضية؛ كل مفتاح جديد يُضاف للملفين معاً.
- الوصول: `context.l10n.key` (Extension على `BuildContext`).
- الجمع والمتغيرات بصيغة ICU — العربية تحتاج كل أشكال الجمع:
  ```json
  "attendanceAbsencesCount": "{count, plural, =0{لا غيابات} =1{غياب واحد} =2{غيابان} few{{count} غيابات} many{{count} غياباً} other{{count} غياب}}",
  "@attendanceAbsencesCount": { "placeholders": { "count": { "type": "int" } } }
  ```
- التواريخ والأرقام عبر `intl` (`DateFormat.yMMMd(locale)`)؛ نسب الغياب `NumberFormat.percentPattern`.
- أسماء الكيانات ثنائية اللغة في البيانات (`nameAr`/`nameEn`) تُختار عبر Extension: `course.localizedName(context)`.
- أسماء الأشخاص تبقى كما هي (عربية) في الواجهتين.
- **اختبار RTL/LTR**: كل شاشة تُفحص باللغتين قبل الدمج.

## 7. الثيم (Theme)

المرجع الكامل: [13-design-system.md](13-design-system.md). الثيم في `lib/core/theme/`، و`AppTheme.light()`/`AppTheme.dark()` تُمرَّر إلى `MaterialApp.router`. الوضع (فاتح/ليلي/النظام) يُختار من الإعدادات ويُحفظ في `shared_preferences`.

### 7.1 ممنوع استخدام الألوان أو الخطوط مباشرة داخل الشاشات

خارج `lib/core/theme/` **يُمنع**:

| ممنوع | مثال | البديل |
|---|---|---|
| قيم Hex أو ARGB | `Color(0xFF004470)`, `Color.fromARGB(...)` | `context.colors.primary` |
| ثوابت `Colors` | `Colors.red`, `Colors.white`, `Colors.grey[600]` | `context.colors.error`, `context.colors.onPrimary`, `context.colors.onSurfaceVariant` |
| استيراد `AppColors` | `AppColors.accent` | `context.brand.accent` (لأن القيمة تختلف بين الفاتح والليلي) |
| تعديل الشفافية لإنتاج لون جديد | `primary.withValues(alpha: .5)` لنص | Token مخصص في الثيم (المسموح: الحالات المعرّفة مثل `brand.watermarkOpacity`) |
| خطوط مباشرة | `GoogleFonts.cairo()`, `fontFamily: 'Cairo'` | `context.text.titleMedium` |
| إنشاء `TextStyle(...)` جديد | `TextStyle(fontSize: 15, fontWeight: ...)` | نمط من `TextTheme`؛ ويُسمح بـ `copyWith` **للون من الثيم أو للوزن فقط**، وليس للحجم أو العائلة |
| اختيار لون حالة يدوياً | `isApproved ? green : red` | `StatusChip.fromRequest(status)` أو `context.status.fg(StatusToneMapper.ofRequest(status))` |
| أحجام أو زوايا رقمية | `BorderRadius.circular(10)`, `EdgeInsets.all(14)` | `AppRadius.*` و`AppSpacing.*` |

**المسموح فقط:** `Colors.transparent`، والألوان داخل `lib/core/theme/`، والصور والشعارات عبر `AppAssets` مع الالتزام بقواعد [13 §2.2](13-design-system.md#22-قواعد-الاستخدام).

```dart
// ❌ ممنوع
Text('مقبول', style: TextStyle(color: Color(0xFF1E7B45), fontFamily: 'IBM Plex Sans Arabic', fontSize: 12));

// ✅ صحيح
StatusChip.fromRequest(RequestStatus.approved);
Text(context.l10n.requestsTitle, style: context.text.titleLarge);
Text(course.code, style: context.text.bodySmall?.copyWith(color: context.colors.onSurfaceVariant));
```

### 7.2 الفرض الآلي (CI)

فحص في الـ CI (وكـ `pre-commit` اختياري) يفشل إن وُجد أي نمط ممنوع خارج مجلد الثيم:

```bash
# tool/check_theme_usage.sh
violations=$(grep -rnP "Color\(0x|Color\.from(ARGB|RGBO)|Colors\.(?!transparent)|GoogleFonts\.|fontFamily:|[^.]TextStyle\(|AppColors\." lib \
  --include=*.dart \
  | grep -vE "^lib/core/theme/|\.g\.dart:|\.freezed\.dart:")
if [ -n "$violations" ]; then
  echo "❌ استخدام مباشر للألوان/الخطوط خارج lib/core/theme:"; echo "$violations"; exit 1
fi
```

لاحقاً يمكن تحويله إلى قاعدة `custom_lint` تظهر في المحرر مباشرة.

### 7.3 قواعد إضافية
- **Material 3** (`useMaterial3: true`) مع `ColorScheme.fromSeed(#004470)` ثم تثبيت `primary` وباقي أدوار الهوية بـ `copyWith`.
- كل حالة تُعرض بلون **و** أيقونة **و** نص، والربط في `status_tone_mapper.dart` فقط.
- أي تركيبة نص/خلفية جديدة تُقاس (WCAG AA ≥ 4.5) وتُضاف إلى `test/core/theme/contrast_test.dart`؛ والتركيبات الممنوعة في [13 §1.5](13-design-system.md#15-مصفوفة-التباين-wcag-21).
- الخطوط Cairo وIBM Plex Sans Arabic مضمّنة في `assets/google_fonts/` مع `GoogleFonts.config.allowRuntimeFetching = false`.
- الشعار لا يُعدّل ولا يُعكس في RTL.

## 8. Riverpod

> **قرار مُتخذ (DEC-01):** إدارة الحالة بـ **Riverpod 3 + `riverpod_generator`** حصراً. لا Bloc ولا Provider ولا GetX في المشروع.

- Code generation (`@riverpod` / `@Riverpod(keepAlive: true)`) **إلزامي** لكل Provider؛ الملف يحتوي `part 'x.g.dart';` ويُولَّد بـ `dart run build_runner watch -d`.
- **ممنوع**: `StateProvider`, `StateNotifierProvider`, `ChangeNotifierProvider`, وإنشاء `Provider(...)` يدوياً. الاستثناء الوحيد: Overrides في الاختبارات و`main.dart`.
- التسمية: الدالة/الكلاس بدون لاحقة `Provider` (`myCourses`, `GradeSheetController`) والمولّد يضيفها (`myCoursesProvider`).
- Family = بارامترات الدالة؛ البارامترات أنواع بسيطة أو `freezed` (لمقارنة المساواة).
- الـ Notifiers (`class X extends _$X`) لكل شاشة فيها أوامر كتابة؛ القراءة فقط = Provider دالة.
- `keepAlive: true` فقط للخدمات والـ Repositories والجلسة؛ البيانات `autoDispose` افتراضياً.
- بعد أي عملية كتابة: `ref.invalidate` للـ Providers المتأثرة (مثلاً بعد `checkIn`: `myAttendanceProvider`, `studentHomeSummaryProvider`).
- لا Providers عامة تحمل حالة واجهة مؤقتة (مثل نص حقل)؛ تلك في `State` المحلي للـ Widget.

## 9. الاختبارات

| النوع | ماذا | أين |
|---|---|---|
| Unit | `AttendanceCalculator`, `GradeCalculator`, `GradesImportParser`, `request_transitions`, `practical_approval_transitions`, قواعد الأهلية (`MakeupSessionRule`, `PracticalRetakeRule`)، `section_access`، Mock Repositories | `test/features/**/domain`, `test/features/**/data` |
| Widget | Login، Scan result، Grade sheet، Request form (بما فيها RTL) | `test/features/**/presentation` |
| Golden (اختياري) | بطاقات الحالة باللغتين والوضعين | `test/goldens` |
| Integration | تدفق: دخول طالب ← تقديم طلب ← محاكاة قبول ← إشعار | `integration_test/` |

- تسمية: `should <expected> when <condition>`.
- الوقت عبر `clock` + `withClock(Clock.fixed(...))` لاختبار انتهاء QR.
- Mocks بـ `mocktail`.

## 10. Git والمراجعة

- الفروع: `feature/<area>-<short-name>`, `fix/…`, `docs/…`.
- الرسائل: [Conventional Commits](https://www.conventionalcommits.org/) — `feat(attendance): add QR extend button`.
- قبل الدمج: `dart format .` + `flutter analyze` (بدون تحذيرات) + `flutter test`.
- الملفات المولّدة (`*.g.dart`, `*.freezed.dart`) **تُرفع** للمستودع (أسهل للمراجعة والـ CI) — أو تُستبعد إن فضّل الفريق (Q-15).
