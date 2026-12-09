# 05 — نموذج البيانات (Data Model)

## 1. مبادئ عامة

| المبدأ | القرار |
|---|---|
| المعرّفات | `String` بصيغة `<prefix>_<seq>` في الـ Mock (`stu_001`, `ta_001`, `sec_0057`, `crs_se101`). في الـ API قد تكون UUID — الكود يعاملها كنص معتم (Opaque) ولا يحلّلها. |
| تسمية الحقول | `camelCase` في JSON وDart. **ملفات الـ Mock تستخدم نفس شكل استجابات الـ API** حتى تُستخدم نفس الـ DTOs. |
| التواريخ | ISO-8601 مع المنطقة الزمنية (`2026-12-09T10:00:00+03:00`). التاريخ بدون وقت: `YYYY-MM-DD`. |
| القيم الاختيارية | `null` صريح في JSON (وليس حذف المفتاح). |
| الـ Enums | نص `camelCase` (`underReview`)، وقيمة غير معروفة → `unknown` بدل الانهيار. |
| الفصل الدراسي | الثنائي `academicYear` (`"2026-2027"`) + `semester` (`1`/`2`)، ويُجمعان في الـ Domain بـ Value Object اسمه `AcademicTerm`. |
| البيانات المشتقة | نسب الغياب والمعدلات تُحسب في الـ Domain ولا تُخزَّن (عدا `totalMark` و`result`). |
| **النظري مقابل العملي** | **النظري** يتبع المادة ودكتورها (`course.doctorId`). **العملي** يتبع **الفئة العملية** (`PracticalSection`) ومعيدها (`teachingAssistantId`). |
| **مرونة البنية، والقيود في الصلاحيات** | من يدير الجلسة (`conductorId`) قد يكون أي عضو هيئة تدريسية (دكتور أو معيد) لأي نوع جلسة. حصر المعيد بالعملي **قاعدة صلاحيات** (DEC-12)، وليس قيداً في البنية. |
| **السجلات التاريخية لا تُعاد كتابتها** | سجل الحضور يحفظ الفئة التي سُجّل فيها (`practicalSectionId`)، ونقل الطالب يُسجَّل كحدث مستقل (`SectionTransfer`) ولا يغيّر السجلات القديمة (DEC-11). |

## 2. مخطط العلاقات (ERD)

> المخطط الكامل للعرض على المشرف: [diagrams/erd.puml](diagrams/erd.puml) (PlantUML، Crow's Foot) و[diagrams/erd.mmd](diagrams/erd.mmd) (هذه النسخة نفسها). الخط المتقطع مرجع منطقي عبر `payload` بلا FK فعلي.

```mermaid
erDiagram

    Department ||--o{ Student : has
    Department ||--o{ Doctor : has
    Department ||--o{ TeachingAssistant : has
    Department ||--o{ Course : offers
    Doctor ||--o{ Course : "responsible for"
    Course ||--o{ PracticalSection : "divided into (per term)"
    TeachingAssistant |o--o{ PracticalSection : teaches

    Student ||--o{ Enrollment : enrolls
    Course ||--o{ Enrollment : "is taken in"
    PracticalSection |o--o{ Enrollment : "current section"

    Enrollment ||--o{ SectionTransfer : "section history"
    PracticalSection ||--o{ SectionTransfer : "from / to"

    Enrollment ||--o| GradeEntry : "graded by"
    PracticalSection |o--o{ GradeEntry : "practical sheet"
    Doctor |o--o{ GradeEntry : "approves practical / enters theory"

    Course ||--o{ AttendanceSession : "has sessions"
    PracticalSection |o--o{ AttendanceSession : "practical sessions"
    AttendanceSession ||--o{ AttendanceRecord : contains
    Student ||--o{ AttendanceRecord : has
    PracticalSection |o--o{ AttendanceRecord : "recorded in (snapshot)"

    RequestType ||--o{ Request : defines
    Student ||--o{ Request : submits
    Course |o--o{ Request : concerns
    Request ||--|{ RequestStatusChange : history
    Request |o--o{ Attachment : has
    AttendanceSession |o..o{ Request : "makeupSession (payload.sessionId)"
    Enrollment |o..o{ Request : "practicalRetake (payload.enrollmentId)"

    Department {
        String id PK
        String code UK
        String nameAr
        String nameEn
    }
    Student {
        String id PK
        String universityId UK
        String fullName
        String departmentId FK
        int studyYear
        String email "nullable"
        String phone "nullable"
        String photoUrl "nullable"
        StudentStatus status "active | suspended | graduated"
    }
    Doctor {
        String id PK
        String employeeId UK "EMP-1xxx"
        String fullName
        String departmentId FK
        AcademicTitle academicTitle
        String email "nullable"
        String phone "nullable"
        String photoUrl "nullable"
    }
    TeachingAssistant {
        String id PK
        String employeeId UK "EMP-2xxx"
        String fullName
        String departmentId FK
        TaPosition position "teachingAssistant | labSupervisor"
        String email "nullable"
        String phone "nullable"
        String photoUrl "nullable"
    }
    Course {
        String id PK
        String code UK
        String nameAr
        String nameEn
        String departmentId FK
        int studyYear
        int semester
        int creditHours
        bool hasPractical
        int practicalMaxMark
        int theoryMaxMark
        String doctorId FK
    }
    PracticalSection {
        String id PK
        String courseId FK "UK with academicYear, semester, code"
        String academicYear
        int semester
        String code
        String nameAr
        String nameEn
        String teachingAssistantId FK "nullable = course doctor teaches it"
        String location "nullable"
        int capacity
        Json schedule "nullable"
    }
    Enrollment {
        String id PK
        String studentId FK "UK with courseId, academicYear, semester"
        String courseId FK
        String academicYear
        int semester
        EnrollmentStatus status "active | completed | dropped"
        String practicalSectionId FK "nullable, required if course has practical"
    }
    SectionTransfer {
        String id PK
        String enrollmentId FK
        String studentId FK
        String courseId FK
        String academicYear
        int semester
        String fromSectionId FK
        String toSectionId FK
        String transferredById "doctor (MVP) or admin"
        UserRole transferredByRole
        DateTime transferredAt
        String reason
    }
    GradeEntry {
        String id PK
        String enrollmentId FK, UK
        String studentId FK
        String courseId FK
        String academicYear
        int semester
        String practicalSectionId FK "nullable"
        int practicalMark "nullable"
        int theoryMark "nullable"
        int totalMark "nullable"
        GradeResult result "nullable: pass | fail"
        GradeStatus status "draft | published"
        DateTime publishedAt "nullable"
        DateTime updatedAt
        String practicalEnteredById "nullable, doctor or TA"
        UserRole practicalEnteredByRole "nullable"
        PracticalApprovalStatus practicalApprovalStatus "nullable: draft | pendingApproval | approved | returned"
        String practicalApprovedById FK "nullable, doctor"
        DateTime practicalApprovedAt "nullable"
        String practicalReviewNote "nullable"
        String theoryEnteredById FK "nullable, doctor"
    }
    TermGradingDeadline {
        String academicYear PK
        int semester PK
        DateTime approvalDeadline
        DeadlineSource source "default | admin"
        String setById "nullable"
        DateTime setAt "nullable"
    }
    AttendanceSession {
        String id PK
        String courseId FK
        String practicalSectionId FK "nullable, required for practical"
        SessionType type "lecture | practical"
        String title
        String location
        String academicYear
        int semester
        String conductorId "any staff member"
        UserRole conductorRole "doctor | teachingAssistant"
        DateTime startedAt
        int qrValidityMinutes
        String qrNonce
        DateTime qrExpiresAt
        DateTime closedAt "nullable"
        SessionStatus status "open | closed | cancelled"
    }
    AttendanceRecord {
        String id PK
        String sessionId FK "UK with studentId"
        String studentId FK
        String practicalSectionId FK "nullable, snapshot"
        AttendanceStatus status "present | absent"
        AttendanceMethod method "qr | manual | system"
        DateTime recordedAt
        String recordedBy "nullable"
        String note "nullable"
    }
    RequestType {
        String key PK "makeupSession | practicalRetake"
        bool enabled
        RequestTarget target "session | enrollment | none"
        int maxAttachments
        bool attachmentRequired
        Json settings
        Json payloadSchema
    }
    Request {
        String id PK
        String referenceNumber UK "OW-YYYY-NNNNNN"
        String type FK
        String studentId FK
        String courseId FK "nullable"
        String reason
        Json payload "type-specific fields"
        RequestStatus status "submitted | underReview | approved | rejected | cancelled"
        String decisionNote "nullable"
        DateTime createdAt
        DateTime updatedAt
    }
    RequestStatusChange {
        String requestId PK, FK
        int seq PK
        RequestStatus status
        DateTime at
        String byUserId
        UserRole byRole
        String note "nullable"
    }
    Attachment {
        String id PK
        String requestId FK "nullable until linked"
        String fileName
        String mimeType
        int sizeBytes
        String url
    }
    Notification {
        String id PK
        String userId "student, doctor or TA"
        NotificationType type
        String title
        String body
        String refType "nullable"
        String refId "nullable"
        bool isRead
        DateTime createdAt
    }
```

> `AppUser` (طبقة المصادقة) ليس جدولاً: يمثّل الطالب أو الدكتور أو المعيد (أو الإدارة لاحقاً) — §3.16. و`Notification.userId` يشير إلى أيٍّ منهم.
> `conductorId` و`practicalEnteredById` و`transferredById` تشير إلى **عضو هيئة تدريسية أو إدارة** (حسب حقل `…Role` المرافق)، لذلك لم تُرسم كعلاقة مباشرة.
> `TermGradingDeadline` مفتاحه الفصل (`academicYear` + `semester`) ولا يرتبط بكيان آخر.

## 3. الكيانات بالتفصيل

### 3.1 Department — `departments.json`

| الحقل | النوع | الوصف |
|---|---|---|
| `id` | String | `dep_se` |
| `code` | String | `SE` / `AI` / `NE` |
| `nameAr`, `nameEn` | String | |

### 3.2 Student — `students.json`

| الحقل | النوع | إلزامي | الوصف / القيود |
|---|---|---|---|
| `id` | String | ✅ | `stu_001` |
| `universityId` | String | ✅ فريد | الرقم الجامعي = معرّف الدخول (`20241005`) |
| `fullName` | String | ✅ | |
| `departmentId` | → Department | ✅ | |
| `studyYear` | int | ✅ | 1–4 |
| `email`, `phone`, `photoUrl` | String? | | |
| `status` | `StudentStatus` | ✅ | `active` · `suspended` · `graduated` |

### 3.3 Doctor — `doctors.json`

| الحقل | النوع | الوصف |
|---|---|---|
| `id` | String | `doc_001` |
| `employeeId` | String فريد | `EMP-1001` = معرّف الدخول |
| `fullName` | String | بدون لقب |
| `departmentId` | → Department | |
| `academicTitle` | `AcademicTitle` | `professor` · `associateProfessor` · `lecturer` · `assistantLecturer` |
| `email`, `phone`, `photoUrl` | String? | |
| `courseIds` | List&lt;String&gt; | **مشتق** — مصدر الحقيقة `course.doctorId` |

### 3.4 TeachingAssistant (معيد / مشرف عملي) — `teaching_assistants.json`

| الحقل | النوع | إلزامي | الوصف |
|---|---|---|---|
| `id` | String | ✅ | `ta_001` |
| `employeeId` | String | ✅ فريد | `EMP-2001` = معرّف الدخول |
| `fullName` | String | ✅ | يُعرض مسبوقاً بـ "م." |
| `departmentId` | → Department | ✅ | |
| `position` | `TaPosition` | ✅ | `teachingAssistant` (معيد) · `labSupervisor` (مشرف عملي) |
| `email`, `phone`, `photoUrl` | String? | | |

فئات المعيد تُستنتج من `practicalSection.teachingAssistantId` (لا يوجد حقل مكرر).

### 3.5 Course — `courses.json`

المادة = **المقرر في الخطة الدراسية**. ربطها بعام وفصل يتم عبر `Enrollment` و`PracticalSection`.

| الحقل | النوع | الوصف |
|---|---|---|
| `id` | String | `crs_se402` |
| `code` | String فريد | `SE402` |
| `nameAr`, `nameEn` | String | |
| `departmentId` | → Department | |
| `studyYear` | int | 1–4 |
| `semester` | int | 1 أو 2 |
| `creditHours` | int | |
| `hasPractical` | bool | |
| `practicalMaxMark` | int | 30 إن فيها عملي، وإلا 0 |
| `theoryMaxMark` | int | 70 مع عملي، 100 بدونه |
| `doctorId` | → Doctor | دكتور المادة: مسؤول النظري، **ويعتمد علامات العملي**، ويستطيع إدارة أي فئة من مادته |

### 3.6 PracticalSection (فئة عملية) — `practical_sections.json`

| الحقل | النوع | إلزامي | الوصف |
|---|---|---|---|
| `id` | String | ✅ | `sec_0057` |
| `courseId` | → Course | ✅ | مادة فيها عملي فقط |
| `academicYear`, `semester` | | ✅ | الفئة تخص فصلاً محدداً |
| `code` | String | ✅ | `"1"`, `"2"` — فريد ضمن (المادة، الفصل) |
| `nameAr`, `nameEn` | String | ✅ | "الفئة 1" / "Section 1" |
| `teachingAssistantId` | → TeachingAssistant? | | **`null` = دكتور المادة يدرّس العملي بنفسه** (مسموح في الـ MVP) |
| `location` | String? | | "مخبر البرمجيات 1" |
| `capacity` | int | ✅ | |
| `schedule` | `{dayOfWeek, startTime, durationMinutes}`? | | الموعد الأسبوعي (للعرض فقط حالياً) |

**المدرّس الفعلي للفئة** (`effectiveInstructor`) = المعيد إن وُجد، وإلا دكتور المادة. يُحسب في الـ Domain.

### 3.7 Enrollment — `enrollments.json`

| الحقل | النوع | إلزامي | الوصف |
|---|---|---|---|
| `id` | String | ✅ | `enr_0001` |
| `studentId` | → Student | ✅ | |
| `courseId` | → Course | ✅ | |
| `academicYear`, `semester` | | ✅ | |
| `status` | `EnrollmentStatus` | ✅ | `active` · `completed` · `dropped` |
| `practicalSectionId` | → PracticalSection? | حسب المادة | **إلزامي إن كانت المادة فيها عملي، و`null` إن لم تكن**. الفئة يجب أن تخص نفس المادة والفصل |

قيد فريد: (`studentId`, `courseId`, `academicYear`, `semester`) — وهذا يضمن **فئة واحدة لكل طالب في كل مادة فيها عملي**.

### 3.8 GradeEntry — `grades.json`

سجل واحد لكل `Enrollment` (0 أو 1).

| الحقل | النوع | الوصف |
|---|---|---|
| `id` | String | `grd_0001` |
| `enrollmentId` | → Enrollment (فريد) | |
| `studentId`, `courseId`, `academicYear`, `semester` | | مكرّرة من Enrollment لتسريع الاستعلام |
| `practicalSectionId` | → PracticalSection? | مكرّرة من Enrollment |
| `practicalMark` | int? | `null` = لم تُدخل. دائماً `null` لمادة بلا عملي |
| `theoryMark` | int? | |
| `totalMark` | int? | يُحسب عند اكتمال المكوّنات |
| `result` | `GradeResult?` | `pass` · `fail` |
| `status` | `GradeStatus` | `draft` · `published` — **ظهور السجل للطالب** |
| `publishedAt`, `updatedAt` | DateTime | |
| `practicalEnteredById` | String? | معيد أو دكتور |
| `practicalEnteredByRole` | `UserRole?` | `teachingAssistant` · `doctor` |
| `practicalApprovalStatus` | `PracticalApprovalStatus?` | `draft` · `pendingApproval` · `approved` · `returned` (انظر §5.3) |
| `practicalApprovedById` | → Doctor? | دكتور المادة |
| `practicalApprovedAt` | DateTime? | |
| `practicalReviewNote` | String? | ملاحظة الدكتور عند الإرجاع |
| `theoryEnteredById` | → Doctor? | |

> علامة العملي التي يُدخلها **الدكتور نفسه** تُعتبر `approved` مباشرة.
> سجل التدقيق `GradeAuditLog` مُعرَّف للمستقبل وغير موجود في الـ Mock.

### 3.9 AttendanceSession — `attendance_sessions.json`

| الحقل | النوع | الوصف |
|---|---|---|
| `id` | String | `ses_0001` |
| `courseId` | → Course | دائماً موجود |
| `practicalSectionId` | → PracticalSection? | **إلزامي لجلسات `practical`، و`null` لجلسات `lecture`** |
| `type` | `SessionType` | `lecture` · `practical` |
| `title`, `location` | String | |
| `academicYear`, `semester` | | |
| `conductorId` | String | **من يدير الجلسة**: أي عضو هيئة تدريسية (دكتور أو معيد) |
| `conductorRole` | `UserRole` | `doctor` · `teachingAssistant` (مميِّز لمعرفة جدول `conductorId`) |
| `startedAt` | DateTime | |
| `qrValidityMinutes`, `qrNonce`, `qrExpiresAt` | | |
| `closedAt` | DateTime? | |
| `status` | `SessionStatus` | `open` · `closed` · `cancelled` |

**قائمة الطلاب المعنيين (Roster):** جلسة `lecture` ← كل المسجلين في المادة للفصل. جلسة `practical` ← المسجلون في **الفئة** فقط.
قيد: جلسة `open` واحدة كحد أقصى لكل (مادة) للمحاضرات، ولكل (فئة) للعملي.

**قيود الصلاحيات (ليست في البنية) — DEC-12:**

| من | `lecture` | `practical` |
|---|---|---|
| دكتور المادة | ✅ | ✅ أي فئة من مادته |
| معيد | ❌ (في التطبيق حالياً) | ✅ فئاته فقط |

البنية تقبل أي تركيبة (`conductorRole` × `type`). السماح للمعيد بجلسات نظرية لاحقاً = تعديل في `rolePermissions` فقط ([03](03-user-roles-and-permissions.md)).

- الـ Roster لجلسة `practical` يُحدَّد **وقت فتح الجلسة** من `enrollment.practicalSectionId`. بعد الإغلاق، السجلات نفسها هي المرجع.
- الجلسة `cancelled` لا تُحسب ولا سجلات لها. مثال في الـ Mock: `ses_0040` (فئة NE101 الثانية أصبحت فارغة بعد النقل `trf_0001`).

### 3.10 AttendanceRecord — `attendance_records.json`

| الحقل | النوع | الوصف |
|---|---|---|
| `id` | String | `att_00001` |
| `sessionId` | → AttendanceSession | |
| `studentId` | → Student | يجب أن يكون ضمن Roster الجلسة |
| `practicalSectionId` | → PracticalSection? | **لقطة (Snapshot)**: الفئة التي سُجّل فيها الحضور = فئة الجلسة؛ `null` للمحاضرات. **لا تتغير عند نقل الطالب** |
| `status` | `AttendanceStatus` | `present` · `absent` · (`excused` محجوز) |
| `method` | `AttendanceMethod` | `qr` · `manual` · `system` |
| `recordedAt` | DateTime | |
| `recordedBy` | String? | الطالب (`qr`)، الدكتور أو المعيد (`manual`)، `null` (`system`) |
| `note` | String? | |

قيد فريد: (`sessionId`, `studentId`).

**قواعد الحساب** (Domain):

```text
heldSessions(student, course) = الجلسات المغلقة للمادة التي **للطالب فيها سجل**
                                (محاضرات + جلسات عملي من أي فئة كان فيها وقتها)
absences                      = سجلات absent ضمن هذه الجلسات
absenceRatio                  = absences / heldSessions.count   (0 إن لم توجد جلسات)
isOverLimit                   = absenceRatio > maxAbsenceRatio    (افتراضي 0.25)
isNearLimit                   = absenceRatio >= 0.8 × maxAbsenceRatio && !isOverLimit
```

لماذا "الجلسات التي للطالب فيها سجل"؟ لأن إغلاق الجلسة يسجّل كل من في الـ Roster (حاضر أو غائب — FR-26)، فالسجلات تمثّل بدقة الجلسات التي كان الطالب معنياً بها. بهذا **يبقى حضور الطالب قبل النقل محسوباً** في نسبة المادة الكلية دون أي معالجة خاصة (DEC-11). مثال: `stu_018` في NE101 لها جلسة عملي في الفئة 2 (`ses_0037`، قبل النقل) وجلسة في الفئة 1 (`ses_0039`، بعده)، ومحاضرتان، فالمجموع 4 جلسات.

### 3.11 Request — `requests.json`

| الحقل | النوع | الوصف |
|---|---|---|
| `id` | String | `req_0001` |
| `referenceNumber` | String فريد | `OW-2026-000001` |
| `type` | `RequestTypeKey` | `makeupSession` · `practicalRetake` (مفعّلان) · `attendanceCertificate` · `transcript` · `gradeAppeal` (مستقبلي) |
| `studentId` | → Student | |
| `courseId` | → Course? | إلزامي للنوعين المفعّلين |
| `reason` | String | 10–500 حرف |
| `payload` | Map | **حقول خاصة بالنوع** (§4) |
| `attachments` | List&lt;Attachment&gt; | |
| `status` | `RequestStatus` | `submitted` · `underReview` · `approved` · `rejected` · (`cancelled`) |
| `decisionNote` | String? | |
| `statusHistory` | List&lt;RequestStatusChange&gt; | |
| `createdAt`, `updatedAt` | DateTime | |

**RequestStatusChange** (مضمّن): `status`, `at`, `byUserId`, `byRole`, `note?` — **Attachment** (مضمّن): `id`, `fileName`, `mimeType`, `sizeBytes`, `url`.

> **في قاعدة بيانات علائقية** (مخطط [ERD](diagrams/erd.puml)): يصبح `statusHistory` جدول `RequestStatusChange` بمفتاح مركّب (`requestId`, `seq`)، و`attachments` جدول `Attachment` فيه `requestId` (فارغ إلى أن يُربط المرفق المرفوع مسبقاً بالطلب). في ملفات JSON يبقيان مضمّنين داخل الطلب.

### 3.12 RequestType و RequestTypeSettings (إعداد — ليس ملف JSON)

التعريف في الكود (`requestTypeRegistry`)، **والشروط القابلة للتعديل** تأتي من `AppConfig` في الـ Mock ومن `GET /config` لاحقاً:

| الحقل | النوع | الوصف |
|---|---|---|
| `key` | String | `makeupSession` |
| `enabled` | bool | (إعداد) |
| `target` | enum | `session` · `enrollment` · `none` — بماذا يرتبط الطلب |
| `maxAttachments`, `attachmentRequired` | | (إعداد) |
| `settings` | Map | شروط خاصة بالنوع (إعداد) — §4 |
| `payloadSchema` | List&lt;FieldDef&gt; | وصف حقول النموذج |

### 3.13 Notification — `notifications.json`

| الحقل | النوع | الوصف |
|---|---|---|
| `id` | String | `ntf_0001` |
| `userId` | String | طالب أو دكتور أو معيد |
| `type` | `NotificationType` | `requestStatusChanged` · `gradesPublished` · `attendanceWarning` · `practicalGradesSubmitted` (للدكتور) · `practicalGradesApproved` / `practicalGradesReturned` (للمعيد) · `gradesDeadlineReminder` (للدكتور) · `practicalGradesEntryReminder` (للمعيد) · `sectionTransferred` (للطالب ومدرّس الفئة الجديدة) · `general` |
| `title`, `body` | String | |
| `refType` | String? | `request` · `course` · `session` · `practicalSection` · `term` (`refId` = `2026-2027_1`) |
| `refId` | String? | |
| `isRead` | bool | |
| `createdAt` | DateTime | |

### 3.14 AcademicTerm (Value Object)

```dart
class AcademicTerm {          // freezed
  final String academicYear;  // "2026-2027"
  final int semester;         // 1 | 2
}
```

### 3.15 AppConfig (إعدادات قابلة للتعديل)

```json
{
  "currentTerm": { "academicYear": "2026-2027", "semester": 1, "startsOn": "2026-09-20", "endsOn": "2027-01-28" },
  "attendance": { "maxAbsenceRatio": 0.25, "defaultQrValidityMinutes": 10, "maxSessionHours": 3,
                  "allowedSessionTypesByRole": { "doctor": ["lecture", "practical"], "teachingAssistant": ["practical"] } },
  "grades": {
    "passMark": 60, "practicalRequiresDoctorApproval": true,
    "approvalDeadline": {
      "defaults": [ { "academicYear": "2026-2027", "semester": 1, "approvalDeadline": "2026-12-11T23:59:00+03:00" } ],
      "reminderDaysBefore": [3, 1],
      "reminderHour": 8,
      "blockEntryAfterDeadline": false
    }
  },
  "sections": { "transferAllowedRoles": ["doctor", "admin"], "transferReasonRequired": true },
  "requestTypes": {
    "makeupSession":   { "enabled": true, "deadlineDays": 14, "allowedSessionTypes": ["practical"],
                         "maxAttachments": 3, "maxAttachmentBytes": 5242880, "attachmentRequired": false },
    "practicalRetake": { "enabled": true, "submissionWindow": { "from": "2026-11-01", "to": "2026-12-31" },
                         "allowImprovement": true, "requirePublishedPracticalMark": true, "eligibleTerms": "any",
                         "maxAttachments": 3, "maxAttachmentBytes": 5242880, "attachmentRequired": false }
  }
}
```

### 3.16 AppUser / AuthSession

```dart
enum UserRole { student, doctor, teachingAssistant, admin }

class AppUser {
  final String id;            // stu_005 / doc_002 / ta_001
  final UserRole role;
  final String loginId;       // 20241005 / EMP-1002 / EMP-2001
  final String displayName;
  final Set<Permission> permissions;
}
```

### 3.17 SectionTransfer (نقل بين الفئات) — `section_transfers.json`

| الحقل | النوع | إلزامي | الوصف |
|---|---|---|---|
| `id` | String | ✅ | `trf_0001` |
| `enrollmentId` | → Enrollment | ✅ | التسجيل الذي تغيّرت فئته |
| `studentId`, `courseId`, `academicYear`, `semester` | | ✅ | مكرّرة من التسجيل لتسهيل الاستعلام |
| `fromSectionId` | → PracticalSection | ✅ | الفئة القديمة |
| `toSectionId` | → PracticalSection | ✅ | الفئة الجديدة (نفس المادة والفصل، ≠ القديمة) |
| `transferredById` | String | ✅ | من نفّذ النقل: دكتور المادة في الـ MVP، والإدارة لاحقاً |
| `transferredByRole` | `UserRole` | ✅ | `doctor` · `admin` |
| `transferredAt` | DateTime | ✅ | |
| `reason` | String | ✅ | 10–300 حرف |

- النقل = إنشاء `SectionTransfer` + تحديث `enrollment.practicalSectionId` **في عملية واحدة** (Transaction).
- السجل غير قابل للتعديل أو الحذف (سجل تدقيق). التراجع = نقل جديد بالعكس.
- **ما لا يتغير:** سجلات الحضور السابقة (تحتفظ بـ `practicalSectionId` القديم)، وطلبات التعويض السابقة (تحتفظ بـ `payload.practicalSectionId`).
- **ما يتغير:** الـ Roster للجلسات القادمة، و`grade.practicalSectionId` (العلامة تتبع الطالب إلى كشف الفئة الجديدة — A-49).
- تفاصيل التدفق في [practical-sections.md](08-features/practical-sections.md).

### 3.18 TermGradingDeadline (موعد اعتماد العلامات)

| الحقل | النوع | الوصف |
|---|---|---|
| `academicYear`, `semester` | | المفتاح: فصل واحد = موعد واحد |
| `approvalDeadline` | DateTime | آخر موعد لاعتماد علامات العملي |
| `source` | enum | `default` (من `AppConfig` في الـ MVP) · `admin` (تحدده الإدارة لاحقاً) |
| `setById`, `setAt` | String?, DateTime? | لمن حدده (الإدارة) |

- في الـ MVP: لا ملف JSON؛ القيمة من `AppConfig.grades.approvalDeadline.defaults` (2026-12-11 للفصل الحالي).
- **الحالات المشتقة** (تُحسب ولا تُخزَّن):

| المفهوم | لمن | الشرط |
|---|---|---|
| مادة **غير مكتملة الاعتماد** | دكتور المادة | يوجد طالب نشط في مادة فيها عملي، علامة عمليه ليست `approved` (غير مدخلة، مسودة، بانتظار الاعتماد، مُرجعة) |
| فئة **غير مكتملة الإدخال** | المعيد | يوجد طالب في فئته بلا علامة عملي، أو علامته `draft` / `returned` (لم تُرسل) |
| مادة **متأخرة** (`isOverdue`) | لوحة الدكتور (ولاحقاً الإدارة) | `now > approvalDeadline` والمادة غير مكتملة الاعتماد. **لا يُمنع الإدخال** |

- التذكيرات: قبل 3 أيام وقبل يوم (`reminderDaysBefore`) الساعة 8 صباحاً، إشعار واحد لكل دكتور/معيد يجمع موادّه/فئاته. تفاصيل في [grades.md](08-features/grades.md#11-موعد-الاعتماد-والتذكيرات).

## 4. الطلب العام (Generic Request) — الـ `payload` لكل نوع

| النوع | يرتبط بـ | `payload` | الشروط (قابلة للتعديل) |
|---|---|---|---|
| **`makeupSession`** — جلسة تعويضية ✅ | جلسة عملي (`sessionId`) | `{ "sessionId": "ses_0088", "practicalSectionId": "sec_0057", "missedOn": "2026-11-15" }` | `deadlineDays` (14) من تاريخ الجلسة؛ الجلسة `practical` و`closed` ومن فئة الطالب؛ الطالب **غائب** فيها؛ لا طلب سابق غير مرفوض لنفس الجلسة |
| **`practicalRetake`** — إعادة العملي ✅ | تسجيل (`enrollmentId` = مادة + فصل) | `{ "enrollmentId": "enr_0094", "academicYear": "2023-2024", "semester": 1, "retakeReason": "failed" \| "improvement", "practicalMarkAtRequest": 18 }` | ضمن `submissionWindow`؛ المادة فيها عملي؛ علامة العملي **منشورة**؛ `failed` يتطلب `result == fail`؛ `improvement` مسموح إن `allowImprovement`؛ طلب واحد غير مرفوض لكل تسجيل |
| `attendanceCertificate` | — | `{ "purpose": "...", "copies": 1, "language": "ar" }` | مستقبلي |
| `transcript` | — | `{ "scope": "all" \| "term", ... }` | مستقبلي |
| `gradeAppeal` | `gradeEntryId` | `{ "gradeEntryId": "...", "component": "theory" \| "practical" }` | مستقبلي |

في Dart: `RequestPayload` هو `sealed class` (`MakeupSessionPayload`, `PracticalRetakePayload`, …، `UnknownPayload`).

## 5. دورات الحياة

### 5.1 الطلب

```mermaid
stateDiagram-v2
    [*] --> submitted: الطالب يقدّم
    submitted --> underReview: الإدارة تبدأ المراجعة
    submitted --> cancelled: الطالب يلغي (بانتظار قرار Q-02)
    underReview --> approved: قبول
    underReview --> rejected: رفض + ملاحظة إلزامية
    approved --> [*]
    rejected --> [*]
    cancelled --> [*]
```

### 5.2 جلسة الحضور

```mermaid
stateDiagram-v2
    [*] --> open: دكتور (محاضرة / أي فئة من مادته) أو معيد (فئاته)
    open --> open: تمديد / رمز جديد
    open --> closed: إغلاق يدوي أو تلقائي بعد 3 ساعات
    open --> cancelled: إلغاء
    closed --> [*]
    cancelled --> [*]
```

### 5.3 علامة العملي (اعتماد الدكتور) وظهور العلامة

```mermaid
stateDiagram-v2
    state "practicalApprovalStatus" as P {
        [*] --> draft: المعيد يُدخل / يستورد
        draft --> pendingApproval: المعيد يرسل للاعتماد
        pendingApproval --> approved: الدكتور يعتمد
        pendingApproval --> returned: الدكتور يرجع + ملاحظة
        returned --> pendingApproval: المعيد يصحح ويعيد الإرسال
        [*] --> approved: الدكتور يُدخل بنفسه
    }
    state "status (ظهور للطالب)" as V {
        [*] --> hidden_draft: draft
        hidden_draft --> published: الدكتور ينشر (العملي يجب أن يكون approved)
    }
```

## 6. ملخص البيانات التجريبية وترابطها

| الملف | العدد | يُشير إلى |
|---|---|---|
| `departments.json` | 3 | — |
| `students.json` | 24 | `departmentId` |
| `doctors.json` | 8 | `departmentId`, `courseIds` |
| `teaching_assistants.json` 🆕 | 4 | `departmentId` |
| `courses.json` | 36 | `departmentId`, `doctorId` |
| `practical_sections.json` 🆕 | 59 (21 للفصل الحالي + 38 لفصول سابقة) | `courseId`, `teachingAssistantId` |
| `enrollments.json` | 156 | `studentId`, `courseId`, `practicalSectionId` (الفئة **الحالية**) |
| `section_transfers.json` 🆕 | 1 (`stu_018` في NE101 من الفئة 2 إلى الفئة 1) | `enrollmentId`, `fromSectionId`, `toSectionId`, `transferredById` |
| `grades.json` | 132 | `enrollmentId`, `practicalSectionId`, `practicalEnteredById`, `practicalApprovedById`, `theoryEnteredById` |
| `attendance_sessions.json` | 105 (63 محاضرة + 42 عملي؛ 22 منها أدارها معيد؛ 1 ملغاة `ses_0040`) | `courseId`, `practicalSectionId`, `conductorId` |
| `attendance_records.json` | 193 | `sessionId`, `studentId`, `practicalSectionId` (لقطة) |
| `requests.json` | 9 (7 `makeupSession` + 2 `practicalRetake`) | `studentId`, `courseId`, `payload.sessionId` / `payload.enrollmentId` |
| `notifications.json` | 40 (منها 6 تذكيرات للدكاترة و3 للمعيدين بموعد 11/12، و2 للنقل) | `userId` (طلاب، دكاترة، معيدون)، `refId` |

قواعد الاتساق المتحقق منها عند التوليد:
- كل مفتاح أجنبي يشير إلى سجل موجود.
- كل تسجيل في مادة فيها عملي له **فئة واحدة** من نفس المادة والفصل؛ وتسجيلات المواد بلا عملي `practicalSectionId = null`.
- جلسات `practical` مرتبطة بفئة، وجلسات `lecture` بلا فئة؛ وسجلات الحضور لا تتجاوز Roster الجلسة.
- `record.practicalSectionId` = فئة الجلسة دائماً، والطالب كان في هذه الفئة **في تاريخ الجلسة** (بإعادة تطبيق سجل النقل).
- كل جلسة `closed` لها سجلات، والجلسة `cancelled` بلا سجلات.
- المعيد يدير جلسات `practical` فقط (قاعدة صلاحيات متحقق منها على البيانات).
- `conductorId` و`practicalEnteredById` يشيران إلى دكتور أو معيد موجود.
- علامات العملي التي أدخلها معيد ولم تُعتمد **لا تُنشر** (`status = draft`).
- كل طلب `makeupSession` يشير إلى جلسة عملي من فئة الطالب غاب عنها، وقُدّم خلال 14 يوماً.
- كل طلب `practicalRetake` يشير إلى تسجيل للطالب في مادة فيها عملي بعلامة عملي منشورة.
- الجلسات من الأحد إلى الخميس، و"اليوم" 2026-12-09 مع جلسة مفتوحة واحدة (`ses_0105`، محاضرة `SE402`).

### الفئات العملية للفصل الحالي

| المادة | الفئة | المدرّس | الطلاب |
|---|---|---|---|
| SE101 | `sec_0053` الفئة 1 | م. أحمد ديب (`ta_001`) | stu_001 |
| SE101 | `sec_0054` الفئة 2 | د. سامر الحلبي (دكتور المادة) | stu_002 |
| SE201 | `sec_0055` | م. سلمى قباني (`ta_002`) | stu_003, stu_004 |
| SE202 | `sec_0056` | د. رنا الخطيب | stu_003, stu_004 |
| SE301 | `sec_0057` | م. أحمد ديب (`ta_001`) | stu_005, stu_006 |
| SE402 | `sec_0058` الفئة 1 | م. سلمى قباني (`ta_002`) | stu_007 |
| SE402 | `sec_0059` الفئة 2 | د. رنا الخطيب | stu_008 |
| AI101 | `sec_0039` | م. نور الدين حجازي (`ta_003`) | stu_009, stu_010 |
| AI201 | `sec_0040` | د. لينا الأحمد | stu_011, stu_012 |
| AI301 | `sec_0041` الفئة 1 / `sec_0042` الفئة 2 | م. نور الدين حجازي / د. لينا الأحمد | stu_013 / stu_014 |
| AI302, AI402 | `sec_0043`, `sec_0045` | م. نور الدين حجازي | |
| AI401 | `sec_0044` | د. لينا الأحمد | stu_015, stu_016 |
| NE101 | `sec_0046` الفئة 1 / `sec_0047` الفئة 2 | م. رغد الشهابي (`ta_004`) / د. عمر النجار | stu_017, stu_018 (منقولة من الفئة 2 في 2026-11-24) / — (فارغة بعد النقل) |
| NE102, NE301, NE401 | `sec_0048`, `sec_0050`, `sec_0052` | دكتور المادة | |
| NE202, NE302 | `sec_0049`, `sec_0051` | م. رغد الشهابي | |
