# 13 — نظام التصميم (Design System)

نظام التصميم مبني على **هوية كلية الهندسة الكهربائية والإلكترونية فقط**، ولا يستخدم أي عنصر من شعار الجامعة. المرجع البرمجي هو `lib/core/theme/`. أي قيمة في هذه الوثيقة (لون، خط، مسافة، نصف قطر) لها **Token** واحد هناك، ولا تُكتب يدوياً في الشاشات. القواعد في [10-coding-conventions.md](10-coding-conventions.md#7-الثيم-theme).

```mermaid
flowchart LR
    A["AppColors<br/>(قيم Hex خام — الملف الوحيد)"] --> B["ColorScheme<br/>light / dark"]
    A --> C["ThemeExtensions<br/>AppStatusColors · AppBrandColors"]
    D["AppTypography<br/>Cairo + IBM Plex Sans Arabic"] --> E["TextTheme"]
    F["AppSpacing · AppRadius · AppShadows"] --> G["Component Themes<br/>Card · Button · Input · Chip · NavBar"]
    B & C & E & G --> H["AppTheme.light() / AppTheme.dark()"]
    H --> I["Widgets عبر context.colors / context.text / context.status"]
```

---

## 1. الألوان

### 1.1 لوحة الهوية (Brand Palette)

| Token | القيمة | الاستخدام |
|---|---|---|
| `AppColors.primary` | `#004470` | أزرق الكلية: Seed للـ ColorScheme، الهيدر، الأزرار الرئيسية، العناوين المميزة |
| `AppColors.primaryDark` | `#002B4A` | الهيدر في الوضع الليلي، حالة الضغط (Pressed) للأزرار الرئيسية، النص على الحاويات الزرقاء |
| `AppColors.primaryLight` | `#2F7DB8` | **العناصر المحددة غير النصية**: مؤشر التبويب، حدود الحقل المركّز، أيقونة محددة، Switch/Radio |
| `AppColors.link` | `#286C9E` | **نص الروابط** (نسخة أغمق من Primary Light لتحقيق AA، انظر §1.5) |
| `AppColors.accent` | `#F5A623` | كهرماني (الكهرباء): **استخدام محدود** — مؤشرات، شارات، تمييز عنصر، خط زخرفي |
| `AppColors.container` | `#DCE8F3` | الحاويات الزرقاء الفاتحة: شارات المعلومات، مؤشر شريط التنقل، خلفية الأيقونات |
| `AppColors.background` | `#F4F7FA` | خلفية الشاشات (`scaffoldBackgroundColor`) |
| `AppColors.surface` | `#FFFFFF` | الكروت، الحقول، الـ Sheets |

#### قواعد الـ Accent `#F5A623`
- ✅ نقطة الإشعار غير المقروء، شارة "جديد"، خط تمييز رفيع (3–4px) على حافة بطاقة، أيقونة صغيرة على الهيدر الأزرق، رابط ثانوي على خلفية زرقاء.
- ✅ النص فوقه دائماً داكن: `onAccent = #2B1B00`.
- ❌ لا يُستخدم كخلفية لمساحات كبيرة (هيدر، زر رئيسي، شاشة).
- ❌ لا نص أبيض فوقه (2.03:1).
- ❌ لا يُستخدم كنص أو كأيقونة تحمل معنى على الأبيض أو الخلفية (2.03:1 و1.89:1). على الخلفيات الفاتحة يُستخدم `accentContainer` مع `onAccentContainer`.
- ⚠️ لا يُستخدم وحده للدلالة على حالة؛ الحالات لها ألوانها (§1.4). وحاوية الـ Accent قريبة من حاوية Warning، لذلك تحمل شارات الـ Accent دائماً أيقونة ونصاً مختلفين (مثل ⚡ "جديد") ولا تُستخدم لحالة.

### 1.2 ColorScheme — الوضع الفاتح

`ColorScheme.fromSeed(seedColor: #004470, brightness: light)` ثم `copyWith` بالقيم التالية لتثبيت الهوية:

| الدور (Role) | القيمة | النص فوقه | التباين |
|---|---|---|---|
| `primary` | `#004470` | `onPrimary` `#FFFFFF` | 10.19 |
| `primaryContainer` | `#DCE8F3` | `onPrimaryContainer` `#002B4A` | 11.69 |
| `secondary` | `#286C9E` | `onSecondary` `#FFFFFF` | 5.63 |
| `secondaryContainer` | `#DCE8F3` | `onSecondaryContainer` `#002B4A` | 11.69 |
| `tertiary` (Accent) | `#F5A623` | `onTertiary` `#2B1B00` | 8.23 |
| `tertiaryContainer` | `#FDEBC8` | `onTertiaryContainer` `#5C3A00` | 8.69 |
| `error` | `#B3261E` | `onError` `#FFFFFF` | 6.54 |
| `errorContainer` | `#FBE3E1` | `onErrorContainer` `#5C1A16` | 10.64 |
| `surface` | `#FFFFFF` | `onSurface` `#1A1C1E` | 17.09 |
| — | — | `onSurfaceVariant` `#4A5563` (نص ثانوي) | 7.58 |
| `surfaceContainerLow` | `#F4F7FA` (= Background) | `onSurface` | 15.9 |
| `surfaceContainer` | `#EEF2F7` | | |
| `surfaceContainerHigh` | `#E7EDF3` | | |
| `surfaceContainerHighest` | `#E1E8EF` | (لون أساس الـ Skeleton) | |
| `outline` | `#74808C` | حدود الحقول (عنصر غير نصي) | 4.03 (≥ 3 ✅) |
| `outlineVariant` | `#D3DCE6` | فواصل زخرفية فقط | — |

> `secondary` = لون الرابط (`#286C9E`) لأن مكوّنات Material 3 تستخدم `secondary` أحياناً كلون نص.
> `secondaryContainer` = `#DCE8F3` لأن `NavigationBar` يستخدمه كمؤشر للتبويب المحدد.

### 1.3 الوضع الليلي (Dark Mode)

الخلفية **كحلية مشتقة من `#002B4A`** (نفس الدرجة اللونية بإضاءة أقل)، وليست سوداء:

| الدور | القيمة | النص فوقه | التباين |
|---|---|---|---|
| Background (`scaffold`) | `#001526` | `onSurface` `#E3EAF2` | 15.25 |
| `surface` / `surfaceContainerLow` | `#0A2236` | `onSurface` `#E3EAF2` | 13.37 |
| `surfaceContainerHigh` | `#123049` | `onSurfaceVariant` `#A9B8C8` | 6.72 |
| — | — | `onSurfaceVariant` على `surface` | 8.01 |
| `primary` | `#9CCBF0` | `onPrimary` `#00304F` | 7.95 |
| `primaryContainer` | `#004470` | `onPrimaryContainer` `#CFE5FF` | 7.91 |
| `secondary` (رابط) | `#8EC1EA` | على `surface` | 8.47 |
| `tertiary` (Accent) | `#F5A623` | `onTertiary` `#2B1B00` · Accent على `surface` | 8.23 · 8.00 |
| `tertiaryContainer` | `#5C3A00` | `onTertiaryContainer` `#FFDDB0` | 7.87 |
| `error` | `#FFB4AB` | `onError` `#690005` | 7.72 |
| `outline` | `#7D90A5` | على `surface` | 4.95 |
| الهيدر (`AppBrandColors.header`) | `#002B4A` | نص أبيض | 14.54 |

> الهيدر `#002B4A` قريب من الخلفية `#001526` (1.27:1). هذا مقبول لأنه سطح زخرفي لا يحمل معلومة بلونه، لكن **يجب** فصله بحافته السفلية الدائرية وظل `AppShadows.header` حتى لا يذوب في الخلفية.

### 1.4 ألوان الحالات (`AppStatusColors` — ThemeExtension)

لكل حالة أربع قيم: `fg` (نص/أيقونة على السطح)، `onFg` (محتوى فوق `fg` كخلفية: أبيض في الفاتح، `#0A2236` في الليلي)، `container` (خلفية الشارة)، `onContainer` (النص على الشارة).

| الدرجة (`StatusTone`) | الاستخدام | فاتح: fg / container / onContainer | ليلي: fg / container |
|---|---|---|---|
| `success` | مقبول، حاضر، ناجح، نسبة غياب سليمة | `#1E7B45` / `#DDF3E4` / `#0E4A28` | `#7DD9A0` / `#123D28` |
| `warning` | قيد المراجعة، مقترب من حد الغياب، مسودة غير منشورة | `#8A5300` / `#FDEBCF` / `#4F2F00` | `#F5C26B` / `#4A3300` |
| `error` | مرفوض، غائب، راسب، متجاوز لحد الغياب | `#B3261E` / `#FBE3E1` / `#5C1A16` | `#FFB4AB` / `#5C1A16` |
| `info` | جديد/مُرسل، معلومة | `#005A9C` / `#DCEBF8` / `#00325A` | `#9CCBF0` / `#0B3557` |
| `neutral` | ملغى، بانتظار النظري، غير متاح | `#5F6873` / `#E8ECF0` / `#2F363D` | `#A9B8C8` / `#1F3A52` |

**ربط الحالات بالدرجات** (مصدر واحد في `status_tone_mapper.dart`):

| الكيان | الحالة | الدرجة | الأيقونة |
|---|---|---|---|
| Request | `submitted` | info | `send` |
| Request | `underReview` | warning | `hourglass_top` |
| Request | `approved` | success | `check_circle` |
| Request | `rejected` | error | `cancel` |
| Request | `cancelled` | neutral | `block` |
| Attendance record | `present` | success | `how_to_reg` |
| Attendance record | `absent` | error | `person_off` |
| Absence level | `ok` / `nearLimit` / `overLimit` | success / warning / error | `verified` / `warning_amber` / `error` |
| Grade | `pass` / `fail` | success / error | `check` / `close` |
| GradeEntry | `draft` / `published` | warning / success | `edit_note` / `public` |
| Session | `open` / `closed` / `cancelled` | info / neutral / neutral | `qr_code_2` / `lock` / `block` |
| Practical approval | `draft` / `pendingApproval` / `approved` / `returned` | neutral / warning / success / error | `edit_note` / `pending_actions` / `task_alt` / `undo` |
| Request type | `makeupSession` / `practicalRetake` | info / info | `event_repeat` / `replay` |
| Grading deadline (مادة/فئة) | مكتملة / قبل الموعد وغير مكتملة / **متأخرة** (`isOverdue`) | success / warning / error | `task_alt` / `schedule` / `alarm_off` |
| Section transfer | "منقول إلى الفئة" (شارة على الطالب) / "نُقلت من الفئة N" | info | `swap_horiz` |

> "التأخر" غير موجود كحالة حضور في الـ MVP؛ إن أُضيف (`late`) فدرجته `warning`.

### 1.5 مصفوفة التباين (WCAG 2.1)

الحدود المطلوبة: **4.5:1** للنص العادي، **3:1** للنص الكبير (≥ 24px عادي أو ≥ 18.66px عريض) وللعناصر غير النصية (حدود، أيقونات تحمل معنى، مؤشرات). الأرقام محسوبة بمعادلة WCAG للإضاءة النسبية.

#### ✅ تركيبات معتمدة (الوضع الفاتح)

| النص / العنصر | الخلفية | النسبة | المستوى |
|---|---|---|---|
| `#FFFFFF` | Primary `#004470` | 10.19 | AAA |
| `#FFFFFF` | Primary Dark `#002B4A` | 14.54 | AAA |
| `#C7D9EA` (نص ثانوي في الهيدر) | Primary `#004470` | 7.06 | AAA |
| Primary `#004470` | Surface / Background / Container | 10.19 / 9.48 / 8.19 | AAA |
| Primary Dark `#002B4A` | Surface / Container | 14.54 / 11.69 | AAA |
| `#1A1C1E` (onSurface) | Surface / Background / Container | 17.09 / 15.9 / 13.74 | AAA |
| `#4A5563` (نص ثانوي) | Surface / Background / Container | 7.58 / 7.05 / 6.09 | AAA / AAA / AA |
| Link `#286C9E` | Surface / Background / Container | 5.63 / 5.24 / 4.53 | AA |
| `#2B1B00` | Accent `#F5A623` | 8.23 | AAA |
| Primary Dark `#002B4A` | Accent `#F5A623` | 7.17 | AAA |
| Accent `#F5A623` (أيقونة/مؤشر) | Primary `#004470` / Primary Dark | 5.03 / 7.17 | AA / AAA |
| `#5C3A00` | Accent Container `#FDEBC8` | 8.69 | AAA |
| ألوان الحالات `fg` | Surface | 5.28 – 7.14 | AA+ |
| ألوان الحالات `fg` | Background `#F4F7FA` | 4.9 – 6.6 | AA |
| ألوان الحالات `onContainer` | `container` الخاص بها | 8.88 – 10.78 | AAA |
| Primary Light `#2F7DB8` (عنصر غير نصي) | Surface / Background | 4.42 / 4.11 | ≥ 3 ✅ |
| Outline `#74808C` (حدود حقل) | Surface | 4.03 | ≥ 3 ✅ |

الوضع الليلي: كل التركيبات في §1.3 و§1.4 بين **4.95 و15.25** (AA على الأقل).

#### ❌ تركيبات ممنوعة

| # | التركيبة | النسبة | البديل |
|---|---|---|---|
| X-1 | نص أبيض على Accent `#F5A623` | 2.03 | `#2B1B00` على Accent |
| X-2 | Accent كنص أو أيقونة ذات معنى على Surface/Background | 2.03 / 1.89 | `accentContainer` + `onAccentContainer`، أو `#8A5300` |
| X-3 | Accent على Container `#DCE8F3` | 1.63 | لا يوضع الـ Accent على الحاويات الزرقاء |
| X-4 | **Primary Light `#2F7DB8` كنص عادي** (روابط، تسميات) على Surface/Background | 4.42 / 4.11 | `AppColors.link` `#286C9E` (5.63). المسموح به فقط: نص ≥ 24px أو عنصر غير نصي |
| X-5 | نص أبيض على Primary Light `#2F7DB8` (زر) | 4.42 | الأزرار الرئيسية بلون Primary `#004470` فقط |
| X-6 | Primary Light على Container `#DCE8F3` | 3.56 | Primary أو Primary Dark على الحاوية |
| X-7 | ألوان الحالات `fg` على Container `#DCE8F3` (خاصة success: 4.25) | 4.25 – 5.74 | الشارة على Surface، أو استخدام `container` الخاص بالحالة |
| X-8 | أي نص على Container `#DCE8F3` بلون أفتح من `#4A5563` | < 4.5 | `onPrimaryContainer` `#002B4A` |
| X-9 | نص على العلامة المائية (`faculty_mark` بشفافية 10%) دون ضمان التباين مع الهيدر نفسه | — | النص يُقاس على لون الهيدر، والعلامة المائية لا تتجاوز 10% |
| X-10 | أيقونة/نص أبيض على ألوان الحالات `fg` في **الوضع الليلي** (الألوان فاتحة هناك) | 1.64 – 2.02 | `status.onFg(tone)` = `#0A2236` (8.01–9.89) |
| X-11 | نص "معطّل" مطلوب قراءته | — | العناصر المعطلة مستثناة من WCAG، لكن لا تُخفى فيها معلومات ضرورية |

> أي تركيبة جديدة تُقاس قبل اعتمادها، ويُضاف اختبار وحدة في `test/core/theme/contrast_test.dart` يتحقق من كل أزواج `on*` في الـ ColorScheme وفي `AppStatusColors` (≥ 4.5).

### 1.6 `AppBrandColors` (ThemeExtension)

ألوان الهوية التي لا مكان لها في `ColorScheme`، ولها قيمة مختلفة في كل وضع:

| Token | فاتح | ليلي |
|---|---|---|
| `header` | `#004470` | `#002B4A` |
| `onHeader` | `#FFFFFF` | `#FFFFFF` |
| `onHeaderMuted` | `#C7D9EA` | `#A9C4DC` |
| `headerPressed` | `#002B4A` | `#001E35` |
| `accent` / `onAccent` | `#F5A623` / `#2B1B00` | نفسها |
| `link` | `#286C9E` | `#8EC1EA` |
| `selected` | `#2F7DB8` | `#8EC1EA` |
| `watermarkOpacity` | `0.10` | `0.10` |
| `cardShadow` | `#0F002B4A` (6%) | `#66000000` (40%) |

---

## 2. الشعار والأصول (Assets)

### 2.0 اسم التطبيق

| الاستخدام | القيمة |
|---|---|
| الاسم العربي الكامل | **دليل كلية الهندسة الكهربائية والإلكترونية** |
| الاسم اللاتيني / العلامة | **UNI_GUIDE** |
| الاسم تحت أيقونة التطبيق (Launcher label) | `UNI_GUIDE` — قصير بما يكفي ليظهر كاملاً (الاسم العربي الكامل يُقصّ تحت الأيقونة) |
| مفاتيح الترجمة | `appName` = "دليل كلية الهندسة الكهربائية والإلكترونية" (ar) · "UNI_GUIDE" (en)، و`appBrand` = "UNI_GUIDE" في اللغتين |

- اسم الأيقونة يُضبط في `android/app/src/main/AndroidManifest.xml` (`android:label`) و`ios/Runner/Info.plist` (`CFBundleDisplayName`) عند بدء التنفيذ — المرحلة 0.
- `MaterialApp.onGenerateTitle` يستخدم `appName` المترجم.

### 2.1 الملفات

كل الملفات في `assets/images/`، بدقة **1024×1024**، وفُحصت (الأبعاد، الشفافية، اللون، منطقة الأمان):

| الملف | المحتوى | الاستخدام |
|---|---|---|
| `faculty_logo_round.png` | شعار الكلية الدائري الكامل (أزرق `#004470` على أبيض) | شاشة تسجيل الدخول، صفحة "حول التطبيق" — **داخل دائرة بيضاء** دائماً |
| `faculty_mark_white.png` | مبنى الكلية فقط، أبيض، خلفية شفافة (يملأ 95% من العرض) | شاشة البداية الأصلية، Splash داخل Flutter، العلامة المائية في هيدر الرئيسية، بطاقة الطالب في الوضع الليلي |
| `faculty_mark_blue.png` | مبنى الكلية فقط، أزرق `#004470`، خلفية شفافة | بطاقة الطالب الرقمية، أي سطح فاتح |
| `app_icon.png` | المبنى الأبيض على `#004470`، **بدون قناة شفافية** وبدون زوايا مرسومة | أيقونة iOS وأيقونة Android القديمة (`image_path`) |
| `app_icon_foreground.png` | المبنى الأبيض فقط، شفاف، **بهامش** (يشغل 55% من العرض، ونصف قطر أبعد نقطة 297px من 338px المسموحة) | Foreground الـ Adaptive Icon، والأيقونة أحادية اللون، وأيقونة شاشة البداية في Android 12+ |

- المسارات معرّفة في `lib/core/constants/app_assets.dart` فقط:

```dart
abstract final class AppAssets {
  static const _dir = 'assets/images';
  static const facultyLogoRound = '$_dir/faculty_logo_round.png';
  static const facultyMarkWhite = '$_dir/faculty_mark_white.png';
  static const facultyMarkBlue  = '$_dir/faculty_mark_blue.png';
  // app_icon*.png للأدوات فقط (أيقونة/Splash)، ولا تُستخدم داخل الواجهة.
}
```

- المجلد مسجّل في `pubspec.yaml` تحت `flutter: assets:`.
- الدقة 1024 تكفي لكل الأحجام المعروضة (أكبرها 160dp × 3 = 480px)؛ لا حاجة لمتغيرات `2.0x/` و`3.0x/`. يُستخدم `cacheWidth` عند العرض الصغير لتوفير الذاكرة.

### 2.2 قواعد الاستخدام

- ❌ لا يُعدّل الشعار، ولا تُغيّر ألوانه أو نسبه (`BoxFit.contain` دائماً، وعرض وارتفاع متساويان — كل الملفات مربعة).
- ❌ لا يُقصّ، ولا يُدوَّر، ولا تُضاف له ظلال أو تأثيرات، **ولا يُعكس في RTL** (`matchTextDirection: false`).
- ✅ مساحة فارغة حول الشعار الدائري لا تقل عن 12% من قطره.
- ✅ الشعار الدائري يوضع على دائرة بيضاء `#FFFFFF` قطرها = قطر الشعار + 16px، حتى في الوضع الليلي.
- ✅ العلامة البيضاء (`faculty_mark_white`) على الأسطح الزرقاء/الداكنة فقط؛ والزرقاء (`faculty_mark_blue`) على الأسطح البيضاء/الفاتحة فقط.
- ✅ الشعار والعلامة صور زخرفية/هوية: `Semantics(label: 'شعار كلية الهندسة الكهربائية والإلكترونية')` للشعار الدائري، و`excludeFromSemantics: true` للعلامة المائية.

### 2.3 أيقونة التطبيق — `flutter_launcher_icons`

الإعدادات في `pubspec.yaml` (وليس ملفاً منفصلاً):

```yaml
flutter_launcher_icons:
  android: "launcher_icon"
  ios: true
  image_path: "assets/images/app_icon.png"
  remove_alpha_ios: true
  min_sdk_android: 21
  adaptive_icon_background: "#004470"
  adaptive_icon_foreground: "assets/images/app_icon_foreground.png"
  adaptive_icon_foreground_inset: 0
  adaptive_icon_monochrome: "assets/images/app_icon_foreground.png"
```

- **الزوايا الدائرية يطبّقها نظام التشغيل** (قناع Android Adaptive Icon وقناع iOS)، لذلك لا تُرسم داخل الصورة.
- `adaptive_icon_foreground_inset: 0` لأن الهامش **موجود أصلاً داخل** `app_icon_foreground.png`؛ القيمة الافتراضية (16) كانت ستصغّر المبنى مرة ثانية.
- `android: "launcher_icon"` ينشئ أيقونة باسم جديد ويحدّث `AndroidManifest.xml` بدل استبدال `ic_launcher` الافتراضية.
- الأمر (لاحقاً، لم يُشغَّل بعد): `dart run flutter_launcher_icons`.

### 2.4 شاشة البداية — `flutter_native_splash` + Splash داخل Flutter

```yaml
flutter_native_splash:
  color: "#004470"
  image: assets/images/faculty_mark_white.png
  android_gravity: center
  ios_content_mode: center
  fullscreen: false
  web: false
  android_12:
    color: "#004470"
    icon_background_color: "#004470"
    image: assets/images/app_icon_foreground.png
```

- الخلفية `#004470` في الوضعين الفاتح والليلي (هوية ثابتة عند الإطلاق، بلا `color_dark`).
- **Android 12+** يعرض الأيقونة داخل دائرة قطرها ثلثا مساحة الأيقونة. `faculty_mark_white.png` يملأ 95% من العرض فكان سيُقصّ، لذلك تستخدم `android_12` نسخة `app_icon_foreground.png` ذات الهامش (نفس المبنى الأبيض).
- الصورة 1024px تُعامل كـ 4x، أي نحو **256dp** على الشاشة في iOS وAndroid قبل 12.
- **قيد تقني:** الشاشة الأصلية لا تعرض نصاً تحت الأيقونة، لذلك:
  1. **Native splash**: `#004470` مع المبنى الأبيض فقط.
  2. **Splash داخل Flutter** (`SplashScreen`، المسار `/splash`): نفس الخلفية والمبنى (`faculty_mark_white`، عرض 160dp) في المنتصف، ثم يظهر **اسم التطبيق** تحته بحركة Fade 300ms، ومؤشر تحميل خطي رفيع بلون Accent أسفل الشاشة أثناء استعادة الجلسة.
- النص في Splash داخل Flutter:
  - السطر الأول **"UNI_GUIDE"**: `headlineMedium` بخط Cairo، أبيض، `letterSpacing: 1.5`، اتجاه LTR دائماً.
  - السطر الثاني **"دليل كلية الهندسة الكهربائية والإلكترونية"**: `titleMedium` أبيض، حتى سطرين، `textAlign: center`، بعرض أقصى 280dp.
- الأمر (لاحقاً، لم يُشغَّل بعد): `dart run flutter_native_splash:create`.

---

## 3. الخطوط (Typography)

| الاستخدام | الخط | الأوزان |
|---|---|---|
| العناوين (`display*`, `headline*`, `title*`) | **Cairo** | 600, 700 |
| النصوص والتسميات (`body*`, `label*`) | **IBM Plex Sans Arabic** | 400, 500, 600 |

- عبر `google_fonts` (`GoogleFonts.cairo`, `GoogleFonts.ibmPlexSansArabic`).
- **العمل بدون إنترنت:** ملفات الخطوط (`.ttf`) تُضمّن في `assets/google_fonts/` وتُسجّل في `pubspec.yaml`، مع `GoogleFonts.config.allowRuntimeFetching = false` في `bootstrap.dart`. بهذا لا يجلب التطبيق الخطوط من الإنترنت في أول تشغيل، ولا تظهر الواجهة بخط احتياطي (NFR-30).
- الخطان يدعمان العربية واللاتينية، فلا حاجة لخط منفصل للإنكليزية.

### سلّم الأحجام (`TextTheme`)

ارتفاع السطر أكبر من قيم Material الافتراضية لأن الحروف العربية تحتاج مساحة أكبر للتشكيل والحروف النازلة.

| Style | الخط | الحجم / ارتفاع السطر | الوزن | الاستخدام |
|---|---|---|---|---|
| `displaySmall` | Cairo | 32 / 44 | 700 | محجوز (غير مستخدم حالياً) |
| `headlineLarge` | Cairo | 28 / 40 | 700 | — (محجوز) |
| `headlineMedium` | Cairo | 24 / 34 | 700 | ترحيب الرئيسية في الهيدر |
| `headlineSmall` | Cairo | 22 / 30 | 700 | قيمة كرت الإحصائيات، النسبة داخل الحلقة الكبيرة |
| `titleLarge` | Cairo | 20 / 28 | 700 | عنوان الـ AppBar، عناوين الأقسام |
| `titleMedium` | Cairo | 16 / 24 | 600 | اسم الطالب في البطاقة، عناوين الكروت |
| `titleSmall` | Cairo | 14 / 22 | 600 | عناوين عناصر الـ Timeline |
| `bodyLarge` | IBM Plex Sans Arabic | 16 / 26 | 400 | نصوص الحقول، الفقرات |
| `bodyMedium` | IBM Plex Sans Arabic | 14 / 22 | 400 | النص الافتراضي |
| `bodySmall` | IBM Plex Sans Arabic | 12 / 18 | 400 | التواريخ، النصوص المساعدة |
| `labelLarge` | IBM Plex Sans Arabic | 14 / 20 | 600 | الأزرار |
| `labelMedium` | IBM Plex Sans Arabic | 12 / 16 | 600 | Status Chip، الشارات |
| `labelSmall` | IBM Plex Sans Arabic | 11 / 16 | 500 | تسميات الكروت الصغيرة |

- الأرقام الجامعية والعلامات والنسب تستخدم `FontFeature.tabularFigures()` لمحاذاة الأعمدة؛ تُوفَّر كـ `context.text.numeric(style)` في `AppTypography`.
- ألوان العناوين: `onSurface` افتراضياً، و`primary` للعناوين المميزة، ولا لون صريح في الـ Widget.
- يدعم السلّم تكبير الخط حتى 1.3× (NFR-23)؛ الكروت لا تحدد ارتفاعاً ثابتاً للنص.

---

## 4. المسافات، الزوايا، الظلال

### 4.1 المسافات (`AppSpacing`)

| Token | القيمة | الاستخدام النموذجي |
|---|---|---|
| `xs` | 4 | بين أيقونة ونصها داخل الشارة |
| `sm` | 8 | بين عناصر متقاربة، حشوة الشارة العمودية |
| `md` | 12 | بين الكروت في قائمة، حشوة الشارة الأفقية |
| `lg` | 16 | حشوة الكرت الداخلية، هامش الشاشة الأفقي |
| `xl` | 24 | بين أقسام الشاشة |
| `xxl` | 32 | فراغات Empty State، أعلى/أسفل الشاشات الفارغة |

لا قيم أخرى. إن احتجت قيمة غير موجودة فهذا مؤشر على تصميم يحتاج مراجعة، وليس سبباً لإضافة Token.

### 4.2 نصف القطر (`AppRadius`)

| Token | القيمة | الاستخدام |
|---|---|---|
| `card` | 16 | الكروت، بطاقة الطالب، الـ Bottom Sheets (الزاويتان العلويتان)، الحوارات، الـ Skeleton blocks |
| `control` | 12 | الأزرار، حقول الإدخال، مبدّل الدور، مربعات الأيقونات |
| `header` | 24 | الزاويتان السفليتان للهيدر الأزرق |
| `pill` | 999 | Status Chip، الشارات، مؤشر شريط التنقل |
| — | دائرة | الصور الشخصية، دائرة الشعار، حلقة الحضور، عقد الـ Timeline |

> `header = 24` قيمة أضفتها لأن الهيدر أعرض من الكرت ويحتاج انحناءً أوضح. يمكن توحيدها مع 16 إن فضّلت ذلك.

### 4.3 الظلال (`AppShadows`)

| Token | فاتح | الاستخدام |
|---|---|---|
| `card` | `0 2 8` بلون `cardShadow` | الكروت العادية (أو Elevation 0 مع حدود `outlineVariant`) |
| `raised` | `0 8 24` بلون `#1A002B4A` | بطاقة الطالب المتداخلة، الشعار الدائري |
| `header` | `0 4 16` بلون `#26001526` | الهيدر في الوضع الليلي فقط |

الوضع الليلي يعتمد على **تدرج الأسطح** (`surface` ← `surfaceContainerHigh`) أكثر من الظلال.

---

## 5. المكوّنات

كل مكوّن عام في `lib/core/widgets/` ويقرأ الألوان من الثيم فقط. المكوّنات الخاصة بميزة في مجلد الميزة.

### 5.1 الهيدر الأزرق — `AppHeader`

```text
┌───────────────────────────────────────────┐  ← header color، حتى أعلى شريط الحالة
│  🔔                               ☰       │  أيقونات onHeader
│                                           │
│  مرحباً، محمد                       🏛️   │  headlineMedium onHeader + العلامة المائية
│  هندسة البرمجيات · السنة الثالثة          │  bodyMedium onHeaderMuted
│                                           │
╰──────╮                         ╭──────────╯  ← نصف قطر سفلي 24
       (البطاقة المتداخلة تبدأ هنا)
```

| الخاصية | القيمة |
|---|---|
| اللون | `brand.header` |
| الارتفاع | 184 في الرئيسية (مع البطاقة المتداخلة)، 120 في الشاشات الأخرى |
| الزوايا | `BorderRadius.vertical(bottom: Radius.circular(AppRadius.header))` |
| الحشوة | أفقياً `lg`، وأسفل `xl` |
| العلامة المائية | `faculty_mark_white` بحجم 160، شفافية `brand.watermarkOpacity` (10%)، في الزاوية **السفلية الطرفية** (`PositionedDirectional(end: -24, bottom: -16)`)، مقصوصة بحدود الهيدر، وتظهر في الرئيسية فقط |
| شريط الحالة | `SystemUiOverlayStyle.light` (أيقونات بيضاء) عبر `AnnotatedRegion` |
| Semantics | العنوان `header: true` |

### 5.2 بطاقة الطالب الرقمية — `StudentIdCard`

مكانها `features/home/presentation/widgets/student_id_card.dart`، وتتداخل مع الهيدر بمقدار **56px**.

```text
╭──────────────────────────────────────────────╮
│▌ ┌────┐  محمد سامي الزعبي             🏛️   │  ▌ = خط Accent بعرض 4 على الحافة البادئة
│▌ │ م س│  الرقم الجامعي                      │  🏛️ = faculty_mark_blue (40×40)
│▌ └────┘  20241005                           │  titleMedium رقم tabular
│▌                                             │
│▌ [ هندسة البرمجيات ونظم المعلومات ] [ السنة 3 ] │  شارات primaryContainer
╰──────────────────────────────────────────────╯
```

| العنصر | المواصفات |
|---|---|
| الحاوية | `surface`، `AppRadius.card`، `AppShadows.raised`، حشوة `lg`، هامش أفقي `lg` |
| خط التمييز | 4px بلون `brand.accent` على الحافة **البادئة** (`start`، أي يمين في RTL). عنصر زخرفي لا يحمل معنى، لذلك لا يخضع لـ 3:1 |
| الصورة الشخصية | دائرة 56؛ عند غياب الصورة: الأحرف الأولى `titleMedium` بلون `onPrimaryContainer` على `primaryContainer` (11.69) |
| الاسم | `titleMedium`، `onSurface`، سطران كحد أقصى مع `ellipsis` |
| الرقم الجامعي | تسمية `labelSmall` `onSurfaceVariant` + الرقم `titleMedium` tabular `primary`، مع زر نسخ صغير (`content_copy` 18) |
| القسم والسنة | شارتان (`pill`) `primaryContainer` / `onPrimaryContainer` بخط `labelMedium` |
| علامة الكلية | `faculty_mark_blue` 40×40 في الزاوية العلوية الطرفية (`end`)، `excludeFromSemantics` |
| الضغط | يفتح الملف الشخصي |
| نسخة الدكتور (`DoctorIdCard`) | نفس التصميم: الاسم مسبوقاً باللقب، "الرقم الوظيفي EMP-1002"، شارة القسم وشارة اللقب العلمي |
| نسخة المعيد (`TaIdCard`) | نفس التصميم: الاسم مسبوقاً بـ "م."، "الرقم الوظيفي EMP-2001"، شارة القسم وشارة الصفة (معيد / مشرف عملي)، وعدد فئاته في الفصل الحالي |
| الوضع الليلي | الحاوية `surfaceContainerHigh`، والعلامة `faculty_mark_white` بشفافية 80% |
| Semantics | `MergeSemantics`: "بطاقة الطالب: محمد سامي الزعبي، الرقم الجامعي 20241005، هندسة البرمجيات، السنة الثالثة" |

### 5.3 كرت الإحصائيات — `StatCard`

```text
╭─────────────────────╮
│ ┌──┐                │  أيقونة 24 داخل مربع 40 (AppRadius.control) بلون container الدرجة
│ └──┘                │
│ 87%                 │  headlineSmall tabular، onSurface
│ نسبة الحضور         │  labelSmall onSurfaceVariant
│ ▲ 4% عن الشهر الماضي │  (اختياري) bodySmall بلون fg الدرجة
╰─────────────────────╯
```

| الخاصية | القيمة |
|---|---|
| الخصائص | `icon`, `value`, `label`, `tone` (`StatusTone` أو `neutral`/`primary`)، `onTap?`, `trend?` |
| الحاوية | `surface`، `AppRadius.card`، حشوة `lg`، حد أدنى للعرض 148 |
| مربع الأيقونة | خلفية `status.container(tone)` أو `primaryContainer`، والأيقونة `status.onContainer(tone)` |
| التخطيط | `Wrap`/Grid بعمودين، والمسافة بينها `md` |
| أمثلة الطالب | نسبة الحضور الإجمالية (حسب المستوى)، الطلبات قيد المراجعة (warning)، المعدّل (primary) |
| أمثلة الدكتور | الجلسات هذا الأسبوع (primary)، متوسط الحضور، **المتجاوزون** (error)، علامات غير منشورة (warning) |
| Semantics | "نسبة الحضور: 87 بالمئة" |

### 5.4 شارة الحالة — `StatusChip`

| الخاصية | القيمة |
|---|---|
| الخصائص | `tone`, `label`, `icon` (إلزامي — لا شارة بلون فقط)، `dense` |
| الحاوية | `status.container(tone)`، `AppRadius.pill`، ارتفاع 28 (`dense`: 24) |
| المحتوى | أيقونة 16 + `xs` + نص `labelMedium`، والاثنان بلون `status.onContainer(tone)` |
| الحشوة | أفقياً `md`، عمودياً 0 |
| الاتجاه | الأيقونة في البداية (`start`) |
| Semantics | "الحالة: قيد المراجعة" |

بناؤها يتم من الكيان مباشرة عبر `StatusChip.fromRequest(status)` و`StatusChip.fromAbsenceLevel(level)` باستخدام جدول الربط في §1.4، ولا تُختار الألوان في الشاشة.

### 5.5 حلقة الحضور — `AttendanceRing`

```text
      ╭──────╮
    ╱   75%   ╲     ← النسبة: headlineSmall (الكبيرة) / titleMedium (الصغيرة)
   │   حضور    │    ← labelSmall onSurfaceVariant
    ╲    ▪    ╱     ← ▪ علامة صغيرة عند حد الحضور الأدنى (75%)
      ╰──────╯
```

| الخاصية | القيمة |
|---|---|
| الخصائص | `attendanceRate` (0..1)، `level` (`ok`/`nearLimit`/`overLimit`)، `size` (`small` 56 / `medium` 88 / `large` 140)، `label` |
| الرسم | `CustomPainter`، سماكة 6 / 8 / 12، أطراف دائرية |
| المسار (Track) | `surfaceContainerHighest` |
| القوس | `status.fg(level)`: success / warning / error، فاللون يتبع **مستوى الغياب** وليس النسبة الخام |
| علامة الحد | خط قصير بلون `onSurfaceVariant` عند `1 - maxAbsenceRatio` (75%) |
| البداية والاتجاه | يبدأ من الأعلى، ويسير **مع اتجاه القراءة**: مع عقارب الساعة في LTR وعكسها في RTL (عبر `Directionality.of(context)`) |
| الحركة | 600ms `Curves.easeOutCubic` من 0، ودون حركة إذا كان `MediaQuery.disableAnimationsOf(context)` |
| بلا جلسات | حلقة رمادية مع "—" ونص "لا جلسات بعد" |
| الاستخدام | `small` في بطاقة المادة (S-02)، `large` في تفاصيل المادة (S-03)، `medium` في قائمة طلاب الدكتور (D-08) |
| Semantics | "نسبة الحضور 25 بالمئة، الغياب 75 بالمئة، متجاوز للحد المسموح" |

### 5.6 الخط الزمني للطلب — `RequestTimeline`

```text
  ● مُرسل                         ← عقدة 24 ممتلئة بلون fg الدرجة + أيقونة 14 بيضاء/onColor
  │ 16 نوفمبر 2026، 09:12 · بواسطتك
  │
  ● قيد المراجعة
  │ 17 نوفمبر 2026، 10:00 · شؤون الطلاب
  │
  ◉ مقبول                         ← العقدة الحالية: 28 مع حلقة خارجية بلون container
    19 نوفمبر 2026، 12:30
    ╭─────────────────────────────╮
    │ تمت الموافقة، يحضر الطالب…  │  ← ملاحظة القرار: كرت container الدرجة
    ╰─────────────────────────────╯
```

| الخاصية | القيمة |
|---|---|
| الموضع | العقد والخط على الحافة **البادئة** (يمين في RTL)، والمحتوى بعدها بمسافة `md` |
| العقدة | دائرة 24، لونها `status.fg(tone)`، والأيقونة بداخلها `status.onFg(tone)`: أبيض في الفاتح (5.28–7.14)، و`surface` الداكن `#0A2236` في الليلي (8.01–9.89)؛ والعقدة الأخيرة 28 مع حلقة `status.container` بعرض 4 |
| الخط الواصل | 2px `outlineVariant` |
| الخطوة المتوقعة التالية | (اختياري) عقدة مفرغة بحد `outline` مع نص `onSurfaceVariant` مثل "بانتظار القرار"، ولا تظهر للحالات النهائية |
| العنوان | `titleSmall` `onSurface` |
| التاريخ والمنفّذ | `bodySmall` `onSurfaceVariant`، بتاريخ محلي (`intl`) |
| الملاحظة | كرت بخلفية `status.container(tone)` ونص `status.onContainer(tone)`، `AppRadius.control`، حشوة `md` |
| Semantics | كل عنصر: "الحالة مقبول، بتاريخ 19 نوفمبر، الملاحظة: …" |

### 5.7 مبدّل الدور — `RoleSelector`

```text
╭──────────────────────────────────────╮
│ ╭───────────╮                        │   track: primaryContainer
│ │ 🎓  طالب  │  👨‍🏫 دكتور   🛠 معيد  │   المحدد: primary + نص أبيض
│ ╰───────────╯                        │   غير المحدد: نص onPrimaryContainer
╰──────────────────────────────────────╯
```

| الخاصية | القيمة |
|---|---|
| البنية | `SegmentedButton<UserRole>` بثيم مخصص، أو Widget مخصص بمؤشر منزلق |
| الأبعاد | ارتفاع 48، `AppRadius.control` للمسار، والمؤشر `AppRadius.control - 4` مع إزاحة 4 |
| الألوان | المسار `primaryContainer`؛ المؤشر `primary`؛ المحدد `onPrimary` (10.19)؛ غير المحدد `onPrimaryContainer` (11.69) |
| الأيقونات | `school` للطالب، `co_present` للدكتور، `engineering` للمعيد (20) |
| الحركة | انزلاق المؤشر 200ms `easeOut`، ويتبع الاتجاه (الطالب أولاً = يمين في RTL) |
| السلوك | تغيير الدور يغيّر تسمية حقل المعرّف ونوع لوحة المفاتيح والـ hint (`20241005` / `EMP-1001`)، ويمسح رسالة الخطأ |
| Semantics | مجموعة اختيار: "نوع الحساب، طالب، محدد، 1 من 3" |
| ثلاثة خيارات | الأجزاء متساوية العرض؛ على الشاشات الأضيق من 340 تُخفى الأيقونات ويبقى النص |

### 5.8 الحالة الفارغة — `EmptyState`

| الخاصية | القيمة |
|---|---|
| الخصائص | `icon`, `title`, `message?`, `actionLabel?`, `onAction?` |
| الرسم | أيقونة 48 بلون `primary` داخل دائرة 96 بلون `primaryContainer` (لا صور ولا الشعار) |
| العنوان | `titleMedium` `onSurface`، في المنتصف |
| الرسالة | `bodyMedium` `onSurfaceVariant`، أقصى عرض 320 |
| الإجراء | `FilledButton` (Primary) أو `TextButton` بلون الرابط |
| المسافات | `xxl` أعلى وأسفل، `lg` بين الأيقونة والعنوان، `sm` بين العنوان والرسالة، `xl` قبل الزر |
| المتغيرات | لا طلبات (`inbox` + "تقديم طلب")، لا إشعارات (`notifications_none`)، لا علامات منشورة (`school`)، لا جلسات (`event_busy` + "جلسة جديدة")، بدون اتصال (`cloud_off` + "إعادة المحاولة") |
| الخطأ | `ErrorView` بنفس التخطيط مع أيقونة `error_outline` بلون `status.fg(error)` على `status.container(error)` |

### 5.9 التحميل الهيكلي — `Skeleton`

| الخاصية | القيمة |
|---|---|
| الأسلوب | يعيد استخدام تخطيط المكوّن الحقيقي (حزمة `skeletonizer` مع `Skeletonizer(enabled: isLoading)`)، أو Widgets بسيطة (`SkeletonBox`, `SkeletonLine`) بنفس الأبعاد |
| الألوان | الأساس `surfaceContainerHighest`، والوميض (Shimmer) `surfaceContainerLow` في الفاتح و`surfaceContainerHigh` في الليلي |
| الزوايا | الكتل `AppRadius.card`، والأسطر 6 (استثناء خاص بالأسطر الرقيقة) |
| الحركة | Shimmer يتحرك **مع اتجاه القراءة** (من اليمين لليسار في RTL)، دورته 1200ms؛ وثابت عند `disableAnimations` |
| الاستخدام | أول تحميل فقط؛ عند التحديث بالسحب تبقى البيانات القديمة مع مؤشر التحديث |
| قوالب جاهزة | `StudentIdCard.skeleton()`، `StatCard.skeleton()`، `CourseTile.skeleton()`، `RequestCard.skeleton()` |
| Semantics | `Semantics(label: 'جارٍ التحميل', liveRegion: true)` على الحاوية، والعناصر الداخلية مستبعدة |

### 5.10 مكوّنات Material الأساسية (Component Themes)

| المكوّن | المواصفات |
|---|---|
| `FilledButton` (رئيسي) | `primary` / `onPrimary`، ارتفاع 48، `AppRadius.control`، `labelLarge`؛ Pressed: `primaryDark` |
| `OutlinedButton` | حد `outline`، نص `primary` |
| `TextButton` | نص `brand.link` |
| `InputDecoration` | معبأ بـ `surface`، حد `outline`، المركّز `brand.selected` بعرض 2، الخطأ `error`، `AppRadius.control`، حشوة `lg` |
| `Card` | `surface`، `AppRadius.card`، Elevation 0 + `AppShadows.card` |
| `NavigationBar` | خلفية `surface`، المؤشر `secondaryContainer` (`#DCE8F3`)، الأيقونة المحددة `primary`، الشارة (Badge) `accent` بنص `onAccent` |
| زر المسح الأوسط (للطالب) | دائرة 56 بلون `primary` وأيقونة `qr_code_scanner` بيضاء، مرفوعة 12 عن الشريط |
| `TabBar` | المؤشر `brand.selected` بسماكة 3، النص المحدد `primary`، غير المحدد `onSurfaceVariant` |
| `AppBar` (الشاشات الفرعية) | `surface` و`onSurface`، دون ظل حتى التمرير (`scrolledUnderElevation: 2`) |
| `SnackBar` | `inverseSurface`، والإجراء بلون `inversePrimary` |
| Badge إشعار غير مقروء | نقطة 8 بلون `accent` على أيقونة الجرس فوق الهيدر الأزرق (5.03) |

---

## 6. الشاشات المميزة

### 6.1 تسجيل الدخول

```text
┌──────────────────────────────────┐
│██████████ header (primary) ██████│  ارتفاع 200، زوايا سفلية 24
│██████████████████████████████████│
│██████████   ╭──────╮   ██████████│
╰─────────────│ شعار │─────────────╯  faculty_logo_round 104 داخل دائرة بيضاء 120، AppShadows.raised
              ╰──────╯                 متداخل مع الهيدر بمقدار 60
        دليل الطالب الجامعي            titleLarge primary
   كلية الهندسة الكهربائية والإلكترونية  bodyMedium onSurfaceVariant

   [  طالب  |  دكتور  |  معيد  ]       RoleSelector
   ┌──────────────────────────────┐
   │ الرقم الجامعي                 │    TextField
   └──────────────────────────────┘
   ┌──────────────────────────────┐
   │ كلمة المرور               👁  │
   └──────────────────────────────┘
   [          تسجيل الدخول          ]  FilledButton عرض كامل
        حسابات تجريبية (Mock فقط)       TextButton بلون الرابط
```

### 6.2 صفحة "حول التطبيق"
الشعار الدائري 96 داخل دائرة بيضاء في الأعلى، اسم التطبيق ("UNI_GUIDE" ثم "دليل كلية الهندسة الكهربائية والإلكترونية") والإصدار، اسم الكلية، روابط (سياسة الخصوصية، التراخيص `showLicensePage`).

### 6.3 الرئيسية
`AppHeader` بارتفاع 184 مع العلامة المائية، ثم `StudentIdCard` (أو `DoctorIdCard` / `TaIdCard`) متداخلة، ثم شبكة `StatCard`، ثم الأقسام (تنبيه الغياب، آخر الطلبات، آخر العلامات).

---

## 7. دعم RTL

| القاعدة | التطبيق |
|---|---|
| الاتجاهات المنطقية | `EdgeInsetsDirectional`، `AlignmentDirectional`، `PositionedDirectional`، `BorderRadiusDirectional`، و`start/end` بدل `left/right` |
| الأيقونات الاتجاهية | `arrow_back`, `chevron_right`, `send`… تنعكس تلقائياً في `Icon`؛ للأيقونات المخصصة `Transform.flip` حسب الاتجاه |
| الأيقونات غير الاتجاهية | لا تُعكس: الشعار، العلامة، `qr_code`، الساعة، علامة ✓ |
| الأرقام | الأرقام الجامعية والعلامات والنسب داخل `Directionality(textDirection: TextDirection.ltr)` عند دمجها مع رموز (مثل `24/30` و`EMP-1002`) لمنع انقلاب الترتيب |
| النص المختلط | الأسماء الإنكليزية للمواد داخل نص عربي تُعزل بـ `Bidi` (`⁨…⁩`) عند الحاجة |
| الحركات | الانزلاق، والـ Shimmer، واتجاه حلقة الحضور، والانتقال بين الصفحات تتبع اتجاه القراءة |
| الاختبار | Golden test لكل مكوّن في §5 بـ `ar` (RTL) و`en` (LTR) × فاتح/ليلي |

---

## 8. هيكل ملفات الثيم — `lib/core/theme/`

```text
lib/core/
├── theme/
│   ├── app_colors.dart                # القيم الخام Hex — الملف الوحيد في المشروع الذي يحتوي Color(0x…)
│   ├── app_color_schemes.dart         # lightColorScheme / darkColorScheme (fromSeed + copyWith)
│   ├── app_brand_colors.dart          # ThemeExtension: header, accent, link, selected, watermark…
│   ├── app_status_colors.dart         # ThemeExtension + enum StatusTone + fg/container/onContainer
│   ├── status_tone_mapper.dart        # RequestStatus/AbsenceLevel/GradeResult… → StatusTone + Icon
│   ├── app_typography.dart            # TextTheme (Cairo + IBM Plex Sans Arabic) + numeric()
│   ├── app_spacing.dart               # xs..xxl
│   ├── app_radius.dart                # card 16, control 12, header 24, pill
│   ├── app_shadows.dart               # card, raised, header
│   ├── app_component_themes.dart      # Button, Input, Card, Chip, NavigationBar, TabBar, AppBar…
│   ├── app_theme.dart                 # AppTheme.light() / AppTheme.dark() — يجمع كل ما سبق
│   └── theme_context_ext.dart         # context.colors, context.text, context.status, context.brand
├── constants/
│   └── app_assets.dart                # مسارات الصور والشعارات
└── widgets/
    ├── app_header.dart
    ├── stat_card.dart
    ├── status_chip.dart
    ├── attendance_ring.dart
    ├── status_timeline.dart           # RequestTimeline عام قابل لإعادة الاستخدام
    ├── empty_state.dart
    ├── error_view.dart
    ├── skeleton.dart
    └── faculty_logo.dart              # FacultyLogo.round(size) / FacultyMark.white|blue(size)
```

### مقتطفات مرجعية

```dart
// app_colors.dart — القيم الخام فقط، لا تُستورد خارج core/theme
abstract final class AppColors {
  static const primary = Color(0xFF004470);
  static const primaryDark = Color(0xFF002B4A);
  static const primaryLight = Color(0xFF2F7DB8);
  static const link = Color(0xFF286C9E);
  static const accent = Color(0xFFF5A623);
  static const onAccent = Color(0xFF2B1B00);
  static const container = Color(0xFFDCE8F3);
  static const background = Color(0xFFF4F7FA);
  static const surface = Color(0xFFFFFFFF);
  static const darkBackground = Color(0xFF001526);
  static const darkSurface = Color(0xFF0A2236);
  // … بقية القيم من الجداول أعلاه
}
```

```dart
// app_color_schemes.dart
final lightColorScheme = ColorScheme.fromSeed(
  seedColor: AppColors.primary,
  brightness: Brightness.light,
).copyWith(
  primary: AppColors.primary,
  onPrimary: Colors.white,
  primaryContainer: AppColors.container,
  onPrimaryContainer: AppColors.primaryDark,
  secondary: AppColors.link,
  secondaryContainer: AppColors.container,
  onSecondaryContainer: AppColors.primaryDark,
  tertiary: AppColors.accent,
  onTertiary: AppColors.onAccent,
  surface: AppColors.surface,
  surfaceContainerLow: AppColors.background,
  // …
);
```

```dart
// theme_context_ext.dart
extension ThemeContextX on BuildContext {
  ColorScheme get colors => Theme.of(this).colorScheme;
  TextTheme get text => Theme.of(this).textTheme;
  AppStatusColors get status => Theme.of(this).extension<AppStatusColors>()!;
  AppBrandColors get brand => Theme.of(this).extension<AppBrandColors>()!;
}

// الاستخدام داخل Widget
Container(
  color: context.status.container(StatusTone.warning),
  child: Text(label, style: context.text.labelMedium?.copyWith(color: context.status.onContainer(StatusTone.warning))),
)
```

```dart
// app_theme.dart
abstract final class AppTheme {
  static ThemeData light() => _build(lightColorScheme, AppStatusColors.light, AppBrandColors.light, AppColors.background);
  static ThemeData dark()  => _build(darkColorScheme,  AppStatusColors.dark,  AppBrandColors.dark,  AppColors.darkBackground);

  static ThemeData _build(ColorScheme scheme, AppStatusColors status, AppBrandColors brand, Color scaffold) {
    final textTheme = AppTypography.textTheme(scheme);
    return ThemeData(
      useMaterial3: true,
      colorScheme: scheme,
      scaffoldBackgroundColor: scaffold,
      textTheme: textTheme,
      extensions: [status, brand],
      filledButtonTheme: AppComponentThemes.filledButton(scheme, brand),
      inputDecorationTheme: AppComponentThemes.input(scheme, brand),
      cardTheme: AppComponentThemes.card(scheme),
      navigationBarTheme: AppComponentThemes.navigationBar(scheme, brand, textTheme),
      // …
    );
  }
}
```

---

## 9. قائمة تحقق للمراجعة (Design QA)

- [ ] لا `Color(0x…)` ولا `Colors.*` (عدا `Colors.transparent`) ولا `GoogleFonts.*` ولا `fontFamily` ولا `TextStyle(` جديد خارج `lib/core/theme/` (انظر [10 §7](10-coding-conventions.md#7-الثيم-theme)).
- [ ] كل حالة معروضة بلون **و** أيقونة **و** نص.
- [ ] لا تركيبة من قائمة الممنوعات (§1.5).
- [ ] الشاشة سليمة بالعربية والإنكليزية، وفي الفاتح والليلي، ومع تكبير الخط 1.3×.
- [ ] الشعار غير مشوّه وغير معكوس، وعلى خلفيته الصحيحة.
- [ ] الأحجام والمسافات من `AppSpacing`/`AppRadius` فقط.
- [ ] كل `IconButton` له `tooltip`، وأهداف اللمس ≥ 48×48.
