import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:qr_flutter/qr_flutter.dart';

import '../../core/data/models.dart';
import '../../core/data/providers.dart';
import '../../core/theme/app_spacing.dart';
import '../../core/theme/status_colors.dart';
import '../../core/widgets/common.dart';

/// Live QR for an open session, with countdown and check-in counter.
class SessionQrScreen extends ConsumerStatefulWidget {
  const SessionQrScreen({super.key, required this.sessionId});
  final String sessionId;

  @override
  ConsumerState<SessionQrScreen> createState() => _SessionQrScreenState();
}

class _SessionQrScreenState extends ConsumerState<SessionQrScreen> {
  late final Timer _timer;

  @override
  void initState() {
    super.initState();
    _timer = Timer.periodic(const Duration(seconds: 1), (_) => setState(() {}));
  }

  @override
  void dispose() {
    _timer.cancel();
    super.dispose();
  }

  Future<void> _close() async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('إغلاق الجلسة؟'),
        content: const Text('سيُسجَّل كل من لم يمسح الرمز غائباً. يمكنك التعديل يدوياً بعد الإغلاق.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('تراجع')),
          FilledButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('إغلاق')),
        ],
      ),
    );
    if (ok != true || !mounted) return;
    ref.mutateDb((db) => db.closeSession(db.session(widget.sessionId)));
    context.pushReplacement('/staff/session/${widget.sessionId}');
  }

  @override
  Widget build(BuildContext context) {
    final db = ref.watchDb();
    final s = db.session(widget.sessionId);
    final present = db.recordsOf(s.id).where((r) => r.isPresent).length;
    final expected = db.expectedIn(s).length;
    final left = s.qrExpiresAt == null ? Duration.zero : s.qrExpiresAt!.difference(DateTime.now());
    final valid = s.isQrValid(DateTime.now());
    final mm = left.inMinutes.clamp(0, 99).toString().padLeft(2, '0');
    final ss = (left.inSeconds % 60).clamp(0, 59).toString().padLeft(2, '0');

    return Scaffold(
      appBar: AppBar(title: Text(db.course(s.courseId).nameAr)),
      body: ListView(
        padding: const EdgeInsets.all(AppSpacing.lg),
        children: [
          Text(s.title, style: context.text.titleLarge, textAlign: TextAlign.center),
          Text(
            s.location ?? '',
            textAlign: TextAlign.center,
            style: context.text.bodyMedium?.copyWith(color: context.colors.onSurfaceVariant),
          ),
          const SizedBox(height: AppSpacing.lg),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(AppSpacing.xl),
              child: Column(
                children: [
                  AnimatedOpacity(
                    duration: const Duration(milliseconds: 300),
                    opacity: valid ? 1 : 0.15,
                    child: QrImageView(
                      data: s.qrPayload,
                      size: 240,
                      backgroundColor: context.colors.surface,
                      eyeStyle: QrEyeStyle(eyeShape: QrEyeShape.square, color: context.colors.primary),
                      dataModuleStyle: QrDataModuleStyle(
                        dataModuleShape: QrDataModuleShape.square,
                        color: context.colors.primary,
                      ),
                    ),
                  ),
                  const SizedBox(height: AppSpacing.md),
                  StatusChip(
                    label: valid ? 'صالح لمدة $mm:$ss' : 'انتهت صلاحية الرمز',
                    tone: valid ? (left.inSeconds < 60 ? StatusTone.warning : StatusTone.success) : StatusTone.error,
                    icon: Icons.timer_outlined,
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: AppSpacing.md),
          Row(
            children: [
              Expanded(
                child: StatCard(
                  icon: Icons.how_to_reg_outlined,
                  value: '$present',
                  label: 'سجّلوا حضورهم',
                  tone: StatusTone.success,
                ),
              ),
              const SizedBox(width: AppSpacing.sm),
              Expanded(
                child: StatCard(icon: Icons.groups_outlined, value: '$expected', label: 'المتوقع حضورهم'),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.lg),
          OutlinedButton.icon(
            onPressed: () => ref.mutateDb((db) => db.regenerateQr(s)),
            icon: const Icon(Icons.refresh),
            label: const Text('رمز جديد (يُبطل الرمز الحالي)'),
          ),
          const SizedBox(height: AppSpacing.sm),
          OutlinedButton.icon(
            onPressed: () => context.push('/staff/session/${s.id}'),
            icon: const Icon(Icons.list_alt),
            label: const Text('قائمة الحضور'),
          ),
          const SizedBox(height: AppSpacing.sm),
          FilledButton.icon(
            onPressed: _close,
            icon: const Icon(Icons.stop_circle_outlined),
            label: const Text('إغلاق الجلسة'),
          ),
        ],
      ),
    );
  }
}

/// Present/absent list for a session with manual edits.
class SessionAttendanceScreen extends ConsumerWidget {
  const SessionAttendanceScreen({super.key, required this.sessionId});
  final String sessionId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final db = ref.watchDb();
    final s = db.session(sessionId);
    final records = {for (final r in db.recordsOf(s.id)) r.studentId: r};
    final roster = db.expectedIn(s);
    final ids = {...roster.map((e) => e.studentId), ...records.keys};
    final present = records.values.where((r) => r.isPresent).length;

    return Scaffold(
      appBar: AppBar(title: Text(s.title)),
      body: ListView(
        padding: const EdgeInsets.all(AppSpacing.lg),
        children: [
          Text(
            '${db.course(s.courseId).nameAr} · ${formatDate(s.startedAt)} · ${s.location ?? ''}',
            style: context.text.bodyMedium?.copyWith(color: context.colors.onSurfaceVariant),
          ),
          const SizedBox(height: AppSpacing.md),
          Row(
            children: [
              Expanded(
                child: StatCard(
                  icon: Icons.how_to_reg_outlined,
                  value: '$present',
                  label: 'حاضر',
                  tone: StatusTone.success,
                ),
              ),
              const SizedBox(width: AppSpacing.sm),
              Expanded(
                child: StatCard(
                  icon: Icons.person_off_outlined,
                  value: '${ids.length - present}',
                  label: s.status == SessionStatus.open ? 'لم يسجّل بعد' : 'غائب',
                  tone: StatusTone.error,
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.md),
          Text(
            'اضغط المفتاح لتعديل حضور طالب يدوياً',
            style: context.text.bodySmall?.copyWith(color: context.colors.onSurfaceVariant),
          ),
          const SizedBox(height: AppSpacing.sm),
          Card(
            child: Column(
              children: [
                for (final (i, id)
                    in (ids.toList()..sort((a, b) => db.student(a).fullName.compareTo(db.student(b).fullName)))
                        .indexed) ...[
                  if (i > 0) const Divider(),
                  SwitchListTile(
                    value: records[id]?.isPresent ?? false,
                    onChanged: s.status == SessionStatus.cancelled
                        ? null
                        : (v) => ref.mutateDb((db) => db.setAttendance(s, id, present: v)),
                    title: Text(db.student(id).fullName),
                    subtitle: Text(switch (records[id]?.method) {
                      'qr' => 'مسح QR · ${formatTime(records[id]!.recordedAt)}',
                      'manual' => 'تعديل يدوي',
                      'system' => 'غياب تلقائي عند الإغلاق',
                      _ => 'لم يسجّل',
                    }),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}
