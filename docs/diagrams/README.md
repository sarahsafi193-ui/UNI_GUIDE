# مخططات UML — Uni Guide

أربعة مخططات مبسّطة للعرض على المشرف. كل مخطط مكتوب بـ PlantUML، وصوره في [exports/](exports/)، ومجموعة في ملف واحد: [UNI_GUIDE-diagrams.pdf](exports/UNI_GUIDE-diagrams.pdf).

| # | المخطط | المصدر | الصورة |
|---|---|---|---|
| 1 | حالات الاستخدام — الطالب | [use-case-student.puml](use-case-student.puml) | [PNG](exports/01-use-case-student.png) |
| 2 | حالات الاستخدام — الدكتور والمعيد والإدارة | [use-case-staff.puml](use-case-staff.puml) | [PNG](exports/02-use-case-staff.png) |
| 3 | الكيانات والعلاقات (ERD) | [erd.puml](erd.puml) | [PNG](exports/03-erd.png) |
| 4 | الكلاسات (Class Diagram) | [class-diagram.puml](class-diagram.puml) | [PNG](exports/04-class-diagram.png) |

- **حالات الاستخدام:** الحالات الأساسية بلون رملي. أما `<<include>>` فهي خطوة تحدث دائماً، و`<<extend>>` خطوة اختيارية. الإدارة دور مستقبلي، ولذلك تظهر بالرمادي.
- **ERD:** فيه الجداول وحقولها الأساسية فقط، مع PK وFK وUQ وتعدد العلاقة (1، N، 0..1).
- **الكلاسات:** فيه كلاسات المجال، ونوع الطلب (إعادة العملي) ضمن تصميم عام يقبل أنواعاً أخرى لاحقاً، ونمط Repository بتطبيقي Mock وApi.
- **الألوان والخطوط** مشتركة بين المخططات، ومكانها [_style.iuml](_style.iuml).

## إعادة التصدير

```bash
python -m venv tool/.venv
tool/.venv/Scripts/pip install -r tool/requirements.txt
tool/.venv/Scripts/python tool/export_diagrams.py
```

السكربت يحوّل المخططات إلى صور عبر خدمة [Kroki](https://kroki.io) العامة، فلا يحتاج Java. لاحظ أنه يرسل نص المخططات إلى هذه الخدمة.
