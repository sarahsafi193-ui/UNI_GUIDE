import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../theme/app_spacing.dart';
import '../theme/status_colors.dart';

/// Blue header with rounded bottom corners and a faint faculty-mark watermark.
class AppHeader extends StatelessWidget {
  const AppHeader({super.key, required this.child, this.bottomPadding = AppSpacing.xxl * 2});

  final Widget child;
  final double bottomPadding;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      decoration: BoxDecoration(
        color: context.brand.header,
        borderRadius: const BorderRadius.vertical(bottom: Radius.circular(AppRadius.header)),
      ),
      child: Stack(
        children: [
          PositionedDirectional(
            end: -24,
            bottom: -10,
            child: Opacity(opacity: 0.1, child: Image.asset('assets/images/faculty_mark_white.png', width: 170)),
          ),
          SafeArea(
            bottom: false,
            child: Padding(
              padding: EdgeInsets.fromLTRB(AppSpacing.lg, AppSpacing.md, AppSpacing.lg, bottomPadding),
              child: DefaultTextStyle.merge(
                style: TextStyle(color: context.brand.onHeader),
                child: IconTheme.merge(
                  data: IconThemeData(color: context.brand.onHeader),
                  child: child,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class StatusChip extends StatelessWidget {
  const StatusChip({super.key, required this.label, required this.tone, this.icon});

  final String label;
  final StatusTone tone;
  final IconData? icon;

  @override
  Widget build(BuildContext context) {
    final c = context.status.of(tone);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: AppSpacing.sm + 2, vertical: AppSpacing.xs),
      decoration: BoxDecoration(color: c.container, borderRadius: BorderRadius.circular(100)),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (icon != null) ...[Icon(icon, size: 14, color: c.onContainer), const SizedBox(width: AppSpacing.xs)],
          Text(
            label,
            style: context.text.labelMedium?.copyWith(color: c.onContainer, fontWeight: FontWeight.w600),
          ),
        ],
      ),
    );
  }
}

class StatCard extends StatelessWidget {
  const StatCard({super.key, required this.icon, required this.value, required this.label, this.tone});

  final IconData icon;
  final String value;
  final String label;
  final StatusTone? tone;

  @override
  Widget build(BuildContext context) {
    final fg = tone == null ? context.colors.primary : context.status.of(tone!).fg;
    final bg = tone == null ? context.colors.primaryContainer : context.status.of(tone!).container;
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.md),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              padding: const EdgeInsets.all(AppSpacing.sm),
              decoration: BoxDecoration(color: bg, borderRadius: AppRadius.controlBorder),
              child: Icon(icon, color: fg, size: 20),
            ),
            const SizedBox(height: AppSpacing.sm),
            Text(value, style: context.text.headlineSmall?.copyWith(color: fg)),
            Text(label, style: context.text.bodySmall?.copyWith(color: context.colors.onSurfaceVariant)),
          ],
        ),
      ),
    );
  }
}

/// Circular attendance indicator: [value] is the attendance rate (0..1).
class ProgressRing extends StatelessWidget {
  const ProgressRing({super.key, required this.value, required this.tone, this.size = 56, this.label});

  final double value;
  final StatusTone tone;
  final double size;
  final String? label;

  @override
  Widget build(BuildContext context) {
    final c = context.status.of(tone);
    return SizedBox.square(
      dimension: size,
      child: CustomPaint(
        painter: _RingPainter(value.clamp(0, 1), c.fg, context.colors.surfaceContainerHighest),
        child: Center(
          child: Text(
            label ?? '${(value * 100).round()}%',
            style: context.text.labelLarge?.copyWith(color: c.fg, fontWeight: FontWeight.w700),
          ),
        ),
      ),
    );
  }
}

class _RingPainter extends CustomPainter {
  _RingPainter(this.value, this.color, this.track);
  final double value;
  final Color color;
  final Color track;

  @override
  void paint(Canvas canvas, Size size) {
    const stroke = 6.0;
    final rect = Offset.zero & size;
    final r = rect.deflate(stroke / 2);
    final base = Paint()
      ..color = track
      ..style = PaintingStyle.stroke
      ..strokeWidth = stroke;
    canvas.drawArc(r, 0, math.pi * 2, false, base);
    canvas.drawArc(
      r,
      -math.pi / 2,
      math.pi * 2 * value,
      false,
      base
        ..color = color
        ..strokeCap = StrokeCap.round,
    );
  }

  @override
  bool shouldRepaint(_RingPainter old) => old.value != value || old.color != color;
}

class EmptyState extends StatelessWidget {
  const EmptyState({super.key, required this.icon, required this.title, this.message, this.action});

  final IconData icon;
  final String title;
  final String? message;
  final Widget? action;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.xxl),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              padding: const EdgeInsets.all(AppSpacing.lg),
              decoration: BoxDecoration(color: context.colors.primaryContainer, shape: BoxShape.circle),
              child: Icon(icon, size: 40, color: context.colors.primary),
            ),
            const SizedBox(height: AppSpacing.lg),
            Text(title, style: context.text.titleMedium, textAlign: TextAlign.center),
            if (message != null) ...[
              const SizedBox(height: AppSpacing.xs),
              Text(
                message!,
                style: context.text.bodyMedium?.copyWith(color: context.colors.onSurfaceVariant),
                textAlign: TextAlign.center,
              ),
            ],
            if (action != null) ...[const SizedBox(height: AppSpacing.lg), action!],
          ],
        ),
      ),
    );
  }
}

class SectionTitle extends StatelessWidget {
  const SectionTitle(this.title, {super.key, this.trailing});
  final String title;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(AppSpacing.lg, AppSpacing.xl, AppSpacing.lg, AppSpacing.sm),
      child: Row(
        children: [
          Expanded(child: Text(title, style: context.text.titleMedium)),
          ?trailing,
        ],
      ),
    );
  }
}

/// Small rounded icon tile used at the start of list rows.
class IconTile extends StatelessWidget {
  const IconTile(this.icon, {super.key, this.tone});
  final IconData icon;
  final StatusTone? tone;

  @override
  Widget build(BuildContext context) {
    final fg = tone == null ? context.colors.primary : context.status.of(tone!).fg;
    final bg = tone == null ? context.colors.primaryContainer : context.status.of(tone!).container;
    return Container(
      width: 44,
      height: 44,
      decoration: BoxDecoration(color: bg, borderRadius: AppRadius.controlBorder),
      child: Icon(icon, color: fg),
    );
  }
}

String formatDate(DateTime d) {
  final l = d.toLocal();
  return '${l.year}/${l.month.toString().padLeft(2, '0')}/${l.day.toString().padLeft(2, '0')}';
}

String formatTime(DateTime d) {
  final l = d.toLocal();
  return '${l.hour.toString().padLeft(2, '0')}:${l.minute.toString().padLeft(2, '0')}';
}

String formatMark(double? m) =>
    m == null ? '—' : (m == m.roundToDouble() ? m.toInt().toString() : m.toStringAsFixed(1));
