# ميزة: خدمة النافذة الواحدة (One-Window Requests)

المتطلبات: FR-10 … FR-19, FR-70 · القصص: US-10 … US-16 · البيانات: [Request](../05-data-model.md#311-request--requestsjson)

## 1. نظرة عامة

خدمة **طلبات عامة (Generic Requests)**: كل الطلبات تشترك في الكيان نفسه، ودورة الحياة، والقائمة، وشاشة التفاصيل، والـ Timeline. ما يميز كل نوع:
1. **تعريف النوع** (`RequestType`): بماذا يرتبط (جلسة / تسجيل / لا شيء)؟
2. **إعدادات النوع** (`RequestTypeSettings`): شروطه القابلة للتعديل (مهلة، فترة تقديم…).
3. **الـ `payload`**: حقوله الخاصة.
4. **قاعدة الأهلية** (`EligibilityRule`) و**ويدجت النموذج**.

الأنواع المفعّلة (قرار DEC-06 — Q-16):

| النوع | الاسم | لمن | يرتبط بـ |
|---|---|---|---|
| `makeupSession` | **جلسة تعويضية** | طالب غاب عن **جلسة عملي محددة** | الجلسة (`sessionId`) |
| `practicalRetake` | **إعادة العملي** | طالب **رسب** في العملي/المادة، أو يريد **إعادة** العملي لتحسين علامته | المادة + الفصل (`enrollmentId`) |

## 2. قابلية التوسع: إضافة نوع طلب جديد

```mermaid
flowchart LR
    A[1. قيمة في RequestTypeKey] --> B[2. subclass لـ RequestPayload<br/>+ fromJson/toJson]
    B --> C[3. تعريف RequestType<br/>في requestTypeRegistry]
    C --> D[4. إعداداته الافتراضية<br/>في AppConfig.requestTypes]
    D --> E[5. EligibilityRule للنوع]
    E --> F[6. ويدجت النموذج<br/>forms/xxx_form.dart]
    F --> G[7. مفاتيح الترجمة + عرض الـ payload]
```

لا تتغير: قائمة الطلبات، التفاصيل، الـ Timeline، الـ Repository، والـ API (نفس `POST /requests`).

```dart
// requests/domain/entities/request_type.dart
final requestTypeRegistry = <RequestTypeKey, RequestType>{
  RequestTypeKey.makeupSession: const RequestType(
    key: RequestTypeKey.makeupSession,
    target: RequestTarget.session,              // يرتبط بجلسة
    eligibility: MakeupSessionEligibility(),
  ),
  RequestTypeKey.practicalRetake: const RequestType(
    key: RequestTypeKey.practicalRetake,
    target: RequestTarget.enrollment,           // يرتبط بمادة + فصل
    eligibility: PracticalRetakeEligibility(),
  ),
  RequestTypeKey.attendanceCertificate: const RequestType(key: RequestTypeKey.attendanceCertificate, target: RequestTarget.none, ...),
  RequestTypeKey.gradeAppeal:           const RequestType(key: RequestTypeKey.gradeAppeal, target: RequestTarget.gradeEntry, ...),
};

// الشروط القابلة للتعديل تُقرأ من الإعدادات وليس من الكود:
final settings = ref.watch(appConfigProvider).requestTypes[RequestTypeKey.makeupSession]!;
```

## 3. الإعدادات القابلة للتعديل (`AppConfig.requestTypes`)

| النوع | الإعداد | الافتراضي | المعنى |
|---|---|---|---|
| مشترك | `enabled` | `true` | إظهار النوع وقبول طلباته |
| مشترك | `maxAttachments` | 3 | |
| مشترك | `attachmentRequired` | `false` | |
| مشترك | `maxAttachmentBytes` | 5 MB | |
| `makeupSession` | `deadlineDays` | **14** | المهلة من تاريخ الجلسة الفائتة |
| `makeupSession` | `allowedSessionTypes` | `["practical"]` | يمكن لاحقاً السماح بالمحاضرات |
| `practicalRetake` | `submissionWindow` | `{from: 2026-11-01, to: 2026-12-31}` | فترة التقديم التي تحددها الإدارة لكل فصل (`null` = مفتوحة دائماً) |
| `practicalRetake` | `allowImprovement` | `true` | السماح بالإعادة لغير الراسب |
| `practicalRetake` | `requirePublishedPracticalMark` | `true` | لا طلب قبل نشر علامة العملي |
| `practicalRetake` | `eligibleTerms` | `any` | `currentOnly` · `currentAndPrevious` · `any` (أي فصل سابق، كمادة راسبة من سنوات سابقة) |

في الـ Mock تأتي من `AppConfig` (مع إمكانية تعديلها من أدوات التطوير)، ومن `GET /config` في الـ API. الخادم هو المرجع النهائي للتحقق.

## 4. التدفق

### 4.1 طلب جلسة تعويضية (`makeupSession`)

1. المدخل: طلباتي ← "طلب جديد" ← "جلسة تعويضية"، أو **من سجل الحضور مباشرة** بالضغط على جلسة عملي غائب فيها (الجلسة تُعبَّأ تلقائياً).
2. النموذج:

   | الحقل | التحقق |
   |---|---|
   | الجلسة الفائتة | **قائمة جلسات العملي التي سُجّل فيها الطالب غائباً** (من فئته الحالية أو من فئة سابقة قبل النقل)، والمغلقة، وضمن المهلة. لكل جلسة: المادة، الفئة، العنوان، التاريخ، والأيام المتبقية من المهلة |
   | السبب | إلزامي، 10–500 حرف |
   | المرفقات | 0–3 (إعداد) |

3. الإرسال: `payload = { sessionId, practicalSectionId, missedOn }`، و`courseId` من الجلسة.

### 4.2 طلب إعادة العملي (`practicalRetake`)

1. المدخل: "طلب جديد" ← "إعادة العملي"، أو من شاشة علاماتي على مادة فيها عملي.
2. النموذج:

   | الحقل | التحقق |
   |---|---|
   | المادة والفصل | قائمة **تسجيلات** الطالب في مواد فيها عملي، ضمن `eligibleTerms`، بعلامة عملي منشورة. لكل منها: المادة، العام/الفصل، علامة العملي، والنتيجة |
   | سبب الإعادة | `failed` (رسوب) — متاح فقط إن `result == fail`؛ أو `improvement` (تحسين) — متاح إن `allowImprovement` |
   | السبب (نص) | إلزامي، 10–500 حرف |
   | المرفقات | اختيارية |

3. الإرسال: `payload = { enrollmentId, academicYear, semester, retakeReason, practicalMarkAtRequest }`.
4. خارج `submissionWindow`: النوع يظهر معطّلاً مع "فترة التقديم من … إلى …".

### 4.3 المشترك بين النوعين
- `SubmitRequestUseCase`: تحقق محلي ← فحص الأهلية (`EligibilityRule`) ← رفع المرفقات ← إنشاء الطلب بحالة `submitted`.
- المعالجة: الإدارة (الآن: محاكاة الإدارة) `submitted → underReview → approved/rejected`، مع إشعار للطالب عند كل انتقال.
- **إعلام المدرّس (للقراءة):** طلبات `makeupSession` المقبولة تظهر لمدرّس الفئة (المعيد أو الدكتور) في شاشة الفئة كي ينسّق موعد التعويض (عرض فقط — Q-03).

## 5. الحالات

```mermaid
stateDiagram-v2
    [*] --> submitted
    submitted --> underReview: admin
    submitted --> cancelled: student (بانتظار قرار Q-02)
    underReview --> approved: admin
    underReview --> rejected: admin + note
    approved --> [*]
    rejected --> [*]
    cancelled --> [*]
```

## 6. قواعد العمل

### مشتركة
| # | القاعدة |
|---|---|
| BR-R1 | النوع يجب أن يكون `enabled` في الإعدادات. |
| BR-R2 | الانتقالات وفق `allowedTransitions` فقط، وإلا `REQUEST_INVALID_TRANSITION`. |
| BR-R3 | ملاحظة الرفض إلزامية (5 أحرف على الأقل). |
| BR-R4 | الرقم المرجعي `OW-<سنة>-<تسلسل 6 خانات>` يولّده الخادم. |
| BR-R5 | الطلب غير قابل للتعديل بعد إرساله (الإلغاء فقط إن سُمح). |
| BR-R6 | المرفقات وفق إعدادات النوع (العدد، الحجم، JPG/PNG/PDF). |
| BR-R7 | الطالب يرى طلباته فقط. |

### `makeupSession` — جلسة تعويضية
| # | القاعدة |
|---|---|
| BR-MS1 | الجلسة من نوع ضمن `allowedSessionTypes` (عملي افتراضياً)، وبحالة `closed`. |
| BR-MS2 | الجلسة من **فئة الطالب وقت الجلسة**: للطالب سجل فيها (`record.practicalSectionId == session.practicalSectionId`) في الفصل الحالي. بهذا تبقى جلسات الفئة القديمة مؤهلة بعد النقل ([practical-sections.md §4](practical-sections.md#4-أثر-النقل)). |
| BR-MS3 | الطالب **مسجّل غائباً** في الجلسة. |
| BR-MS4 | تاريخ التقديم ≤ تاريخ الجلسة + `deadlineDays` (14). |
| BR-MS5 | لا يوجد طلب `makeupSession` آخر لنفس (`studentId`, `sessionId`) بحالة غير `rejected`/`cancelled`. بعد الرفض يمكن إعادة التقديم ضمن المهلة (مثال: `req_0002` ← `req_0003`). |
| BR-MS6 | قبول الطلب لا يغيّر سجل الغياب تلقائياً في الـ MVP (Q-09). |

### `practicalRetake` — إعادة العملي
| # | القاعدة |
|---|---|
| BR-PR1 | تاريخ التقديم ضمن `submissionWindow` (إن كانت محددة). |
| BR-PR2 | التسجيل للطالب نفسه، في مادة `hasPractical`، وضمن `eligibleTerms`. |
| BR-PR3 | علامة العملي **منشورة** إن `requirePublishedPracticalMark`. |
| BR-PR4 | `retakeReason = failed` يتطلب `result == fail`؛ و`improvement` يتطلب `allowImprovement = true`. |
| BR-PR5 | طلب واحد غير مرفوض لكل (`studentId`, `enrollmentId`). |
| BR-PR6 | `practicalMarkAtRequest` يُسجَّل وقت التقديم للمرجعية (لا يتغير إن عُدّلت العلامة لاحقاً). |

## 7. حالات الخطأ

| الحالة | الرمز | الرسالة (ar) |
|---|---|---|
| النوع معطّل | `REQUEST_TYPE_DISABLED` | هذه الخدمة غير متاحة حالياً |
| الجلسة ليست من فئتك / ليست عملي / غير مغلقة | `REQUEST_SESSION_NOT_ELIGIBLE` | لا يمكن طلب تعويض لهذه الجلسة |
| لست غائباً في الجلسة | `REQUEST_NOT_ABSENT` | سجلك في هذه الجلسة "حاضر"، فلا حاجة للتعويض |
| انتهت مهلة التعويض | `REQUEST_DEADLINE_PASSED` | انتهت مهلة طلب التعويض (14 يوماً من تاريخ الجلسة) |
| خارج فترة إعادة العملي | `REQUEST_OUTSIDE_WINDOW` | فترة تقديم طلبات إعادة العملي من {from} إلى {to} |
| التسجيل غير مؤهل (لا عملي / لا علامة منشورة / فصل غير مسموح) | `REQUEST_ENROLLMENT_NOT_ELIGIBLE` | لا يمكن طلب إعادة العملي لهذه المادة |
| سبب "رسوب" والطالب ناجح / التحسين غير مسموح | `REQUEST_RETAKE_REASON_NOT_ALLOWED` | سبب الإعادة المختار غير متاح لهذه المادة |
| طلب مكرر | `REQUEST_DUPLICATE` | لديك طلب سابق لنفس الجلسة/المادة (مع رابط له) |
| مرفق كبير / نوع غير مدعوم | `ATTACHMENT_TOO_LARGE` / `ATTACHMENT_TYPE_NOT_ALLOWED` | |
| انتقال غير مسموح | `REQUEST_INVALID_TRANSITION` | لا يمكن تغيير حالة الطلب |
| لا اتصال | `NetworkException` | لا يوجد اتصال (يبقى النموذج بمحتواه) |

## 8. مخططات التسلسل

### 8.1 تقديم طلب جلسة تعويضية

```mermaid
sequenceDiagram
    actor S as الطالب
    participant F as MakeupSessionForm
    participant C as NewRequestController
    participant A as AttendanceRepository
    participant U as SubmitRequestUseCase
    participant B as Backend / MockDatabase

    S->>F: فتح "جلسة تعويضية"
    F->>A: getMyMissedPracticalSessions()
    A-->>F: جلسات عملي غائب فيها (فئتي، مغلقة، ضمن المهلة)
    S->>F: يختار الجلسة + السبب + مرفق
    F->>C: submit()
    C->>U: call(draft)
    U->>U: MakeupSessionEligibility.check(settings)
    loop لكل مرفق
        U->>B: POST /attachments
    end
    U->>B: POST /requests {type: makeupSession, courseId, payload: {sessionId, practicalSectionId, missedOn}}
    B->>B: BR-MS1..MS5
    alt مؤهل
        B-->>U: 201 Request(submitted, OW-2026-000010)
        U-->>F: تأكيد + الرقم المرجعي
    else مكرر / خارج المهلة
        B-->>U: 409 REQUEST_DUPLICATE / 422 REQUEST_DEADLINE_PASSED
        U-->>F: رسالة الخطأ
    end
```

### 8.2 تقديم طلب إعادة العملي

```mermaid
sequenceDiagram
    actor S as الطالب
    participant F as PracticalRetakeForm
    participant G as GradesRepository
    participant U as SubmitRequestUseCase
    participant B as Backend / MockDatabase

    S->>F: فتح "إعادة العملي"
    F->>F: هل اليوم ضمن submissionWindow؟
    F->>G: getMyPublishedGrades()
    G-->>F: علامات منشورة
    F->>F: تصفية: مواد فيها عملي + eligibleTerms
    S->>F: يختار المادة/الفصل + سبب الإعادة (رسوب/تحسين)
    F->>U: call(draft)
    U->>B: POST /requests {type: practicalRetake, courseId, payload: {enrollmentId, academicYear, semester, retakeReason, practicalMarkAtRequest}}
    B->>B: BR-PR1..PR5
    B-->>U: 201 Request(submitted)
    U-->>F: تأكيد
```

### 8.3 تغيير الحالة والإشعار

```mermaid
sequenceDiagram
    actor A as الإدارة (أو محاكاة الإدارة)
    participant B as Backend / MockRequestsRepository
    participant N as Notifications
    participant App as تطبيق الطالب
    participant I as مدرّس الفئة

    A->>B: PATCH /admin/requests/{id}/status {to: approved, note}
    B->>B: تحقق الانتقال والملاحظة
    B->>B: statusHistory += {approved, at, by, note}
    B->>N: Notification للطالب
    N-->>App: "أصبحت حالة الطلب OW-…: مقبول"
    opt makeupSession مقبول
        B->>N: إعلام مدرّس الفئة (معيد أو دكتور) — قراءة فقط
        N-->>I: "طلب تعويض مقبول لطالب في فئتك"
    end
```

## 9. أمثلة من البيانات التجريبية

| الطلب | النوع | الطالب | المادة / الربط | الحالة | يوضح |
|---|---|---|---|---|---|
| `req_0001` | makeupSession | محمد سامي الزعبي | SE301 · `ses_0088` (فئة `sec_0057`) | approved | مرفق + ملاحظة قبول |
| `req_0002` ← `req_0003` | makeupSession | عمر مهند الجاسم | NE101 · `ses_0036` (`sec_0046`) | rejected ← underReview | إعادة التقديم بعد الرفض |
| `req_0004` | makeupSession | مصطفى نبيل عيسى | AI301 · `ses_0021` | submitted | قابل للإلغاء/المعالجة |
| `req_0005` | practicalRetake (`improvement`) | لمى عماد الحسن | SE402 · `enr_0052` (2026-2027/1، عملي 18/30) | submitted | إعادة للتحسين في الفصل الحالي |
| `req_0006`, `req_0007`, `req_0008` | makeupSession | | NE401, AI201, SE101 | approved / underReview / rejected | |
| `req_0009` | practicalRetake (`failed`) | تالا جورج عازار | AI101 · `enr_0094` (2023-2024/1، المجموع 57) | underReview | إعادة عملي مادة راسبة من فصل سابق |
