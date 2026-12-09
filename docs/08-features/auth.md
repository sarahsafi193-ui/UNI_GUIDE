# ميزة: المصادقة (Auth)

المتطلبات: FR-01 … FR-07 · القصص: US-01 … US-04 · الصلاحيات: [03](../03-user-roles-and-permissions.md)

## 1. نظرة عامة

دخول بمعرّف يتغير حسب الدور (رقم جامعي للطالب، رقم وظيفي للدكتور وللمعيد) وكلمة مرور. الجلسة تُحفظ بشكل آمن ويُعاد استخدامها عند فتح التطبيق. الدور يحدد الواجهة والصلاحيات.

## 2. التدفق

### 2.1 تسجيل الدخول

1. المستخدم يختار الدور في `RoleSelector` (الافتراضي: طالب، ويُحفظ آخر دور مستخدم).
2. يُدخل المعرّف وكلمة المرور. تحقق محلي:
   - طالب: أرقام فقط، 6–12 خانة.
   - دكتور / معيد: نمط `EMP-` متبوع بأرقام (غير حساس لحالة الأحرف، يُحوَّل للأحرف الكبيرة). في الـ Mock: الدكاترة `EMP-1xxx` والمعيدون `EMP-2xxx`، لكن **الدور المختار هو الحاسم** وليس شكل الرقم.
   - كلمة المرور: غير فارغة.
3. `AuthController.login(role, loginId, password)` → `AuthRepository.login`.
4. نجاح → حفظ `AuthSession` في `SecureStorage` → تحديث الحالة → `redirect` ينقله إلى `/student` أو `/doctor` أو `/ta`.
5. فشل → عرض رسالة مترجمة حسب نوع الاستثناء.

### 2.2 استعادة الجلسة (عند فتح التطبيق)

1. `SplashScreen` → `AuthController.build()` يستدعي `restoreSession()`.
2. لا توجد جلسة → `/login`.
3. توجد جلسة و`expiresAt` لم ينتهِ → دخول مباشر.
4. منتهية → محاولة `refresh`؛ نجاح → دخول، فشل → `/login` مع رسالة "انتهت الجلسة".
5. لا يوجد إنترنت وجلسة منتهية الـ access token لكن الـ refresh صالح → الدخول بوضع "بدون اتصال" (قراءة الكاش) وإعادة المحاولة عند عودة الشبكة.

### 2.3 تسجيل الخروج

تأكيد → `logout()` (إبلاغ الخادم best-effort) → مسح `SecureStorage` + الكاش المحلي + إلغاء الإشعارات المجدولة → `/login`.

## 3. الحالات (State)

```mermaid
stateDiagram-v2
    [*] --> restoring
    restoring --> unauthenticated: لا جلسة / فشل التجديد
    restoring --> authenticated: جلسة صالحة
    unauthenticated --> authenticating: login()
    authenticating --> authenticated: نجاح
    authenticating --> unauthenticated: فشل (مع خطأ)
    authenticated --> unauthenticated: logout() / 401 نهائي
```

`AuthController` يعرض `AsyncValue<AuthSession?>`: `loading` = restoring/authenticating، `data(null)` = غير مسجّل، `data(session)` = مسجّل.

## 4. قواعد العمل

| # | القاعدة |
|---|---|
| BR-A1 | المعرّف يُطابق حسب الدور المختار فقط (طالب / دكتور / معيد)؛ لا يمكن الدخول بمعرّف دور من تبويب دور آخر. |
| BR-A1b | إن كان للموظف دوران (دكتور ومعيد في الوقت نفسه)، فهذا غير مدعوم في الـ MVP: لكل حساب دور واحد. |
| BR-A2 | رسالة الفشل عامة ولا تكشف إن كان المعرّف موجوداً. |
| BR-A3 | بعد 5 محاولات فاشلة متتالية لنفس المعرّف: قفل 15 دقيقة (FR-06). الـ Mock يحاكيه في الذاكرة. |
| BR-A4 | Access token قصير (15–60 دقيقة)، Refresh token 30 يوماً. |
| BR-A5 | الطالب بحالة `suspended` لا يستطيع الدخول (رسالة: "الحساب موقوف، راجع شؤون الطلاب"). `graduated` = سؤال مفتوح. |
| BR-A6 | في الـ Mock: كلمة المرور لكل الحسابات `123456`، والـ Tokens نصوص وهمية مثل `mock.stu_005.<timestamp>`. |
| BR-A7 | الصلاحيات تأتي ضمن الجلسة (من `rolePermissions` في الـ Mock، ومن الخادم في الـ API). |

## 5. حالات الخطأ

| الحالة | الاستثناء | الرسالة (ar) |
|---|---|---|
| معرّف/كلمة مرور خاطئة | `BusinessRuleException('AUTH_INVALID_CREDENTIALS')` | المعرّف أو كلمة المرور غير صحيحة |
| حساب مقفل مؤقتاً | `BusinessRuleException('AUTH_LOCKED')` | تم قفل الحساب مؤقتاً بسبب محاولات متكررة، حاول بعد 15 دقيقة |
| حساب موقوف | `BusinessRuleException('AUTH_ACCOUNT_SUSPENDED')` | الحساب موقوف، راجع شؤون الطلاب |
| لا يوجد اتصال | `NetworkException` | لا يوجد اتصال بالإنترنت |
| خطأ خادم | `ServerException` | حدث خطأ في الخادم، حاول لاحقاً |
| انتهاء الجلسة أثناء الاستخدام | `UnauthorizedException` | انتهت الجلسة، يرجى تسجيل الدخول مجدداً |

## 6. مخطط التسلسل

```mermaid
sequenceDiagram
    actor U as المستخدم
    participant L as LoginScreen
    participant C as AuthController
    participant R as AuthRepository
    participant S as SecureStorage
    participant G as GoRouter

    U->>L: اختيار الدور + المعرّف + كلمة المرور
    L->>L: تحقق محلي من الصيغة
    L->>C: login(role, loginId, password)
    C->>C: state = loading
    C->>R: login(...)
    alt بيانات صحيحة
        R-->>C: AuthSession(user, tokens, permissions)
        C->>S: save(session)
        C->>C: state = data(session)
        C-->>G: refreshListenable يُطلق
        G->>G: redirect → /student أو /doctor أو /ta
    else بيانات خاطئة
        R-->>C: throw BusinessRuleException(AUTH_INVALID_CREDENTIALS)
        C->>C: state = error
        C-->>L: عرض الرسالة
    end
```

```mermaid
sequenceDiagram
    participant D as Dio (أي طلب)
    participant I as RefreshInterceptor
    participant A as /auth/refresh
    participant C as AuthController

    D->>I: استجابة 401
    I->>A: POST refreshToken
    alt نجاح
        A-->>I: tokens جديدة
        I->>I: حفظ + إعادة الطلب الأصلي
    else فشل
        A-->>I: 401
        I->>C: forceLogout()
        C-->>C: state = data(null) → /login
    end
```
