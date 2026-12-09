# 09 — عقد الـ API (مستقبلي)

هذا العقد هو المرجع لكتابة `Api*Repository` ولبناء الـ Backend. **ملفات `assets/mock_data/` تتبع نفس أشكال الكيانات هنا**، فتُستخدم نفس الـ DTOs.

## 1. أساسيات

| البند | القيمة |
|---|---|
| Base URL | `https://<host>/api/v1` (من `--dart-define=API_BASE_URL`) |
| الصيغة | `application/json; charset=utf-8` |
| المصادقة | `Authorization: Bearer <accessToken>` لكل الـ Endpoints عدا `/auth/login` و`/auth/refresh` |
| اللغة | `Accept-Language: ar` أو `en` — تؤثر على رسائل الأخطاء ونصوص الإشعارات |
| التواريخ | ISO-8601 مع المنطقة (`2026-12-09T10:00:00+03:00`)، والتاريخ فقط `YYYY-MM-DD` |
| أسماء الحقول | `camelCase` |
| القيم الفارغة | `null` صريح |
| الإصدارات | المسار `/v1`؛ إضافة حقول لا تكسر التوافق؛ حذف/تغيير حقل = `/v2` |
| Idempotency | عمليات الإنشاء الحساسة (`POST /requests`, `POST /attendance/check-in`) تقبل ترويسة `Idempotency-Key: <uuid>` لتجنب التكرار عند إعادة المحاولة |

### 1.1 الترقيم (Pagination)

`GET /resource?page=1&pageSize=20`

```json
{ "items": [ ... ], "page": 1, "pageSize": 20, "totalItems": 57, "totalPages": 3 }
```

### 1.2 صيغة الخطأ الموحدة

```json
{
  "error": {
    "code": "ATTENDANCE_QR_EXPIRED",
    "message": "انتهت صلاحية الرمز، اطلب من الدكتور تجديده",
    "details": { "expiredAt": "2026-12-09T10:10:00+03:00" },
    "fieldErrors": null,
    "traceId": "a1b2c3d4"
  }
}
```

خطأ التحقق (`422`):

```json
{
  "error": {
    "code": "VALIDATION_FAILED",
    "message": "بعض الحقول غير صالحة",
    "fieldErrors": { "reason": "TOO_SHORT", "attachments[1]": "ATTACHMENT_TOO_LARGE" },
    "traceId": "e5f6"
  }
}
```

| HTTP | الاستخدام | يتحول في التطبيق إلى |
|---|---|---|
| 400 | طلب تالف / QR غير صالح | `BusinessRuleException(code)` |
| 401 | Token غير صالح/منتهٍ | تجديد ثم `UnauthorizedException` |
| 403 | لا صلاحية | `ForbiddenException` أو `BusinessRuleException(code)` |
| 404 | غير موجود | `NotFoundException` |
| 409 | تعارض قاعدة عمل (مكرر، حالة غير مسموحة…) | `BusinessRuleException(code)` |
| 410 | منتهي الصلاحية (QR) | `BusinessRuleException(code)` |
| 422 | فشل التحقق | `ValidationException(fieldErrors)` |
| 429 | تجاوز المعدل | `BusinessRuleException('RATE_LIMITED')` |
| 5xx | خطأ خادم | `ServerException` |

### رموز الأخطاء

| المجال | الرموز |
|---|---|
| عام | `VALIDATION_FAILED`, `RATE_LIMITED`, `FORBIDDEN`, `NOT_FOUND`, `INTERNAL_ERROR` |
| Auth | `AUTH_INVALID_CREDENTIALS`, `AUTH_LOCKED`, `AUTH_ACCOUNT_SUSPENDED`, `AUTH_REFRESH_INVALID` |
| Requests | `REQUEST_SESSION_NOT_ELIGIBLE`, `REQUEST_NOT_ABSENT`, `REQUEST_ENROLLMENT_NOT_ELIGIBLE`, `REQUEST_RETAKE_REASON_NOT_ALLOWED`, `REQUEST_OUTSIDE_WINDOW`, `REQUEST_DUPLICATE`, `REQUEST_DEADLINE_PASSED`, `REQUEST_INVALID_TRANSITION`, `REQUEST_TYPE_DISABLED`, `ATTACHMENT_TOO_LARGE`, `ATTACHMENT_TYPE_NOT_ALLOWED`, `ATTACHMENT_NOT_FOUND` |
| Attendance | `ATTENDANCE_QR_INVALID`, `ATTENDANCE_QR_EXPIRED`, `ATTENDANCE_SESSION_NOT_FOUND`, `ATTENDANCE_SESSION_CLOSED`, `ATTENDANCE_SESSION_ALREADY_OPEN`, `ATTENDANCE_NOT_ENROLLED`, `ATTENDANCE_WRONG_SECTION`, `ATTENDANCE_ALREADY_CHECKED_IN`, `ATTENDANCE_NOT_COURSE_OWNER`, `ATTENDANCE_NOT_SECTION_INSTRUCTOR`, `ATTENDANCE_SECTION_REQUIRED`, `ATTENDANCE_SESSION_TYPE_NOT_ALLOWED`, `ATTENDANCE_EMPTY_ROSTER`, `ATTENDANCE_PRACTICAL_NOT_ALLOWED`, `ATTENDANCE_MAX_DURATION_EXCEEDED`, `ATTENDANCE_TERM_LOCKED` |
| Sections | `SECTION_TRANSFER_FORBIDDEN`, `SECTION_TRANSFER_SAME_SECTION`, `SECTION_TRANSFER_INVALID_TARGET`, `SECTION_FULL`, `SECTION_TRANSFER_TERM_LOCKED`, `SECTION_TRANSFER_CONFLICT` |
| Grades | `GRADES_NOT_COURSE_OWNER`, `GRADES_NOT_SECTION_INSTRUCTOR`, `GRADES_PRACTICAL_LOCKED`, `GRADES_PRACTICAL_NOT_APPROVED`, `GRADES_NOTHING_TO_SUBMIT`, `GRADES_TERM_LOCKED`, `GRADES_VERSION_CONFLICT`, `GRADE_OUT_OF_RANGE`, `GRADES_NOTHING_TO_PUBLISH` |

---

## 2. المصادقة

### `POST /auth/login`

```json
// Request
{ "role": "student", "loginId": "20241005", "password": "123456", "deviceId": "b7e1…", "platform": "android" }
```

```json
// 200 Response
{
  "accessToken": "eyJhbGciOi…",
  "refreshToken": "def50200…",
  "expiresIn": 3600,
  "user": {
    "id": "stu_005",
    "role": "student",
    "loginId": "20241005",
    "displayName": "محمد سامي الزعبي",
    "permissions": ["profile.view.own", "requests.create", "requests.view", "attendance.checkin", "attendance.view", "grades.view"]
  }
}
```

`role`: `student` · `doctor` · `teachingAssistant`. المعيد: `{ "role": "teachingAssistant", "loginId": "EMP-2001", … }` ويحصل على صلاحيات `grades.practical.submit` وغيرها (انظر [03](03-user-roles-and-permissions.md)).

أخطاء: `401 AUTH_INVALID_CREDENTIALS`، `423 AUTH_LOCKED`، `403 AUTH_ACCOUNT_SUSPENDED`.

### `POST /auth/refresh`
```json
{ "refreshToken": "def50200…" }
```
→ `200` بنفس شكل استجابة الدخول (بدون `user` اختيارياً)، أو `401 AUTH_REFRESH_INVALID`.

### `POST /auth/logout`
```json
{ "refreshToken": "def50200…" }
```
→ `204`.

### `GET /me`
→ `200` نفس كائن `user` أعلاه (للتحقق من الصلاحيات بعد التجديد).

---

## 3. البيانات الأكاديمية

### `GET /config`
```json
{
  "currentTerm": { "academicYear": "2026-2027", "semester": 1, "startsOn": "2026-09-20", "endsOn": "2027-01-28" },
  "attendance": { "maxAbsenceRatio": 0.25, "defaultQrValidityMinutes": 10, "maxSessionHours": 3,
                  "allowedSessionTypesByRole": { "doctor": ["lecture", "practical"], "teachingAssistant": ["practical"] } },
  "grades": { "passMark": 60, "practicalRequiresDoctorApproval": true,
              "gradingDeadline": { "academicYear": "2026-2027", "semester": 1, "approvalDeadline": "2026-12-11T23:59:00+03:00",
                                   "source": "default", "reminderDaysBefore": [3, 1], "reminderHour": 8, "blockEntryAfterDeadline": false } },
  "sections": { "transferAllowedRoles": ["doctor", "admin"], "transferReasonRequired": true },
  "requestTypes": {
    "makeupSession":   { "enabled": true, "deadlineDays": 14, "allowedSessionTypes": ["practical"], "maxAttachments": 3, "maxAttachmentBytes": 5242880, "attachmentRequired": false },
    "practicalRetake": { "enabled": true, "submissionWindow": { "from": "2026-11-01", "to": "2026-12-31" }, "allowImprovement": true,
                         "requirePublishedPracticalMark": true, "eligibleTerms": "any", "maxAttachments": 3, "maxAttachmentBytes": 5242880, "attachmentRequired": false }
  }
}
```

### `GET /departments`
```json
[ { "id": "dep_se", "code": "SE", "nameAr": "هندسة البرمجيات ونظم المعلومات", "nameEn": "Software Engineering & Information Systems" } ]
```

### `GET /students/me`
```json
{
  "id": "stu_005", "universityId": "20241005", "fullName": "محمد سامي الزعبي",
  "departmentId": "dep_se", "studyYear": 3, "email": "student005@uni-guide.example",
  "phone": "09xxxxxxxx", "photoUrl": null, "status": "active"
}
```

### `GET /doctors/me`
```json
{
  "id": "doc_002", "employeeId": "EMP-1002", "fullName": "رنا الخطيب", "departmentId": "dep_se",
  "academicTitle": "associateProfessor", "email": "doctor02@uni-guide.example", "phone": "09xxxxxxxx",
  "photoUrl": null, "courseIds": ["crs_se102", "crs_se202", "crs_se302", "crs_se402"]
}
```

### `GET /students/me/enrollments?academicYear=2026-2027&semester=1`
بدون بارامترات = الفصل الحالي. `?all=true` = كل الفصول.
```json
[
  {
    "id": "enr_0021", "academicYear": "2026-2027", "semester": 1, "status": "active",
    "practicalSection": { "id": "sec_0057", "nameAr": "الفئة 1", "location": "مخبر البرمجيات 1",
      "schedule": { "dayOfWeek": "sunday", "startTime": "14:00", "durationMinutes": 120 },
      "instructor": { "id": "ta_001", "role": "teachingAssistant", "fullName": "أحمد ديب" } },
    "course": {
      "id": "crs_se301", "code": "SE301", "nameAr": "هندسة البرمجيات 1", "nameEn": "Software Engineering 1",
      "departmentId": "dep_se", "studyYear": 3, "semester": 1, "creditHours": 4, "hasPractical": true,
      "practicalMaxMark": 30, "theoryMaxMark": 70, "doctorId": "doc_001",
      "doctor": { "id": "doc_001", "fullName": "سامر الحلبي", "academicTitle": "professor" }
    }
  }
]
```

### `GET /doctors/me/courses?academicYear=2026-2027&semester=1`
```json
[ { "...Course": "…", "enrolledCount": 2, "openSessionId": "ses_0105", "averageAttendance": 0.88, "draftGradesCount": 0, "pendingPracticalApprovalCount": 0,
    "gradingStatus": { "approvalDeadline": "2026-12-11T23:59:00+03:00", "unapprovedPracticalCount": 0, "isComplete": true, "isOverdue": false },
    "practicalSections": [ { "id": "sec_0058", "nameAr": "الفئة 1", "teachingAssistantId": "ta_002", "studentCount": 1 },
                           { "id": "sec_0059", "nameAr": "الفئة 2", "teachingAssistantId": null, "studentCount": 1 } ] } ]
```

### `GET /teaching-assistants/me`
```json
{ "id": "ta_001", "employeeId": "EMP-2001", "fullName": "أحمد ديب", "departmentId": "dep_se", "position": "teachingAssistant",
  "email": "ta01@uni-guide.example", "phone": "09xxxxxxxx", "photoUrl": null }
```

### `GET /teaching-assistants/me/sections?academicYear=2026-2027&semester=1`
```json
[
  { "id": "sec_0053", "courseId": "crs_se101", "course": { "code": "SE101", "nameAr": "برمجة 1", "doctorId": "doc_001" },
    "academicYear": "2026-2027", "semester": 1, "code": "1", "nameAr": "الفئة 1", "nameEn": "Section 1",
    "teachingAssistantId": "ta_001", "location": "مخبر البرمجيات 1", "capacity": 25,
    "schedule": { "dayOfWeek": "monday", "startTime": "12:00", "durationMinutes": 120 },
    "studentCount": 1, "openSessionId": null, "practicalApprovalSummary": { "draft": 0, "pendingApproval": 1, "approved": 0, "returned": 0 } }
]
```

### `GET /courses/{courseId}/practical-sections?academicYear=…&semester=…`
(دكتور المادة / إدارة) → قائمة الفئات بنفس الشكل.

### `GET /practical-sections/{sectionId}` · `GET /practical-sections/{sectionId}/students`
(معيد الفئة / دكتور المادة / إدارة) → الفئة، وطلابها بنفس شكل `/courses/{id}/students`.

### `POST /enrollments/{enrollmentId}/section-transfer` (دكتور المادة في الـ MVP / إدارة)
```json
{ "toSectionId": "sec_0046", "reason": "تعارض موعد الفئة 2 مع جلسة عملي لمادة محمّلة من السنة السابقة؛ النقل إلى الفئة 1 بموافقة دكتور المادة.", "expectedFromSectionId": "sec_0047" }
```
```json
// 201
{ "id": "trf_0001", "enrollmentId": "enr_0107", "studentId": "stu_018", "courseId": "crs_ne101", "academicYear": "2026-2027", "semester": 1,
  "fromSectionId": "sec_0047", "toSectionId": "sec_0046", "transferredById": "doc_007", "transferredByRole": "doctor",
  "transferredAt": "2026-11-24T11:00:00+03:00", "reason": "…" }
```
- `expectedFromSectionId` للحماية من التعارض (نُقل من جهاز آخر) ← `409 SECTION_TRANSFER_CONFLICT`.
- أخطاء: `403 SECTION_TRANSFER_FORBIDDEN`، `422 SECTION_TRANSFER_SAME_SECTION`، `422 SECTION_TRANSFER_INVALID_TARGET`، `409 SECTION_FULL`، `409 SECTION_TRANSFER_TERM_LOCKED`، `422 VALIDATION_FAILED` (السبب).
- الآثار: تحديث `enrollment.practicalSectionId` و`grade.practicalSectionId` في Transaction واحدة، وإشعار `sectionTransferred`. سجلات الحضور لا تتغير.

### `GET /courses/{courseId}/section-transfers?academicYear=…&semester=…` · `GET /students/me/section-transfers`
(دكتور المادة / إدارة / الطالب لنفسه) → قائمة `SectionTransfer` مرتبة من الأحدث. المعيد: `GET /practical-sections/{sectionId}/transfers` (القادمون والمغادرون).

### (إدارة) `PUT /admin/terms/{academicYear}/{semester}/grading-deadline`
```json
{ "approvalDeadline": "2027-01-10T23:59:00+03:00" }
```
→ `200 TermGradingDeadline` مع `source: "admin"`. في الـ MVP غير مستخدم؛ القيمة الافتراضية من `/config`.

### `GET /courses/{courseId}`
→ كائن `Course` كامل.

### `GET /courses/{courseId}/students?academicYear=…&semester=…&sectionId=…`
(دكتور المادة / إدارة) — كل طالب مع `practicalSectionId`.
```json
[ { "id": "stu_007", "universityId": "20231007", "fullName": "كريم فادي منصور", "departmentId": "dep_se", "studyYear": 4 } ]
```

---

## 4. النافذة الواحدة

### `GET /request-types`
```json
[
  {
    "key": "makeupSession", "enabled": true, "target": "session",
    "nameAr": "جلسة تعويضية", "nameEn": "Makeup Session",
    "settings": { "deadlineDays": 14, "allowedSessionTypes": ["practical"], "maxAttachments": 3, "attachmentRequired": false },
    "payloadSchema": [
      { "name": "sessionId", "type": "sessionRef", "required": true },
      { "name": "practicalSectionId", "type": "string", "required": true, "derived": true },
      { "name": "missedOn", "type": "date", "required": true, "derived": true }
    ]
  },
  {
    "key": "practicalRetake", "enabled": true, "target": "enrollment",
    "nameAr": "إعادة العملي", "nameEn": "Practical Retake",
    "settings": { "submissionWindow": { "from": "2026-11-01", "to": "2026-12-31" }, "allowImprovement": true,
                  "requirePublishedPracticalMark": true, "eligibleTerms": "any", "maxAttachments": 3, "attachmentRequired": false },
    "payloadSchema": [
      { "name": "enrollmentId", "type": "enrollmentRef", "required": true },
      { "name": "retakeReason", "type": "enum", "required": true, "options": ["failed", "improvement"] },
      { "name": "academicYear", "type": "string", "derived": true },
      { "name": "semester", "type": "int", "derived": true },
      { "name": "practicalMarkAtRequest", "type": "int", "derived": true }
    ]
  },
  { "key": "attendanceCertificate", "enabled": false, "requiresCourse": false, "nameAr": "وثيقة دوام", "nameEn": "Attendance Certificate" }
]
```

### `POST /attachments` — `multipart/form-data`
| Field | النوع |
|---|---|
| `file` | الملف |
| `purpose` | `request` |

```json
// 201
{ "id": "att_file_0006", "fileName": "medical_report.jpg", "mimeType": "image/jpeg", "sizeBytes": 245812, "url": "https://…/signed-url", "expiresAt": "2026-12-09T11:00:00+03:00" }
```
المرفق غير المربوط بطلب خلال 24 ساعة يُحذف.

### `POST /requests`
الحقول `derived` في الـ payload يملؤها الخادم (ويتجاهل ما يرسله العميل منها).

```json
// Request — جلسة تعويضية (Idempotency-Key مستحسن)
{
  "type": "makeupSession",
  "courseId": "crs_ai301",
  "reason": "تعارض موعد جلسة العملي مع امتحان مادة محمّلة من السنة السابقة.",
  "payload": { "sessionId": "ses_0021" },
  "attachmentIds": ["att_file_0003"]
}
```
```json
// Request — إعادة العملي
{
  "type": "practicalRetake",
  "courseId": "crs_ai101",
  "reason": "رسبت في المادة في العام الماضي وأرغب بإعادة العملي مع طلاب هذا العام.",
  "payload": { "enrollmentId": "enr_0094", "retakeReason": "failed" },
  "attachmentIds": []
}
```
```json
// 201 Response — كائن Request كامل
{
  "id": "req_0004",
  "referenceNumber": "OW-2026-000004",
  "type": "makeupSession",
  "studentId": "stu_013",
  "courseId": "crs_ai301",
  "course": { "id": "crs_ai301", "code": "AI301", "nameAr": "الذكاء الصنعي", "nameEn": "Artificial Intelligence" },
  "reason": "تعارض موعد جلسة العملي مع امتحان مادة محمّلة من السنة السابقة.",
  "payload": { "sessionId": "ses_0021", "practicalSectionId": "sec_0041", "missedOn": "2026-12-03" },
  "attachments": [ { "id": "att_file_0003", "fileName": "exam_schedule.png", "mimeType": "image/png", "sizeBytes": 188004, "url": "https://…" } ],
  "status": "submitted",
  "decisionNote": null,
  "statusHistory": [ { "status": "submitted", "at": "2026-12-07T14:22:00+03:00", "byUserId": "stu_013", "byRole": "student", "note": null } ],
  "createdAt": "2026-12-07T14:22:00+03:00",
  "updatedAt": "2026-12-07T14:22:00+03:00"
}
```
أخطاء: `409 REQUEST_DUPLICATE` (`details.existingRequestId`)، `422 REQUEST_SESSION_NOT_ELIGIBLE`، `422 REQUEST_NOT_ABSENT`، `422 REQUEST_DEADLINE_PASSED`، `422 REQUEST_OUTSIDE_WINDOW` (`details.from/to`)، `422 REQUEST_ENROLLMENT_NOT_ELIGIBLE`، `422 REQUEST_RETAKE_REASON_NOT_ALLOWED`، `422 VALIDATION_FAILED`، `409 REQUEST_TYPE_DISABLED`.

### `GET /students/me/makeup-eligible-sessions`
جلسات العملي من فئات الطالب التي غاب عنها وما تزال ضمن المهلة:
```json
[ { "sessionId": "ses_0021", "courseId": "crs_ai301", "practicalSectionId": "sec_0041", "title": "جلسة العملي 2", "startedAt": "2026-12-03T12:00:00+03:00", "deadline": "2026-12-17", "existingRequestId": "req_0004" } ]
```

### `GET /students/me/practical-retake-eligible-enrollments`
```json
[ { "enrollmentId": "enr_0094", "courseId": "crs_ai101", "academicYear": "2023-2024", "semester": 1, "practicalMark": 18, "totalMark": 57, "result": "fail", "allowedReasons": ["failed", "improvement"], "existingRequestId": "req_0009" } ]
```

### `GET /requests?status=underReview&type=practicalRetake&page=1&pageSize=20`
الطالب: طلباته فقط. الدكتور/المعيد: (قراءة، حسب قرار Q-03) طلبات التعويض المقبولة لطلاب موادّه/فئاته عبر `GET /practical-sections/{id}/requests`. → صفحة من كائنات Request (يمكن حذف `statusHistory` في القائمة لتخفيف الحجم).

### `GET /requests/{id}`
→ Request كامل.

### `POST /requests/{id}/cancel` *(بانتظار قرار Q-02)*
→ `200` Request بحالة `cancelled`، أو `409 REQUEST_INVALID_TRANSITION`.

### (إدارة) `GET /admin/requests?status=submitted&courseId=…&q=…`
### (إدارة) `PATCH /admin/requests/{id}/status`
```json
{ "to": "rejected", "note": "لم يُرفق ما يثبت العذر. يمكن إعادة التقديم مع الوثيقة خلال أسبوع." }
```
→ `200` Request محدّث. أخطاء: `409 REQUEST_INVALID_TRANSITION`، `422` (ملاحظة مفقودة عند الرفض).

---

## 5. الحضور

### `POST /courses/{courseId}/attendance-sessions` (دكتور / معيد)
```json
// محاضرة (الأدوار المسموحة من allowedSessionTypesByRole — حالياً دكتور المادة فقط)
{ "type": "lecture", "practicalSectionId": null, "title": "المحاضرة 3", "location": "مدرج 2", "qrValidityMinutes": 10 }
// عملي (معيد الفئة، أو دكتور المادة)
{ "type": "practical", "practicalSectionId": "sec_0057", "title": "جلسة العملي 3", "location": "مخبر البرمجيات 1", "qrValidityMinutes": 10 }
```
```json
// 201
{
  "id": "ses_0105", "courseId": "crs_se402", "practicalSectionId": null, "type": "lecture",
  "conductorId": "doc_002", "conductorRole": "doctor",
  "title": "المحاضرة 3", "location": "مدرج 2", "academicYear": "2026-2027", "semester": 1,
  "startedAt": "2026-12-09T10:00:00+03:00", "qrValidityMinutes": 10,
  "qrExpiresAt": "2026-12-09T10:10:00+03:00", "closedAt": null, "status": "open",
  "qrPayload": "uniguide://attendance?d=eyJ2IjoxLCJzaWQiOiJzZXNfMDA5NyIsIm4iOiI5ZjJj…"
}
```
> `qrNonce` **لا يُعاد** في الـ API (يكفي `qrPayload` الموقّع). في ملفات الـ Mock موجود لأن الـ Mock يولّد الرمز بنفسه.

`conductorId`/`conductorRole` يأخذهما الخادم من المستخدم الحالي ولا يُرسلان في الطلب.

أخطاء: `409 ATTENDANCE_SESSION_ALREADY_OPEN` (`details.openSessionId`)، `403 ATTENDANCE_NOT_COURSE_OWNER`، `403 ATTENDANCE_NOT_SECTION_INSTRUCTOR`، `403 ATTENDANCE_SESSION_TYPE_NOT_ALLOWED`، `422 ATTENDANCE_EMPTY_ROSTER`، `422 ATTENDANCE_SECTION_REQUIRED`، `422 ATTENDANCE_PRACTICAL_NOT_ALLOWED`.

### `GET /practical-sections/{sectionId}/attendance-sessions?status=closed`
(معيد الفئة / دكتور المادة) → جلسات العملي للفئة فقط.

### `GET /courses/{courseId}/attendance-sessions?academicYear=…&semester=…&status=closed&type=…&sectionId=…`
→ قائمة جلسات مع `presentCount` و`absentCount` و`practicalSectionId`.

### `GET /attendance-sessions/{sessionId}`
→ الجلسة (مع `qrPayload` إن كانت مفتوحة ولصاحبها).

### `GET /attendance-sessions/{sessionId}/live` (Polling كل 5 ثوانٍ)
```json
{
  "sessionId": "ses_0105", "status": "open",
  "qrPayload": "uniguide://attendance?d=…", "qrExpiresAt": "2026-12-09T10:10:00+03:00",
  "serverTime": "2026-12-09T10:04:12+03:00",
  "presentCount": 1, "rosterCount": 2,
  "recent": [ { "studentId": "stu_007", "fullName": "كريم فادي منصور", "recordedAt": "2026-12-09T10:03:00+03:00" } ]
}
```

### `POST /attendance-sessions/{sessionId}/qr/extend`
```json
{ "minutes": 5 }
```
→ `200` الجلسة المحدثة. خطأ: `422 ATTENDANCE_MAX_DURATION_EXCEEDED`.

### `POST /attendance-sessions/{sessionId}/qr/regenerate`
```json
{ "qrValidityMinutes": 10 }
```
→ `200` الجلسة مع `qrPayload` جديد (القديم يصبح غير صالح).

### `POST /attendance-sessions/{sessionId}/close`
```json
// 200
{ "session": { "...": "…", "status": "closed", "closedAt": "2026-12-09T11:30:00+03:00" }, "presentCount": 1, "absentCount": 1 }
```

### `POST /attendance-sessions/{sessionId}/cancel`
→ `200` الجلسة بحالة `cancelled`.

### `POST /attendance/check-in` (طالب)
```json
// Request
{ "qr": "uniguide://attendance?d=eyJ2IjoxLCJzaWQiOi…", "deviceId": "b7e1…" }
```
```json
// 201
{
  "record": { "id": "att_00193", "sessionId": "ses_0105", "studentId": "stu_007", "status": "present", "method": "qr", "recordedAt": "2026-12-09T10:03:00+03:00", "recordedBy": "stu_007", "note": null },
  "session": { "id": "ses_0105", "title": "المحاضرة 3", "type": "lecture", "practicalSectionId": null },
  "course": { "id": "crs_se402", "code": "SE402", "nameAr": "تطوير تطبيقات الموبايل" }
}
```
```json
// 409
{ "error": { "code": "ATTENDANCE_ALREADY_CHECKED_IN", "message": "تم تسجيل حضورك مسبقاً", "details": { "recordedAt": "2026-12-09T10:03:00+03:00" }, "traceId": "…" } }
```
أخطاء أخرى: `400 ATTENDANCE_QR_INVALID`، `410 ATTENDANCE_QR_EXPIRED`، `409 ATTENDANCE_SESSION_CLOSED`، `403 ATTENDANCE_NOT_ENROLLED`، `403 ATTENDANCE_WRONG_SECTION` (`details.sectionName`)، `429 RATE_LIMITED` (أكثر من 10 محاولات بالدقيقة).

### `GET /attendance-sessions/{sessionId}/roster` (دكتور / معيد الفئة)
```json
[
  { "student": { "id": "stu_007", "universityId": "20231007", "fullName": "كريم فادي منصور" }, "record": { "status": "present", "method": "qr", "recordedAt": "…", "recordedBy": "stu_007", "note": null } },
  { "student": { "id": "stu_008", "universityId": "20231008", "fullName": "لمى عماد الحسن" }, "record": null }
]
```
`record: null` = لم يسجّل بعد (في جلسة مفتوحة).

### `PUT /attendance-sessions/{sessionId}/records/{studentId}` (دكتور المادة / معيد الفئة — تعديل يدوي)
```json
{ "status": "present", "note": "حضور مؤكَّد؛ تعذّر مسح الرمز" }
```
→ `200` السجل بعد التعديل (`method: "manual"`).

### `GET /courses/{courseId}/attendance/summary` (دكتور)
```json
{
  "courseId": "crs_se301", "heldSessions": 4, "averageAttendance": 0.63, "maxAbsenceRatio": 0.25,
  "sessions": [ { "sessionId": "ses_0087", "title": "المحاضرة 1", "startedAt": "…", "type": "lecture", "practicalSectionId": null, "attendanceRate": 0.5 } ],
  "sections": [ { "sectionId": "sec_0057", "nameAr": "الفئة 1", "instructorId": "ta_001", "heldSessions": 2, "averageAttendance": 0.5 } ],
  "students": [
    { "studentId": "stu_005", "universityId": "20241005", "fullName": "محمد سامي الزعبي", "practicalSectionId": "sec_0057", "present": 1, "absent": 3, "absenceRatio": 0.75, "level": "overLimit",
      "byType": { "lecture": { "held": 2, "absent": 1 }, "practical": { "held": 2, "absent": 2 } } }
  ]
}
```

### `GET /students/me/attendance?courseId=…`
```json
[
  {
    "courseId": "crs_se301", "heldSessions": 4, "present": 1, "absent": 3, "absenceRatio": 0.75, "level": "overLimit",
    "practicalSectionId": "sec_0057",
    "records": [ { "sessionId": "ses_0087", "title": "المحاضرة 1", "type": "lecture", "practicalSectionId": null, "startedAt": "…", "status": "absent", "method": "system" },
                 { "sessionId": "ses_0088", "title": "جلسة العملي 1", "type": "practical", "practicalSectionId": "sec_0057", "startedAt": "…", "status": "absent", "method": "system", "makeupRequestId": "req_0001" } ]
  }
]
```
كل سجل يحمل `practicalSectionId` الذي سُجّل فيه (لقطة). مثال طالب منقول (`stu_018`, NE101): سجل `ses_0037` بـ `sec_0047`، وسجل `ses_0039` بـ `sec_0046`، و`heldSessions: 4`.

---

## 6. العلامات

### `GET /courses/{courseId}/grades?academicYear=2026-2027&semester=1` (دكتور)
```json
{
  "courseId": "crs_se402", "academicYear": "2026-2027", "semester": 1, "version": 7,
  "practicalMaxMark": 30, "theoryMaxMark": 70, "passMark": 60,
  "rows": [
    {
      "student": { "id": "stu_007", "universityId": "20231007", "fullName": "كريم فادي منصور" },
      "enrollmentId": "enr_0041", "practicalSectionId": "sec_0058",
      "entry": { "id": "grd_0034", "practicalMark": 21, "theoryMark": null, "totalMark": null, "result": null, "status": "published",
                 "publishedAt": "2026-12-03T13:00:00+03:00", "updatedAt": "2026-12-02T18:30:00+03:00",
                 "practicalEnteredById": "ta_002", "practicalEnteredByRole": "teachingAssistant", "practicalApprovalStatus": "approved",
                 "practicalApprovedById": "doc_002", "practicalApprovedAt": "2026-12-03T13:00:00+03:00", "practicalReviewNote": null,
                 "theoryEnteredById": null }
    }
  ],
  "pendingApproval": [ { "sectionId": "sec_0058", "teachingAssistantId": "ta_002", "count": 0 } ]
}
```
`entry: null` = لا توجد علامة بعد.

### `PUT /courses/{courseId}/grades` (حفظ مسودة — Bulk upsert)
```json
{
  "academicYear": "2026-2027", "semester": 1, "version": 7,
  "changes": [
    { "studentId": "stu_007", "practicalMark": 27, "theoryMark": 55 },
    { "studentId": "stu_008", "theoryMark": 61, "amendReason": null }
  ]
}
```
- الحقل غير المرسل = بدون تغيير؛ `null` صريح = مسح القيمة.
- `amendReason` مطلوب إن كان السجل منشوراً (حسب قرار Q-08).
- الدكتور: `practicalMark` مسموح فقط لطلاب الفئات التي لا معيد لها، أو لسجل `pendingApproval` أثناء المراجعة؛ ويُعتبر `approved`.
→ `200` GradeSheet كامل بـ `version` جديد. أخطاء: `409 GRADES_VERSION_CONFLICT`، `422 VALIDATION_FAILED` (`fieldErrors: {"changes[0].practicalMark": "GRADE_OUT_OF_RANGE"}`)، `409 GRADES_TERM_LOCKED`.

### `POST /courses/{courseId}/grades/publish`
```json
{ "academicYear": "2026-2027", "semester": 1, "scope": "selected", "entryIds": ["grd_0034", "grd_0044"] }
```
`scope`: `allComplete` · `practicalOnly` · `selected`.
→ `200 { "publishedCount": 2, "skippedNotApproved": 0, "sheet": { … } }`. السجلات التي عمليها غير `approved` تُستبعد وتُعدّ في `skippedNotApproved`. خطأ: `409 GRADES_NOTHING_TO_PUBLISH`.

### علامات العملي للفئة (معيد الفئة؛ والدكتور للقراءة والاعتماد)

#### `GET /practical-sections/{sectionId}/grades`
```json
{
  "sectionId": "sec_0053", "courseId": "crs_se101", "practicalMaxMark": 30, "version": 3,
  "rows": [ { "student": { "id": "stu_001", "universityId": "20261001", "fullName": "علي حسن الشامي" },
              "entryId": "grd_0001", "practicalMark": 21, "practicalApprovalStatus": "pendingApproval", "practicalReviewNote": null } ]
}
```
المعيد لا يستلم `theoryMark` ولا `totalMark`.

#### `PUT /practical-sections/{sectionId}/grades`
```json
{ "version": 3, "changes": [ { "studentId": "stu_001", "practicalMark": 22 } ] }
```
مسموح للصفوف `draft`/`returned` فقط، وإلا `409 GRADES_PRACTICAL_LOCKED`. أخطاء: `403 GRADES_NOT_SECTION_INSTRUCTOR`، `422 VALIDATION_FAILED`.

#### `POST /practical-sections/{sectionId}/grades/submit`
```json
{ "entryIds": null }
```
`null` = كل الصفوف المكتملة بحالة `draft`/`returned`. → `200 { "submittedCount": 1 }` + إشعار `practicalGradesSubmitted` لدكتور المادة. خطأ: `409 GRADES_NOTHING_TO_SUBMIT`.

#### `POST /practical-sections/{sectionId}/grades/approve` (دكتور المادة)
```json
{ "entryIds": ["grd_0001"] }
```
→ `200 { "approvedCount": 1 }` + إشعار `practicalGradesApproved` للمعيد.

#### `POST /practical-sections/{sectionId}/grades/return` (دكتور المادة)
```json
{ "entryIds": ["grd_0001"], "note": "يرجى مراجعة علامة الطالب، لا تطابق كشف المخبر." }
```
→ `200 { "returnedCount": 1 }` + إشعار `practicalGradesReturned`. الملاحظة إلزامية.

### `POST /courses/{courseId}/grades/import` · `POST /practical-sections/{sectionId}/grades/import` *(اختياري — تحليل على الخادم)*
`multipart/form-data` (`file`) → `200` معاينة بنفس شكل `ImportPreview` المحلي:
```json
{ "validRows": [ { "row": 2, "studentId": "stu_007", "practicalMark": 26, "theoryMark": null } ], "errors": [ { "row": 5, "universityId": "20239999", "code": "IMPORT_STUDENT_NOT_ENROLLED" } ], "warnings": [] }
```
في الـ MVP التحليل محلي، وهذا الـ Endpoint محجوز.

### `GET /courses/{courseId}/grades/template.xlsx`
→ ملف القالب معبأ بالطلاب (اختياري؛ القالب يُولَّد محلياً في الـ MVP).

### `GET /students/me/grades` (طالب — المنشور فقط)
```json
[
  {
    "id": "grd_0034", "courseId": "crs_se402",
    "course": { "code": "SE402", "nameAr": "تطوير تطبيقات الموبايل", "nameEn": "Mobile Application Development", "creditHours": 4, "hasPractical": true, "practicalMaxMark": 30, "theoryMaxMark": 70 },
    "academicYear": "2026-2027", "semester": 1,
    "practicalMark": 21, "theoryMark": null, "totalMark": null, "result": null,
    "status": "published", "publishedAt": "2026-12-03T13:00:00+03:00"
  }
]
```
التجميع والمعدّلات تُحسب في التطبيق (أو يضيف الخادم لاحقاً `GET /students/me/grades/summary`).

---

## 7. الإشعارات

### `GET /notifications?unreadOnly=false&page=1`
→ صفحة من:
```json
{ "id": "ntf_0001", "userId": "stu_005", "type": "requestStatusChanged", "title": "تحديث على طلبك", "body": "أصبحت حالة الطلب OW-2026-000001: قيد المراجعة", "refType": "request", "refId": "req_0001", "isRead": true, "createdAt": "2026-11-17T10:00:00+03:00" }
```

### `GET /notifications/unread-count` → `{ "count": 3 }`
### `POST /notifications/{id}/read` → `204`
### `POST /notifications/read-all` → `204`

### `POST /devices` (تسجيل FCM token)
```json
{ "deviceId": "b7e1…", "platform": "android", "fcmToken": "fcm…", "locale": "ar" }
```
### `DELETE /devices/{deviceId}` (عند تسجيل الخروج)

**Payload الإشعار (FCM data):**
```json
{ "type": "requestStatusChanged", "refType": "request", "refId": "req_0001", "notificationId": "ntf_0001" }
```
التطبيق يحوّله إلى مسار عبر `NotificationRouter` (`request` → `/student/requests/{refId}`).

**أنواع الإشعارات (`type`):**

| type | المستلم | refType | المسار |
|---|---|---|---|
| `requestStatusChanged` | طالب | `request` | `/student/requests/{refId}` |
| `gradesPublished` | طالب | `course` | `/student/grades` |
| `attendanceWarning` | طالب | `course` | `/student/attendance/{refId}` |
| `practicalGradesSubmitted` | دكتور المادة | `practicalSection` | `/doctor/courses/{courseId}/sections/{refId}/practical-review` |
| `practicalGradesApproved` | معيد | `practicalSection` | `/ta/sections/{refId}/grades` |
| `practicalGradesReturned` | معيد | `practicalSection` | `/ta/sections/{refId}/grades` |
| `gradesDeadlineReminder` | دكتور المادة | `term` (`2026-2027_1`) | `/doctor` (بطاقة موعد الاعتماد) |
| `practicalGradesEntryReminder` | معيد | `term` | `/ta/sections` |
| `sectionTransferred` | طالب / معيد الفئة الجديدة | `course` / `practicalSection` | `/student/courses/{refId}` / `/ta/sections/{refId}` |

---

## 8. ملاحظات للـ Backend

- **الصلاحيات ونطاق البيانات** على الخادم (انظر [03](03-user-roles-and-permissions.md)).
- **قيود فريدة**: (`sessionId`, `studentId`)، (`studentId`, `courseId`, `academicYear`, `semester`)، (`courseId`, `academicYear`, `semester`, `code`) للفئة، (`academicYear`, `semester`) لموعد الاعتماد، `referenceNumber`، `universityId`، `employeeId` (مشترك بين الدكاترة والمعيدين).
- **فئة واحدة لكل طالب**: `Enrollment.practicalSectionId` إلزامي إذا كانت المادة فيها عملي، ويجب أن تكون الفئة لنفس المادة والفصل.
- **طلب مفتوح واحد** لكل (`studentId`, `type`, هدف الطلب): `sessionId` للتعويض، `enrollmentId` لإعادة العملي.
- **مهام مجدولة**: إغلاق الجلسات بعد 3 ساعات، حذف المرفقات اليتيمة، تنبيهات الغياب، **تذكيرات موعد الاعتماد** يومياً الساعة 8 (D-3 وD-1، مع مفتاح منع تكرار `userId + term + day`).
- **النقل بين الفئات**: Transaction واحدة (`SectionTransfer` + `enrollment` + `grade`)، و`SectionTransfer` للإضافة فقط (Append-only). سجلات الحضور تحفظ `practicalSectionId` وقت التسجيل ولا تُحدَّث.
- **الجلسة**: `conductorId` بلا FK مباشر (دكتور أو معيد حسب `conductorRole`)؛ قيود النوع لكل دور في طبقة الصلاحيات من `allowedSessionTypesByRole`.
- **Rate limiting** على `/auth/login` و`/attendance/check-in`.
- **سجل تدقيق** لكل: انتقال حالة طلب، تعديل يدوي للحضور، تعديل علامة منشورة، نشر علامات، اعتماد/إرجاع علامات العملي، تغيير معيد الفئة أو نقل طالب بين الفئات.
- **بديل Firebase**: Collections بنفس أسماء الكيانات؛ `checkIn` و`publish` و`changeStatus` كـ Cloud Functions (Callable) لأنها تحتاج تحقق خادم؛ Security Rules تطبّق `own`/`taught`/`section`.
