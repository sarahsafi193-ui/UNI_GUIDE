import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/data/providers.dart';
import '../../core/theme/app_spacing.dart';
import '../../core/theme/status_colors.dart';
import '../../core/widgets/common.dart';

class StudentGradesTab extends ConsumerWidget {
  const StudentGradesTab({super.key});

  static const passMark = 60;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final db = ref.watchDb();
    final grades = db.publishedGradesOf(ref.watch(authProvider)!.userId);
    final groups = <(String, int), List<dynamic>>{};
    for (final g in grades) {
      groups.putIfAbsent((g.academicYear, g.semester), () => []).add(g);
    }
    final keys = groups.keys.toList()..sort((a, b) => b.$1 == a.$1 ? b.$2 - a.$2 : b.$1.compareTo(a.$1));

    return Scaffold(
      appBar: AppBar(title: const Text('علاماتي')),
      body: grades.isEmpty
          ? const EmptyState(
              icon: Icons.grade_outlined,
              title: 'لا توجد علامات منشورة بعد',
              message: 'تظهر العلامات هنا بعد أن ينشرها دكتور المادة.',
            )
          : ListView(
              padding: const EdgeInsets.only(bottom: AppSpacing.xxl),
              children: [
                for (final k in keys) ...[
                  SectionTitle('العام \u2066${k.$1}\u2069 · الفصل ${k.$2 == 1 ? 'الأول' : 'الثاني'}'),
                  for (final g in groups[k]!)
                    Padding(
                      padding: const EdgeInsets.fromLTRB(AppSpacing.lg, 0, AppSpacing.lg, AppSpacing.sm),
                      child: Card(
                        child: Padding(
                          padding: const EdgeInsets.all(AppSpacing.md),
                          child: Row(
                            children: [
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(db.course(g.courseId).nameAr, style: context.text.titleSmall),
                                    const SizedBox(height: AppSpacing.xs),
                                    Text(
                                      'عملي ${formatMark(g.practicalMark)} · نظري ${formatMark(g.theoryMark)}',
                                      style: context.text.bodySmall?.copyWith(color: context.colors.onSurfaceVariant),
                                    ),
                                  ],
                                ),
                              ),
                              Column(
                                children: [
                                  Text(
                                    g.theoryMark == null ? '—' : formatMark(g.total),
                                    style: context.text.headlineSmall,
                                  ),
                                  if (g.theoryMark == null)
                                    const StatusChip(label: 'بانتظار النظري', tone: StatusTone.neutral)
                                  else
                                    StatusChip(
                                      label: (g.total ?? 0) >= passMark ? 'ناجح' : 'راسب',
                                      tone: (g.total ?? 0) >= passMark ? StatusTone.success : StatusTone.error,
                                    ),
                                ],
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                ],
              ],
            ),
    );
  }
}
