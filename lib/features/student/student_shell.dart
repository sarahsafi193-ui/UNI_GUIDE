import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/data/mock_db.dart';
import '../../core/data/models.dart';
import '../../core/data/providers.dart';
import '../../core/theme/app_spacing.dart';
import '../../core/theme/status_colors.dart';
import '../../core/widgets/common.dart';
import 'student_attendance.dart';
import 'student_grades.dart';
import 'student_requests.dart';

class StudentShell extends StatefulWidget {
  const StudentShell({super.key});

  @override
  State<StudentShell> createState() => _StudentShellState();
}

class _StudentShellState extends State<StudentShell> {
  int _index = 0;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: IndexedStack(
        index: _index,
        children: [
          StudentHomeTab(onOpenTab: (i) => setState(() => _index = i)),
          const StudentAttendanceTab(),
          const StudentRequestsTab(),
          const StudentGradesTab(),
        ],
      ),
      floatingActionButton: _index <= 1
          ? FloatingActionButton.extended(
              onPressed: () => context.push('/student/scan'),
              icon: const Icon(Icons.qr_code_scanner),
              label: const Text('مسح الحضور'),
            )
          : null,
      bottomNavigationBar: NavigationBar(
        selectedIndex: _index,
        onDestinationSelected: (i) => setState(() => _index = i),
        destinations: const [
          NavigationDestination(icon: Icon(Icons.home_outlined), selectedIcon: Icon(Icons.home), label: 'الرئيسية'),
          NavigationDestination(
            icon: Icon(Icons.fact_check_outlined),
            selectedIcon: Icon(Icons.fact_check),
            label: 'الحضور',
          ),
          NavigationDestination(
            icon: Icon(Icons.assignment_outlined),
            selectedIcon: Icon(Icons.assignment),
            label: 'الطلبات',
          ),
          NavigationDestination(icon: Icon(Icons.grade_outlined), selectedIcon: Icon(Icons.grade), label: 'العلامات'),
        ],
      ),
    );
  }
}

class StudentHomeTab extends ConsumerWidget {
  const StudentHomeTab({super.key, required this.onOpenTab});
  final ValueChanged<int> onOpenTab;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final db = ref.watchDb();
    final student = db.student(ref.watch(authProvider)!.userId);
    final enrollments = db.currentEnrollmentsOf(student.id);
    final summaries = [for (final e in enrollments) (e, db.summaryFor(student.id, e.courseId))];
    final totalPresent = summaries.fold(0, (s, x) => s + x.$2.present);
    final totalRecords = summaries.fold(0, (s, x) => s + x.$2.total);
    final overLimit = summaries.where((x) => x.$2.overLimit).length;
    final openRequests = db
        .requestsOf(student.id)
        .where((r) => r.status == RequestStatus.submitted || r.status == RequestStatus.underReview)
        .length;

    return ListView(
      padding: const EdgeInsets.only(bottom: 96),
      children: [
        Stack(
          clipBehavior: Clip.none,
          children: [
            AppHeader(
              bottomPadding: 110,
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('أهلاً بك 👋', style: context.text.bodyLarge?.copyWith(color: context.brand.onHeader)),
                        Text(
                          student.fullName.split(' ').first,
                          style: context.text.headlineSmall?.copyWith(color: context.brand.onHeader),
                        ),
                      ],
                    ),
                  ),
                  IconButton(
                    tooltip: 'تسجيل الخروج',
                    onPressed: () => ref.read(authProvider.notifier).logout(),
                    icon: const Icon(Icons.logout),
                  ),
                ],
              ),
            ),
            Positioned(
              left: AppSpacing.lg,
              right: AppSpacing.lg,
              top: 120,
              child: _StudentCard(student: student, department: db.departmentName(student.departmentId)),
            ),
          ],
        ),
        const SizedBox(height: 120),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg),
          child: Row(
            children: [
              Expanded(
                child: StatCard(icon: Icons.menu_book_outlined, value: '${enrollments.length}', label: 'مواد الفصل'),
              ),
              const SizedBox(width: AppSpacing.sm),
              Expanded(
                child: StatCard(
                  icon: Icons.fact_check_outlined,
                  value: totalRecords == 0 ? '—' : '${(totalPresent * 100 / totalRecords).round()}%',
                  label: 'نسبة الحضور',
                  tone: overLimit > 0 ? StatusTone.error : StatusTone.success,
                ),
              ),
              const SizedBox(width: AppSpacing.sm),
              Expanded(
                child: StatCard(
                  icon: Icons.assignment_outlined,
                  value: '$openRequests',
                  label: 'طلبات مفتوحة',
                  tone: openRequests > 0 ? StatusTone.warning : null,
                ),
              ),
            ],
          ),
        ),
        if (overLimit > 0)
          Padding(
            padding: const EdgeInsets.fromLTRB(AppSpacing.lg, AppSpacing.md, AppSpacing.lg, 0),
            child: _Banner(
              tone: StatusTone.error,
              icon: Icons.warning_amber_rounded,
              text: 'تجاوزت نسبة الغياب المسموحة (25%) في $overLimit ${overLimit == 1 ? 'مادة' : 'مواد'}',
              onTap: () => onOpenTab(1),
            ),
          ),
        SectionTitle(
          'موادي هذا الفصل',
          trailing: TextButton(onPressed: () => onOpenTab(1), child: const Text('الكل')),
        ),
        for (final (e, s) in summaries.take(4))
          Padding(
            padding: const EdgeInsets.fromLTRB(AppSpacing.lg, 0, AppSpacing.lg, AppSpacing.sm),
            child: CourseAttendanceTile(course: db.course(e.courseId), summary: s),
          ),
      ],
    );
  }
}

class _StudentCard extends StatelessWidget {
  const _StudentCard({required this.student, required this.department});
  final Student student;
  final String department;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: context.colors.surface,
      elevation: 6,
      shadowColor: context.colors.shadow.withValues(alpha: 0.25),
      borderRadius: AppRadius.cardBorder,
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.lg),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('البطاقة الجامعية', style: context.text.labelMedium?.copyWith(color: context.colors.secondary)),
                  const SizedBox(height: AppSpacing.xs),
                  Text(student.fullName, style: context.text.titleLarge),
                  const SizedBox(height: AppSpacing.xs),
                  Text(
                    student.universityId,
                    style: context.text.titleMedium?.copyWith(color: context.colors.primary, letterSpacing: 2),
                  ),
                  const SizedBox(height: AppSpacing.sm),
                  Text(
                    '$department · السنة ${student.studyYear}',
                    style: context.text.bodySmall?.copyWith(color: context.colors.onSurfaceVariant),
                  ),
                ],
              ),
            ),
            const SizedBox(width: AppSpacing.md),
            Column(
              children: [
                Image.asset('assets/images/faculty_mark_blue.png', width: 56),
                const SizedBox(height: AppSpacing.sm),
                Container(
                  padding: const EdgeInsets.all(AppSpacing.sm),
                  decoration: BoxDecoration(
                    color: context.colors.tertiaryContainer,
                    borderRadius: AppRadius.controlBorder,
                  ),
                  child: Icon(Icons.qr_code_2, color: context.colors.onTertiaryContainer),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _Banner extends StatelessWidget {
  const _Banner({required this.tone, required this.icon, required this.text, this.onTap});
  final StatusTone tone;
  final IconData icon;
  final String text;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final c = context.status.of(tone);
    return Material(
      color: c.container,
      borderRadius: AppRadius.cardBorder,
      child: InkWell(
        borderRadius: AppRadius.cardBorder,
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.md),
          child: Row(
            children: [
              Icon(icon, color: c.onContainer),
              const SizedBox(width: AppSpacing.sm),
              Expanded(
                child: Text(text, style: context.text.bodyMedium?.copyWith(color: c.onContainer)),
              ),
              Icon(Icons.chevron_left, color: c.onContainer),
            ],
          ),
        ),
      ),
    );
  }
}

StatusTone absenceTone(AttendanceSummary s) =>
    s.overLimit ? StatusTone.error : (s.nearLimit ? StatusTone.warning : StatusTone.success);
