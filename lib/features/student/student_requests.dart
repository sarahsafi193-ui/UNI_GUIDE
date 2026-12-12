import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/data/models.dart';
import '../../core/data/providers.dart';
import '../../core/theme/app_spacing.dart';
import '../../core/theme/status_colors.dart';
import '../../core/widgets/common.dart';

StatusTone requestTone(RequestStatus s) => switch (s) {
  RequestStatus.submitted => StatusTone.info,
  RequestStatus.underReview => StatusTone.warning,
  RequestStatus.approved => StatusTone.success,
  RequestStatus.rejected => StatusTone.error,
  RequestStatus.cancelled => StatusTone.neutral,
};

String retakeReasonAr(String r) => r == 'failed' ? 'رسوب في العملي' : 'تحسين علامة العملي';

class StudentRequestsTab extends ConsumerWidget {
  const StudentRequestsTab({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final db = ref.watchDb();
    final requests = db.requestsOf(ref.watch(authProvider)!.userId);
    return Scaffold(
      appBar: AppBar(title: const Text('النافذة الواحدة')),
      floatingActionButton: requests.isEmpty
          ? null
          : FloatingActionButton.extended(
              onPressed: () => context.push('/student/requests/new'),
              icon: const Icon(Icons.add),
              label: const Text('طلب جديد'),
            ),
      body: requests.isEmpty
          ? EmptyState(
              icon: Icons.assignment_outlined,
              title: 'لا توجد طلبات بعد',
              message: 'يمكنك تقديم طلب إعادة العملي لأي مادة فيها عملي مسجّل فيها.',
              action: FilledButton.icon(
                onPressed: () => context.push('/student/requests/new'),
                icon: const Icon(Icons.add),
                label: const Text('تقديم طلب'),
              ),
            )
          : ListView(
              padding: const EdgeInsets.fromLTRB(AppSpacing.lg, AppSpacing.lg, AppSpacing.lg, 96),
              children: [
                for (final r in requests)
                  Padding(
                    padding: const EdgeInsets.only(bottom: AppSpacing.sm),
                    child: Card(
                      clipBehavior: Clip.antiAlias,
                      child: InkWell(
                        onTap: () => context.push('/student/requests/${r.id}'),
                        child: Padding(
                          padding: const EdgeInsets.all(AppSpacing.md),
                          child: Row(
                            children: [
                              IconTile(Icons.replay_outlined, tone: requestTone(r.status)),
                              const SizedBox(width: AppSpacing.md),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      'إعادة العملي — ${db.course(r.courseId).nameAr}',
                                      style: context.text.titleSmall,
                                    ),
                                    Text(
                                      '${r.referenceNumber} · ${formatDate(r.submittedAt)}',
                                      style: context.text.bodySmall?.copyWith(color: context.colors.onSurfaceVariant),
                                    ),
                                  ],
                                ),
                              ),
                              StatusChip(label: r.status.labelAr, tone: requestTone(r.status)),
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

class NewRequestScreen extends ConsumerStatefulWidget {
  const NewRequestScreen({super.key});

  @override
  ConsumerState<NewRequestScreen> createState() => _NewRequestScreenState();
}

class _NewRequestScreenState extends ConsumerState<NewRequestScreen> {
  final _reason = TextEditingController();
  String? _courseId;
  String _retakeReason = 'failed';
  String? _attachment;
  String? _error;

  @override
  void dispose() {
    _reason.dispose();
    super.dispose();
  }

  void _submit() {
    if (_courseId == null) return setState(() => _error = 'اختر المادة');
    if (_reason.text.trim().length < 10) return setState(() => _error = 'اكتب سبب الطلب (10 أحرف على الأقل)');
    final studentId = ref.read(authProvider)!.userId;
    final r = ref.mutateDb(
      (db) => db.submitRetake(
        studentId: studentId,
        courseId: _courseId!,
        retakeReason: _retakeReason,
        reason: _reason.text.trim(),
        attachmentName: _attachment,
      ),
    );
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('تم إرسال الطلب ${r.referenceNumber}')));
    context.pop();
  }

  @override
  Widget build(BuildContext context) {
    final db = ref.watchDb();
    final eligible = db.retakeEligible(ref.watch(authProvider)!.userId);
    return Scaffold(
      appBar: AppBar(title: const Text('طلب إعادة العملي')),
      body: eligible.isEmpty
          ? const EmptyState(
              icon: Icons.block_outlined,
              title: 'لا توجد مواد متاحة',
              message: 'لا توجد مادة فيها عملي، أو لديك طلب مفتوح لكل موادك.',
            )
          : ListView(
              padding: const EdgeInsets.all(AppSpacing.lg),
              children: [
                DropdownButtonFormField<String>(
                  value: _courseId,
                  decoration: const InputDecoration(labelText: 'المادة', prefixIcon: Icon(Icons.menu_book_outlined)),
                  items: [
                    for (final e in eligible)
                      DropdownMenuItem(
                        value: e.courseId,
                        child: Text('${db.course(e.courseId).nameAr} (${db.course(e.courseId).code})'),
                      ),
                  ],
                  onChanged: (v) => setState(() => _courseId = v),
                ),
                const SizedBox(height: AppSpacing.lg),
                Text('سبب الإعادة', style: context.text.titleSmall),
                const SizedBox(height: AppSpacing.sm),
                SegmentedButton<String>(
                  showSelectedIcon: false,
                  segments: const [
                    ButtonSegment(value: 'failed', label: Text('رسوب في العملي')),
                    ButtonSegment(value: 'improvement', label: Text('تحسين العلامة')),
                  ],
                  selected: {_retakeReason},
                  onSelectionChanged: (s) => setState(() => _retakeReason = s.first),
                ),
                const SizedBox(height: AppSpacing.md),
                const SizedBox(height: AppSpacing.sm),
                TextField(
                  controller: _reason,
                  maxLines: 4,
                  maxLength: 500,
                  decoration: const InputDecoration(labelText: 'تفاصيل الطلب', alignLabelWithHint: true),
                ),
                const SizedBox(height: AppSpacing.sm),
                OutlinedButton.icon(
                  onPressed: () => setState(() => _attachment = _attachment == null ? 'document.pdf' : null),
                  icon: Icon(_attachment == null ? Icons.attach_file : Icons.close),
                  label: Text(_attachment == null ? 'إرفاق ملف (اختياري)' : 'مرفق: $_attachment — إزالة'),
                ),
                if (_error != null) ...[
                  const SizedBox(height: AppSpacing.md),
                  Text(_error!, style: context.text.bodyMedium?.copyWith(color: context.colors.error)),
                ],
                const SizedBox(height: AppSpacing.xl),
                FilledButton.icon(onPressed: _submit, icon: const Icon(Icons.send), label: const Text('إرسال الطلب')),
              ],
            ),
    );
  }
}

class RequestDetailsScreen extends ConsumerWidget {
  const RequestDetailsScreen({super.key, required this.requestId});
  final String requestId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final db = ref.watchDb();
    final r = db.requests.firstWhere((x) => x.id == requestId);
    final course = db.course(r.courseId);
    final open = r.status == RequestStatus.submitted || r.status == RequestStatus.underReview;

    return Scaffold(
      appBar: AppBar(
        title: Text(r.referenceNumber),
        actions: [
          if (open)
            PopupMenuButton<RequestStatus>(
              tooltip: 'محاكاة الإدارة',
              icon: const Icon(Icons.admin_panel_settings_outlined),
              onSelected: (s) => ref.mutateDb(
                (db) => db.changeRequestStatus(
                  r,
                  s,
                  note: switch (s) {
                    RequestStatus.approved => 'تمت الموافقة، سيتم إبلاغك بموعد جلسة الإعادة.',
                    RequestStatus.rejected => 'تم الرفض لعدم استيفاء شروط الإعادة.',
                    _ => null,
                  },
                ),
              ),
              itemBuilder: (_) => const [
                PopupMenuItem(enabled: false, child: Text('محاكاة الإدارة (تجريبي)')),
                PopupMenuItem(value: RequestStatus.underReview, child: Text('نقل إلى قيد المراجعة')),
                PopupMenuItem(value: RequestStatus.approved, child: Text('قبول')),
                PopupMenuItem(value: RequestStatus.rejected, child: Text('رفض')),
              ],
            ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(AppSpacing.lg),
        children: [
          Card(
            child: Padding(
              padding: const EdgeInsets.all(AppSpacing.lg),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(child: Text('طلب إعادة العملي', style: context.text.titleLarge)),
                      StatusChip(label: r.status.labelAr, tone: requestTone(r.status)),
                    ],
                  ),
                  const SizedBox(height: AppSpacing.md),
                  _Info('المادة', '${course.nameAr} (${course.code})'),
                  _Info('سبب الإعادة', retakeReasonAr(r.retakeReason)),
                  _Info('تاريخ التقديم', formatDate(r.submittedAt)),
                  _Info('التفاصيل', r.reason),
                  if (r.attachmentName != null) _Info('المرفق', r.attachmentName!),
                ],
              ),
            ),
          ),
          if (r.decisionNote != null) ...[
            const SizedBox(height: AppSpacing.md),
            Container(
              padding: const EdgeInsets.all(AppSpacing.md),
              decoration: BoxDecoration(
                color: context.status.of(requestTone(r.status)).container,
                borderRadius: AppRadius.cardBorder,
              ),
              child: Text(
                'ملاحظة الجهة المعالجة: ${r.decisionNote}',
                style: context.text.bodyMedium?.copyWith(color: context.status.of(requestTone(r.status)).onContainer),
              ),
            ),
          ],
          const SectionTitle('مراحل الطلب'),
          RequestTimeline(request: r),
        ],
      ),
    );
  }
}

class _Info extends StatelessWidget {
  const _Info(this.label, this.value);
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.sm),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 100,
            child: Text(label, style: context.text.bodyMedium?.copyWith(color: context.colors.onSurfaceVariant)),
          ),
          Expanded(child: Text(value, style: context.text.bodyMedium)),
        ],
      ),
    );
  }
}

/// Submitted → under review → approved / rejected.
class RequestTimeline extends StatelessWidget {
  const RequestTimeline({super.key, required this.request});
  final StudentRequest request;

  @override
  Widget build(BuildContext context) {
    final final_ = request.status == RequestStatus.rejected ? RequestStatus.rejected : RequestStatus.approved;
    final steps = [RequestStatus.submitted, RequestStatus.underReview, final_];
    DateTime? reachedAt(RequestStatus s) => request.history.where((h) => h.status == s).lastOrNull?.at;

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.lg),
        child: Column(
          children: [
            for (final (i, s) in steps.indexed)
              _TimelineStep(
                title: i == 2 && reachedAt(s) == null ? 'القرار النهائي' : s.labelAr,
                time: reachedAt(s),
                tone: reachedAt(s) == null ? StatusTone.neutral : requestTone(s),
                done: reachedAt(s) != null,
                isLast: i == steps.length - 1,
              ),
          ],
        ),
      ),
    );
  }
}

class _TimelineStep extends StatelessWidget {
  const _TimelineStep({
    required this.title,
    required this.time,
    required this.tone,
    required this.done,
    required this.isLast,
  });
  final String title;
  final DateTime? time;
  final StatusTone tone;
  final bool done;
  final bool isLast;

  @override
  Widget build(BuildContext context) {
    final c = context.status.of(tone);
    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Column(
            children: [
              Container(
                width: 24,
                height: 24,
                decoration: BoxDecoration(
                  color: done ? c.fg : context.colors.surface,
                  shape: BoxShape.circle,
                  border: Border.all(color: done ? c.fg : context.colors.outline, width: 2),
                ),
                child: done ? Icon(Icons.check, size: 14, color: context.colors.surface) : null,
              ),
              if (!isLast) Expanded(child: Container(width: 2, color: done ? c.fg : context.colors.outlineVariant)),
            ],
          ),
          const SizedBox(width: AppSpacing.md),
          Expanded(
            child: Padding(
              padding: EdgeInsets.only(bottom: isLast ? 0 : AppSpacing.lg),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: context.text.titleSmall?.copyWith(color: done ? null : context.colors.onSurfaceVariant),
                  ),
                  Text(
                    time == null ? 'بانتظار' : '${formatDate(time!)} — ${formatTime(time!)}',
                    style: context.text.bodySmall?.copyWith(color: context.colors.onSurfaceVariant),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
