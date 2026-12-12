# 03 — الأدوار والصلاحيات

## 1. الأدوار

| الدور | `UserRole` | معرّف الدخول | الحالة |
|---|---|---|---|
| طالب | `student` | الرقم الجامعي (`universityId`) | ✅ MVP |
| دكتور | `doctor` | الرقم الوظيفي (`employeeId`، مثل `EMP-1002`) | ✅ MVP |
| معيد / مشرف عملي | `teachingAssistant` | الرقم الوظيفي (`employeeId`، مثل `EMP-2001`) | ✅ MVP (قرار DEC-02 — Q-05) |
| الإدارة / شؤون الطلاب | `admin` | الرقم الوظيفي | ⏳ لاحقاً (عمود محجوز) |

### توزيع المسؤوليات بين الدكتور والمعيد

| المسؤولية | دكتور المادة | معيد الفئة |
|---|---|---|
| المحاضرات النظرية (جلسات `lecture`) | ✅ | ❌ |
| جلسات العملي (`practical`) | ✅ لأي فئة من مادته — **بديل المعيد في الـ MVP** | ✅ لفئاته فقط |
| علامات النظري | ✅ إدخال ونشر | ❌ |
| علامات العملي | ✅ إدخال (معتمد مباشرة)، **واعتماد** ما يرسله المعيد | ✅ إدخال وإرسال للاعتماد لفئاته |
| نشر العلامات للطلاب | ✅ (بعد اعتماد العملي) | ❌ |
| نقل طالب بين فئات المادة | ✅ **في الـ MVP فقط** (الإدارة لاحقاً) | ❌ |
| موعد اعتماد العلامات | يستلم التذكير، وتظهر موادّه المتأخرة في لوحته | يستلم التذكير بفئاته غير المكتملة |

> الفئة التي `teachingAssistantId = null` يتولاها دكتور المادة. هذا يسمح بالعمل في الـ MVP دون معيدين، والنموذج يدعم الفصل منذ الآن.

> **البنية مرنة والقيد في الصلاحيات (DEC-12):** الجلسة تحمل `conductorId` لأي عضو هيئة تدريسية ولأي نوع. منع المعيد من الجلسات النظرية يأتي من الإعداد `attendance.allowedSessionTypesByRole` الذي يقرؤه `SessionPolicy`:
>
> ```json
> { "doctor": ["lecture", "practical"], "teachingAssistant": ["practical"] }
> ```
>
> السماح للمعيد بجلسات نظرية (مثل جلسات التمارين) لاحقاً = تعديل هذا الإعداد، دون تغيير النموذج أو الشاشات.

## 2. مبدأ التصميم: صلاحيات وليس أدوار

- كل عملية لها **Permission** (نص ثابت مثل `attendance.session.open`).
- كل دور مرتبط بمجموعة صلاحيات في مكان واحد (`core/auth/permissions.dart`)، وفي الـ API تأتي من الخادم ضمن `/me`.
- الواجهة تسأل: `ref.watch(canProvider(Permission.attendanceSessionOpen))`.
- إضافة دور = إضافة مجموعة صلاحيات، دون تعديل الشاشات.

**قيود النطاق (Scope)**:

| القيد | المعنى |
|---|---|
| `own` | سجلات المستخدم نفسه (الطالب: طلباته وحضوره وعلاماته) |
| `taught` | المواد التي يدرّسها الدكتور (`course.doctorId == me`) **وكل فئاتها** |
| `section` | الفئات العملية المسندة للمعيد (`section.teachingAssistantId == me`) وطلابها وجلساتها |
| `all` | كل السجلات (للإدارة) |

> **ملاحظة أمنية:** الحماية الحقيقية على الـ Backend (NFR-12). الـ Mock يطبّق نفس القيود لمحاكاة السلوك.

## 3. مصفوفة الصلاحيات

الرموز: ✅ مسموح · ❌ ممنوع · 🔸 مسموح بشرط

### 3.1 الحساب والبيانات الأكاديمية

| Permission | الوصف | طالب | دكتور | معيد | إدارة (لاحقاً) | شرط |
|---|---|---|---|---|---|---|
| `profile.view.own` | عرض الملف الشخصي | ✅ | ✅ | ✅ | ✅ | — |
| `courses.view` | عرض المواد/الفئات | 🔸 `own` | 🔸 `taught` | 🔸 `section` | ✅ | المعيد يرى المادة كسياق لفئاته فقط |
| `courses.students.view` | عرض الطلاب | ❌ | 🔸 `taught` | 🔸 `section` | ✅ | الاسم والرقم والقسم والسنة فقط |
| `sections.view` | عرض الفئات وتوزيع الطلاب | 🔸 فئته | 🔸 `taught` | 🔸 `section` | ✅ | — |
| `sections.manage` | إنشاء الفئات وتوزيع الطلاب وإسناد المعيد | ❌ | ❌ | ❌ | ✅ | تأتي من نظام الجامعة/الإدارة؛ في الـ Mock ثابتة |
| `sections.transfer` | نقل طالب بين فئات نفس المادة | ❌ | 🔸 `taught` — **في الـ MVP** | ❌ | ✅ `all` | سبب إلزامي؛ نفس المادة والفصل؛ الفئة الجديدة لم تمتلئ (DEC-11) |
| `sections.transfers.view` | عرض سجل النقل | 🔸 `own` | 🔸 `taught` | 🔸 `section` (القادمون لفئاته والمغادرون منها) | ✅ | — |

### 3.2 النافذة الواحدة

| Permission | الوصف | طالب | دكتور | معيد | إدارة | شرط |
|---|---|---|---|---|---|---|
| `requests.create` | تقديم طلب | ✅ | ❌ | ❌ | ❌ | شروط كل نوع (`makeupSession`, `practicalRetake`) |
| `requests.view` | عرض الطلبات | 🔸 `own` | 🔸 طلبات موادّه (قراءة) | 🔸 طلبات التعويض **المقبولة** لطلاب فئاته (قراءة — A-40) | ✅ | بانتظار قرار Q-03 |
| `requests.cancel` | إلغاء طلب | 🔸 | ❌ | ❌ | ❌ | `submitted` فقط |
| `requests.review` / `requests.decide` | المراجعة والقرار | ❌ | ❌ | ❌ | ✅ | الـ Mock: شاشة محاكاة الإدارة |

### 3.3 الحضور

| Permission | الوصف | طالب | دكتور | معيد | إدارة | شرط |
|---|---|---|---|---|---|---|
| `attendance.session.open` | فتح جلسة | ❌ | 🔸 `lecture` لمادته + `practical` لأي فئة من مادته | 🔸 `practical` لفئاته فقط | ❌ | جلسة مفتوحة واحدة لكل مادة (محاضرة) أو فئة (عملي)؛ الأنواع المسموحة لكل دور من `allowedSessionTypesByRole` |
| `attendance.session.manage` | تمديد / تجديد / إغلاق | ❌ | 🔸 جلسات مادته | 🔸 جلسات فئاته | ❌ | — |
| `attendance.checkin` | مسح QR | 🔸 | ❌ | ❌ | ❌ | ضمن Roster الجلسة (المادة أو الفئة) |
| `attendance.records.edit` | تعديل يدوي | ❌ | 🔸 `taught` | 🔸 `section` | ✅ | الفصل الحالي فقط |
| `attendance.view` | عرض السجل | 🔸 `own` | 🔸 `taught` | 🔸 `section` (جلسات العملي فقط) | ✅ | — |
| `attendance.stats.view` | الإحصائيات | 🔸 `own` | 🔸 `taught` (نظري + كل الفئات) | 🔸 `section` (حضور العملي لفئاته) | ✅ | — |

### 3.4 العلامات

| Permission | الوصف | طالب | دكتور | معيد | إدارة | شرط |
|---|---|---|---|---|---|---|
| `grades.view` | عرض العلامات | 🔸 `own` + `published` | 🔸 `taught` (كل الحالات) | 🔸 `section` (العملي فقط) | ✅ | — |
| `grades.practical.edit` | إدخال/تعديل علامة العملي | ❌ | 🔸 `taught` (معتمدة مباشرة) | 🔸 `section` | ❌ | الحالة `draft` أو `returned` للمعيد |
| `grades.practical.submit` | إرسال علامات العملي للاعتماد | ❌ | ❌ | 🔸 `section` | ❌ | — |
| `grades.practical.approve` | اعتماد/إرجاع علامات العملي | ❌ | 🔸 `taught` | ❌ | ❌ | الإرجاع يتطلب ملاحظة |
| `grades.theory.edit` | إدخال علامة النظري | ❌ | 🔸 `taught` | ❌ | ❌ | — |
| `grades.import` | استيراد CSV/Excel | ❌ | 🔸 `taught` (نظري + عملي) | 🔸 `section` (عملي فقط) | ❌ | — |
| `grades.publish` | نشر العلامات | ❌ | 🔸 `taught` | ❌ | ✅ | العملي `approved` |
| `grades.amend` | تعديل علامة منشورة | ❌ | 🔸 مع سبب | ❌ | ✅ | بانتظار قرار Q-08 |
| `grades.deadline.view` | رؤية موعد الاعتماد وحالة التأخر | ❌ | 🔸 موادّه | 🔸 فئاته | ✅ | — |
| `grades.deadline.manage` | تحديد موعد اعتماد العلامات لكل فصل | ❌ | ❌ | ❌ | ✅ | في الـ MVP قيمة افتراضية من الإعدادات (DEC-13) |

### 3.5 الإشعارات والأدوات

| Permission | طالب | دكتور | معيد | إدارة |
|---|---|---|---|---|
| `notifications.view.own` | ✅ | ✅ | ✅ | ✅ |
| `debug.mockAdmin` (Mock فقط) | ✅ | ✅ | ✅ | — |

## 4. تمثيل الصلاحيات في الكود (للمرجع)

```dart
// core/auth/permissions.dart
enum Permission {
  profileViewOwn('profile.view.own'),
  coursesView('courses.view'),
  courseStudentsView('courses.students.view'),
  sectionsView('sections.view'),
  sectionsTransfer('sections.transfer'),
  sectionsTransfersView('sections.transfers.view'),
  sectionsManage('sections.manage'),
  requestsCreate('requests.create'),
  requestsView('requests.view'),
  requestsCancel('requests.cancel'),
  requestsReview('requests.review'),
  requestsDecide('requests.decide'),
  attendanceSessionOpen('attendance.session.open'),
  attendanceSessionManage('attendance.session.manage'),
  attendanceCheckin('attendance.checkin'),
  attendanceRecordsEdit('attendance.records.edit'),
  attendanceView('attendance.view'),
  attendanceStatsView('attendance.stats.view'),
  gradesView('grades.view'),
  gradesPracticalEdit('grades.practical.edit'),
  gradesPracticalSubmit('grades.practical.submit'),
  gradesPracticalApprove('grades.practical.approve'),
  gradesTheoryEdit('grades.theory.edit'),
  gradesImport('grades.import'),
  gradesPublish('grades.publish'),
  gradesAmend('grades.amend'),
  gradesDeadlineView('grades.deadline.view'),
  gradesDeadlineManage('grades.deadline.manage'),
  notificationsViewOwn('notifications.view.own'),
  debugMockAdmin('debug.mockAdmin');   // يُضاف لكل الأدوار فقط عند DATA_SOURCE=mock

  const Permission(this.key);
  final String key;
}

const rolePermissions = <UserRole, Set<Permission>>{
  UserRole.student: {
    Permission.profileViewOwn, Permission.coursesView, Permission.sectionsView, Permission.sectionsTransfersView,
    Permission.requestsCreate,
    Permission.requestsView, Permission.requestsCancel, Permission.attendanceCheckin,
    Permission.attendanceView, Permission.attendanceStatsView, Permission.gradesView,
    Permission.notificationsViewOwn,
  },
  UserRole.doctor: {
    Permission.profileViewOwn, Permission.coursesView, Permission.courseStudentsView, Permission.sectionsView,
    Permission.attendanceSessionOpen, Permission.attendanceSessionManage, Permission.attendanceRecordsEdit,
    Permission.attendanceView, Permission.attendanceStatsView, Permission.gradesView,
    Permission.gradesPracticalEdit, Permission.gradesPracticalApprove, Permission.gradesTheoryEdit,
    Permission.gradesImport, Permission.gradesPublish, Permission.gradesAmend, Permission.gradesDeadlineView,
    Permission.sectionsTransfer, Permission.sectionsTransfersView,   // النقل للدكتور في الـ MVP فقط (DEC-11)
    Permission.requestsView,                                          // قراءة طلبات موادّه (Q-03)
    Permission.notificationsViewOwn,
  },
  UserRole.teachingAssistant: {
    Permission.profileViewOwn, Permission.coursesView, Permission.courseStudentsView, Permission.sectionsView,
    Permission.attendanceSessionOpen, Permission.attendanceSessionManage, Permission.attendanceRecordsEdit,
    Permission.attendanceView, Permission.attendanceStatsView, Permission.gradesView,
    Permission.gradesPracticalEdit, Permission.gradesPracticalSubmit, Permission.gradesImport,
    Permission.gradesDeadlineView, Permission.sectionsTransfersView,
    Permission.requestsView,                                          // طلبات التعويض المقبولة لفئاته (A-40)
    Permission.notificationsViewOwn,
  },
  // UserRole.admin (لاحقاً) — يضاف دون تعديل الشاشات:
  //   { profileViewOwn, coursesView, courseStudentsView, sectionsView, sectionsManage, sectionsTransfer,
  //     sectionsTransfersView, requestsView, requestsReview, requestsDecide, attendanceRecordsEdit,
  //     attendanceView, attendanceStatsView, gradesView, gradesPublish, gradesAmend,
  //     gradesDeadlineView, gradesDeadlineManage, notificationsViewOwn }
  // وعندها تُزال sectionsTransfer من الدكتور إن قررت الإدارة ذلك (إعداد، لا كود).
};
```

نفس الصلاحية (مثل `attendance.session.open`) يختلف نطاقها حسب الدور؛ النطاق (`taught` / `section`) تطبّقه طبقة الـ Repository في الـ Mock، والخادم في الـ API. مثال: المعيد الذي يحاول فتح جلسة `lecture` أو جلسة لفئة ليست له يحصل على `ATTENDANCE_NOT_SECTION_INSTRUCTOR`.
