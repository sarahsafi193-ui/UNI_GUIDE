import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/data/mock_db.dart';
import '../../core/data/models.dart';
import '../../core/data/providers.dart';
import '../../core/theme/app_spacing.dart';
import '../../core/theme/status_colors.dart';
import '../../core/widgets/common.dart';
import 'student_shell.dart';

class StudentAttendanceTab extends ConsumerWidget {
  const StudentAttendanceTab({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final db = ref.watchDb();
    final studentId = ref.watch(authProvider)!.userId;
    final enrollments = db.currentEnrollmentsOf(studentId);
    return Scaffold(
      appBar: AppBar(title: const Text('سجل الحضور')),
      body: enrollments.isEmpty
          ? const EmptyState(icon: Icons.menu_book_outlined, title: 'لا توجد مواد مسجّلة هذا الفصل')
          : ListView(
              padding: const EdgeInsets.fromLTRB(AppSpacing.lg, AppSpacing.lg, AppSpacing.lg, 96),
              children: [
                Text(
                  'نسبة الغياب المسموحة 25% من جلسات كل مادة',
                  style: context.text.bodySmall?.copyWith(color: context.colors.onSurfaceVariant),
                ),
                const SizedBox(height: AppSpacing.md),
                for (final e in enrollments)
                  Padding(
                    padding: const EdgeInsets.only(bottom: AppSpacing.sm),
                    child: CourseAttendanceTile(
                      course: db.course(e.courseId),
                      summary: db.summaryFor(studentId, e.courseId),
                    ),
                  ),
              ],
            ),
    );
  }
}

class CourseAttendanceTile extends StatelessWidget {
  const CourseAttendanceTile({super.key, required this.course, required this.summary});
  final Course course;
  final AttendanceSummary summary;

  @override
  Widget build(BuildContext context) {
    final tone = absenceTone(summary);
    return Card(
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: () => context.push('/student/attendance/${course.id}'),
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.md),
          child: Row(
            children: [
              ProgressRing(value: summary.attendanceRate, tone: tone),
              const SizedBox(width: AppSpacing.md),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(course.nameAr, style: context.text.titleMedium),
                    Text(
                      '${course.code} · حضور ${summary.present} من ${summary.total} · غياب ${(summary.absenceRate * 100).round()}%',
                      style: context.text.bodySmall?.copyWith(color: context.colors.onSurfaceVariant),
                    ),
                  ],
                ),
              ),
              StatusChip(
                label: summary.overLimit ? 'متجاوز' : (summary.nearLimit ? 'قريب من الحد' : 'سليم'),
                tone: tone,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class StudentCourseAttendanceScreen extends ConsumerWidget {
  const StudentCourseAttendanceScreen({super.key, required this.courseId});
  final String courseId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final db = ref.watchDb();
    final studentId = ref.watch(authProvider)!.userId;
    final course = db.course(courseId);
    final summary = db.summaryFor(studentId, courseId);
    final records = [...summary.records]
      ..sort((a, b) => db.session(b.sessionId).startedAt.compareTo(db.session(a.sessionId).startedAt));
    final tone = absenceTone(summary);

    return Scaffold(
      appBar: AppBar(title: Text(course.nameAr)),
      body: ListView(
        padding: const EdgeInsets.all(AppSpacing.lg),
        children: [
          Card(
            child: Padding(
              padding: const EdgeInsets.all(AppSpacing.lg),
              child: Row(
                children: [
                  ProgressRing(value: summary.attendanceRate, tone: tone, size: 84),
                  const SizedBox(width: AppSpacing.lg),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('نسبة الحضور', style: context.text.titleMedium),
                        const SizedBox(height: AppSpacing.xs),
                        Text('حاضر: ${summary.present} · غائب: ${summary.absent}', style: context.text.bodyMedium),
                        Text(
                          'نسبة الغياب ${(summary.absenceRate * 100).round()}% من أصل 25% مسموحة',
                          style: context.text.bodySmall?.copyWith(color: context.status.of(tone).fg),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: AppSpacing.lg),
          if (records.isEmpty)
            const EmptyState(icon: Icons.event_busy_outlined, title: 'لا توجد جلسات بعد')
          else
            Card(
              child: Column(
                children: [
                  for (final (i, r) in records.indexed) ...[
                    if (i > 0) const Divider(),
                    _RecordRow(record: r, session: db.session(r.sessionId)),
                  ],
                ],
              ),
            ),
        ],
      ),
    );
  }
}

class _RecordRow extends StatelessWidget {
  const _RecordRow({required this.record, required this.session});
  final AttendanceRecord record;
  final AttendanceSession session;

  @override
  Widget build(BuildContext context) {
    final present = record.isPresent;
    return ListTile(
      leading: IconTile(
        session.type == SessionType.practical ? Icons.science_outlined : Icons.co_present_outlined,
        tone: present ? StatusTone.success : StatusTone.error,
      ),
      title: Text(session.title),
      subtitle: Text('${formatDate(session.startedAt)} · ${session.location ?? ''}'),
      trailing: StatusChip(label: present ? 'حاضر' : 'غائب', tone: present ? StatusTone.success : StatusTone.error),
    );
  }
}

/// Simulated scanner: a real camera scanner (mobile_scanner) replaces the
/// "scan" buttons later; the QR payload and the validation are the real ones.
class ScanScreen extends ConsumerStatefulWidget {
  const ScanScreen({super.key});

  @override
  ConsumerState<ScanScreen> createState() => _ScanScreenState();
}

class _ScanScreenState extends ConsumerState<ScanScreen> {
  Future<void> _scan(String payload) async {
    final studentId = ref.read(authProvider)!.userId;
    final result = ref.mutateDb((db) => db.checkIn(studentId, payload));
    final (tone, icon, title, message) = switch (result) {
      CheckInResult.success => (
        StatusTone.success,
        Icons.check_circle,
        'تم تسجيل حضورك',
        'سُجّل حضورك في الجلسة بنجاح.',
      ),
      CheckInResult.alreadyRecorded => (StatusTone.info, Icons.info, 'مسجّل مسبقاً', 'حضورك مسجّل في هذه الجلسة.'),
      CheckInResult.expired => (
        StatusTone.warning,
        Icons.timer_off,
        'انتهت صلاحية الرمز',
        'اطلب من المحاضر توليد رمز جديد.',
      ),
      CheckInResult.notEnrolled => (StatusTone.error, Icons.block, 'غير مسجّل', 'أنت غير مسجّل في هذه الجلسة.'),
      CheckInResult.invalid => (StatusTone.error, Icons.error, 'رمز غير صالح', 'هذا الرمز لا يخص جلسة حضور.'),
    };
    await showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        icon: Icon(icon, size: 48, color: ctx.status.of(tone).fg),
        title: Text(title),
        content: Text(message, textAlign: TextAlign.center),
        actions: [FilledButton(onPressed: () => Navigator.pop(ctx), child: const Text('حسناً'))],
      ),
    );
    if (result == CheckInResult.success && mounted) context.pop();
  }

  @override
  Widget build(BuildContext context) {
    final db = ref.watchDb();
    final open = db.openSessionsFor(ref.watch(authProvider)!.userId);
    return Scaffold(
      appBar: AppBar(title: const Text('مسح رمز الحضور')),
      body: ListView(
        padding: const EdgeInsets.all(AppSpacing.lg),
        children: [
          SizedBox(
            height: 280,
            child: Container(
              decoration: BoxDecoration(color: context.brand.header, borderRadius: AppRadius.cardBorder),
              child: Center(
                child: Container(
                  width: 200,
                  height: 200,
                  decoration: BoxDecoration(
                    border: Border.all(color: context.brand.accent, width: 4),
                    borderRadius: AppRadius.cardBorder,
                  ),
                  child: Icon(Icons.qr_code_scanner, size: 96, color: context.brand.onHeader.withValues(alpha: 0.6)),
                ),
              ),
            ),
          ),
          const SizedBox(height: AppSpacing.md),
          Text(
            'وجّه الكاميرا نحو رمز QR المعروض على شاشة المحاضر',
            textAlign: TextAlign.center,
            style: context.text.bodyMedium?.copyWith(color: context.colors.onSurfaceVariant),
          ),
          SectionTitle('محاكاة المسح (نسخة تجريبية)'),
          if (open.isEmpty)
            const EmptyState(
              icon: Icons.event_available_outlined,
              title: 'لا توجد جلسة حضور مفتوحة الآن',
              message: 'ادخل بحساب الدكتور أو المعيد وافتح جلسة لمادة مسجّل فيها هذا الطالب.',
            )
          else
            for (final s in open)
              Padding(
                padding: const EdgeInsets.only(bottom: AppSpacing.sm),
                child: Card(
                  child: ListTile(
                    leading: const IconTile(Icons.qr_code_2),
                    title: Text(db.course(s.courseId).nameAr),
                    subtitle: Text(s.title),
                    trailing: FilledButton.tonal(onPressed: () => _scan(s.qrPayload), child: const Text('مسح')),
                  ),
                ),
              ),
        ],
      ),
    );
  }
}
