import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../core/money.dart';
import '../../core/theme.dart';
import '../../data/database.dart';

/// Subtle daily spending bar chart for a given month.
/// Shows daily totals across the days of [month] with minimal ink bars.
class MonthlySpendBarChart extends StatelessWidget {
  const MonthlySpendBarChart({
    super.key,
    required this.month,
    required this.spends,
    this.barColor = AppColors.ink,
    this.trackColor = AppColors.surfaceStrong,
    this.height = 72,
  });

  final DateTime month;
  final List<Spend> spends;
  final Color barColor;
  final Color trackColor;
  final double height;

  @override
  Widget build(BuildContext context) {
    final daysInMonth = DateTime(month.year, month.month + 1, 0).day;
    final dailyTotals = List<int>.filled(daysInMonth, 0);
    for (final s in spends) {
      final projectedDay = s.isRecurring
          ? clampDayInMonth(month.year, month.month, s.spentAt.day).day
          : s.spentAt.day;
      final dayIndex = projectedDay - 1;
      if (dayIndex >= 0 && dayIndex < daysInMonth) {
        dailyTotals[dayIndex] += s.amountPaise;
      }
    }
    final maxVal = dailyTotals.fold<int>(0, math.max);

    return Semantics(
      label: maxVal == 0
          ? 'No spending bars for this month'
          : 'Daily spending chart, peak ${formatInr(maxVal)}',
      child: SizedBox(
        height: height,
        child: CustomPaint(
          painter: _BarChartPainter(
            values: dailyTotals,
            maxVal: maxVal,
            barColor: barColor,
            trackColor: trackColor,
          ),
          size: Size.infinite,
        ),
      ),
    );
  }
}

class _BarChartPainter extends CustomPainter {
  _BarChartPainter({
    required this.values,
    required this.maxVal,
    required this.barColor,
    required this.trackColor,
  });

  final List<int> values;
  final int maxVal;
  final Color barColor;
  final Color trackColor;

  @override
  void paint(Canvas canvas, Size size) {
    if (values.isEmpty) return;
    final count = values.length;
    final gap = 2.0;
    final barWidth = math.max(2.0, (size.width - gap * (count - 1)) / count);
    final trackPaint = Paint()..color = trackColor;
    final barPaint = Paint()..color = barColor;

    for (var i = 0; i < count; i++) {
      final left = i * (barWidth + gap);
      final baseRect = RRect.fromRectAndRadius(
        Rect.fromLTWH(left, size.height - 4, barWidth, 4),
        const Radius.circular(2),
      );
      canvas.drawRRect(baseRect, trackPaint);

      if (maxVal > 0 && values[i] > 0) {
        final barHeight = math.max(6.0, (values[i] / maxVal) * size.height);
        final rect = RRect.fromRectAndRadius(
          Rect.fromLTWH(left, size.height - barHeight, barWidth, barHeight),
          const Radius.circular(2),
        );
        canvas.drawRRect(rect, barPaint);
      }
    }
  }

  @override
  bool shouldRepaint(covariant _BarChartPainter oldDelegate) {
    return oldDelegate.maxVal != maxVal ||
        oldDelegate.barColor != barColor ||
        oldDelegate.values != values;
  }
}

/// Subtle horizontal progress bar with accessible contrast.
class SubtleProgressBar extends StatelessWidget {
  const SubtleProgressBar({
    super.key,
    required this.progress,
    this.fillColor = AppColors.signatureForest,
    this.trackColor = AppColors.surfaceStrong,
    this.height = 8,
  });

  final double progress;
  final Color fillColor;
  final Color trackColor;
  final double height;

  @override
  Widget build(BuildContext context) {
    final clamped = progress.clamp(0.0, 1.0);
    return ClipRRect(
      borderRadius: BorderRadius.circular(AppRadii.full),
      child: SizedBox(
        height: height,
        child: LinearProgressIndicator(
          value: clamped,
          backgroundColor: trackColor,
          valueColor: AlwaysStoppedAnimation<Color>(fillColor),
        ),
      ),
    );
  }
}
