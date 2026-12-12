import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/data/mock_db.dart';
import '../../core/data/models.dart';
import '../../core/data/providers.dart';
import '../../core/theme/app_spacing.dart';
import '../../core/theme/status_colors.dart';
import '../../core/widgets/common.dart';

class StaffCourseScreen extends ConsumerWidget {
  const StaffCourseScreen({super.key, required this.courseId});
  final String courseId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final db = ref.watchDb();
    final course = db.course(courseId);
    return DefaultTabController(
      length: 3,
      child: Scaffold(
        appBar: AppBar(
          title: Text(course.nameAr),
          bottom: TabBar(
            labelColor: context.brand.onHeader,
            unselectedLabelColor: context.brand.onHeader.withValues(alpha: 0.7),
            indicatorColor: context.brand.accent,
            indicatorWeight: 3,
            tabs: const [
              Tab(text: 'الجلسات'),
              Tab(text: 'الطلاب والغياب'),
              Tab(text: 'العلامات'),
            ],
          ),
        ),
        body: TabBarView(
          children: [
            _SessionsTab(course: course),
            _StudentsTab(course: course),
            _GradesTab(course: course),
          ],
        ),
      ),
    );
  }
}

/// Sections the signed-in user may work with: a TA only sees their own.
List<PracticalSection> _mySections(MockDb db, AuthSession auth, String courseId) =>
    db.sectionsOf(courseId, taId: auth.role == UserRole.teachingAssistant ? auth.userId : null);

List<Enrollment> _myRoster(MockDb db, AuthSession auth, Course course) {
  if (auth.role != UserRole.teachingAssistant) return db.courseRoster(course.id);
  final ids = _mySections(db, auth, course.id).map((s) => s.id).toSet();
  return db.courseRoster(course.id).where((e) => ids.contains(e.practicalSectionId)).toList();
}

// ------------------------------------------------------------------ sessions

class _SessionsTab extends ConsumerWidget {
  const _SessionsTab({required this.course});
  final Course course;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final db = ref.watchDb();
    final auth = ref.watch(authProvider)!;
    final isTa = auth.role == UserRole.teachingAssistant;
    final sessions = db.sessionsOfCourse(course.id, taId: isTa ? auth.userId : null);

    return Scaffold(
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _openSessionSheet(context, ref),
        icon: const Icon(Icons.qr_code_2),
        label: const Text('فتح جلسة حضور'),
      ),
      body: sessions.isEmpty
          ? const EmptyState(icon: Icons.event_note_outlined, title: 'لا توجد جلسات بعد')
          : ListView.separated(
              padding: const EdgeInsets.fromLTRB(AppSpacing.lg, AppSpacing.lg, AppSpacing.lg, 96),
              itemCount: sessions.length,
              separatorBuilder: (_, _) => const SizedBox(height: AppSpacing.sm),
              itemBuilder: (context, i) {
                final s = sessions[i];
                final present = db.recordsOf(s.id).where((r) => r.isPresent).length;
                final expected = db.expectedIn(s).length;
                final (label, tone) = switch (s.status) {
                  SessionStatus.open => ('مفتوحة', StatusTone.success),
                  SessionStatus.closed => ('مغلقة', StatusTone.neutral),
                  SessionStatus.cancelled => ('ملغاة', StatusTone.error),
                };
                return Card(
                  clipBehavior: Clip.antiAlias,
                  child: ListTile(
                    contentPadding: const EdgeInsets.symmetric(horizontal: AppSpacing.md, vertical: AppSpacing.xs),
                    leading: IconTile(
                      s.type == SessionType.practical ? Icons.science_outlined : Icons.co_present_outlined,
                    ),
                    title: Text(s.title),
                    subtitle: Text(
                      '${s.practicalSectionId == null ? '' : '${db.sections[s.practicalSectionId]?.nameAr} · '}'
                      '${formatDate(s.startedAt)} · حضور $present من $expected',
                    ),
                    trailing: StatusChip(label: label, tone: tone),
                    onTap: () => context.push(
                      s.status == SessionStatus.open ? '/staff/session/${s.id}/qr' : '/staff/session/${s.id}',
                    ),
                  ),
                );
              },
            ),
    );
  }

  Future<void> _openSessionSheet(BuildContext context, WidgetRef ref) async {
    final db = ref.read(mockDbProvider);
    final auth = ref.read(authProvider)!;
    final isTa = auth.role == UserRole.teachingAssistant;
    final sections = _mySections(db, auth, course.id);
    if (isTa && sections.isEmpty) return;

    var type = isTa || !course.hasPractical
        ? (isTa ? SessionType.practical : SessionType.lecture)
        : SessionType.lecture;
    String? sectionId = sections.firstOrNull?.id;
    var minutes = 10;

    final ok = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setSheet) => Padding(
          padding: EdgeInsets.fromLTRB(
            AppSpacing.lg,
            0,
            AppSpacing.lg,
            AppSpacing.lg + MediaQuery.viewInsetsOf(ctx).bottom,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text('فتح جلسة حضور', style: ctx.text.titleLarge),
              const SizedBox(height: AppSpacing.lg),
              if (!isTa && course.hasPractical) ...[
                SegmentedButton<SessionType>(
                  showSelectedIcon: false,
                  segments: const [
                    ButtonSegment(value: SessionType.lecture, label: Text('محاضرة نظرية')),
                    ButtonSegment(value: SessionType.practical, label: Text('جلسة عملي')),
                  ],
                  selected: {type},
                  onSelectionChanged: (s) => setSheet(() => type = s.first),
                ),
                const SizedBox(height: AppSpacing.md),
              ],
              if (type == SessionType.practical) ...[
                DropdownButtonFormField<String>(
                  value: sectionId,
                  decoration: const InputDecoration(labelText: 'الفئة العملية'),
                  items: [for (final s in sections) DropdownMenuItem(value: s.id, child: Text(s.nameAr))],
                  onChanged: (v) => setSheet(() => sectionId = v),
                ),
                const SizedBox(height: AppSpacing.md),
              ],
              Text('مدة صلاحية الرمز', style: ctx.text.titleSmall),
              const SizedBox(height: AppSpacing.sm),
              SegmentedButton<int>(
                showSelectedIcon: false,
                segments: const [
                  ButtonSegment(value: 5, label: Text('5 د')),
                  ButtonSegment(value: 10, label: Text('10 د')),
                  ButtonSegment(value: 15, label: Text('15 د')),
                ],
                selected: {minutes},
                onSelectionChanged: (s) => setSheet(() => minutes = s.first),
              ),
              const SizedBox(height: AppSpacing.xl),
              FilledButton.icon(
                onPressed: () => Navigator.pop(ctx, true),
                icon: const Icon(Icons.qr_code_2),
                label: const Text('فتح الجلسة وعرض الرمز'),
              ),
            ],
          ),
        ),
      ),
    );
    if (ok != true || !context.mounted) return;
    final session = ref.mutateDb(
      (db) => db.openSession(
        courseId: course.id,
        conductorId: auth.userId,
        type: type,
        sectionId: type == SessionType.practical ? sectionId : null,
        validityMinutes: minutes,
      ),
    );
    context.push('/staff/session/${session.id}/qr');
  }
}

// ------------------------------------------------------------------ students

class _StudentsTab extends ConsumerStatefulWidget {
  const _StudentsTab({required this.course});
  final Course course;

  @override
  ConsumerState<_StudentsTab> createState() => _StudentsTabState();
}

class _StudentsTabState extends ConsumerState<_StudentsTab> {
  bool _onlyOver = false;

  @override
  Widget build(BuildContext context) {
    final db = ref.watchDb();
    final auth = ref.watch(authProvider)!;
    final rows = [for (final e in _myRoster(db, auth, widget.course)) (e, db.summaryFor(e.studentId, widget.course.id))]
      ..sort((a, b) => b.$2.absenceRate.compareTo(a.$2.absenceRate));
    final over = rows.where((r) => r.$2.overLimit).length;
    final visible = _onlyOver ? rows.where((r) => r.$2.overLimit).toList() : rows;

    return ListView(
      padding: const EdgeInsets.all(AppSpacing.lg),
      children: [
        Row(
          children: [
            Expanded(
              child: StatCard(icon: Icons.groups_outlined, value: '${rows.length}', label: 'طالباً'),
            ),
            const SizedBox(width: AppSpacing.sm),
            Expanded(
              child: StatCard(
                icon: Icons.warning_amber_rounded,
                value: '$over',
                label: 'تجاوزوا 25% غياب',
                tone: over > 0 ? StatusTone.error : StatusTone.success,
              ),
            ),
          ],
        ),
        const SizedBox(height: AppSpacing.md),
        Align(
          alignment: AlignmentDirectional.centerStart,
          child: FilterChip(
            label: const Text('المتجاوزون فقط'),
            selected: _onlyOver,
            onSelected: (v) => setState(() => _onlyOver = v),
          ),
        ),
        const SizedBox(height: AppSpacing.sm),
        Card(
          child: Column(
            children: [
              for (final (i, (e, s)) in visible.indexed) ...[
                if (i > 0) const Divider(),
                ListTile(
                  leading: ProgressRing(
                    value: s.attendanceRate,
                    size: 44,
                    tone: s.overLimit ? StatusTone.error : (s.nearLimit ? StatusTone.warning : StatusTone.success),
                  ),
                  title: Text(db.student(e.studentId).fullName),
                  subtitle: Text(
                    '${db.student(e.studentId).universityId} · '
                    '${e.practicalSectionId == null ? '' : '${db.sections[e.practicalSectionId]?.nameAr} · '}'
                    'غياب ${s.absent} من ${s.total}',
                  ),
                  trailing: s.overLimit
                      ? const StatusChip(label: 'متجاوز', tone: StatusTone.error, icon: Icons.warning_amber_rounded)
                      : null,
                ),
              ],
            ],
          ),
        ),
      ],
    );
  }
}

// ------------------------------------------------------------------ grades

class _GradesTab extends ConsumerWidget {
  const _GradesTab({required this.course});
  final Course course;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final db = ref.watchDb();
    final auth = ref.watch(authProvider)!;
    final isTa = auth.role == UserRole.teachingAssistant;
    final rows = [for (final e in _myRoster(db, auth, course)) (e, db.gradeFor(e))];
    final pending = rows.where((r) => r.$2.practicalApprovalStatus == 'pendingApproval').length;
    final drafts = rows.where((r) => r.$2.practicalApprovalStatus == 'draft' && r.$2.practicalMark != null).length;
    final publishable = rows.where((r) => !r.$2.isPublished && _canPublish(r.$2)).length;

    return Column(
      children: [
        Expanded(
          child: ListView(
            padding: const EdgeInsets.all(AppSpacing.lg),
            children: [
              Text(
                isTa
                    ? 'أدخل علامات العملي لفئاتك (من ${course.practicalMaxMark}) ثم أرسلها لدكتور المادة لاعتمادها.'
                    : 'العملي من ${course.practicalMaxMark} والنظري من ${course.theoryMaxMark}. '
                          'لا يمكن نشر علامة قبل اعتماد العملي. الطالب يرى المنشور فقط.',
                style: context.text.bodySmall?.copyWith(color: context.colors.onSurfaceVariant),
              ),
              const SizedBox(height: AppSpacing.md),
              Card(
                child: Column(
                  children: [
                    for (final (i, (e, g)) in rows.indexed) ...[
                      if (i > 0) const Divider(),
                      ListTile(
                        title: Text(db.student(e.studentId).fullName),
                        subtitle: Text(
                          isTa
                              ? 'عملي ${formatMark(g.practicalMark)}'
                              : 'عملي ${formatMark(g.practicalMark)} · نظري ${formatMark(g.theoryMark)} · المجموع ${formatMark(g.total)}',
                        ),
                        trailing: _gradeChip(g),
                        onTap: g.isPublished && (isTa || g.theoryMark != null)
                            ? null
                            : () => _edit(context, ref, e, g, isTa),
                      ),
                    ],
                  ],
                ),
              ),
            ],
          ),
        ),
        SafeArea(
          top: false,
          child: Padding(
            padding: const EdgeInsets.all(AppSpacing.lg),
            child: isTa
                ? SizedBox(
                    width: double.infinity,
                    child: FilledButton.icon(
                      onPressed: drafts == 0
                          ? null
                          : () => _bulk(context, ref, rows, 'تم إرسال $drafts علامة للاعتماد', (g) {
                              if (g.practicalApprovalStatus == 'draft' && g.practicalMark != null) {
                                g.practicalApprovalStatus = 'pendingApproval';
                              }
                            }),
                      icon: const Icon(Icons.send),
                      label: Text('إرسال للاعتماد ($drafts)'),
                    ),
                  )
                : Row(
                    children: [
                      Expanded(
                        child: OutlinedButton(
                          onPressed: pending == 0
                              ? null
                              : () => _bulk(context, ref, rows, 'تم اعتماد $pending علامة عملي', (g) {
                                  if (g.practicalApprovalStatus == 'pendingApproval') {
                                    g.practicalApprovalStatus = 'approved';
                                  }
                                }),
                          child: Text('اعتماد العملي ($pending)'),
                        ),
                      ),
                      const SizedBox(width: AppSpacing.sm),
                      Expanded(
                        child: FilledButton(
                          onPressed: publishable == 0
                              ? null
                              : () => _bulk(context, ref, rows, 'تم نشر $publishable علامة', (g) {
                                  if (_canPublish(g)) g.status = 'published';
                                }),
                          child: Text('نشر ($publishable)'),
                        ),
                      ),
                    ],
                  ),
          ),
        ),
      ],
    );
  }

  bool _canPublish(GradeEntry g) =>
      g.theoryMark != null &&
      (!course.hasPractical || (g.practicalMark != null && g.practicalApprovalStatus == 'approved'));

  Widget _gradeChip(GradeEntry g) {
    if (g.isPublished && g.theoryMark == null) return const StatusChip(label: 'العملي منشور', tone: StatusTone.info);
    if (g.isPublished) return const StatusChip(label: 'منشورة', tone: StatusTone.success);
    return switch (g.practicalApprovalStatus) {
      'pendingApproval' => const StatusChip(label: 'بانتظار الاعتماد', tone: StatusTone.warning),
      'approved' => const StatusChip(label: 'عملي معتمد', tone: StatusTone.info),
      _ => const StatusChip(label: 'مسودة', tone: StatusTone.neutral),
    };
  }

  void _bulk(
    BuildContext context,
    WidgetRef ref,
    List<(Enrollment, GradeEntry)> rows,
    String done,
    void Function(GradeEntry) f,
  ) {
    ref.mutateDb((_) {
      for (final (_, g) in rows) {
        f(g);
      }
    });
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(done)));
  }

  Future<void> _edit(BuildContext context, WidgetRef ref, Enrollment e, GradeEntry g, bool isTa) async {
    final practical = TextEditingController(text: g.practicalMark == null ? '' : formatMark(g.practicalMark));
    final theory = TextEditingController(text: g.theoryMark == null ? '' : formatMark(g.theoryMark));
    final db = ref.read(mockDbProvider);
    final canEditPractical =
        course.hasPractical && !g.isPublished && (isTa || g.practicalApprovalStatus != 'pendingApproval');
    InputDecoration deco(String label, int max) => InputDecoration(labelText: '$label (من $max)');
    final formatters = [FilteringTextInputFormatter.allow(RegExp(r'[0-9.]'))];

    final saved = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(db.student(e.studentId).fullName),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (course.hasPractical)
              TextField(
                controller: practical,
                enabled: canEditPractical,
                keyboardType: TextInputType.number,
                inputFormatters: formatters,
                decoration: deco('العملي', course.practicalMaxMark),
              ),
            if (!isTa) ...[
              const SizedBox(height: AppSpacing.md),
              TextField(
                controller: theory,
                keyboardType: TextInputType.number,
                inputFormatters: formatters,
                decoration: deco('النظري', course.theoryMaxMark),
              ),
            ],
          ],
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('إلغاء')),
          FilledButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('حفظ')),
        ],
      ),
    );
    if (saved != true) return;
    double? parse(String s, int max) {
      return double.tryParse(s)?.clamp(0, max).toDouble();
    }

    ref.mutateDb((_) {
      if (canEditPractical) {
        final p = parse(practical.text, course.practicalMaxMark);
        if (p != g.practicalMark) {
          g.practicalMark = p;
          // A doctor's own practical marks are approved immediately (docs A-34).
          g.practicalApprovalStatus = isTa ? 'draft' : 'approved';
        }
      }
      if (!isTa) {
        g.theoryMark = parse(theory.text, course.theoryMaxMark);
        // A new theory mark goes back to draft until the doctor publishes it.
        if (g.theoryMark != null) g.status = 'draft';
      }
    });
  }
}
