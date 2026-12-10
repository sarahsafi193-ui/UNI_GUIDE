# مخططات UML — UNI_GUIDE

حزمة المخططات المعتمدة لمشروع التخرج: **دليل كلية الهندسة الكهربائية والإلكترونية (UNI_GUIDE)**. كل مخطط مأخوذ من وثائق المشروع ومطابق لها. المصدر الأساسي هو:
[03 الأدوار والصلاحيات](../03-user-roles-and-permissions.md) · [04 قصص المستخدم](../04-user-stories.md) · [05 نموذج البيانات](../05-data-model.md) · [06 المعمارية](../06-architecture.md) · [08 الميزات](../08-features/).

الأدوات حسب القرار DEC-14: **PlantUML** لمخططات Use Case والكلاسات، و**Mermaid** للتسلسل، وERD بالصيغتين (PlantUML للتقرير، وMermaid للعرض المباشر في GitHub).

| الملف | النوع | الأداة | المحتوى |
|---|---|---|---|
| [use-case-diagram.puml](use-case-diagram.puml) | Use Case | PlantUML | المخطط العام لكل الأدوار |
| [use-case-student.puml](use-case-student.puml) | Use Case | PlantUML | الطالب بالتفصيل |
| [use-case-doctor.puml](use-case-doctor.puml) | Use Case | PlantUML | الدكتور بالتفصيل |
| [use-case-teaching-assistant.puml](use-case-teaching-assistant.puml) | Use Case | PlantUML | المعيد بالتفصيل |
| [use-case-admin.puml](use-case-admin.puml) | Use Case | PlantUML | الإدارة (دور مستقبلي) |
| [erd.puml](erd.puml) | ERD (Crow's Foot) | PlantUML | كل الكيانات والحقول والعلاقات |
| [erd.mmd](erd.mmd) | ERD | Mermaid | نسخة مطابقة لـ `erd.puml` |
| [class-diagram.puml](class-diagram.puml) | Class | PlantUML | كلاسات المجال + نظام الطلبات العام + طبقة Repository |
| [sequence-request.mmd](sequence-request.mmd) | Sequence | Mermaid | تقديم طلب (تعويض / إعادة عملي) ومعالجته |
| [sequence-attendance-qr.mmd](sequence-attendance-qr.mmd) | Sequence | Mermaid | تسجيل الحضور بـ QR |
| [sequence-grades.mmd](sequence-grades.mmd) | Sequence | Mermaid | إدخال العلامات واعتمادها ونشرها |
| [ar/use-case-ar.puml](ar/use-case-ar.puml) | Use Case | PlantUML | **النسخة العربية** للمخطط العام (للمشرف) |
| [ar/erd-ar.puml](ar/erd-ar.puml) | ERD (Crow's Foot) | PlantUML | **النسخة العربية** — نفس الحقول والعلاقات الـ 29 في `erd.puml` |
| [ar/class-diagram-ar.puml](ar/class-diagram-ar.puml) | Class | PlantUML | **النسخة العربية** المختصرة: الكيانات، الطلب العام، طبقة Repository |
| [state-request.mmd](state-request.mmd) | State | Mermaid | دورة حياة الطلب |
| [exports/](exports/) | PNG + PDF | — | الصور المصدّرة للمخططات العربية الثلاثة + `UNI_GUIDE-diagrams.pdf` |
| `_style.iuml` | — | PlantUML | ألوان وخطوط مشتركة من [نظام التصميم](../13-design-system.md)، تستدعيها ملفات Use Case والكلاسات بـ `!include` |

---

## 1. مخططات حالات الاستخدام (Use Case)

### ماذا تمثل
ما يستطيع كل مستخدم فعله في التطبيق، داخل حدود نظام اسمها **UNI_GUIDE**. المخطط العام يعرض الصورة كاملة، والمخططات الأربعة الأخرى تفصّل كل دور على حدة لأن المخطط العام مزدحم.

### الممثلون (Actors)
| الممثل | الوصف |
|---|---|
| **Student** | يقدّم الطلبات ويتابعها، يمسح QR، يرى حضوره ونسبة غيابه وعلاماته المنشورة |
| **Staff Member** *(مجرّد)* | تعميم للدكتور والمعيد؛ ما يرتبط به متاح للاثنين، كلٌّ ضمن نطاقه |
| **Doctor** | يفتح المحاضرات وجلسات العملي للفئات التي بلا معيد، يدخل النظري، يعتمد عملي المعيد، ينشر، وينقل الطلاب بين الفئات في الـ MVP |
| **Teaching Assistant** | يفتح جلسات العملي **لفئاته فقط**، يدخل علامات العملي ويرسلها للاعتماد |
| **Admin** *(مستقبلي، رمادي متقطع)* | يعالج الطلبات، ينقل الطلاب، يحدد موعد اعتماد العلامات |
| **Notification Service** *(نظام)* | يوصل الإشعارات (محلية في الـ Mock، وFCM لاحقاً) |
| **Scheduler** *(نظام)* | يطلق تذكيرات موعد الاعتماد قبل 3 أيام وقبل يوم |

### أهم العلاقات وسبب اختيارها
- **التعميم بين حالات الاستخدام**: `Submit Request` يتفرع إلى `Submit Make-up Session Request` و`Submit Practical Retake Request`. هذا يمثل نظام الطلبات العام: الخطوات المشتركة واحدة، ولكل نوع حقوله وشروطه. وبنفس الطريقة يتفرع `Open Attendance Session` إلى محاضرة وعملي، و`Enter Grades` إلى عملي ونظري.
- **`<<include>>`** للخطوات الإلزامية التي تحدث دائماً:
  - `Submit Request` ← `Check Eligibility` (شروط النوع من الإعدادات، مثل مهلة 14 يوماً للتعويض).
  - `Scan QR to Check In` ← `Validate QR` (الصلاحية، الـ nonce الحالي، التسجيل في المادة أو الفئة، منع التكرار).
  - المعالجة والنشر والاعتماد والنقل ← `Send Notification`.
- **`<<extend>>`** للخطوات الاختيارية:
  - `Attach File` يوسّع `Submit Request`.
  - `Import Grades from File` يوسّع `Enter Grades`.
  - `Cancel Request` يوسّع `Track Request Status` بشرط أن يكون الطلب `submitted`.
- **قيد المعيد ليس في البنية بل في الصلاحيات** (DEC-12): المعيد مرتبط بـ `Open Practical Session` فقط، والملاحظة على المخطط توضح أن القيد قاعدة صلاحيات.
- **نقل الطالب** مرتبط بالإدارة، ومرتبط بالدكتور مع تسمية `MVP` لأنه يقوم به حتى تُبنى الإدارة (DEC-11).

---

## 2. مخطط الكيانات والعلاقات (ERD)

### ماذا يمثل
البنية المنطقية لقاعدة البيانات بترميز **Crow's Foot**: 17 كياناً بحقولها وأنواعها، والمفاتيح الأساسية (PK) والأجنبية (FK) والفريدة (UK) مميزة. المصدر: [05-data-model.md](../05-data-model.md).

### الكيانات حسب المجموعة
| المجموعة | الكيانات |
|---|---|
| البنية الأكاديمية | `Department`, `Student`, `Doctor`, `TeachingAssistant`, `Course`, `PracticalSection`, `Enrollment`, `SectionTransfer` |
| العلامات | `GradeEntry`, `TermGradingDeadline` *(إعداد)* |
| الحضور | `AttendanceSession`, `AttendanceRecord` |
| النافذة الواحدة | `RequestType` *(إعداد)*, `Request`, `RequestStatusChange`, `Attachment` |
| الإشعارات | `Notification` |

### أهم العلاقات وسبب اختيارها
- **جداول الربط للعلاقات متعددة-لمتعدد (M:N)**:
  - **`Enrollment`** يربط `Student` و`Course` (الطالب يسجّل عدة مواد، والمادة فيها عدة طلاب). يحمل أيضاً الفصل وحالة التسجيل والفئة العملية الحالية، ولذلك هو كيان كامل وليس جدول ربط بسيطاً. القيد الفريد: (`studentId`, `courseId`, `academicYear`, `semester`).
  - **`AttendanceRecord`** يربط `Student` و`AttendanceSession`. القيد الفريد (`sessionId`, `studentId`) هو ما **يمنع التسجيل المكرر** على مستوى قاعدة البيانات.
- **`Course` 1 ← * `PracticalSection`**، و**`TeachingAssistant` 0..1 ← * `PracticalSection`**: المعيد اختياري؛ الفئة بلا معيد يدرّسها دكتور المادة (DEC-05).
- **`PracticalSection` 0..1 ← * `Enrollment`**: الفئة الحالية للطالب. فارغة للمواد بلا عملي، وإلزامية لمواد العملي (قاعدة عمل).
- **`AttendanceSession`**: ترتبط بالمادة دائماً، وبالفئة للجلسات العملية فقط. `conductorId` يشير لأي عضو هيئة تدريسية بدون FK مباشر، ويحدد `conductorRole` الجدول. هذا يحقق القرار DEC-12: البنية مرنة والقيد في الصلاحيات.
- **`AttendanceRecord.practicalSectionId` لقطة (snapshot)**: يحفظ الفئة التي سُجّل فيها الحضور، فلا تتغير السجلات القديمة عند نقل الطالب، ويبقى حضوره السابق محسوباً (DEC-11).
- **`SectionTransfer`** سجل إلحاقي (append-only) لكل نقل: الطالب، الفئة القديمة والجديدة، من نقل، متى، ولماذا. يرتبط بـ `PracticalSection` مرتين (من / إلى).
- **`Enrollment` 1 ← 0..1 `GradeEntry`**: سجل علامات واحد لكل تسجيل، فيه العملي والنظري وحالة اعتماد العملي وحالة النشر.
- **`Request` ← `RequestStatusChange`** (1 ← 1..*): سجل الحالات الذي يبني الـ Timeline. مفتاحه المركّب (`requestId`, `seq`).
- **مراجع منطقية بخط متقطع**: حقول النوع الخاصة محفوظة في `payload` (JSON)، لذلك لا FK فعلي إليها:
  - طلب التعويض ← `AttendanceSession` (`payload.sessionId`).
  - طلب إعادة العملي ← `Enrollment` (`payload.enrollmentId`).

  هذا ما يجعل إضافة نوع طلب جديد ممكنة **بدون تعديل الجداول**.
- **`RequestType` و`TermGradingDeadline`** كيانا إعداد (`<<config>>`): الشروط القابلة للتعديل، مثل المهلة ونافذة التقديم وموعد الاعتماد، تأتي من الإعدادات وليست ثابتة في الكود.

> في ملفات JSON التجريبية يكون `statusHistory` و`attachments` مضمّنين داخل الطلب. الـ ERD يعرض شكلهما العلائقي ([05 §3.11](../05-data-model.md#311-request--requestsjson)).

---

## 3. مخطط الكلاسات (Class Diagram)

### ماذا يمثل
تصميم الكود في طبقتي **Domain** و**Data** حسب [المعمارية](../06-architecture.md): Feature-first مع Riverpod، وكل Repository بتطبيقين Mock وApi.

### الحزم
| الحزمة | المحتوى |
|---|---|
| `domain / entities` | الكيانات، والـ enums، و`AcademicTerm` (Value Object)، و`StaffMember` كتجريد للدكتور والمعيد |
| `domain / generic requests` | `RequestPayload` (sealed) وأنواعه، `EligibilityRule`، `RequestTypeRegistry` |
| `domain / policies` | `SessionPolicy` (الأنواع المسموحة لكل دور)، `GradingDeadlinePolicy`، `AttendanceCalculator` |
| `domain / repositories` | الواجهات المجردة الثماني |
| `data` | `Mock*Repository` و`Api*Repository`، `MockDatabase`، `ApiClient`، `DeadlineReminderService` |

### أهم القرارات الظاهرة فيه
- **نمط Repository بتطبيقين**: الواجهة لا تعرف مصدر البيانات. التبديل بين Mock وAPI عبر `--dart-define=DATA_SOURCE` دون تعديل الشاشات.
- **الطلب العام**: `StudentRequest` يحمل `RequestPayload` مجرداً، ولكل نوع payload وقاعدة أهلية خاصة به. إضافة نوع جديد = كلاس payload + قاعدة + تسجيل في الـ Registry.
- **السياسات منفصلة عن الكيانات**: القيود القابلة للتغيير (من يفتح أي نوع جلسة، موعد الاعتماد) في كلاسات Policy تقرأ من الإعدادات.

---

## 4. مخططات التسلسل (Sequence)

| المخطط | السيناريو | أهم النقاط |
|---|---|---|
| [sequence-request.mmd](sequence-request.mmd) | تقديم طلب ومعالجته | فرعان للنوعين؛ التحقق من الأهلية عبر `EligibilityRule` وإعدادات النوع؛ رقم مرجعي؛ `submitted → underReview → approved / rejected`؛ إشعار عند كل تغيير؛ الرفض يتطلب ملاحظة |
| [sequence-attendance-qr.mmd](sequence-attendance-qr.mmd) | تسجيل الحضور بـ QR | فحص `SessionPolicy`؛ رمز بـ nonce ووقت انتهاء؛ زر "رمز جديد" يبطل القديم؛ كل حالات الرفض (مكرر، منتهي، ليس من الفئة، مغلقة)؛ الإغلاق يسجّل الغائبين تلقائياً؛ التعديل اليدوي |
| [sequence-grades.mmd](sequence-grades.mmd) | إدخال العلامات ونشرها | المعيد يدخل أو يستورد ثم يرسل للاعتماد؛ الدكتور يعتمد أو يرجع مع ملاحظة؛ النشر يستثني العملي غير المعتمد؛ الطالب يرى المنشور فقط |

مخططات تسلسل إضافية (تسجيل الدخول، نقل الفئة، التذكيرات) في [14-uml-diagrams.md](../14-uml-diagrams.md) ووثائق الميزات.

---

## 5. العرض والتصدير

**العرض المباشر**
- ملفات `.mmd`: تُعرض في GitHub عند لصقها داخل كتلة ` ```mermaid `، أو في [mermaid.live](https://mermaid.live).
- ملفات `.puml`: إضافة **PlantUML** في VS Code (`Alt+D` للمعاينة)، وتحتاج Java.

**التصدير الجاهز (الطريقة المعتمدة):** السكربت [`tool/export_diagrams.py`](../../tool/export_diagrams.py) يجمع كل مخططات `.puml` و`.mmd` وكتل `mermaid` داخل `docs/**/*.md`، ويحوّلها إلى PNG بخلفية بيضاء عبر خدمة [Kroki](https://kroki.io)، فلا يحتاج Java ولا Chrome.
- **الوضع الافتراضي (`--essential`):** المخططات العربية الثلاثة الأساسية (Use Case، ERD، Class) في `exports/`، و[`exports/UNI_GUIDE-diagrams.pdf`](exports/UNI_GUIDE-diagrams.pdf). يحتوي الـ PDF صفحة غلاف، وفهرساً، وصفحة لكل مخطط مع عنوانه ووصف عربي قصير.
- **`--all`:** كل مخططات المشروع (أكثر من 40) في `exports/all/`. هذا المجلد مستثنى في `.gitignore` ويُولَّد عند الحاجة.

```bash
python -m venv tool/.venv
tool/.venv/Scripts/pip install -r tool/requirements.txt       # Windows (على Linux/macOS: tool/.venv/bin/…)
tool/.venv/Scripts/python tool/export_diagrams.py              # المخططات الأساسية + PDF
tool/.venv/Scripts/python tool/export_diagrams.py --all        # كل المخططات إلى exports/all/
tool/.venv/Scripts/python tool/export_diagrams.py --only erd   # مخطط واحد (regex على الاسم)
```

- PlantUML يُصدَّر بدقة `dpi 200`. إذا تجاوز المخطط حد 4096 بكسل (حد PlantUML، وبعده يُقصّ)، يخفض السكربت الدقة تلقائياً.
- كتل `mermaid` المكررة حرفياً (مثل ERD في 05) لا تُصدَّر مرتين.
- إذا فشل مخطط، يكمل السكربت الباقي ويطبع اسمه وسبب الخطأ.
- **ملاحظة:** السكربت يرسل نص المخططات إلى kroki.io، وهي خدمة خارجية عامة. لا تضع فيها بيانات حساسة.

**التصدير يدوياً بالأدوات المحلية** (من جذر المشروع):

```bash
# PlantUML — يحتاج Java 17 و plantuml.jar و Graphviz
java -jar plantuml.jar -charset UTF-8 -tsvg -o ../../build/uml docs/diagrams/*.puml
java -jar plantuml.jar -charset UTF-8 -tpng -o ../../build/uml docs/diagrams/*.puml

# Mermaid — يحتاج Node.js
npx -p @mermaid-js/mermaid-cli mmdc -i docs/diagrams/erd.mmd -o build/uml/erd.svg
npx -p @mermaid-js/mermaid-cli mmdc -i docs/diagrams/sequence-request.mmd -o build/uml/sequence-request.png -s 2
```

- `-o` في PlantUML مسار نسبي لمجلد الملف المصدر، لذلك `../../build/uml`.
- `-s 2` في Mermaid يضاعف الدقة للطباعة.
- استخدم SVG في التقرير الرقمي، وPNG بدقة عالية في Word.
- الخط في `_style.iuml` و`erd.puml` هو `Segoe UI` (يدعم العربية على Windows). على جهاز آخر استبدله بخط مثبّت يدعم العربية، وإلا ظهر اسم النظام العربي في الحدود بشكل مقطّع.

**مفتاح الألوان** (من [نظام التصميم](../13-design-system.md))

| الشكل | المعنى |
|---|---|
| أزرق فاتح `#DCE8F3` | حالة استخدام ضمن الـ MVP |
| رمادي بحدود متقطعة | عنصر مستقبلي (الإدارة) |
| ممثل برتقالي `#F5A623` | ممثل نظام (إشعارات، مجدول) |
| كيان رملي `<<junction>>` | جدول ربط لعلاقة M:N |
| كيان رمادي `<<config>>` | إعداد قابل للتعديل |
| خط متقطع في الـ ERD | مرجع منطقي عبر `payload` (بدون FK) |
