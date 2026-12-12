import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/data/models.dart';
import '../../core/data/providers.dart';
import '../../core/theme/app_spacing.dart';
import '../../core/theme/status_colors.dart';
import '../../core/widgets/common.dart';

/// Home for doctors and teaching assistants: their courses and quick numbers.
class StaffHomeScreen extends ConsumerWidget {
  const StaffHomeScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final db = ref.watchDb();
    final auth = ref.watch(authProvider)!;
    final me = db.staffMember(auth.userId);
    final isTa = auth.role == UserRole.teachingAssistant;
    final courses = db.coursesOfStaff(me.id);
    final students = {
      for (final c in courses)
        for (final e in db.courseRoster(c.id))
          if (!isTa || db.sectionsOf(c.id, taId: me.id).any((s) => s.id == e.practicalSectionId)) e.studentId,
    };
    final sessionCount = courses.fold(0, (n, c) => n + db.sessionsOfCourse(c.id, taId: isTa ? me.id : null).length);
    final pendingApproval = isTa
        ? 0
        : db.grades
              .where((g) => courses.any((c) => c.id == g.courseId) && g.practicalApprovalStatus == 'pendingApproval')
              .length;
    final open = db.sessions.where((s) => s.conductorId == me.id && s.status == SessionStatus.open).toList();

    return Scaffold(
      body: ListView(
        padding: const EdgeInsets.only(bottom: AppSpacing.xxl),
        children: [
          AppHeader(
            bottomPadding: AppSpacing.xl,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    CircleAvatar(
                      radius: 26,
                      backgroundColor: context.colors.surface,
                      child: Image.asset('assets/images/faculty_mark_blue.png', width: 34),
                    ),
                    const SizedBox(width: AppSpacing.md),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(me.titledName, style: context.text.titleLarge?.copyWith(color: context.brand.onHeader)),
                          Text(
                            '${me.titleAr} · ${db.departmentName(me.departmentId)}',
                            style: context.text.bodySmall?.copyWith(color: context.brand.onHeader),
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
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(AppSpacing.lg, AppSpacing.lg, AppSpacing.lg, 0),
            child: Row(
              children: [
                Expanded(
                  child: StatCard(icon: Icons.menu_book_outlined, value: '${courses.length}', label: 'المواد'),
                ),
                const SizedBox(width: AppSpacing.sm),
                Expanded(
                  child: StatCard(icon: Icons.groups_outlined, value: '${students.length}', label: 'الطلاب'),
                ),
                const SizedBox(width: AppSpacing.sm),
                Expanded(
                  child: isTa
                      ? StatCard(icon: Icons.event_note_outlined, value: '$sessionCount', label: 'الجلسات')
                      : StatCard(
                          icon: Icons.pending_actions_outlined,
                          value: '$pendingApproval',
                          label: 'بانتظار اعتمادك',
                          tone: pendingApproval > 0 ? StatusTone.warning : null,
                        ),
                ),
              ],
            ),
          ),
          for (final s in open)
            Padding(
              padding: const EdgeInsets.fromLTRB(AppSpacing.lg, AppSpacing.md, AppSpacing.lg, 0),
              child: Card(
                color: context.status.of(StatusTone.success).container,
                child: ListTile(
                  leading: Icon(Icons.sensors, color: context.status.of(StatusTone.success).fg),
                  title: Text('جلسة مفتوحة: ${db.course(s.courseId).nameAr}'),
                  subtitle: Text(s.title),
                  trailing: const Icon(Icons.qr_code_2),
                  onTap: () => context.push('/staff/session/${s.id}/qr'),
                ),
              ),
            ),
          SectionTitle(isTa ? 'فئاتي العملية' : 'موادي'),
          if (courses.isEmpty) const EmptyState(icon: Icons.menu_book_outlined, title: 'لا توجد مواد هذا الفصل'),
          for (final c in courses)
            Padding(
              padding: const EdgeInsets.fromLTRB(AppSpacing.lg, 0, AppSpacing.lg, AppSpacing.sm),
              child: Card(
                clipBehavior: Clip.antiAlias,
                child: InkWell(
                  onTap: () => context.push('/staff/course/${c.id}'),
                  child: Padding(
                    padding: const EdgeInsets.all(AppSpacing.md),
                    child: Row(
                      children: [
                        IconTile(c.hasPractical ? Icons.science_outlined : Icons.menu_book_outlined),
                        const SizedBox(width: AppSpacing.md),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(c.nameAr, style: context.text.titleMedium),
                              Text(
                                isTa
                                    ? '${c.code} · ${db.sectionsOf(c.id, taId: me.id).map((s) => s.nameAr).join('، ')}'
                                    : '${c.code} · السنة ${c.studyYear} · ${db.courseRoster(c.id).length} طالباً',
                                style: context.text.bodySmall?.copyWith(color: context.colors.onSurfaceVariant),
                              ),
                            ],
                          ),
                        ),
                        const Icon(Icons.chevron_left),
                      ],
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}
