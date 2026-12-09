# 14 — مخططات UML (لتقرير مشروع التخرج)

> **القرار DEC-07:** المشروع مشروع تخرج، ومخططات UML مطلوبة: **Use Case** و**ERD** على الأقل، مع **Class Diagram** و**Sequence Diagrams** للميزات الرئيسية.
> **القرار DEC-14:** **PlantUML** لمخططات Use Case وClass، و**Mermaid** لمخططات ERD وSequence (وكذلك State وActivity). الـ ERD موجود أيضاً بصيغة PlantUML (Crow's Foot) للتقرير.

**الحزمة الرئيسية للعرض على المشرف في [docs/diagrams/](diagrams/README.md):** ملفات مستقلة بأسماء إنكليزية، مع شرح عربي لكل مخطط. هذا الملف يربط إليها، ويضم المخططات **الإضافية** (تسجيل الدخول، النقل، التذكيرات، الحالة، النشاط) ومصفوفة التتبّع. لا يتكرر أي مخطط في مكانين.

| # | المخطط | النوع | الأداة | المكان |
|---|---|---|---|---|
| 1 | حالات الاستخدام العامة | Use Case | PlantUML | [diagrams/use-case-diagram.puml](diagrams/use-case-diagram.puml) |
| 2 | حالات الاستخدام لكل دور (طالب، دكتور، معيد، إدارة) | Use Case | PlantUML | [diagrams/README.md §1](diagrams/README.md#1-مخططات-حالات-الاستخدام-use-case) |
| 3 | مخطط الكيانات والعلاقات | ERD | PlantUML + Mermaid | [diagrams/erd.puml](diagrams/erd.puml) · [diagrams/erd.mmd](diagrams/erd.mmd) |
| 4 | الكيانات + الطلب العام + طبقة Repository | Class | PlantUML | [diagrams/class-diagram.puml](diagrams/class-diagram.puml) |
| 5 | تقديم طلب ومعالجته | Sequence | Mermaid | [diagrams/sequence-request.mmd](diagrams/sequence-request.mmd) |
| 6 | تسجيل الحضور بـ QR | Sequence | Mermaid | [diagrams/sequence-attendance-qr.mmd](diagrams/sequence-attendance-qr.mmd) |
| 7 | إدخال العلامات واعتمادها ونشرها | Sequence | Mermaid | [diagrams/sequence-grades.mmd](diagrams/sequence-grades.mmd) |
| 8 | تسجيل الدخول | Sequence | Mermaid | [§4.1](#41-تسجيل-الدخول) |
| 9 | نقل طالب بين الفئات | Sequence | Mermaid | [§4.5](#45-نقل-طالب-بين-الفئات) |
| 10 | تذكيرات موعد الاعتماد | Sequence | Mermaid | [§4.6](#46-تذكيرات-موعد-الاعتماد) |
| 11 | دورات الحياة | State | Mermaid | [§5](#5-مخططات-الحالة-state) |
| 12 | التحقق من رمز QR | Activity | Mermaid | [§6](#6-مخطط-النشاط-activity--التحقق-من-رمز-qr) |
| 13 | التتبّع: حالة استخدام ← متطلب ← قصة ← شاشة | جدول | — | [§7](#7-مصفوفة-التتبّع-traceability) |

---

## 1. مخططات حالات الاستخدام (Use Case)

في [diagrams/](diagrams/README.md#1-مخططات-حالات-الاستخدام-use-case): مخطط عام وأربعة مخططات لكل دور، مع `<<include>>` و`<<extend>>` والتعميم بين حالات الاستخدام.

## 2. مخطط الكيانات والعلاقات (ERD)

في [diagrams/erd.puml](diagrams/erd.puml) (Crow's Foot، كل الحقول) و[diagrams/erd.mmd](diagrams/erd.mmd)، والنسخة نفسها معروضة في [05 §2](05-data-model.md#2-مخطط-العلاقات-erd). شرح العلاقات في [diagrams/README.md §2](diagrams/README.md#2-مخطط-الكيانات-والعلاقات-erd).

## 3. مخطط الكلاسات (Class)

في [diagrams/class-diagram.puml](diagrams/class-diagram.puml): كلاسات المجال، نظام الطلبات العام (`RequestPayload` و`EligibilityRule` و`RequestTypeRegistry`)، السياسات، وواجهات الـ Repository مع تطبيقي Mock وApi.

---

## 4. مخططات التتابع (Sequence Diagrams)

المخططات الرئيسية أدناه، والمخططات التفصيلية الأخرى في وثائق الميزات:

| الميزة | مخططات إضافية |
|---|---|
| المصادقة | [auth.md](08-features/auth.md) — استعادة الجلسة، تسجيل الخروج |
| النافذة الواحدة | [one-window-requests.md](08-features/one-window-requests.md) — طلب إعادة العملي، محاكاة الإدارة |
| الحضور | [attendance.md](08-features/attendance.md) — فتح الجلسة، الإغلاق والغياب التلقائي، التعديل اليدوي |
| العلامات | [grades.md](08-features/grades.md) — الاستيراد والمعاينة، النشر |

### 4.1 تسجيل الدخول

```mermaid
sequenceDiagram
    autonumber
    actor U as المستخدم
    participant L as LoginScreen
    participant C as AuthController
    participant R as AuthRepository
    participant St as SecureStorage
    participant G as GoRouter

    U->>L: يختار الدور (طالب / دكتور / معيد) ويدخل المعرّف وكلمة المرور
    L->>L: تحقق محلي (صيغة الرقم الجامعي أو EMP-xxxx)
    L->>C: login(role, loginId, password)
    C->>R: login(...)
    alt بيانات صحيحة والدور مطابق
        R-->>C: AuthSession(user, permissions, tokens)
        C->>St: حفظ الجلسة
        C-->>G: تغيّر حالة المصادقة (refreshListenable)
        G->>G: redirect → /student أو /doctor أو /ta
    else معرّف أو كلمة مرور خاطئة
        R-->>C: BusinessRuleException(AUTH_INVALID_CREDENTIALS)
        C-->>L: AsyncError → رسالة مترجمة
    else الحساب مقفل (5 محاولات)
        R-->>C: BusinessRuleException(AUTH_LOCKED)
        C-->>L: رسالة مع وقت فك القفل
    end
```

### 4.2 – 4.4 الطلبات والحضور والعلامات

في [diagrams/sequence-request.mmd](diagrams/sequence-request.mmd) و[diagrams/sequence-attendance-qr.mmd](diagrams/sequence-attendance-qr.mmd) و[diagrams/sequence-grades.mmd](diagrams/sequence-grades.mmd).

### 4.5 نقل طالب بين الفئات

```mermaid
sequenceDiagram
    autonumber
    actor D as دكتور المادة (MVP) / الإدارة
    participant UI as تطبيق الدكتور (D-14)
    participant SR as SectionsRepository
    participant DB as قاعدة البيانات
    participant N as الإشعارات
    actor S as الطالب

    D->>UI: الفئة الجديدة + السبب
    UI->>SR: transferStudent(enrollmentId, toSectionId, reason, expectedFrom)
    SR->>DB: BEGIN + تحقق (نفس المادة، السعة، الصلاحية)
    alt صالح
        DB->>DB: INSERT SectionTransfer
        DB->>DB: UPDATE enrollment / grade . practicalSectionId
        Note over DB: سجلات الحضور السابقة لا تُعدَّل (لقطة)
        DB-->>SR: COMMIT
        SR->>N: sectionTransferred
        N-->>S: "تم نقلك… حضورك السابق يبقى محسوباً"
        SR-->>UI: SectionTransfer
    else مخالفة
        DB-->>SR: ROLLBACK
        SR-->>UI: SECTION_FULL / SECTION_TRANSFER_* 
    end
```

التفاصيل في [practical-sections.md](08-features/practical-sections.md).

### 4.6 تذكيرات موعد الاعتماد

```mermaid
sequenceDiagram
    autonumber
    participant CLK as المجدول (الخادم) / Clock (Mock)
    participant RS as DeadlineReminderService
    participant P as GradingDeadlinePolicy
    participant N as الإشعارات
    actor D as دكتور المادة
    actor T as المعيد

    CLK->>RS: يومياً 08:00 (أو عند فتح التطبيق في الـ Mock)
    RS->>P: هل اليوم = الموعد − 3 أو − 1؟
    alt يوم تذكير
        P-->>RS: الدكاترة بمواد غير معتمدة، والمعيدون بفئات غير مكتملة
        RS->>N: gradesDeadlineReminder (واحد لكل دكتور)
        N-->>D: "بقيت 3 أيام… موادك غير المعتمدة: 2"
        RS->>N: practicalGradesEntryReminder (واحد لكل معيد)
        N-->>T: "بقيت 3 أيام… فئاتك غير المكتملة: 1"
    else بعد الموعد
        P-->>RS: لا تذكير
        Note over D,P: لوحة الدكتور تعرض المواد "متأخرة" (isOverdue) دون منع الإدخال
    end
```

التفاصيل في [grades.md §11](08-features/grades.md#11-موعد-الاعتماد-والتذكيرات).

---

## 5. مخططات الحالة (State)

المخططات معرّفة في [05-data-model.md §5](05-data-model.md#5-دورات-الحياة) وتُستخدم كما هي في التقرير:

| الكيان | الحالات |
|---|---|
| الطلب (`RequestStatus`) | `submitted → underReview → approved / rejected` (+ `cancelled`) — [05 §5.1](05-data-model.md#51-الطلب) |
| جلسة الحضور (`SessionStatus`) | `open → closed / cancelled` — [05 §5.2](05-data-model.md#52-جلسة-الحضور) |
| علامة العملي (`PracticalApprovalStatus`) وظهور العلامة (`GradeStatus`) | `draft → pendingApproval → approved / returned` ثم `draft → published` — [05 §5.3](05-data-model.md#53-علامة-العملي-اعتماد-الدكتور-وظهور-العلامة) |

---

## 6. مخطط النشاط (Activity) — التحقق من رمز QR

```mermaid
flowchart TD
    A([الطالب يمسح الرمز]) --> B{صيغة الرابط صحيحة<br/>uniguide://attendance؟}
    B -- لا --> E1[/ATTENDANCE_QR_INVALID/]
    B -- نعم --> C{الجلسة موجودة<br/>وحالتها open؟}
    C -- لا --> E2[/ATTENDANCE_SESSION_CLOSED/]
    C -- نعم --> D{exp لم ينتهِ<br/>و n = الـ nonce الحالي؟}
    D -- لا --> E3[/ATTENDANCE_QR_EXPIRED/]
    D -- نعم --> F{الطالب مسجّل في المادة؟}
    F -- لا --> E4[/ATTENDANCE_NOT_ENROLLED/]
    F -- نعم --> G{الجلسة عملي؟}
    G -- نعم --> H{فئة الطالب = فئة الجلسة؟}
    H -- لا --> E5[/ATTENDANCE_WRONG_SECTION/]
    H -- نعم --> I
    G -- لا --> I{يوجد سجل سابق<br/>للطالب في الجلسة؟}
    I -- نعم --> E6[/ATTENDANCE_ALREADY_CHECKED_IN/]
    I -- لا --> J[إنشاء سجل present بطريقة qr]
    J --> K([نجاح: عرض اسم المادة والوقت])
```

---

## 7. مصفوفة التتبّع (Traceability)

| حالة الاستخدام | المتطلبات | قصص المستخدم | الشاشات |
|---|---|---|---|
| تسجيل الدخول | FR-01..FR-06 | US-01, US-02, US-05, US-03 | Login، Splash |
| طلب جلسة تعويضية | FR-10, FR-11, FR-11c, FR-12, FR-13, FR-18 | US-10, US-11 | اختيار النوع، نموذج التعويض |
| طلب إعادة العملي | FR-11b, FR-11c, FR-18 | US-16 | اختيار النوع، نموذج إعادة العملي |
| متابعة الطلبات | FR-14..FR-17, FR-19 | US-12, US-13, US-14 | قائمة الطلبات، التفاصيل + Timeline |
| معالجة الطلبات (محاكاة) | FR-16, FR-70 | US-15 | محاكاة الإدارة |
| فتح جلسة محاضرة / عملي | FR-20..FR-22, FR-29 | US-20, US-21, US-25, US-26 | فتح جلسة، العرض الحي (D-05 / T-04, T-05) |
| تسجيل الحضور بمسح QR | FR-23, FR-24 | US-22 | المسح، النتيجة |
| تعديل يدوي للحضور | FR-25, FR-26 | US-23 | تفاصيل الجلسة (D-06 / T-06) |
| سجل الحضور ونسبة الغياب | FR-27, FR-28 | US-24 | حضوري |
| إحصائيات الحضور والمتجاوزين | FR-30..FR-34, FR-31b | US-30..US-32 | إحصائيات المادة، تفاصيل الفئة (T-03) |
| إدخال/استيراد علامات العملي | FR-40b, FR-41, FR-42, FR-44 | US-40, US-41, US-44 | كشف العلامات، علامات عملي الفئة (T-08, T-09) |
| اعتماد علامات العملي | FR-40c, FR-40d | US-45 | مراجعة عملي فئة (D-13) |
| نشر العلامات | FR-45, FR-46, FR-48 | US-42 | كشف العلامات |
| عرض العلامات المنشورة | FR-47, FR-49 | US-43 | علاماتي |
| الإشعارات | FR-50..FR-52 | US-13 | مركز الإشعارات |
| نقل طالب بين الفئات | FR-36..FR-39, FR-29c | US-27 | تفاصيل المادة — الفئات، نقل طالب، سجل النقل (D-03, D-14, D-15) |
| موعد الاعتماد والتذكيرات | FR-49b..FR-49d | US-46 | الرئيسية (D-01, T-01)، موادي (D-02) |

رموز الشاشات من [07-screens-and-navigation.md](07-screens-and-navigation.md).

---

## 8. تصدير المخططات للتقرير

### 8.1 ملفات docs/diagrams/

الأوامر وطريقة العرض في [diagrams/README.md §5](diagrams/README.md#5-العرض-والتصدير).

### 8.2 المخططات الإضافية في هذا الملف (Mermaid)

```bash
# مرة واحدة
npm install -g @mermaid-js/mermaid-cli

# يحوّل كل كتل mermaid في الملف إلى SVG مرقّمة، وينتج نسخة Markdown تشير إليها
mmdc -i docs/14-uml-diagrams.md -o build/uml/mermaid.md -e svg -b white

# أو PNG بدقة عالية لملف Word
mmdc -i docs/14-uml-diagrams.md -o build/uml/mermaid.md -e png -s 3 -b white
```

- المخططات في وثائق الميزات (`08-features/*.md`) تُصدَّر بنفس الأمر مع تغيير `-i`.
- يمكن معاينة أي مخطط Mermaid وتعديله على [mermaid.live](https://mermaid.live).

### 8.3 للتقرير

| الفصل في التقرير | المخططات |
|---|---|
| التحليل | Use Case (العام + لكل دور) + مصفوفة التتبّع (§7) |
| التصميم — البيانات | ERD (`erd.puml`) |
| التصميم — البنية | `class-diagram.puml` |
| التصميم — السلوك | مخططات التسلسل الثلاثة في `diagrams/` + §4.1 و§4.5 و§4.6، State §5، Activity §6 |

> إن طلب المشرف أداة محددة (StarUML وما شابه)، تُنقل المخططات يدوياً؛ مصدر الحقيقة يبقى ملفات `docs/diagrams/` وهذا الملف (DEC-14).
