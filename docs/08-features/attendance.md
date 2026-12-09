# ميزة: تسجيل الحضور وتفقّده (Attendance)

المتطلبات: FR-20 … FR-35 (مع FR-29b, FR-29c) · القصص: US-20 … US-32 · نقل الطالب بين الفئات: [practical-sections.md](practical-sections.md) · البيانات: [AttendanceSession](../05-data-model.md#39-attendancesession--attendance_sessionsjson) · [PracticalSection](../05-data-model.md#36-practicalsection-فئة-عملية--practical_sectionsjson)

## 1. نظرة عامة

- **المحاضرات (النظري)** ترتبط **بالمادة**: يفتحها دكتور المادة، وتشمل كل الطلاب المسجلين.
- **جلسات العملي** ترتبط **بالفئة العملية** (`PracticalSection`): يفتحها **معيد الفئة**، أو دكتور المادة إن لم يكن للفئة معيد (أو كبديل)، وتشمل طلاب الفئة فقط.
- يظهر **QR Code** صالح لمدة محددة، و**الطالب** يمسحه فيُسجَّل حضوره.
- عند **إغلاق** الجلسة يُسجَّل كل طالب من قائمتها (Roster) لم يحضر كغائب.
- المدرّس (دكتور/معيد) يعدّل يدوياً ويرى الإحصائيات ضمن نطاقه؛ الطالب يرى سجله ونسبة غيابه.

| | محاضرة (`lecture`) | عملي (`practical`) |
|---|---|---|
| ترتبط بـ | `courseId` | `courseId` + `practicalSectionId` |
| يديرها (`conductorId`) | دكتور المادة | معيد الفئة، أو دكتور المادة |
| الـ Roster | كل المسجلين في المادة للفصل | المسجلون في الفئة **وقت فتح الجلسة** |
| `record.practicalSectionId` | `null` | فئة الجلسة (لقطة لا تتغير) |

> **البنية مرنة والقيد في الصلاحيات (DEC-12):** `conductorId` يقبل أي عضو هيئة تدريسية لأي نوع. ما يسمح به التطبيق لكل دور يأتي من `AppConfig.attendance.allowedSessionTypesByRole` (المعيد: `practical` فقط)، ويطبّقه `SessionPolicy` في الـ Domain والخادم.
| جلسة مفتوحة واحدة لكل | مادة | فئة |

## 2. محتوى رمز QR

```text
uniguide://attendance?d=<base64url(JSON)>
```

```json
{ "v": 1, "sid": "ses_0105", "n": "9f2c4e1ab07d3c55", "exp": 1796800200, "sig": "<HMAC-SHA256 base64url>" }
```

| الحقل | المعنى |
|---|---|
| `v` | إصدار الصيغة (للتوافق المستقبلي) |
| `sid` | معرّف الجلسة |
| `n` | الـ Nonce الحالي للجلسة (`qrNonce`) — يتغير عند "رمز جديد" فيُبطل القديم |
| `exp` | وقت الانتهاء (Unix seconds) — للعرض والتحقق المبدئي فقط |
| `sig` | توقيع الخادم على `v|sid|n|exp` (في وضع API). في الـ Mock = `"mock"` |

**مبدأ أمني:** الطالب لا يثق بمحتوى الرمز؛ يرسله كما هو إلى `POST /attendance/check-in`، والخادم هو من يتحقق من: التوقيع، تطابق `n` مع الـ Nonce الحالي، الانتهاء حسب **وقت الخادم**، انتماء الطالب لقائمة الجلسة (المادة أو الفئة)، وعدم التكرار. الـ `MockAttendanceRepository` يطبق نفس الخطوات محلياً.

### الحد من مشاركة الرمز (لقطة شاشة لزميل غائب)
| الإجراء | الحالة |
|---|---|
| صلاحية قصيرة (افتراضي 10 دقائق) | ✅ MVP |
| زر "رمز جديد" يُبطل القديم | ✅ MVP |
| تدوير تلقائي للرمز كل 30 ثانية أثناء العرض | ⚙️ خيار في الإعدادات (افتراضياً معطّل في MVP) — Q-06 |
| ربط الحساب بجهاز واحد (Device binding) | 🔮 لاحقاً — Q-07 |
| التحقق من الموقع/شبكة Wi-Fi الكلية | 🔮 لاحقاً — Q-07 |
| المسح من داخل التطبيق فقط (رمز بمخطط `uniguide://` لا يفيد خارج التطبيق) | ✅ MVP |

## 3. التدفق — الدكتور والمعيد

### 3.1 فتح جلسة
1. **الدكتور:** تفاصيل المادة → "جلسة جديدة". **المعيد:** تفاصيل الفئة → "جلسة عملي جديدة".
2. النموذج: النوع (الخيارات من `allowedSessionTypesByRole`: الدكتور `lecture`/`practical`، والمعيد `practical` فقط فيُخفى الحقل)، **الفئة** (إلزامية للعملي: المعيد يرى فئاته فقط، والدكتور كل فئات مادته، وتُختار تلقائياً إن وُجدت واحدة)، العنوان (مقترح: "المحاضرة N+1" حسب عدد الجلسات السابقة من نفس النوع)، المكان (اختياري، يُتذكر آخر قيمة)، الصلاحية (1–60 دقيقة، افتراضي 10).
3. `openSession` → الخادم ينشئ الجلسة بحالة `open` و`conductorId = me` و`qrNonce` عشوائي و`qrExpiresAt = now + validity`، ويثبّت الـ Roster من التسجيلات (وفئاتها) **في هذه اللحظة**.
4. الانتقال إلى شاشة العرض الحي (D-05 / T-05)، وهي نفس الشاشة للدكتور والمعيد، وتعرض اسم الفئة للعملي.

### 3.2 العرض الحي
- `watchSession(sessionId)` يبث: الرمز الحالي، `qrExpiresAt`، عدد الحاضرين، آخر 5 أسماء سُجّلت.
- العدّاد التنازلي يُحسب من `qrExpiresAt` مع تعويض فرق الساعة مع الخادم (`serverTimeOffset` من ترويسة `Date`).
- عند الانتهاء: يُخفى الرمز ويظهر "انتهت صلاحية الرمز" مع: **تمديد 5 دقائق** / **رمز جديد** / **إغلاق الجلسة**.
- الشاشة لا تنطفئ (`wakelock_plus`) ويمكن عرضها بملء الشاشة.
- الخروج من الشاشة **لا يغلق** الجلسة؛ تبقى بطاقة "جلسة مفتوحة" في الرئيسية.

### 3.3 الإغلاق
1. "إغلاق الجلسة" + تأكيد → `closeSession`.
2. الخادم: `status = closed`، `closedAt = now`، ولكل طالب في **Roster الجلسة** (المادة للمحاضرة، والفئة للعملي) **بلا سجل** يُنشأ سجل `absent / system`.
3. تُعرض الخلاصة: حاضر X / غائب Y.
4. **إغلاق تلقائي** بعد 3 ساعات من `startedAt` (مهمة على الخادم؛ في الـ Mock يُفحص عند أي قراءة).

### 3.4 التعديل اليدوي
- من تفاصيل الجلسة أو من صفحة حضور الطالب: تبديل حاضر ↔ غائب + ملاحظة اختيارية.
- يُخزَّن: `method = manual`، `recordedBy = <doctorId أو taId>`، `recordedAt = now`، `note`.
- المعيد يعدّل جلسات فئاته فقط؛ والدكتور يعدّل كل جلسات مادته (المحاضرات وكل الفئات).
- مسموح في الجلسات `open` و`closed` للفصل الحالي فقط.
- تعديل "غائب" أثناء جلسة مفتوحة يُنشئ سجلاً `absent/manual`، ولا يُعاد إنشاؤه عند الإغلاق.

### 3.5 الإلغاء
- جلسة فُتحت بالخطأ يمكن **إلغاؤها** (`cancelled`) خلال 15 دقيقة من فتحها إن لم يسجّل أحد، أو مع تأكيد إضافي إن سجّل بعضهم. الجلسات الملغاة **لا تدخل في الإحصائيات**.

## 4. التدفق — الطالب

1. زر المسح (وسط شريط التنقل) → طلب صلاحية الكاميرا عند أول استخدام.
2. `mobile_scanner` يقرأ الرمز → يُرفض فوراً إن لم يبدأ بـ `uniguide://attendance` (رمز غير صالح) دون طلب شبكة.
3. `CheckInWithQrUseCase` → `checkIn(payload)`؛ الماسح يتوقف أثناء الطلب لمنع القراءات المتعددة.
4. النتيجة في S-05: نجاح / تنبيه (مسجّل مسبقاً) / خطأ مع السبب.
5. نجاح → تحديث سجل الحضور ونسبة الغياب للمادة (Invalidate providers).

## 5. حالات الجلسة

```mermaid
stateDiagram-v2
    [*] --> open: openSession
    open --> open: extendQr / regenerateQr
    open --> closed: closeSession / auto-close بعد 3 ساعات
    open --> cancelled: cancelSession
    closed --> [*]
    cancelled --> [*]

    note right of open
        QR صالح فقط إذا:
        status == open و now < qrExpiresAt
        و n == qrNonce الحالي
    end note
```

## 6. حساب الإحصائيات

```text
maxAbsenceRatio      = 0.25  (AppConfig، قابل للتعديل لكل مادة لاحقاً)
nearThreshold        = 0.8 × maxAbsenceRatio = 0.20

لكل (طالب، مادة) في الفصل الحالي:
  held       = الجلسات المغلقة للمادة التي للطالب فيها سجل
             (محاضرات + عملي من أي فئة كان فيها وقت الجلسة؛ الملغاة والمفتوحة لا تُحسب)
             ← حضور ما قبل النقل يبقى محسوباً تلقائياً
  absent     = عدد سجلات absent ضمن هذه الجلسات
  present    = held − absent
  ratio      = held == 0 ? 0 : absent / held
  level      = ratio > 0.25 ? overLimit : ratio >= 0.20 ? nearLimit : ok

لكل جلسة:
  attendanceRate = present / rosterCount     (roster = المادة أو الفئة)

لكل مادة (للدكتور):
  averageAttendance = متوسط attendanceRate للجلسات المغلقة
  overLimitCount    = عدد الطلاب بـ level == overLimit
  bySection         = نفس المؤشرات لجلسات العملي لكل فئة

لكل فئة (للمعيد):
  إحصائيات حضور العملي فقط (جلسات الفئة)، ونسبة غياب كل طالب في العملي
  = سجلاته التي practicalSectionId = هذه الفئة (القادم بالنقل تُحسب له جلسات الفئة بعد وصوله فقط)
```

- يُعرض أيضاً تفصيل حسب النوع (محاضرات / عملي) لأن سياسة الحرمان قد تختلف بينهما (Q-04).
- **المعيد** يرى نسبة الغياب في **العملي** لطلاب فئته فقط؛ النسبة الإجمالية للمادة يراها الدكتور والطالب.
- كل الحسابات في `AttendanceCalculator` (Dart خالص) مع اختبارات وحدة.

## 7. قواعد العمل

| # | القاعدة |
|---|---|
| BR-AT1 | الدكتور يفتح محاضرات لموادّه (`course.doctorId == me`)، وجلسات عملي لأي فئة من موادّه. |
| BR-AT1b | الأنواع المسموحة لكل دور من `allowedSessionTypesByRole` (المعيد: `practical` فقط حالياً)، والمعيد لفئاته فقط (`section.teachingAssistantId == me`). القاعدة في `SessionPolicy` وليست في البنية. |
| BR-AT2 | جلسة `open` واحدة كحد أقصى لكل مادة (محاضرات)، ولكل فئة (عملي). |
| BR-AT3 | نوع `practical` يتطلب `course.hasPractical` و`practicalSectionId` لفئة من نفس المادة والفصل؛ ونوع `lecture` يكون بلا فئة. |
| BR-AT4 | مدة الصلاحية 1–60 دقيقة؛ التمديد بخطوات 5 دقائق ولا يتجاوز مجموع عمر الجلسة 3 ساعات. |
| BR-AT5 | "رمز جديد" يغيّر `qrNonce` ويعيد ضبط `qrExpiresAt`؛ أي رمز قديم يُرفض بـ `ATTENDANCE_QR_INVALID`. |
| BR-AT6 | التسجيل يتطلب: الجلسة `open` + `now < qrExpiresAt` (وقت الخادم) + `n` مطابق + الطالب مسجّل `active` في المادة للفصل الحالي، **وللعملي: مسجّل في فئة الجلسة نفسها**. |
| BR-AT7 | سجل واحد فقط لكل (`sessionId`, `studentId`) — قيد فريد في قاعدة البيانات يحمي من السباق (Race condition) عند المسح المزدوج. |
| BR-AT8 | محاولة تسجيل مكررة تعيد `409 ATTENDANCE_ALREADY_CHECKED_IN` مع وقت التسجيل الأصلي، وتُعرض كتنبيه وليس خطأ. |
| BR-AT9 | الإغلاق يُنشئ سجلات `absent/system` لكل مسجّل بلا سجل. |
| BR-AT10 | التعديل اليدوي مسموح لدكتور المادة (كل جلساتها) ولمعيد الفئة (جلسات فئته)، للفصل الحالي فقط، ويُحفظ من عدّل ومتى. |
| BR-AT11 | الجلسات `cancelled` تُستبعد من كل الحسابات. |
| BR-AT12 | الطالب يُنبَّه (إشعار `attendanceWarning`) عند انتقال مستواه إلى `nearLimit` ثم إلى `overLimit` في أي مادة (مرة واحدة لكل انتقال). |
| BR-AT13 | قبول طلب **جلسة تعويضية** لا يغيّر سجل الغياب تلقائياً في الـ MVP (Q-09). |
| BR-AT14 | عند نقل طالب إلى فئة أخرى (`SectionTransfer`)، تبقى سجلاته السابقة بفئتها القديمة وتُحسب في نسبة المادة الكلية؛ وجلسات العملي القادمة تكون مع الفئة الجديدة (DEC-11). |
| BR-AT15 | `record.practicalSectionId` = فئة الجلسة وقت التسجيل، ولا يُعاد كتابته عند النقل. |
| BR-AT16 | الـ Roster يُحدَّد عند فتح الجلسة؛ نقل طالب أثناء جلسة مفتوحة لا يُخرجه منها (يُطبَّق النقل من الجلسة التالية). |
| BR-AT17 | الجلسة التي لا Roster لها (فئة فارغة) لا تُفتح (`ATTENDANCE_EMPTY_ROSTER`)؛ وإن فُتحت ثم أُفرغت الفئة تُلغى بدل الإغلاق. |

## 8. حالات الخطأ (الطالب عند المسح)

| الحالة | الرمز | HTTP | الرسالة (ar) | النوع |
|---|---|---|---|---|
| رمز ليس من التطبيق / تالف / توقيع خاطئ | `ATTENDANCE_QR_INVALID` | 400 | رمز غير صالح | خطأ |
| الجلسة غير موجودة | `ATTENDANCE_SESSION_NOT_FOUND` | 404 | الجلسة غير موجودة | خطأ |
| الرمز منتهي | `ATTENDANCE_QR_EXPIRED` | 410 | انتهت صلاحية الرمز، اطلب من الدكتور تجديده | خطأ |
| رمز قديم (Nonce مختلف) | `ATTENDANCE_QR_INVALID` | 400 | هذا الرمز لم يعد صالحاً، امسح الرمز الحالي | خطأ |
| الجلسة مغلقة | `ATTENDANCE_SESSION_CLOSED` | 409 | تم إغلاق هذه الجلسة | خطأ |
| غير مسجّل في المادة | `ATTENDANCE_NOT_ENROLLED` | 403 | أنت غير مسجّل في هذه المادة | خطأ |
| جلسة عملي لفئة أخرى | `ATTENDANCE_WRONG_SECTION` | 403 | هذه الجلسة لفئة {sectionName}، وأنت مسجّل في {mySectionName} | خطأ |
| مسجّل مسبقاً | `ATTENDANCE_ALREADY_CHECKED_IN` | 409 | تم تسجيل حضورك مسبقاً الساعة 10:03 | تنبيه |
| لا اتصال | — | — | لا يوجد اتصال؛ تسجيل الحضور يتطلب الإنترنت | خطأ + إعادة المحاولة |
| صلاحية الكاميرا مرفوضة | — | — | نحتاج الكاميرا لمسح رمز الحضور | شاشة شرح + فتح الإعدادات |

**أخطاء الدكتور/المعيد:** `ATTENDANCE_SESSION_ALREADY_OPEN` (409) مع `openSessionId`، `ATTENDANCE_NOT_COURSE_OWNER` (403)، `ATTENDANCE_NOT_SECTION_INSTRUCTOR` (403: معيد يفتح جلسة لفئة ليست له أو جلسة محاضرة)، `ATTENDANCE_SECTION_REQUIRED` (422: جلسة عملي بلا فئة)، `ATTENDANCE_SESSION_TYPE_NOT_ALLOWED` (403: نوع غير مسموح لدور المستخدم حسب الإعداد)، `ATTENDANCE_EMPTY_ROSTER` (422)، `ATTENDANCE_PRACTICAL_NOT_ALLOWED` (422)، `ATTENDANCE_MAX_DURATION_EXCEEDED` (422)، `ATTENDANCE_TERM_LOCKED` (409) عند تعديل فصل سابق.

## 9. مخططات التسلسل

### 9.1 فتح الجلسة والعرض الحي

```mermaid
sequenceDiagram
    actor D as المعيد (أو الدكتور)
    participant UI as OpenSession / LiveQr
    participant C as LiveSessionController
    participant R as AttendanceRepository
    participant B as Backend / MockDatabase

    D->>UI: النوع practical + الفئة + العنوان + المدة → ابدأ
    UI->>R: openSession(courseId, practical, sectionId, title, 10min)
    R->>B: POST /courses/{id}/attendance-sessions {practicalSectionId}
    B->>B: تحقق BR-AT1..AT3 (هل أنا معيد الفئة أو دكتور المادة؟)، توليد nonce، exp
    B-->>R: 201 Session(open, qrPayload, qrExpiresAt)
    R-->>UI: انتقال إلى /{role}/sessions/{sid}/live
    UI->>C: watchSession(sid)
    loop كل 5 ثوانٍ (Polling) أو WebSocket لاحقاً
        C->>R: getLiveState(sid)
        R->>B: GET /attendance-sessions/{sid}/live
        B-->>R: { presentCount, rosterCount, recent[], qrPayload, qrExpiresAt }
        R-->>C: LiveSessionState
        C-->>UI: تحديث العدد والرمز
    end
    D->>UI: تمديد 5 دقائق
    UI->>R: extendQr(sid, 5m)
    R->>B: POST /attendance-sessions/{sid}/qr/extend
    B-->>R: qrExpiresAt جديد
```

### 9.2 مسح الطالب للرمز

```mermaid
sequenceDiagram
    actor S as الطالب
    participant Sc as ScanQrScreen
    participant U as CheckInWithQrUseCase
    participant R as AttendanceRepository
    participant B as Backend / MockDatabase

    S->>Sc: يوجّه الكاميرا للرمز
    Sc->>Sc: قراءة النص، التحقق من البادئة uniguide://attendance
    Sc->>Sc: إيقاف الماسح مؤقتاً
    Sc->>U: call(rawQr)
    U->>U: فك base64url → QrPayload
    U->>R: checkIn(payload)
    R->>B: POST /attendance/check-in { qr: rawQr }
    B->>B: تحقق التوقيع → الجلسة open → n مطابق → now < exp
    B->>B: الطالب ضمن Roster (المادة / الفئة)؟ → INSERT (sessionId, studentId) UNIQUE
    alt نجاح
        B-->>R: 201 { record, course, session }
        R-->>Sc: CheckInResult.success
        Sc-->>S: ✅ تم تسجيل حضورك — تطوير تطبيقات الموبايل، المحاضرة 3
    else مسجّل مسبقاً
        B-->>R: 409 ATTENDANCE_ALREADY_CHECKED_IN {recordedAt}
        R-->>Sc: CheckInResult.alreadyCheckedIn
        Sc-->>S: ℹ️ تم تسجيل حضورك مسبقاً الساعة 10:03
    else منتهي / غير مسجّل / فئة أخرى / غير صالح
        B-->>R: 410 / 403 / 400
        R-->>Sc: throw BusinessRuleException(code)
        Sc-->>S: ❌ الرسالة المناسبة + إعادة المسح
    end
```

### 9.3 الإغلاق وتسجيل الغياب

```mermaid
sequenceDiagram
    actor D as الدكتور أو المعيد
    participant R as AttendanceRepository
    participant B as Backend / MockDatabase
    participant N as Notifications

    D->>R: closeSession(sid)
    R->>B: POST /attendance-sessions/{sid}/close
    B->>B: status = closed, closedAt = now
    B->>B: لكل طالب في Roster (المادة أو الفئة) بلا سجل → INSERT absent/system
    B->>B: إعادة حساب مستوى الغياب للطلاب الغائبين
    opt طالب انتقل إلى nearLimit أو overLimit
        B->>N: attendanceWarning للطالب
    end
    B-->>R: SessionSummary { present: 1, absent: 1 }
    R-->>D: خلاصة الإغلاق
```

## 10. أمثلة من البيانات التجريبية

| السيناريو | البيانات |
|---|---|
| جلسة مفتوحة الآن | `ses_0105` — محاضرة `SE402` (د. رنا الخطيب)، "المحاضرة 3"، الرمز ينتهي 10:10 يوم 2026-12-09، سجّل فيها `stu_007` |
| فئتان لمادة واحدة | `SE402`: الفئة 1 (`sec_0058`، م. سلمى قباني) والفئة 2 (`sec_0059`، يتولاها د. رنا الخطيب)؛ كذلك `SE101`, `AI301`, `NE101` |
| جلسات فتحها معيد | 22 جلسة عملي `conductorRole: "teachingAssistant"`، مثل جلسات `sec_0057` (SE301، م. أحمد ديب) |
| متجاوز للغياب | `stu_005` في `SE301` و`SE302` (3 من 4)؛ `stu_017` في `NE101` (2 من 4)؛ `stu_004` في `SE202` |
| تعديل يدوي | سجلات `method: "manual"` و`recordedBy` = الدكتور أو المعيد |
| غياب مرتبط بطلب تعويض | الجلسة `ses_0036` (عملي NE101، الفئة 1) لـ `stu_017` (الطلبان `req_0002`/`req_0003`) |
| طالب منقول بين الفئات | `stu_018` في NE101 (`trf_0001`، 2026-11-24): سجلها في `ses_0037` يحمل `sec_0047` (قبل النقل)، وفي `ses_0039` يحمل `sec_0046` (بعده) |
| جلسة ملغاة | `ses_0040` (عملي NE101 الفئة 2، 2026-12-02): أُلغيت لأن الفئة أصبحت فارغة بعد النقل، فلا سجلات لها ولا تُحسب |

> لتجربة الرمز المفتوح في الـ Mock: اضبط الوقت المحاكى (أدوات التطوير) على 2026-12-09 10:05، أو افتح جلسة جديدة.
