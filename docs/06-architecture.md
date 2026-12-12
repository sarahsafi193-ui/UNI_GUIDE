# 06 — المعمارية (Architecture)

## 1. الخلاصة

| القرار | الاختيار |
|---|---|
| تنظيم الكود | **Feature-first** مع طبقات Clean داخل كل ميزة (`domain` / `data` / `presentation`) |
| إدارة الحالة | **Riverpod 3** مع `riverpod_generator` — ✅ قرار مُتخذ (DEC-01) |
| التنقل | **go_router** مع `redirect` حسب الجلسة والدور (طالب / دكتور / معيد)، و`StatefulShellRoute` للـ Bottom Navigation |
| مصدر البيانات | واجهة `Repository` مجردة لكل ميزة + تطبيقان: `Mock*Repository` و`Api*Repository` |
| النماذج | `freezed` + `json_serializable` |
| الشبكة | `dio` مع Interceptors (Auth, Refresh, Logging, Error mapping) |
| التخزين المحلي | `flutter_secure_storage` (Tokens)، `shared_preferences` (إعدادات)، و`drift` (Cache للعمل بدون إنترنت — المرحلة 2) |
| الترجمة | `flutter_localizations` + `gen-l10n` (ARB) |
| التصميم | Material 3 بهوية كلية الهندسة الكهربائية والإلكترونية — [13-design-system.md](13-design-system.md) |

> أرقام الإصدارات تُحدَّد عند بدء التنفيذ (أحدث إصدار مستقر متوافق مع Dart `^3.8.1`).

## 2. لماذا Feature-first + Clean layers؟

- **Feature-first**: الميزات ستزيد (برنامج دوام، إعلانات، إدارة…). كل ميزة مجلد مستقل يمكن العمل عليه أو حذفه دون لمس البقية.
- **طبقات Clean خفيفة داخل الميزة**: تفصل منطق العمل (حساب نسبة الغياب، انتقالات حالة الطلب، التحقق من العلامات) عن الواجهة وعن مصدر البيانات، فيمكن اختباره بسهولة وتبديل Mock ↔ API.
- **بدون Use Case لكل عملية بشكل إلزامي**: نضيف `UseCase` فقط عندما يوجد منطق يجمع أكثر من Repository أو قواعد عمل (مثل `CheckInWithQrUseCase`، `ImportGradesUseCase`). العمليات البسيطة تستدعي الـ Repository مباشرة من الـ Notifier. هذا يتجنب طبقة شكلية تضاعف عدد الملفات.

```mermaid
flowchart TB
    subgraph presentation["presentation (Flutter)"]
        W[Screens & Widgets] --> N[Riverpod Notifiers / Providers]
    end
    subgraph domain["domain (Dart خالص)"]
        E[Entities - freezed]
        R[Repository interfaces]
        U[UseCases & Business rules]
    end
    subgraph data["data"]
        M[Mock*Repository] --> DB[(MockDatabase<br/>assets/mock_data/*.json)]
        A[Api*Repository] --> D[Dio ApiClient] --> S[(REST API)]
        A -.-> F[(Firebase - بديل)]
        DTO[DTOs + Mappers]
    end
    N --> U
    N --> R
    U --> R
    M -.implements.-> R
    A -.implements.-> R
    M --> DTO
    A --> DTO
    DTO --> E
```

**قاعدة الاعتماد:** `presentation → domain ← data`. طبقة `domain` لا تستورد Flutter ولا Dio ولا أي حزمة بنية تحتية.

## 3. إدارة الحالة: لماذا Riverpod وليس Bloc؟

| المعيار | Riverpod | Bloc |
|---|---|---|
| حقن التبعيات وتبديل Mock/API | **مدمج**: `ProviderScope(overrides: [...])` | يحتاج `get_it` أو `RepositoryProvider` إضافي |
| كمية الكود | أقل (Notifier + Provider) | Event + State + Bloc لكل ميزة |
| الحالات غير المتزامنة | `AsyncValue` (loading/data/error) جاهز | تُكتب يدوياً لكل Bloc |
| البيانات المشتقة (نسبة الغياب من الجلسات + السجلات) | `ref.watch` بين الـ Providers بسهولة | يحتاج دمج Streams بين Blocs |
| Streams لحظية (عدد الحاضرين) | `StreamProvider` | `emit.forEach` |
| الاختبار | `ProviderContainer` مع Overrides | `bloc_test` ممتاز |
| مناسب لفريق صغير/طالب | ✅ منحنى تعلّم أقصر | أكثر صرامة، مفيد لفرق كبيرة |

**القرار (مُعتمد — DEC-01): Riverpod 3 مع `riverpod_generator`** — لأن التطبيق يعتمد بكثافة على تبديل مصادر البيانات (Mock ↔ API)، وعلى بيانات مشتقة من عدة مصادر، والفريق صغير.

قواعد ملزمة تبعاً لهذا القرار:
- كل Provider يُكتب بالـ Annotations (`@riverpod` / `@Riverpod(keepAlive: true)`) ويُولَّد بـ `build_runner`؛ **لا** `StateProvider` ولا `StateNotifierProvider` ولا `ChangeNotifierProvider` (أنماط قديمة).
- `riverpod_lint` مفعّل في `analysis_options.yaml`.
- الملفات المولّدة (`*.g.dart`, `*.freezed.dart`) تُرفع مع الكود حتى يعمل المشروع دون تشغيل المولّد أولاً (أو تُستثنى — يُحدد عند إعداد المستودع).

### أنماط Riverpod المعتمدة

| الحاجة | النمط |
|---|---|
| خدمة/Repository | `@Riverpod(keepAlive: true) AttendanceRepository attendanceRepository(Ref ref)` |
| قراءة بيانات | `@riverpod Future<List<Course>> myCourses(Ref ref)` |
| بيانات ببارامتر | `@riverpod Future<CourseAttendanceStats> courseAttendanceStats(Ref ref, String courseId)` (Family) |
| حالة قابلة للتعديل + أوامر | `@riverpod class GradeSheetController extends _$GradeSheetController` (AsyncNotifier) |
| بيانات لحظية | `@riverpod Stream<AttendanceSession> liveSession(Ref ref, String sessionId)` |
| الجلسة الحالية | `@Riverpod(keepAlive: true) class AuthController` → `AsyncValue<AuthSession?>` |

الحالات تُعرض في الواجهة عبر `AsyncValueWidget` موحّد (تحميل/خطأ مع إعادة محاولة/بيانات).

## 4. التنقل (Routing)

- **go_router** مع مسارات مسمّاة (`AppRoutes.studentHome`).
- `redirect` عام:
  1. حالة المصادقة قيد التحميل → `/splash`.
  2. غير مسجّل → `/login` (ما عدا `/login`).
  3. مسجّل ويحاول `/login` أو `/splash` → الرئيسية الخاصة بدوره.
  4. مسجّل ويحاول مساراً لدور آخر (بادئة `/student` أو `/doctor` أو `/ta`) → الرئيسية الخاصة بدوره.
- `refreshListenable` مرتبط بـ `AuthController` لإعادة التقييم عند الدخول/الخروج.
- `StatefulShellRoute.indexedStack` لكل دور (يحافظ على حالة كل تبويب).
- Deep links من الإشعارات: `/student/requests/:requestId`، `/student/grades`، `/doctor/sessions/:sessionId`، `/doctor/courses/:courseId/sections/:sectionId/practical-review`، `/ta/sections/:sectionId/grades`.
- **وضع "الدكتور كمعيد" (MVP)**: لا يوجد دور منفصل؛ الدكتور يفتح جلسات العملي ويُدخل علامات العملي للفئات التي `teachingAssistantId` فيها `null` من داخل شاشات `/doctor` نفسها.
- إضافة دور Admin = إضافة فرع `/admin` جديد + قاعدة في `redirect`.

تفاصيل الشاشات والمسارات في [07-screens-and-navigation.md](07-screens-and-navigation.md).

## 5. طبقة الـ Repository

### 5.1 الواجهات (domain)

```dart
abstract interface class AuthRepository {
  Future<AuthSession> login({required UserRole role, required String loginId, required String password});
  Future<AuthSession?> restoreSession();
  Future<void> logout();
}

abstract interface class AcademicRepository {
  Future<Student> getMyStudentProfile();
  Future<Doctor> getMyDoctorProfile();
  Future<List<Department>> getDepartments();
  Future<List<CourseEnrollment>> getMyEnrollments({AcademicTerm? term});   // طالب
  Future<List<Course>> getMyTaughtCourses({AcademicTerm? term});           // دكتور
  Future<List<Student>> getCourseStudents(String courseId, AcademicTerm term);
  Future<AcademicTerm> getCurrentTerm();
}

abstract interface class SectionsRepository {                       // الفئات العملية
  Future<TeachingAssistant> getMyTaProfile();                        // معيد
  Future<List<PracticalSection>> getMySections({AcademicTerm? term}); // معيد: فئاته؛ دكتور: فئاته بلا معيد
  Future<List<PracticalSection>> getCourseSections(String courseId, AcademicTerm term);
  Future<PracticalSection> getSection(String sectionId);
  Future<List<Student>> getSectionStudents(String sectionId);
  Future<SectionTransfer> transferStudent({required String enrollmentId, required String toSectionId,
      required String reason, required String expectedFromSectionId});   // دكتور المادة (MVP) / إدارة
  Future<List<SectionTransfer>> getCourseTransfers(String courseId, AcademicTerm term);
  Future<List<SectionTransfer>> getMyTransfers();                      // طالب
}

abstract interface class ConfigRepository {
  Future<AppConfig> getConfig();                                       // يشمل allowedSessionTypesByRole وإعدادات النقل
  Future<TermGradingDeadline> getGradingDeadline(AcademicTerm term);   // MVP: من AppConfig؛ لاحقاً تحدده الإدارة
}

abstract interface class RequestsRepository {
  Future<List<RequestType>> getRequestTypes();
  Future<List<StudentRequest>> getMyRequests({RequestStatus? status});
  Future<StudentRequest> getRequest(String id);
  Future<List<MakeupEligibleSession>> getMakeupEligibleSessions();          // جلسات عملي غاب عنها ضمن المهلة
  Future<List<RetakeEligibleEnrollment>> getPracticalRetakeEligibleEnrollments();
  Future<StudentRequest> submitRequest(NewRequest draft);          // يرفع المرفقات ثم ينشئ الطلب
  Future<StudentRequest> cancelRequest(String id);
  Stream<StudentRequest> watchRequest(String id);
  // للإدارة (ومحاكاة الإدارة في Mock)
  Future<StudentRequest> changeStatus(String id, RequestStatus to, {String? note});
}

abstract interface class AttendanceRepository {
  Future<AttendanceSession> openSession(OpenSessionInput input);
  Future<AttendanceSession> extendQr(String sessionId, Duration by);
  Future<AttendanceSession> regenerateQr(String sessionId);
  Future<SessionSummary> closeSession(String sessionId);
  Future<AttendanceSession?> getOpenSession(String courseId);
  Future<List<AttendanceSession>> getSectionSessions(String sectionId);   // جلسات عملي الفئة
  Stream<LiveSessionState> watchSession(String sessionId);          // الرمز + عدد الحاضرين
  Future<CheckInResult> checkIn(QrPayload payload);                 // طالب
  Future<AttendanceRecord> setStudentAttendance(String sessionId, String studentId, AttendanceStatus status, {String? note});
  Future<List<AttendanceSession>> getCourseSessions(String courseId, AcademicTerm term);
  Future<List<SessionRosterEntry>> getSessionRoster(String sessionId);
  Future<List<AttendanceRecord>> getMyAttendance({String? courseId});
}

abstract interface class GradesRepository {
  Future<GradeSheet> getGradeSheet(String courseId, AcademicTerm term);  // دكتور
  Future<GradeSheet> saveDraft(String courseId, AcademicTerm term, List<GradeInput> changes);
  Future<GradeSheet> publish(String courseId, AcademicTerm term, {List<String>? entryIds}); // يستثني العملي غير المعتمد
  Future<List<GradeEntry>> getMyPublishedGrades();                       // طالب
  // علامات العملي للفئة
  Future<SectionGradeSheet> getSectionGrades(String sectionId);           // معيد / دكتور
  Future<SectionGradeSheet> savePracticalDraft(String sectionId, List<PracticalGradeInput> changes); // معيد
  Future<int> submitPracticalForApproval(String sectionId, {List<String>? entryIds});            // معيد
  Future<int> approvePractical(String sectionId, List<String> entryIds);                          // دكتور
  Future<int> returnPractical(String sectionId, List<String> entryIds, String note);              // دكتور
}

abstract interface class NotificationsRepository {
  Stream<List<AppNotification>> watchMyNotifications();
  Future<void> markAsRead(String id);
  Future<void> markAllAsRead();
}
```

> **تحليل ملف الاستيراد (CSV/XLSX)** يتم على الجهاز (`GradesImportParser` في `domain`/`data` محلي)، ثم يُرسل الناتج عبر `saveDraft`. هذا يجعل المعاينة تعمل بنفس الطريقة في Mock وAPI. (يمكن لاحقاً نقله للخادم — انظر عقد API).

### 5.2 التطبيق الوهمي (Mock)

```mermaid
flowchart LR
    A[assets/mock_data/*.json] -->|rootBundle عند أول تشغيل| B[MockDatabase<br/>in-memory tables]
    B <-->|حفظ التعديلات| C[(mock_state.json<br/>في مجلد التطبيق)]
    B --> D[MockAuthRepository]
    B --> E[MockRequestsRepository]
    B --> F[MockAttendanceRepository]
    B --> G[MockGradesRepository]
    B --> S[MockSectionsRepository]
    H[MockLatency<br/>300–800ms + فشل عشوائي اختياري] --> D & E & F & G & S
    I[Clock - قابل للتزييف] --> F
    I --> RS[DeadlineReminderService<br/>تذكيرات موعد الاعتماد]
    RS --> B
```

- `MockDatabase`: يحمّل ملفات JSON إلى جداول في الذاكرة (`Map<String, Map<String, dynamic>>`)، ويحفظ التعديلات في ملف محلي حتى تبقى بعد إعادة التشغيل. زر "إعادة ضبط" يعيد التحميل من الـ assets.
- كل Mock Repository **يطبّق نفس قواعد العمل وقيود الصلاحيات** التي سيطبقها الخادم (التحقق من التسجيل، منع التكرار، انتهاء الرمز…) ويرمي نفس الاستثناءات. الهدف: الواجهة لا تعرف الفرق.
- يستخدم **نفس الـ DTOs** التي يستخدمها `Api*Repository` (ملفات JSON بنفس شكل الـ API).
- `MockLatency` يضيف تأخيراً واقعياً لإظهار حالات التحميل، ويمكن تفعيل فشل عشوائي لاختبار حالات الخطأ.
- **محاكاة الأحداث**: تغيير حالة طلب من "محاكاة الإدارة" يمر عبر `MockEventBus` فيُصدر `watchRequest` ويُنشئ `Notification` ويُطلق Local Notification — تماماً كما سيحدث مع FCM.
- `Clock` (من حزمة `clock`) يسمح بتزييف الوقت لتجربة انتهاء صلاحية QR، وتذكيرات موعد الاعتماد وحالة "متأخرة".
- `DeadlineReminderService`: عند فتح التطبيق وعند تغيير الوقت المحاكى، يُنشئ تذكيرات الموعد الفائتة غير المرسلة (بديل المهمة المجدولة في الخادم) — [grades.md §11](08-features/grades.md#11-موعد-الاعتماد-والتذكيرات).
- **النقل بين الفئات** في `MockSectionsRepository` يعدّل الجداول الثلاثة (`section_transfers`, `enrollments`, `grades`) معاً أو لا شيء، ولا يلمس `attendance_records`.

### 5.3 التطبيق الحقيقي (API)

- `ApiClient` (Dio) مع:
  - `AuthInterceptor`: يضيف `Authorization: Bearer`.
  - `RefreshInterceptor`: عند `401` يجدد الـ Token مرة واحدة ويعيد الطلب، وإن فشل → `logout`.
  - `ErrorInterceptor`: يحوّل `DioException` واستجابة الخطأ الموحّدة إلى `AppException`.
- المرفقات: `multipart/form-data` إلى `/attachments` ثم إرسال المعرّفات مع الطلب.
- اللحظي (عدد الحاضرين، حالة الطلب): Polling كل 5 ثوانٍ في البداية، وقابل للاستبدال بـ WebSocket/SSE دون تغيير الواجهة (لأن الواجهة تستهلك `Stream`).
- **Firebase كبديل**: يُكتب `Firebase*Repository` يطبّق نفس الواجهات (Firestore + Storage + Cloud Functions للتحقق من QR والنشر). الاختيار سؤال مفتوح Q-10.

### 5.4 الاختيار بين التطبيقين

```dart
// core/config/env.dart
enum DataSource { mock, api }
const dataSource = DataSource.values.byName(String.fromEnvironment('DATA_SOURCE', defaultValue: 'mock'));

// features/attendance/data/attendance_repository_provider.dart
@Riverpod(keepAlive: true)
AttendanceRepository attendanceRepository(Ref ref) => switch (ref.watch(envProvider).dataSource) {
  DataSource.mock => MockAttendanceRepository(ref.watch(mockDatabaseProvider), ref.watch(clockProvider)),
  DataSource.api  => ApiAttendanceRepository(ref.watch(apiClientProvider)),
};
```

الاختبارات تستخدم `ProviderScope(overrides: [attendanceRepositoryProvider.overrideWithValue(FakeAttendanceRepository())])`.

## 6. معالجة الأخطاء

```dart
sealed class AppException implements Exception {
  const AppException();
}
final class NetworkException extends AppException {}                 // لا اتصال / Timeout
final class UnauthorizedException extends AppException {}            // 401 بعد فشل التجديد
final class ForbiddenException extends AppException {}               // 403
final class NotFoundException extends AppException {}
final class ValidationException extends AppException {               // 422
  const ValidationException(this.fieldErrors);
  final Map<String, String> fieldErrors;                              // field → errorCode
}
final class BusinessRuleException extends AppException {             // 409 وما شابه
  const BusinessRuleException(this.code);
  final String code;                                                  // مثل: ATTENDANCE_ALREADY_CHECKED_IN
}
final class ServerException extends AppException {}
final class UnknownException extends AppException {}
```

- الـ Repositories ترمي `AppException` فقط (لا `DioException` ولا `FormatException`).
- الـ Notifiers تلتقطها عبر `AsyncValue.guard`.
- الواجهة تحوّلها لرسالة مترجمة عبر `exception.localizedMessage(context)` (Extension)، و`BusinessRuleException.code` يُطابق مفتاح ترجمة.
- رموز الأخطاء الموحدة في [09-api-contract.md](09-api-contract.md#رموز-الأخطاء).

## 7. هيكل المجلدات الكامل لـ `lib/`

```text
lib/
├── main.dart                               # bootstrap: ProviderScope + App
├── app/
│   ├── app.dart                            # MaterialApp.router، اللغة، الثيم
│   ├── bootstrap.dart                      # تهيئة الخدمات، معالجة الأخطاء العامة
│   ├── router/
│   │   ├── app_router.dart                 # GoRouter + redirect
│   │   ├── app_routes.dart                 # أسماء ومسارات ثابتة
│   │   ├── student_shell.dart              # Bottom nav للطالب
│   │   ├── doctor_shell.dart               # Bottom nav للدكتور
│   │   └── ta_shell.dart                   # Bottom nav للمعيد
├── core/
│   ├── theme/                              # نظام التصميم — التفاصيل في docs/13-design-system.md
│   │   ├── app_colors.dart                 # القيم الخام Hex (الملف الوحيد الذي يحتوي Color(0x…))
│   │   ├── app_color_schemes.dart          # light / dark ColorScheme
│   │   ├── app_brand_colors.dart           # ThemeExtension: header, accent, link…
│   │   ├── app_status_colors.dart          # ThemeExtension + StatusTone
│   │   ├── status_tone_mapper.dart         # الحالات → StatusTone + أيقونة
│   │   ├── app_typography.dart             # Cairo + IBM Plex Sans Arabic
│   │   ├── app_spacing.dart
│   │   ├── app_radius.dart
│   │   ├── app_shadows.dart
│   │   ├── app_component_themes.dart
│   │   ├── app_theme.dart                  # AppTheme.light() / dark()
│   │   └── theme_context_ext.dart          # context.colors / text / status / brand
│   ├── constants/
│   │   └── app_assets.dart                 # مسارات الشعار والصور
│   ├── config/
│   │   ├── env.dart                        # DATA_SOURCE, API_BASE_URL
│   │   ├── app_config.dart                 # maxAbsenceRatio، حدود المرفقات…
│   │   ├── request_type_settings.dart      # إعدادات كل نوع طلب (المهلة، نافذة التقديم…)
│   │   └── config_repository.dart          # AppConfig + TermGradingDeadline
│   ├── auth/
│   │   ├── permissions.dart                # Permission enum + rolePermissions
│   │   └── permission_guard.dart           # Widget/Provider: canProvider
│   ├── error/
│   │   ├── app_exception.dart
│   │   └── error_messages.dart             # AppException → نص مترجم
│   ├── network/
│   │   ├── api_client.dart
│   │   ├── interceptors/                   # auth, refresh, error, logging
│   │   └── api_response.dart               # Paginated<T>, ApiError
│   ├── storage/
│   │   ├── secure_storage.dart
│   │   ├── preferences.dart
│   │   └── cache/                          # drift DB (المرحلة 2)
│   ├── mock/
│   │   ├── mock_database.dart
│   │   ├── mock_latency.dart
│   │   └── mock_event_bus.dart
│   ├── services/
│   │   ├── clock_provider.dart
│   │   ├── deadline_reminder_service.dart  # تذكيرات موعد الاعتماد (Mock؛ الخادم لاحقاً)
│   │   ├── local_notifications_service.dart
│   │   ├── file_picker_service.dart        # كاميرا/معرض/ملفات + ضغط الصور
│   │   └── connectivity_service.dart
│   ├── domain/
│   │   ├── academic_term.dart
│   │   └── enums.dart                      # UserRole وغيرها مما يُشارك بين الميزات
│   ├── utils/
│   │   ├── date_formatters.dart
│   │   ├── validators.dart
│   │   └── extensions/                     # context، string، datetime
│   └── widgets/                            # Widgets عامة قابلة لإعادة الاستخدام
│       ├── async_value_widget.dart
│       ├── app_scaffold.dart
│       ├── app_header.dart                 # الهيدر الأزرق بزوايا سفلية دائرية
│       ├── stat_card.dart
│       ├── status_chip.dart
│       ├── attendance_ring.dart
│       ├── status_timeline.dart
│       ├── empty_state.dart
│       ├── error_view.dart
│       ├── skeleton.dart
│       ├── faculty_logo.dart               # FacultyLogo.round / FacultyMark
│       ├── loading_button.dart
│       ├── section_header.dart
│       └── offline_banner.dart
├── l10n/
│   ├── app_ar.arb                          # المرجع (Template)
│   └── app_en.arb
└── features/
    ├── auth/
    │   ├── domain/
    │   │   ├── app_user.dart
    │   │   ├── auth_session.dart
    │   │   └── auth_repository.dart
    │   ├── data/
    │   │   ├── dtos/login_response_dto.dart
    │   │   ├── mock_auth_repository.dart
    │   │   ├── api_auth_repository.dart
    │   │   └── auth_repository_provider.dart
    │   └── presentation/
    │       ├── controllers/auth_controller.dart
    │       ├── screens/splash_screen.dart
    │       ├── screens/login_screen.dart
    │       └── widgets/role_selector.dart
    ├── academics/                          # الطلاب، الدكاترة، المواد، التسجيل (مشترك)
    │   ├── domain/
    │   │   ├── entities/ (student.dart, doctor.dart, teaching_assistant.dart, course.dart,
    │   │   │              department.dart, enrollment.dart)
    │   │   └── academic_repository.dart
    │   ├── data/ (dtos/, mock_academic_repository.dart, api_academic_repository.dart, provider)
    │   └── presentation/
    │       ├── providers/                  # myCourses, courseStudents, currentTerm…
    │       ├── screens/student_courses_screen.dart
    │       ├── screens/doctor_courses_screen.dart
    │       ├── screens/course_details_screen.dart
    │       └── widgets/course_card.dart
    ├── sections/                           # الفئات العملية ودور المعيد
    │   ├── domain/
    │   │   ├── entities/ (practical_section.dart, section_schedule.dart, section_transfer.dart)
    │   │   ├── rules/section_access.dart            # من يُدرّس الفئة (معيد أو الدكتور كبديل)
    │   │   ├── rules/section_transfer_rules.dart    # BR-S1..S9 (نفس المادة، السعة، الصلاحية)
    │   │   └── sections_repository.dart
    │   ├── data/ (dtos/, mock_sections_repository.dart, api_sections_repository.dart, provider)
    │   └── presentation/
    │       ├── providers/ (my_sections.dart, section_students.dart, course_transfers.dart)
    │       ├── controllers/section_transfer_controller.dart
    │       ├── screens/ (ta_sections_screen.dart, section_details_screen.dart,
    │       │             section_student_attendance_screen.dart, section_transfers_screen.dart)
    │       └── widgets/ (section_card.dart, section_badge.dart, transfer_student_sheet.dart)
    ├── requests/
    │   ├── domain/
    │   │   ├── entities/ (student_request.dart, request_status.dart, request_type.dart,
    │   │   │              request_payload.dart, attachment.dart, status_change.dart)
    │   │   ├── rules/request_transitions.dart       # الانتقالات المسموحة
    │   │   ├── rules/eligibility/ (eligibility_rule.dart, makeup_session_rule.dart,
    │   │   │                       practical_retake_rule.dart)   # شروط كل نوع من الإعدادات
    │   │   ├── request_type_registry.dart           # نوع → (payload codec, form, rule)
    │   │   ├── usecases/submit_request_usecase.dart
    │   │   └── requests_repository.dart
    │   ├── data/ (dtos/, mock_requests_repository.dart, api_requests_repository.dart, provider)
    │   └── presentation/
    │       ├── controllers/ (my_requests_controller.dart, new_request_controller.dart)
    │       ├── screens/ (requests_list_screen.dart, request_type_picker_screen.dart,
    │       │             new_request_screen.dart, request_details_screen.dart,
    │       │             mock_admin_requests_screen.dart)
    │       └── widgets/
    │           ├── request_status_chip.dart
    │           ├── request_timeline.dart
    │           ├── attachment_picker.dart
    │           └── forms/ (makeup_session_form.dart, practical_retake_form.dart)  # نموذج لكل نوع طلب
    ├── attendance/
    │   ├── domain/
    │   │   ├── entities/ (attendance_session.dart, attendance_record.dart, qr_payload.dart,
    │   │   │              check_in_result.dart, attendance_stats.dart)
    │   │   ├── rules/attendance_calculator.dart     # نسب الغياب والتجاوز (على السجلات الموجودة — يدعم النقل)
    │   │   ├── rules/session_policy.dart            # الأنواع المسموحة لكل دور (allowedSessionTypesByRole)
    │   │   ├── usecases/check_in_with_qr_usecase.dart
    │   │   └── attendance_repository.dart
    │   ├── data/ (dtos/, qr_codec.dart, mock_attendance_repository.dart, api_attendance_repository.dart, provider)
    │   └── presentation/
    │       ├── controllers/ (open_session_controller.dart, live_session_controller.dart,
    │       │                 scan_controller.dart, session_roster_controller.dart)
    │       ├── screens/
    │       │   ├── staff/                       # مشتركة بين الدكتور والمعيد (النطاق حسب الصلاحية)
    │       │   │   (open_session_screen.dart, live_qr_screen.dart, session_details_screen.dart,
    │       │   │            course_attendance_stats_screen.dart, student_attendance_detail_screen.dart)
    │       │   └── student/ (scan_qr_screen.dart, check_in_result_screen.dart,
    │       │                 my_attendance_screen.dart, course_attendance_history_screen.dart)
    │       └── widgets/ (qr_display.dart, countdown_timer.dart, absence_progress_bar.dart, roster_tile.dart)
    ├── grades/
    │   ├── domain/
    │   │   ├── entities/ (grade_entry.dart, grade_sheet.dart, grade_input.dart, term_grades.dart,
    │   │   │              section_grade_sheet.dart, practical_approval_status.dart,
    │   │   │              term_grading_deadline.dart)
    │   │   ├── rules/ (grade_calculator.dart, grade_validator.dart, gpa_calculator.dart,
    │   │   │           practical_approval_transitions.dart, publish_eligibility.dart,
    │   │   │           grading_deadline_policy.dart)   # isComplete / isOverdue / من يُذكَّر
    │   │   ├── import/ (grades_import_parser.dart, import_preview.dart)
    │   │   └── grades_repository.dart
    │   ├── data/ (dtos/, csv_reader.dart, xlsx_reader.dart, mock_grades_repository.dart, api_grades_repository.dart, provider)
    │   └── presentation/
    │       ├── controllers/ (grade_sheet_controller.dart, grades_import_controller.dart, my_grades_controller.dart,
    │       │                 section_grades_controller.dart, practical_review_controller.dart)
    │       ├── screens/ (grade_sheet_screen.dart, grades_import_screen.dart, my_grades_screen.dart,
    │       │             section_grades_screen.dart, practical_review_screen.dart)
    │       └── widgets/ (grade_row_editor.dart, import_error_list.dart, term_grades_card.dart)
    ├── notifications/
    │   ├── domain/ (app_notification.dart, notifications_repository.dart)
    │   ├── data/ (mock_notifications_repository.dart, api_notifications_repository.dart, provider)
    │   └── presentation/ (notifications_screen.dart, unread_badge.dart, notification_router.dart)
    ├── home/
    │   └── presentation/ (student_home_screen.dart, doctor_home_screen.dart, ta_home_screen.dart, widgets/ dashboard cards)
    └── profile/
        └── presentation/ (profile_screen.dart, settings_screen.dart, debug_tools_screen.dart)
```

`test/` يعكس نفس الهيكل: `test/features/attendance/domain/attendance_calculator_test.dart` …

## 8. الحزم المقترحة

| الغرض | الحزمة |
|---|---|
| الحالة | `flutter_riverpod`, `riverpod_annotation`, `riverpod_generator` (dev), `riverpod_lint` (dev) |
| التنقل | `go_router` |
| النماذج | `freezed`, `freezed_annotation`, `json_annotation`, `json_serializable` (dev), `build_runner` (dev) |
| الشبكة | `dio` |
| التخزين | `flutter_secure_storage`, `shared_preferences`, `drift` (المرحلة 2), `path_provider` |
| QR | `qr_flutter` (عرض), `mobile_scanner` (مسح) |
| الملفات | `file_picker`, `image_picker`, `flutter_image_compress`, `open_filex` |
| الاستيراد | `csv`, `excel` |
| الإشعارات | `flutter_local_notifications`، لاحقاً `firebase_messaging` |
| التصميم | `google_fonts` (مع خطوط مضمّنة)، `skeletonizer`، `flutter_launcher_icons` (dev)، `flutter_native_splash` (dev) |
| أخرى | `intl`, `flutter_localizations`, `clock`, `wakelock_plus`, `connectivity_plus`, `permission_handler` |
| الاختبار | `mocktail` |

## 9. الأمان في QR (ملخص)

تفاصيل كاملة في [08-features/attendance.md](08-features/attendance.md). باختصار: الرمز يحتوي `{v, sid, n, exp}`؛ في الـ API يكون **موقّعاً من الخادم** (HMAC) والتحقق النهائي على الخادم بمقارنة `n` مع الـ Nonce الحالي للجلسة. الـ Mock يحاكي التحقق نفسه محلياً.
