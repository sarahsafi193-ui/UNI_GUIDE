import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import 'core/data/models.dart';
import 'core/data/providers.dart';
import 'core/theme/app_theme.dart';
import 'features/auth/login_screen.dart';
import 'features/staff/staff_course.dart';
import 'features/staff/staff_home.dart';
import 'features/staff/staff_session.dart';
import 'features/student/student_attendance.dart';
import 'features/student/student_requests.dart';
import 'features/student/student_shell.dart';

final routerProvider = Provider<GoRouter>((ref) {
  final refresh = ValueNotifier<int>(0);
  ref.listen(authProvider, (_, _) => refresh.value++);
  ref.onDispose(refresh.dispose);

  return GoRouter(
    initialLocation: '/login',
    refreshListenable: refresh,
    redirect: (context, state) {
      final auth = ref.read(authProvider);
      final loc = state.matchedLocation;
      if (auth == null) return loc == '/login' ? null : '/login';
      final home = auth.role == UserRole.student ? '/student' : '/staff';
      if (loc == '/login') return home;
      if (!loc.startsWith(home)) return home;
      return null;
    },
    routes: [
      GoRoute(path: '/login', builder: (_, _) => const LoginScreen()),
      GoRoute(
        path: '/student',
        builder: (_, _) => const StudentShell(),
        routes: [
          GoRoute(path: 'scan', builder: (_, _) => const ScanScreen()),
          GoRoute(
            path: 'attendance/:courseId',
            builder: (_, s) => StudentCourseAttendanceScreen(courseId: s.pathParameters['courseId']!),
          ),
          GoRoute(path: 'requests/new', builder: (_, _) => const NewRequestScreen()),
          GoRoute(
            path: 'requests/:id',
            builder: (_, s) => RequestDetailsScreen(requestId: s.pathParameters['id']!),
          ),
        ],
      ),
      GoRoute(
        path: '/staff',
        builder: (_, _) => const StaffHomeScreen(),
        routes: [
          GoRoute(
            path: 'course/:id',
            builder: (_, s) => StaffCourseScreen(courseId: s.pathParameters['id']!),
          ),
          GoRoute(
            path: 'session/:id',
            builder: (_, s) => SessionAttendanceScreen(sessionId: s.pathParameters['id']!),
          ),
          GoRoute(
            path: 'session/:id/qr',
            builder: (_, s) => SessionQrScreen(sessionId: s.pathParameters['id']!),
          ),
        ],
      ),
    ],
  );
});

class UniGuideApp extends ConsumerWidget {
  const UniGuideApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return MaterialApp.router(
      title: 'Uni_Guide',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light(),
      darkTheme: AppTheme.dark(),
      themeMode: ThemeMode.light,
      locale: const Locale('ar'),
      supportedLocales: const [Locale('ar'), Locale('en')],
      localizationsDelegates: GlobalMaterialLocalizations.delegates,
      routerConfig: ref.watch(routerProvider),
    );
  }
}
