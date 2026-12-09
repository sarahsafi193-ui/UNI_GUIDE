# UNI_GUIDE — دليل كلية الهندسة الكهربائية والإلكترونية

تطبيق موبايل مبني بـ **Flutter** يخدم طلاب الكلية ودكاترتها ومعيديها، ويحوّل أهم المعاملات الورقية اليومية إلى خدمات رقمية:

- **خدمة النافذة الواحدة**: تقديم الطلبات (البداية بنوعين: **جلسة تعويضية** و**إعادة العملي**) ومتابعة حالتها.
- **تسجيل الحضور بـ QR Code**: الدكتور (للمحاضرة) أو المعيد (لجلسة عملي فئته) يفتح جلسة ويعرض رمزاً مؤقتاً، والطالب يمسحه.
- **تفقّد الحضور والإحصائيات**: للدكتور (كل المادة) وللمعيد (فئاته)، مع تمييز من تجاوز نسبة الغياب.
- **العلامات**: إدخال يدوي أو استيراد CSV/Excel؛ المعيد يُدخل العملي ويعتمده دكتور المادة، ثم النشر للطلاب.

الأدوار الحالية: **طالب (Student)** و**دكتور (Doctor)** و**معيد (Teaching Assistant)**. البنية مصممة لإضافة دور **الإدارة/شؤون الطلاب (Admin)** لاحقاً.

> مشروع تخرج: حزمة مخططات UML للمشرف (Use Case، ERD، Class، Sequence) في [docs/diagrams/](docs/diagrams/README.md)، والمخططات الإضافية في [docs/14-uml-diagrams.md](docs/14-uml-diagrams.md).

> **الحالة الحالية:** مرحلة التوثيق والتصميم. التطبيق سيعمل أولاً على بيانات تجريبية محلية (Mock Data) من `assets/mock_data/`، مع طبقة Repository تسمح بالانتقال إلى REST API أو Firebase دون تعديل الواجهة.

---

## التشغيل

### المتطلبات
- Flutter SDK متوافق مع `sdk: ^3.8.1` (راجع `pubspec.yaml`).
- Android Studio أو VS Code مع إضافة Flutter.

### الأوامر

```bash
flutter pub get

# تشغيل على البيانات التجريبية (الافتراضي)
flutter run --dart-define=DATA_SOURCE=mock

# تشغيل على الـ Backend الحقيقي (لاحقاً)
flutter run --dart-define=DATA_SOURCE=api --dart-define=API_BASE_URL=https://api.example.com/api/v1

# توليد الكود (freezed / json_serializable / riverpod_generator)
dart run build_runner build --delete-conflicting-outputs

# توليد ملفات الترجمة
flutter gen-l10n

# الاختبارات
flutter test

# أيقونة التطبيق وشاشة البداية (الإعدادات في pubspec.yaml — عند تغيّر الشعار فقط)
dart run flutter_launcher_icons
dart run flutter_native_splash:create
```

### حسابات تجريبية

كلمة المرور لكل الحسابات التجريبية: **`123456`**

| الدور | معرّف الدخول | الاسم | ملاحظة |
|---|---|---|---|
| طالب | `20241005` | محمد سامي الزعبي | سنة 3 هندسة برمجيات، **متجاوز لنسبة الغياب**، لديه طلب مقبول |
| طالب | `20231007` | كريم فادي منصور | سنة 4، مسجّل حضوره في الجلسة المفتوحة حالياً |
| طالب | `20263017` | عمر مهند الجاسم | سنة 1 شبكات، لديه طلب مرفوض وآخر قيد المراجعة |
| طالب | `20263018` | ديما فراس الطويل | سنة 1 شبكات، **نُقلت** من الفئة 2 إلى الفئة 1 في `NE101` وحضورها السابق محسوب |
| دكتور | `EMP-1002` | رنا الخطيب | تدرّس `SE402` وفيها جلسة حضور مفتوحة |
| دكتور | `EMP-1001` | سامر الحلبي | `SE101`: علامة عملي **بانتظار اعتماده** من المعيد (فئة 1)، ويدرّس فئة 2 بنفسه؛ لديه تذكير بموعد الاعتماد 11/12 (جرّب الوقت المحاكى 12/12 لرؤية "متأخرة") |
| دكتور | `EMP-1007` | عمر النجار | نفّذ نقل طالبة بين فئتي `NE101` (سجل النقل) |
| معيد | `EMP-2001` | أحمد ديب | فئات `SE101` ف1 و`SE301`؛ أرسل عملي `SE101` للاعتماد |
| معيد | `EMP-2002` | سلمى قباني | فئات `SE201` (علامات عملي مسودة) و`SE402` ف1 |
| طالب | `20232016` | تالا جورج عازار | سنة 4 ذكاء صنعي، راسبة في عملي `AI101` (2023-2024)، لديها طلب **إعادة عملي** قيد المراجعة |
| طالب | `20231008` | لمى عماد الحسن | لديها طلب إعادة عملي **للتحسين** في `SE402` |

القائمة الكاملة في [assets/mock_data/students.json](assets/mock_data/students.json) و[assets/mock_data/doctors.json](assets/mock_data/doctors.json) و[assets/mock_data/teaching_assistants.json](assets/mock_data/teaching_assistants.json).

---

## هيكل المشروع

```text
uni_guide/
├── README.md
├── docs/                      ← كل التوثيق (انظر الفهرس أدناه)
│   ├── 08-features/           ← توثيق تفصيلي لكل ميزة
│   └── diagrams/              ← مخططات UML للمشرف (.puml / .mmd)
├── assets/
│   ├── mock_data/             ← بيانات JSON تجريبية مترابطة
│   ├── images/                ← الشعار، علامة المبنى، ومصادر أيقونة التطبيق (1024×1024)
│   └── google_fonts/          ← Cairo و IBM Plex Sans Arabic (مضمّنة)
├── lib/                       ← كود التطبيق (Feature-first + Clean layers)
│   ├── app/                   ← MaterialApp، Router، DI
│   ├── core/                  ← الثيم (نظام التصميم)، أخطاء، شبكة، تخزين، Widgets
│   ├── l10n/                  ← ملفات ARB (ar / en)
│   └── features/              ← auth, academics, sections, requests, attendance, grades, notifications, home, profile
└── test/
```

الهيكل الكامل لـ `lib/` في [docs/06-architecture.md](docs/06-architecture.md#7-هيكل-المجلدات-الكامل-لـ-lib).

---

## فهرس التوثيق

| # | الوثيقة | المحتوى |
|---|---|---|
| 01 | [نظرة عامة على المشروع](docs/01-project-overview.md) | الهدف، المشكلة، الفئات المستهدفة، النطاق |
| 02 | [المتطلبات](docs/02-requirements.md) | المتطلبات الوظيفية (FR) وغير الوظيفية (NFR) |
| 03 | [الأدوار والصلاحيات](docs/03-user-roles-and-permissions.md) | مصفوفة الصلاحيات لكل دور |
| 04 | [قصص المستخدم](docs/04-user-stories.md) | User Stories مع Acceptance Criteria |
| 05 | [نموذج البيانات](docs/05-data-model.md) | الكيانات، الحقول، العلاقات، ERD |
| 06 | [المعمارية](docs/06-architecture.md) | الطبقات، Riverpod، go_router، Repositories، هيكل `lib/` |
| 07 | [الشاشات والتنقل](docs/07-screens-and-navigation.md) | الشاشات لكل دور ومخطط التنقل |
| 08 | [الميزات بالتفصيل](docs/08-features/) | [auth](docs/08-features/auth.md) · [one-window-requests](docs/08-features/one-window-requests.md) · [attendance](docs/08-features/attendance.md) · [practical-sections](docs/08-features/practical-sections.md) · [grades](docs/08-features/grades.md) |
| 09 | [عقد الـ API](docs/09-api-contract.md) | Endpoints وصيغ Request/Response |
| 10 | [اصطلاحات الكود](docs/10-coding-conventions.md) | التسمية، الـ Widgets، الأخطاء، l10n، الثيم |
| 11 | [خارطة الطريق](docs/11-roadmap.md) | مراحل التنفيذ وCheckList والميزات المستقبلية |
| 12 | [الافتراضات والقرارات والأسئلة المفتوحة](docs/12-assumptions-and-open-questions.md) | ما افترضناه، ما تقرر، وما يحتاج قراراً |
| 13 | [نظام التصميم](docs/13-design-system.md) | الألوان والتباين، الشعار والأصول، الخطوط، المسافات، المكوّنات |
| 14 | [مخططات UML](docs/14-uml-diagrams.md) | فهرس المخططات + Sequence إضافية، State، Activity، مصفوفة التتبّع |
| — | [حزمة المخططات `diagrams/`](docs/diagrams/README.md) | ملفات `.puml`/`.mmd`: Use Case (عام + لكل دور)، ERD، Class، 3 Sequence، مع شرح عربي |

---

## البيانات التجريبية باختصار

| الملف | العدد | ملاحظات |
|---|---|---|
| `departments.json` | 3 | هندسة البرمجيات، الذكاء الصنعي، الشبكات |
| `students.json` | 24 | 2 لكل (قسم × سنة) |
| `doctors.json` | 8 | 3 + 3 + 2 |
| `teaching_assistants.json` | 4 | معيدان لهندسة البرمجيات، ومعيد لكل من القسمين الآخرين |
| `courses.json` | 36 | 3 مواد لكل (قسم × سنة): مادتان للفصل الأول + مادة للفصل الثاني |
| `practical_sections.json` | 59 | 21 فئة للفصل الحالي (فئتان لـ 4 مواد) + 38 للفصول السابقة؛ الفئة بلا معيد يدرّسها الدكتور |
| `enrollments.json` | 156 | الفصل الحالي (`active`) + السنوات السابقة (`completed`)؛ مع `practicalSectionId` للمواد التي فيها عملي |
| `section_transfers.json` | 1 | نقل `stu_018` بين فئتي `NE101` بواسطة دكتور المادة |
| `attendance_sessions.json` | 105 | 63 محاضرة (للمادة) + 42 جلسة عملي (للفئة، 22 منها أدارها معيد)؛ جلسة مفتوحة واحدة وجلسة ملغاة واحدة؛ لكل جلسة `conductorId` |
| `attendance_records.json` | 193 | حضور/غياب لكل طالب بكل جلسة، مع الفئة التي سُجّل فيها |
| `grades.json` | 132 | منشورة للسنوات السابقة + عملي الفصل الحالي بحالات الاعتماد (مسودة عند المعيد / بانتظار الاعتماد / معتمد) |
| `requests.json` | 9 | 7 جلسة تعويضية + 2 إعادة عملي، بكل الحالات |
| `notifications.json` | 40 | تغيّر حالة الطلبات، نشر العلامات، إرسال واعتماد علامات العملي، النقل بين الفئات، وتذكيرات موعد الاعتماد |

> الملفان `departments.json` و`notifications.json` إضافيان على القائمة الأصلية لدعم الاتساق؛ انظر [الافتراضات](docs/12-assumptions-and-open-questions.md).

"اليوم" في البيانات التجريبية هو **2026-12-09** (الفصل الأول من العام الدراسي `2026-2027`)، والتوقيت `+03:00` (دمشق).
