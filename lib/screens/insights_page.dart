import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../models/sleep_record.dart';
import '../theme/app_theme.dart';
import '../utils/formatters.dart';
import '../widgets/common.dart';

class InsightsPage extends StatelessWidget {
  const InsightsPage({
    required this.records,
    required this.loading,
    required this.onRefresh,
    required this.onAdd,
    super.key,
  });

  final List<SleepRecord> records;
  final bool loading;
  final Future<void> Function() onRefresh;
  final VoidCallback onAdd;

  @override
  Widget build(BuildContext context) {
    if (loading && records.isEmpty) {
      return const Center(child: CircularProgressIndicator());
    }
    if (records.isEmpty) {
      return EmptyState(
        icon: Icons.insights_rounded,
        title: '分析需要一些睡眠记录',
        message: '开始记录后，这里会汇总最多 14 条数据，显示平均睡眠时长、自然醒比例、综合等级和七项指标变化。',
        action: FilledButton.icon(
          onPressed: onAdd,
          icon: const Icon(Icons.add_rounded),
          label: const Text('开始记录'),
        ),
      );
    }

    final recent = records.take(14).toList(growable: false);
    final summary = SleepSummary.fromRecords(recent);
    return RefreshIndicator(
      onRefresh: onRefresh,
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(22, 28, 22, 96),
        children: [
          PageContainer(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _InsightsHeader(
                  recent: recent,
                  recordCount: summary.recordCount,
                  onAdd: onAdd,
                ),
                const SizedBox(height: 24),
                _SummaryHero(summary: summary),
                const SizedBox(height: 18),
                LayoutBuilder(
                  builder: (context, constraints) {
                    if (constraints.maxWidth < 850) {
                      return Column(
                        children: [
                          _DurationChart(records: recent),
                          const SizedBox(height: 18),
                          _DailyGrades(summary: summary),
                        ],
                      );
                    }
                    return Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(
                          flex: 3,
                          child: _DurationChart(records: recent),
                        ),
                        const SizedBox(width: 18),
                        Expanded(
                          flex: 2,
                          child: _DailyGrades(summary: summary),
                        ),
                      ],
                    );
                  },
                ),
                const SizedBox(height: 18),
                _MetricBreakdown(records: recent),
                const SizedBox(height: 18),
                _Recommendation(summary: summary),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _InsightsHeader extends StatelessWidget {
  const _InsightsHeader({
    required this.recent,
    required this.recordCount,
    required this.onAdd,
  });

  final List<SleepRecord> recent;
  final int recordCount;
  final VoidCallback onAdd;

  @override
  Widget build(BuildContext context) {
    final oldest = recent.last.recordDate;
    final newest = recent.first.recordDate;
    return Wrap(
      alignment: WrapAlignment.spaceBetween,
      crossAxisAlignment: WrapCrossAlignment.end,
      spacing: 24,
      runSpacing: 16,
      children: [
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('14 天分析', style: Theme.of(context).textTheme.headlineLarge),
            const SizedBox(height: 6),
            Text(
              '${formatDate(oldest)} — ${formatDate(newest)} · '
              '$recordCount 条记录',
              style: Theme.of(context).textTheme.bodyMedium,
            ),
          ],
        ),
        FilledButton.icon(
          onPressed: onAdd,
          icon: const Icon(Icons.add_rounded),
          label: const Text('记录今天'),
        ),
      ],
    );
  }
}

class _SummaryHero extends StatelessWidget {
  const _SummaryHero({required this.summary});

  final SleepSummary summary;

  @override
  Widget build(BuildContext context) {
    final targetStatus = _targetStatus(summary.averageSleep);
    return Container(
      padding: const EdgeInsets.all(26),
      decoration: BoxDecoration(
        color: AppColors.night,
        borderRadius: BorderRadius.circular(24),
      ),
      child: LayoutBuilder(
        builder: (context, constraints) {
          final items = [
            _HeroMetric(
              label: '近期平均睡眠',
              value: formatDuration(summary.averageSleep),
              note: '建议初始目标 8–9 小时',
            ),
            _HeroMetric(
              label: '自然醒比例',
              value: percentage(summary.naturalWakeRate),
              note:
                  '${(summary.naturalWakeRate * summary.recordCount).round()} '
                  '/ ${summary.recordCount} 天',
            ),
            _HeroMetric(
              label: '指标 A 级率',
              value: percentage(summary.aRate),
              note: '七项指标总体占比',
            ),
            _HeroMetric(
              label: '平均综合分',
              value: '${summary.averageScore.toStringAsFixed(1)} / 14',
              note: targetStatus,
            ),
          ];
          if (constraints.maxWidth < 700) {
            return Wrap(
              spacing: 26,
              runSpacing: 24,
              children: [
                for (final item in items) SizedBox(width: 190, child: item),
              ],
            );
          }
          return Row(
            children: [
              for (var index = 0; index < items.length; index++) ...[
                Expanded(child: items[index]),
                if (index != items.length - 1)
                  Container(
                    width: 1,
                    height: 58,
                    margin: const EdgeInsets.symmetric(horizontal: 18),
                    color: const Color(0xFF35515F),
                  ),
              ],
            ],
          );
        },
      ),
    );
  }

  static String _targetStatus(Duration average) {
    final hours = average.inMinutes / 60;
    if (hours < 7) return '低于建议目标';
    if (hours < 8) return '接近建议目标';
    if (hours <= 9) return '处于建议目标';
    return '高于建议目标';
  }
}

class _HeroMetric extends StatelessWidget {
  const _HeroMetric({
    required this.label,
    required this.value,
    required this.note,
  });

  final String label;
  final String value;
  final String note;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: const TextStyle(
            color: Color(0xFF9BB0B9),
            fontSize: 12,
            fontWeight: FontWeight.w600,
          ),
        ),
        const SizedBox(height: 7),
        Text(
          value,
          style: Theme.of(context).textTheme.headlineMedium
              ?.copyWith(color: Colors.white, fontWeight: FontWeight.w700),
        ),
        const SizedBox(height: 5),
        Text(
          note,
          style: const TextStyle(color: Color(0xFFB7C9D0), fontSize: 12),
        ),
      ],
    );
  }
}

class _DurationChart extends StatelessWidget {
  const _DurationChart({required this.records});

  final List<SleepRecord> records;

  @override
  Widget build(BuildContext context) {
    final ordered = records.reversed.toList(growable: false);
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(22),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const SectionHeading(
              title: '睡眠时长趋势',
              subtitle: '灰色区域为建议初始目标 8–9 小时',
            ),
            const SizedBox(height: 22),
            SizedBox(
              height: 230,
              width: double.infinity,
              child: CustomPaint(
                painter: _SleepDurationPainter(records: ordered),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _SleepDurationPainter extends CustomPainter {
  _SleepDurationPainter({required this.records});

  final List<SleepRecord> records;

  @override
  void paint(Canvas canvas, Size size) {
    const left = 36.0;
    const right = 8.0;
    const top = 12.0;
    const bottom = 34.0;
    final chartWidth = size.width - left - right;
    final chartHeight = size.height - top - bottom;
    final maxHours = math.max(
      10,
      records
          .map((record) => record.sleepDuration.inMinutes / 60)
          .fold<double>(0, math.max)
          .ceil(),
    );
    const minHours = 4;

    double yFor(double hours) {
      final fraction = (hours - minHours) / (maxHours - minHours);
      return top + chartHeight * (1 - fraction);
    }

    final gridPaint = Paint()
      ..color = AppColors.line
      ..strokeWidth = 1;
    for (var hour = minHours; hour <= maxHours; hour += 2) {
      final y = yFor(hour.toDouble());
      canvas.drawLine(
        Offset(left, y),
        Offset(size.width - right, y),
        gridPaint,
      );
      final label = TextPainter(
        text: TextSpan(
          text: '${hour}h',
          style: const TextStyle(color: AppColors.muted, fontSize: 10),
        ),
        textDirection: TextDirection.ltr,
      )..layout();
      label.paint(canvas, Offset(0, y - label.height / 2));
    }

    final targetPaint = Paint()..color = const Color(0xFFE9EFEF);
    canvas.drawRect(
      Rect.fromLTRB(left, yFor(9), size.width - right, yFor(8)),
      targetPaint,
    );

    final points = <Offset>[];
    for (var index = 0; index < records.length; index++) {
      final x = records.length == 1
          ? left + chartWidth / 2
          : left + chartWidth * index / (records.length - 1);
      final hours = records[index].sleepDuration.inMinutes / 60;
      points.add(Offset(x, yFor(hours)));
    }

    if (points.length > 1) {
      final fillPath = Path()..moveTo(points.first.dx, top + chartHeight);
      for (final point in points) {
        fillPath.lineTo(point.dx, point.dy);
      }
      fillPath
        ..lineTo(points.last.dx, top + chartHeight)
        ..close();
      canvas.drawPath(
        fillPath,
        Paint()..color = const Color(0xFFDCE9E8).withValues(alpha: 0.65),
      );

      final path = Path()..moveTo(points.first.dx, points.first.dy);
      for (final point in points.skip(1)) {
        path.lineTo(point.dx, point.dy);
      }
      canvas.drawPath(
        path,
        Paint()
          ..color = AppColors.primary
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2.5
          ..strokeCap = StrokeCap.round
          ..strokeJoin = StrokeJoin.round,
      );
    }

    for (var index = 0; index < points.length; index++) {
      final point = points[index];
      canvas.drawCircle(point, 5, Paint()..color = AppColors.surface);
      canvas.drawCircle(point, 3.3, Paint()..color = AppColors.primary);

      final showLabel =
          records.length <= 7 ||
          index == 0 ||
          index == points.length - 1 ||
          index == points.length ~/ 2;
      if (showLabel) {
        final label = TextPainter(
          text: TextSpan(
            text: formatDate(records[index].recordDate),
            style: const TextStyle(color: AppColors.muted, fontSize: 10),
          ),
          textDirection: TextDirection.ltr,
        )..layout();
        final x = (point.dx - label.width / 2).clamp(
          left,
          size.width - right - label.width,
        );
        label.paint(canvas, Offset(x, size.height - label.height));
      }
    }
  }

  @override
  bool shouldRepaint(covariant _SleepDurationPainter oldDelegate) {
    return oldDelegate.records != records;
  }
}

class _DailyGrades extends StatelessWidget {
  const _DailyGrades({required this.summary});

  final SleepSummary summary;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(22),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const SectionHeading(title: '综合等级分布', subtitle: '每日七项指标总分对应'),
            const SizedBox(height: 22),
            _GradeCountRow(
              grade: SleepGrade.a,
              count: summary.aGradeDays,
              total: summary.recordCount,
              range: '12–14 分',
            ),
            const SizedBox(height: 16),
            _GradeCountRow(
              grade: SleepGrade.b,
              count: summary.bGradeDays,
              total: summary.recordCount,
              range: '8–11 分',
            ),
            const SizedBox(height: 16),
            _GradeCountRow(
              grade: SleepGrade.c,
              count: summary.cGradeDays,
              total: summary.recordCount,
              range: '0–7 分',
            ),
            const SizedBox(height: 22),
            Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: AppColors.background,
                borderRadius: BorderRadius.circular(14),
              ),
              child: Text(
                '这是个人观察工具，不是临床验证的睡眠量表。即使总分尚可，长期严重困倦或睡眠困难也应单独重视。',
                style: Theme.of(context).textTheme.bodySmall
                    ?.copyWith(height: 1.5),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _GradeCountRow extends StatelessWidget {
  const _GradeCountRow({
    required this.grade,
    required this.count,
    required this.total,
    required this.range,
  });

  final SleepGrade grade;
  final int count;
  final int total;
  final String range;

  @override
  Widget build(BuildContext context) {
    final progress = total == 0 ? 0.0 : count / total;
    return Row(
      children: [
        GradeBadge(grade: grade, showLabel: false),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Text(
                    grade.description,
                    style: Theme.of(context).textTheme.titleSmall
                        ?.copyWith(fontWeight: FontWeight.w700),
                  ),
                  const Spacer(),
                  Text(
                    '$count 天',
                    style: Theme.of(context).textTheme.titleSmall,
                  ),
                ],
              ),
              const SizedBox(height: 7),
              ClipRRect(
                borderRadius: BorderRadius.circular(6),
                child: LinearProgressIndicator(
                  value: progress,
                  minHeight: 7,
                  backgroundColor: gradeSoftColor(grade),
                  color: gradeColor(grade),
                ),
              ),
              const SizedBox(height: 4),
              Text(range, style: Theme.of(context).textTheme.bodySmall),
            ],
          ),
        ),
      ],
    );
  }
}

class _MetricBreakdown extends StatelessWidget {
  const _MetricBreakdown({required this.records});

  final List<SleepRecord> records;

  @override
  Widget build(BuildContext context) {
    final total = records.length;
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(22),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const SectionHeading(
              title: '七项指标表现',
              subtitle: '每项在最近记录中出现 A / B / C 的比例',
            ),
            const SizedBox(height: 22),
            for (
              var metricIndex = 0;
              metricIndex < SleepMetric.values.length;
              metricIndex++
            ) ...[
              _MetricDistributionRow(
                metric: SleepMetric.values[metricIndex],
                records: records,
              ),
              if (metricIndex != SleepMetric.values.length - 1)
                const Divider(height: 28),
            ],
            const SizedBox(height: 8),
            Text(
              '共统计 $total 次记录。周末补觉也会受到安排影响，不宜单独判断睡眠不足。',
              style: Theme.of(context).textTheme.bodySmall,
            ),
          ],
        ),
      ),
    );
  }
}

class _MetricDistributionRow extends StatelessWidget {
  const _MetricDistributionRow({required this.metric, required this.records});

  final SleepMetric metric;
  final List<SleepRecord> records;

  @override
  Widget build(BuildContext context) {
    final total = records.length;
    final counts = {
      for (final grade in SleepGrade.values)
        grade: records.where((record) => record.grades[metric] == grade).length,
    };
    return LayoutBuilder(
      builder: (context, constraints) {
        final compact = constraints.maxWidth < 600;
        final bar = _DistributionBar(counts: counts, total: total);
        if (compact) {
          return Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      metric.title,
                      style: Theme.of(context).textTheme.titleSmall
                          ?.copyWith(fontWeight: FontWeight.w700),
                    ),
                  ),
                  Text(
                    'A ${percentage(counts[SleepGrade.a]! / total)}',
                    style: const TextStyle(
                      color: AppColors.mint,
                      fontWeight: FontWeight.w700,
                      fontSize: 12,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              bar,
            ],
          );
        }
        return Row(
          children: [
            SizedBox(
              width: 130,
              child: Text(
                metric.title,
                style: Theme.of(context).textTheme.titleSmall
                    ?.copyWith(fontWeight: FontWeight.w700),
              ),
            ),
            Expanded(child: bar),
            const SizedBox(width: 18),
            SizedBox(
              width: 58,
              child: Text(
                'A ${percentage(counts[SleepGrade.a]! / total)}',
                textAlign: TextAlign.right,
                style: const TextStyle(
                  color: AppColors.mint,
                  fontWeight: FontWeight.w700,
                  fontSize: 12,
                ),
              ),
            ),
          ],
        );
      },
    );
  }
}

class _DistributionBar extends StatelessWidget {
  const _DistributionBar({required this.counts, required this.total});

  final Map<SleepGrade, int> counts;
  final int total;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        ClipRRect(
          borderRadius: BorderRadius.circular(6),
          child: SizedBox(
            height: 10,
            child: Row(
              children: [
                for (final grade in SleepGrade.values)
                  if (counts[grade]! > 0)
                    Expanded(
                      flex: counts[grade]!,
                      child: Container(color: gradeColor(grade)),
                    ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 5),
        Row(
          children: [
            for (final grade in SleepGrade.values) ...[
              Text(
                '${grade.label} ${counts[grade]}',
                style: Theme.of(context).textTheme.bodySmall?.copyWith(
                  color: gradeColor(grade),
                  fontSize: 10,
                  fontWeight: FontWeight.w600,
                ),
              ),
              if (grade != SleepGrade.values.last) const SizedBox(width: 10),
            ],
          ],
        ),
      ],
    );
  }
}

class _Recommendation extends StatelessWidget {
  const _Recommendation({required this.summary});

  final SleepSummary summary;

  @override
  Widget build(BuildContext context) {
    final averageHours = summary.averageSleep.inMinutes / 60;
    final (title, message, icon, color) = switch (averageHours) {
      < 7 => (
        '优先增加睡眠机会',
        '近期平均睡眠低于建议初始目标。不要通过主动压缩睡眠测试极限，先尝试提前上床并保持相对固定的起床时间。',
        Icons.warning_amber_rounded,
        AppColors.coral,
      ),
      < 8 => (
        '继续向 8 小时靠近',
        '近期睡眠接近建议目标。继续观察增加睡眠后，白天困倦、注意力和情绪是否随之改善。',
        Icons.trending_up_rounded,
        AppColors.amber,
      ),
      <= 9 => (
        '睡眠时长处于建议区间',
        '近期平均处于 8–9 小时。仍需结合日间表现判断个人需求，持续疲惫时不要仅看时长。',
        Icons.check_circle_outline_rounded,
        AppColors.mint,
      ),
      _ => (
        '关注睡后恢复感',
        '近期平均超过 9 小时。若仍长期疲惫，应结合睡眠连续性和日间表现观察，并考虑其他健康因素。',
        Icons.health_and_safety_outlined,
        AppColors.primary,
      ),
    };
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(22),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              width: 46,
              height: 46,
              decoration: BoxDecoration(
                color: color.withValues(alpha: 0.12),
                borderRadius: BorderRadius.circular(14),
              ),
              child: Icon(icon, color: color),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title, style: Theme.of(context).textTheme.titleMedium),
                  const SizedBox(height: 5),
                  Text(message, style: Theme.of(context).textTheme.bodyMedium),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
