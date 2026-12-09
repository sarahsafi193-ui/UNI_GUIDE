# ميزة: العلامات (Grades)

المتطلبات: FR-40 … FR-49 · القصص: US-40 … US-43 · البيانات: [GradeEntry](../05-data-model.md#38-gradeentry--gradesjson)

## 1. نظرة عامة

- **المعيد** يُدخل **علامات العملي** لطلاب **فئاته** (يدوياً أو باستيراد ملف)، ثم **يرسلها للاعتماد**.
- **دكتور المادة** يملك "كشف علامات" (`GradeSheet`) للمادة كلها: يُدخل **النظري**، و**يعتمد** علامات العملي (أو يرجعها بملاحظة)، ويستطيع إدخال عملي الفئات التي لا معيد لها (معتمدة مباشرة).
- كل الإدخالات **مسودة** (`draft`) لا يراها الطالب حتى **ينشرها الدكتور** (`published`) مع إشعار. **لا يُنشر عملي غير معتمد.**
- **الطالب** يرى المنشور فقط، مجمّعاً حسب العام الدراسي ثم الفصل، مع المعدّلات.

## 2. مكوّنات العلامة

| المادة | `practicalMaxMark` | `theoryMaxMark` | المجموع |
|---|---|---|---|
| فيها عملي (`hasPractical: true`) | 30 | 70 | عملي + نظري = 100 |
| بدون عملي | 0 | 100 | النظري = 100 |

```text
isComplete  = hasPractical ? (practical != null && theory != null) : (theory != null)
totalMark   = isComplete ? (practical ?? 0) + theory : null
result      = totalMark == null ? null : (totalMark >= 60 ? pass : fail)
```

> حد النجاح 60 وعدم وجود حد أدنى للنظري **افتراضات** (A-14, Q-11). المنطق معزول في `GradeCalculator` ليسهل تعديله.

## 3. التدفق — المعيد (علامات العملي)

### 3.1 كشف عملي الفئة
1. فئاتي ← الفئة ← تبويب "علامات العملي" ← `getSectionPracticalSheet(sectionId)`.
2. الجدول: الرقم الجامعي | الاسم | العملي (/30) | حالة الاعتماد (`draft` / `pendingApproval` / `approved` / `returned`).
3. الإدخال اليدوي والاستيراد كما في §4.2 و§4.3، لكن **لعمود العملي فقط** ولطلاب الفئة فقط (صف لطالب من خارج الفئة في ملف الاستيراد ← `IMPORT_STUDENT_NOT_IN_SECTION`).
4. "حفظ" ← `savePracticalDraft(sectionId, changes)`.
5. **"إرسال للاعتماد"** ← `submitPracticalForApproval(sectionId)`: كل الصفوف المكتملة بحالة `draft` أو `returned` تصبح `pendingApproval`، ويُشعَر دكتور المادة (`practicalGradesSubmitted`).
6. بعد الإرسال تُقفل الصفوف للمعيد (قراءة فقط) حتى تُعاد إليه (`returned`) بملاحظة الدكتور، فيصححها ويعيد الإرسال.

```mermaid
stateDiagram-v2
    [*] --> draft: المعيد يُدخل
    draft --> pendingApproval: إرسال للاعتماد
    pendingApproval --> approved: الدكتور يعتمد
    pendingApproval --> returned: الدكتور يرجع + ملاحظة
    returned --> pendingApproval: المعيد يصحح ويعيد الإرسال
    [*] --> approved: الدكتور يُدخل عملي فئة بلا معيد
    approved --> [*]: قابل للنشر
```

## 4. التدفق — الدكتور

### 4.1 كشف العلامات
1. تفاصيل المادة → تبويب "العلامات" → `getGradeSheet(courseId, currentTerm)`.
2. الخادم يعيد صفاً لكل طالب `active` في المادة، مع السجل إن وُجد (أو قيم فارغة).
3. الجدول: الرقم الجامعي | الاسم | **الفئة** | العملي (+ شارة حالة الاعتماد) | النظري | المجموع (محسوب) | النتيجة | الحالة (مسودة/منشور/فارغ). فلتر حسب الفئة.
4. **شريط "بانتظار الاعتماد"**: إن وُجدت فئات أرسل معيدوها علامات العملي، تظهر بطاقة لكل فئة: "م. أحمد ديب أرسل عملي الفئة 1 (1 طالب)" مع: **اعتماد الكل** / **مراجعة** / **إرجاع بملاحظة**.
5. شريط ملخص: عدد المكتمل، المسودات، بانتظار الاعتماد، المنشور، الناجحين، المتوسط.

### 4.2 الإدخال اليدوي
- حقول رقمية مع تحقق فوري؛ الانتقال بين الحقول بـ "التالي" في لوحة المفاتيح (عمودياً).
- كل تعديل يُسجَّل في الحالة المحلية للـ `GradeSheetController` (Dirty rows) **ويُحفظ تلقائياً محلياً** (NFR-32).
- "حفظ كمسودة" → `saveDraft(changes)` يرسل الصفوف المعدّلة فقط.
- الدكتور يعدّل **النظري** لكل الطلاب، و**العملي** لطلاب الفئات التي لا معيد لها (معتمد مباشرة). عملي فئة لها معيد يظهر للقراءة، ويمكن للدكتور تعديله أثناء المراجعة (`pendingApproval`) فيُعتمد بقيمته الجديدة ويُسجَّل التعديل في سجل التدقيق.
- مغادرة الشاشة مع تغييرات غير محفوظة → حوار: حفظ / تجاهل / إلغاء.

### 4.3 الاستيراد من ملف

**القالب** (يُنزَّل من التطبيق ومعبأ بالطلاب المسجلين):

```csv
universityId,studentName,practicalMark,theoryMark
20231007,كريم فادي منصور,26,
20231008,لمى عماد الحسن,24,
```

| العمود | إلزامي | ملاحظات |
|---|---|---|
| `universityId` | ✅ | مفتاح المطابقة |
| `studentName` | ❌ | للقراءة فقط، **يُتجاهل** عند الاستيراد |
| `practicalMark` | ❌ | فارغ = لا تغيير |
| `theoryMark` | ❌ | فارغ = لا تغيير |

- يُقبل أيضاً عناوين أعمدة بالعربية (`الرقم الجامعي`, `العملي`, `النظري`) عبر خريطة مرادفات.
- XLSX: تُقرأ الورقة الأولى؛ الصف الأول عناوين.
- CSV: ترميز UTF-8 (مع أو بدون BOM)، الفاصل `,` أو `;` (يُكتشف تلقائياً).
- الأرقام العربية الهندية (٠-٩) تُحوَّل إلى 0-9.

**خطوات المعالجة** (`GradesImportParser` → `ImportPreview`):

```mermaid
flowchart TD
    A[اختيار ملف .csv / .xlsx] --> B{الحجم ≤ 2MB<br/>والامتداد مدعوم؟}
    B -- لا --> X1[خطأ: ملف غير مدعوم]
    B -- نعم --> C[قراءة الصفوف]
    C --> D{يوجد عمود universityId؟}
    D -- لا --> X2[خطأ: عمود الرقم الجامعي مفقود]
    D -- نعم --> E[لكل صف: تحقق]
    E --> F[صالح ✅]
    E --> G[خطأ ❌ مع رقم الصف والسبب]
    E --> H[تحذير ⚠️: يغيّر علامة منشورة]
    F & G & H --> I[شاشة المعاينة]
    I -->|تطبيق الصالح| J[دمج في الكشف كمسودة<br/>ثم saveDraft]
```

**أخطاء الصفوف:**

| الرمز | المعنى |
|---|---|
| `IMPORT_STUDENT_NOT_ENROLLED` | الرقم الجامعي غير مسجّل في هذه المادة لهذا الفصل |
| `IMPORT_DUPLICATE_ROW` | الرقم الجامعي مكرر في الملف (يُرفض كل المكرر) |
| `IMPORT_NOT_A_NUMBER` | قيمة غير رقمية |
| `IMPORT_OUT_OF_RANGE` | خارج `0..maxMark` |
| `IMPORT_NOT_INTEGER` | كسر عشري (افتراض: العلامات أعداد صحيحة — A-15) |
| `IMPORT_PRACTICAL_NOT_APPLICABLE` | علامة عملي لمادة بلا عملي |
| `IMPORT_EMPTY_ROW` | صف فارغ (يُتجاهل بصمت) |

### 4.4 اعتماد علامات العملي
1. من شريط "بانتظار الاعتماد" ← مراجعة الفئة: قائمة الطلاب وعلاماتهم (مع تمييز القيم الشاذة: 0، أو العلامة الكاملة).
2. **اعتماد** (للكل أو المحدد) ← `approvePractical(sectionId, entryIds)`: الحالة `approved`، و`practicalApprovedById`/`At`، ويُشعَر المعيد (`practicalGradesApproved`).
3. **إرجاع** ← `returnPractical(sectionId, entryIds, note)` بملاحظة إلزامية: الحالة `returned`، ويُشعَر المعيد (`practicalGradesReturned`).

### 4.5 النشر
1. "نشر" → حوار: عدد السجلات التي ستُنشر + خيار النطاق:
   - **كل السجلات المكتملة** (الافتراضي).
   - **علامة العملي فقط** (سجلات فيها عملي ونظري فارغ) — شائع قبل الامتحان النظري.
   - **المحدد فقط** (تحديد صفوف يدوياً).
2. يجب حفظ المسودات أولاً (الزر معطّل إن وُجدت تغييرات غير محفوظة).
3. **السجلات التي فيها عملي غير معتمد تُستبعد من النشر** تلقائياً، ويذكر الحوار عددها ("2 سجل بانتظار اعتماد العملي لن تُنشر").
4. `publish(courseId, term, entryIds)` → الخادم يغيّر `status = published` و`publishedAt = now`.
5. إشعار `gradesPublished` لكل طالب نُشرت علامته.

### 4.6 تعديل علامة منشورة *(بانتظار قرار Q-08)*
- الاقتراح: مسموح للدكتور خلال الفصل الحالي مع **سبب إلزامي**؛ يبقى السجل `published`، يُضاف `GradeAuditLog`، ويُشعَر الطالب "تم تعديل علامتك في…".
- البديل الأكثر صرامة: يتطلب موافقة الإدارة.

## 5. التدفق — الطالب

1. "علاماتي" → `getMyPublishedGrades()` (الخادم لا يعيد المسودات إطلاقاً).
2. التجميع في الـ Domain: `Map<AcademicTerm, List<GradeEntry>>` مرتبة تنازلياً (الأحدث أولاً).
3. لكل فصل: بطاقة قابلة للطي، تحتوي المواد ومعدّل الفصل.
4. أعلى الشاشة: المعدّل التراكمي + عدد المواد الناجحة/الراسبة.
5. سجل بدون مجموع (عملي فقط منشور): يظهر "العملي: 24/30 — بانتظار النظري".

**المعدّلات** (`GpaCalculator`):

```text
termAverage       = Σ(totalMark × creditHours) / Σ(creditHours)   لسجلات الفصل ذات totalMark != null
cumulativeAverage = نفس المعادلة على كل السجلات المكتملة
```

> المواد الراسبة تدخل في المعدّل، والمادة المعادة تُحسب آخر علامة فيها — افتراضات تحتاج تأكيداً (Q-12).

## 6. الحالات

```mermaid
stateDiagram-v2
    [*] --> empty: طالب مسجّل بلا علامة
    empty --> draft: إدخال / استيراد + حفظ
    draft --> draft: تعديل
    draft --> published: نشر
    published --> published: تعديل مع سبب (Q-08)
    note right of draft: غير مرئي للطالب
    note right of published: مرئي للطالب + إشعار
```

## 7. قواعد العمل

| # | القاعدة |
|---|---|
| BR-G1 | الدكتور يرى ويعدّل علامات مواده فقط (`course.doctorId`). |
| BR-G1b | المعيد يرى ويعدّل **علامة العملي فقط** لطلاب **فئاته** (`section.teachingAssistantId`)، ولا يرى النظري ولا المجموع قبل النشر. |
| BR-G1c | المعيد يعدّل السجل فقط بحالة `draft` أو `returned`. |
| BR-G1d | علامة عملي يُدخلها الدكتور تُعتبر `approved` فوراً. |
| BR-G1e | **لا يُنشر سجل فيه علامة عملي غير `approved`** (إعداد `practicalRequiresDoctorApproval`، افتراضياً `true`). |
| BR-G1f | الإرجاع يتطلب ملاحظة، ويُعرض للمعيد في `practicalReviewNote`. |
| BR-G2 | التعديل مسموح للفصل الحالي فقط؛ الفصول السابقة للقراءة. |
| BR-G3 | `0 ≤ practicalMark ≤ practicalMaxMark` و`0 ≤ theoryMark ≤ theoryMaxMark`، أعداد صحيحة. |
| BR-G4 | مادة بلا عملي: `practicalMark` دائماً `null`. |
| BR-G5 | `totalMark` و`result` يحسبهما الخادم (والـ Mock) وليس العميل؛ العميل يعرض معاينة فقط. |
| BR-G6 | الطالب لا يستلم أي سجل `draft` من الـ API (التصفية على الخادم وليس في الواجهة). |
| BR-G7 | لا يمكن نشر سجل فارغ تماماً. |
| BR-G8 | الخلية الفارغة في ملف الاستيراد لا تمسح قيمة موجودة. لمسح قيمة يُستخدم الإدخال اليدوي. |
| BR-G9 | الاستيراد لا ينشر أبداً؛ النتيجة دائماً مسودة. |
| BR-G10 | الاستيراد الذي يغيّر علامة **منشورة** يظهر كتحذير ويخضع لقاعدة Q-08. |
| BR-G11 | النشر عملية ذرّية (Atomic): إما تُنشر كل السجلات المختارة أو لا شيء. |
| BR-G12 | عند **نقل الطالب** بين الفئات تتبعه علامته: `grade.practicalSectionId` = الفئة الجديدة. العلامة المعتمدة تبقى معتمدة (قراءة فقط في كشف الفئة الجديدة)؛ و`pendingApproval` تبقى كما هي (نفس دكتور المادة)؛ و`draft`/`returned` تنتقل لمسؤولية مدرّس الفئة الجديدة (A-49). |
| BR-G13 | لكل فصل **موعد اعتماد** واحد (`TermGradingDeadline`)؛ تجاوزه **لا يمنع** الإدخال أو الاعتماد أو النشر، بل يُظهر المادة "متأخرة" (`blockEntryAfterDeadline = false`). |
| BR-G14 | التذكير يُرسل فقط لمن لديه عمل متبقٍّ، مرة واحدة لكل (مستخدم، فصل، يوم تذكير)، ولا يُعاد إن فات وقته (لا تذكير متأخر بعد الموعد). |

## 8. حالات الخطأ

| الحالة | الرمز | الرسالة (ar) |
|---|---|---|
| علامة خارج الحدود | `ValidationException{practicalMark: GRADE_OUT_OF_RANGE}` | العلامة يجب أن تكون بين 0 و30 |
| ليست مادتي | `GRADES_NOT_COURSE_OWNER` (403) | لا تملك صلاحية تعديل علامات هذه المادة |
| معيد خارج فئاته / يعدّل النظري | `GRADES_NOT_SECTION_INSTRUCTOR` (403) | لا تملك صلاحية تعديل هذه العلامة |
| المعيد يعدّل سجلاً مرسلاً أو معتمداً | `GRADES_PRACTICAL_LOCKED` (409) | العلامة بانتظار الاعتماد أو معتمدة، ولا يمكن تعديلها |
| نشر سجل عمليه غير معتمد | `GRADES_PRACTICAL_NOT_APPROVED` (409) | لا يمكن النشر قبل اعتماد علامة العملي |
| لا يوجد ما يُرسل للاعتماد | `GRADES_NOTHING_TO_SUBMIT` (409) | لا توجد علامات مكتملة بحالة مسودة أو مُرجعة لإرسالها |
| إرجاع بلا ملاحظة | `ValidationException{note: required}` | اكتب سبب الإرجاع للمعيد |
| فصل مغلق | `GRADES_TERM_LOCKED` (409) | لا يمكن تعديل علامات فصل منتهٍ |
| تعارض (عدّلها شخص/جهاز آخر) | `GRADES_VERSION_CONFLICT` (409) | تم تعديل الكشف من جهاز آخر، يرجى التحديث |
| (تحذير، ليس خطأ) العمل بعد الموعد | — | انتهى موعد اعتماد العلامات في 11/12/2026؛ المادة تظهر متأخرة |
| نشر مع تغييرات غير محفوظة | (واجهة) | احفظ التغييرات أولاً |
| تعديل منشور بلا سبب | `ValidationException{reason: required}` | يجب ذكر سبب تعديل علامة منشورة |
| ملف غير مدعوم/تالف | `IMPORT_FILE_UNSUPPORTED` | تعذر قراءة الملف، استخدم القالب |
| فقدان الاتصال أثناء الحفظ | `NetworkException` | تعذر الحفظ؛ تغييراتك محفوظة على الجهاز |

> **التعارض:** كل `GradeSheet` يحمل `version` (أو `updatedAt`)، ويُرسل مع `saveDraft`؛ إن لم يطابق يرفض الخادم بـ 409.

## 9. مخططات التسلسل

### 9.1 الاستيراد والحفظ

```mermaid
sequenceDiagram
    actor D as الدكتور
    participant UI as GradesImportScreen
    participant P as GradesImportParser
    participant C as GradeSheetController
    participant R as GradesRepository
    participant B as Backend / MockDatabase

    D->>UI: اختيار grades.xlsx
    UI->>P: parse(bytes, sheet, course)
    P->>P: قراءة الصفوف + مطابقة universityId مع الطلاب المسجلين
    P->>P: تحقق الحدود والتكرار
    P-->>UI: ImportPreview { valid: 22, errors: 2, warnings: 0 }
    UI-->>D: معاينة + قائمة الأخطاء
    D->>UI: تطبيق الصفوف الصالحة
    UI->>C: applyImport(preview.validRows)
    C->>C: دمج في الحالة كـ dirty rows
    C->>R: saveDraft(courseId, term, changes, version)
    R->>B: PUT /courses/{id}/grades
    B->>B: تحقق BR-G1..G3، حساب total/result
    B-->>R: 200 GradeSheet (version جديد)
    R-->>C: GradeSheet
    C-->>UI: ✅ تم حفظ 22 علامة كمسودة
```

### 9.2 النشر والإشعار والعرض للطالب

```mermaid
sequenceDiagram
    actor D as الدكتور
    participant R as GradesRepository
    participant B as Backend / MockDatabase
    participant N as Notifications
    actor S as الطالب
    participant SG as MyGradesScreen

    D->>R: publish(courseId, term, scope=practicalOnly)
    R->>B: POST /courses/{id}/grades/publish {entryIds}
    B->>B: Transaction: status=published, publishedAt=now
    B->>N: gradesPublished لكل طالب
    B-->>R: 200 { publishedCount: 24 }
    N-->>S: "تم نشر علامة العملي لمادة …"
    S->>SG: فتح علاماتي
    SG->>B: GET /students/me/grades
    B-->>SG: المنشور فقط
    SG->>SG: تجميع حسب العام → الفصل، حساب المعدّلات
```

### 9.3 إرسال المعيد للعملي واعتماد الدكتور

```mermaid
sequenceDiagram
    actor T as المعيد
    participant R as GradesRepository
    participant B as Backend / MockDatabase
    participant N as Notifications
    actor D as دكتور المادة

    T->>R: savePracticalDraft(sectionId, changes)
    R->>B: PUT /practical-sections/{sid}/grades
    B->>B: تحقق: أنا معيد الفئة، الحدود، الحالة draft/returned
    B-->>R: 200
    T->>R: submitPracticalForApproval(sectionId)
    R->>B: POST /practical-sections/{sid}/grades/submit
    B->>B: draft/returned → pendingApproval
    B->>N: practicalGradesSubmitted → الدكتور
    N-->>D: "أرسل م. أحمد ديب علامات عملي برمجة 1 (الفئة 1) للاعتماد"
    D->>R: approvePractical(sectionId, entryIds)
    R->>B: POST /practical-sections/{sid}/grades/approve
    alt اعتماد
        B->>B: pendingApproval → approved، approvedBy/At
        B->>N: practicalGradesApproved → المعيد
    else إرجاع (POST …/return {note})
        B->>B: pendingApproval → returned، reviewNote
        B->>N: practicalGradesReturned → المعيد
    end
    D->>R: publish(courseId, term, scope=practicalOnly)
    B->>B: نشر السجلات المعتمدة فقط
```

## 10. أمثلة من البيانات التجريبية

| السيناريو | البيانات |
|---|---|
| عملي بانتظار اعتماد الدكتور | `SE101` الفئة 1 (`sec_0053`، م. أحمد ديب): `stu_001` ← `pendingApproval`؛ وكذلك `AI101` (م. نور الدين حجازي) و`NE101` الفئة 1 (م. رغد الشهابي). لكل منها إشعار `practicalGradesSubmitted` للدكتور |
| عملي أدخله الدكتور (معتمد، غير منشور) | `SE101` الفئة 2 (`sec_0054`، د. سامر الحلبي): `stu_002` |
| عملي ما يزال مسودة عند المعيد | `SE201` (`sec_0055`، م. سلمى قباني)، `NE202` (م. رغد الشهابي) |
| عملي منشور بانتظار النظري | `SE402`: `stu_007` (أدخلته م. سلمى قباني واعتُمد) و`stu_008` (أدخله د. رنا الخطيب)، و`SE301` (م. أحمد ديب) |
| تاريخ علامات كامل | `stu_007` (سنة 4): علامات منشورة للأعوام `2023-2024` → `2025-2026` بفصليها |
| مواد راسبة | 13 سجلاً `result: "fail"` موزعة على الطلاب الأضعف |
| علامة طالب منقول | `grd_0090` (`stu_018`، NE101): أدخلها د. عمر النجار في الفئة 2 واعتُمدت، ثم انتقلت مع الطالبة إلى الفئة 1 (`practicalSectionId: sec_0046`) بقيت معتمدة |
| تذكير موعد الاعتماد | 2026-12-08 08:00 (قبل 3 أيام من 2026-12-11): `gradesDeadlineReminder` لـ 6 دكاترة و`practicalGradesEntryReminder` لـ 3 معيدين (`ta_002`, `ta_003`, `ta_004`) |

## 11. موعد الاعتماد والتذكيرات

القرار DEC-13. البيانات في [05 §3.18](../05-data-model.md#318-termgradingdeadline-موعد-اعتماد-العلامات).

### 11.1 المصدر
- **الإدارة** تحدد `approvalDeadline` لكل فصل (`PUT /admin/terms/{academicYear}/{semester}/grading-deadline`) — لاحقاً.
- **في الـ MVP**: القيمة من `AppConfig.grades.approvalDeadline.defaults`، والفصل الحالي `2026-12-11T23:59+03:00`.

### 11.2 من يُذكَّر ومتى

| المستلم | الشرط | النوع | المحتوى |
|---|---|---|---|
| دكتور المادة | في موادّه طالب علامة عمليه ليست `approved` (غير مدخلة / مسودة / بانتظار / مُرجعة) | `gradesDeadlineReminder` | عدد المواد غير المكتملة؛ الضغط يفتح الرئيسية (بطاقة الموعد) |
| المعيد | في فئاته طالب بلا علامة عملي أو علامته `draft`/`returned` (لم تُرسل) | `practicalGradesEntryReminder` | عدد الفئات غير المكتملة؛ الضغط يفتح "فئاتي" |

- الأوقات: `reminderDaysBefore = [3, 1]` الساعة `reminderHour = 8` بتوقيت الكلية.
- إشعار **واحد** لكل مستخدم في كل يوم تذكير يجمع كل موادّه/فئاته.

### 11.3 حالة "متأخرة"
- `isOverdue(course) = now > approvalDeadline && !allPracticalApproved(course)` — تُحسب في `GradingDeadlinePolicy` (Domain) ولا تُخزَّن.
- تظهر في: بطاقة المادة (D-02) وبطاقة الموعد في الرئيسية (D-01)، ولاحقاً في لوحة الإدارة. لا تمنع أي عملية.
- المعيد يرى في T-01 "فئات غير مكتملة بعد الموعد" (دون شارة على مستوى المادة).

### 11.4 التنفيذ
- **الخادم (لاحقاً):** مهمة مجدولة يومية (Cron) تحسب المستلمين وترسل FCM.
- **الـ Mock:** `DeadlineReminderService` يعمل عند فتح التطبيق وعند تغيير الوقت المحاكى؛ يحسب أيام التذكير الفائتة حتى `now` ويُنشئ الإشعارات غير الموجودة (مفتاح منع التكرار: `userId + term + reminderDay`).

```mermaid
sequenceDiagram
    autonumber
    participant CL as Clock (حقيقي أو محاكى)
    participant RS as DeadlineReminderService
    participant CFG as AppConfig / TermGradingDeadline
    participant GR as GradesRepository
    participant SR as SectionsRepository
    participant N as NotificationsRepository
    actor D as دكتور المادة
    actor T as المعيد

    CL->>RS: tick (فتح التطبيق / تغيير الوقت)
    RS->>CFG: approvalDeadline للفصل الحالي + reminderDaysBefore
    alt اليوم = الموعد − 3 أو − 1 (بعد الساعة 8) ولم يُرسل بعد
        RS->>GR: علامات العملي للفصل الحالي
        RS->>SR: الفئات ومعيدوها
        RS->>RS: المواد غير مكتملة الاعتماد لكل دكتور<br/>والفئات غير مكتملة الإدخال لكل معيد
        RS->>N: gradesDeadlineReminder (لكل دكتور لديه مواد)
        N-->>D: "بقيت 3 أيام… عدد موادك غير المعتمدة: 2"
        RS->>N: practicalGradesEntryReminder (لكل معيد لديه فئات)
        N-->>T: "بقيت 3 أيام… عدد فئاتك غير المكتملة: 1"
    else بعد الموعد
        RS-->>RS: لا تذكير؛ isOverdue يُحسب عند عرض اللوحة
    end
```
