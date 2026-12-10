import 'package:flutter/material.dart';

import '../models/sleep_record.dart';
import '../theme/app_theme.dart';
import '../utils/formatters.dart';
import '../widgets/common.dart';

class DashboardPage extends StatelessWidget {
  const DashboardPage({
    required this.records,
    required this.loading,
    required this.error,
    required this.onRefresh,
    required this.onAddToday,
    required this.onEdit,
    required this.onExport,
    required this.exporting,
    required this.onShowHistory,
    super.key,
  });

  final List<SleepRecord> records;
  final bool loading;
  final Object? error;
  final Future<void> Function() onRefresh;
  final VoidCallback onAddToday;
  final ValueChanged<SleepRecord> onEdit;
  final VoidCallback onExport;
  final bool exporting;
  final VoidCallback onShowHistory;

  @override
  Widget build(BuildContext context) {
    if (loading && records.isEmpty) {
      return const Center(child: CircularProgressIndicator());
    }
    if (error != null && records.isEmpty) {
      return EmptyState(
        icon: Icons.error_outline_rounded,
        title: '读取记录失败',
        message: '$error',
        action: OutlinedButton(onPressed: onRefresh, child: const Text('重试')),
      );
    }

    final today = dateOnly(DateTime.now());
    SleepRecord? todayRecord;
    for (final record in records) {
      if (isSameDate(record.recordDate, today)) {
        todayRecord = record;
        break;
      }
    }
    final latest = todayRecord ?? (records.isEmpty ? null : records.first);
    final summary = SleepSummary.fromRecords(records);

    return RefreshIndicator(
      onRefresh: onRefresh,
      child: SingleChildScrollView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(22, 28, 22, 48),
        child: PageContainer(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _Header(
                onAddToday: onAddToday,
                onExport: onExport,
                hasRecords: records.isNotEmpty,
                exporting: exporting,
                hasToday: todayRecord != null,
              ),
              const SizedBox(height: 28),
              LayoutBuilder(
                builder: (context, constraints) {
                  final wide = constraints.maxWidth >= 860;
                  final primary = _PrimaryRecordCard(
                    record: latest,
                    isToday: todayRecord != null,
                    onAddToday: onAddToday,
                    onEdit: latest == null ? null : () => onEdit(latest),
                  );
                  final side = _CycleCard(
                    summary: summary,
                    totalRecords: records.length,
                    onShowHistory: onShowHistory,
                  );
                  if (!wide) {
                    return Column(
                      children: [primary, const SizedBox(height: 18), side],
                    );
                  }
                  return Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(flex: 3, child: primary),
                      const SizedBox(width: 18),
                      Expanded(flex: 2, child: side),
                    ],
                  );
                },
              ),
              const SizedBox(height: 18),
              _QuickStats(summary: summary),
              const SizedBox(height: 18),
              _ObservationGuide(record: latest),
            ],
          ),
        ),
      ),
    );
  }
}

class _Header extends StatelessWidget {
  const _Header({
    required this.onAddToday,
    required this.onExport,
    required this.hasRecords,
    required this.exporting,
    required this.hasToday,
  });

  final VoidCallback onAddToday;
  final VoidCallback onExport;
  final bool hasRecords;
  final bool exporting;
  final bool hasToday;

  @override
  Widget build(BuildContext context) {
    final now = DateTime.now();
    return Wrap(
      alignment: WrapAlignment.spaceBetween,
      crossAxisAlignment: WrapCrossAlignment.center,
      spacing: 20,
      runSpacing: 16,
      children: [
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              greetingFor(now),
              style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                color: AppColors.muted,
                fontWeight: FontWeight.w500,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              hasToday ? '今天的睡眠已记录' : '准备好记录昨晚了吗？',
              style: Theme.of(context).textTheme.headlineLarge,
            ),
            const SizedBox(height: 6),
            Text(
              formatFullDate(now),
              style: Theme.of(context).textTheme.bodyMedium,
            ),
          ],
        ),
        Wrap(
          spacing: 10,
          runSpacing: 10,
          children: [
            OutlinedButton.icon(
              onPressed: hasRecords && !exporting ? onExport : null,
              icon: exporting
                  ? const SizedBox.square(
                      dimension: 18,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Icon(Icons.file_download_outlined),
              label: Text(exporting ? '正在导出' : '导出 CSV'),
            ),
            FilledButton.icon(
              onPressed: onAddToday,
              icon: Icon(hasToday ? Icons.edit_rounded : Icons.add_rounded),
              label: Text(hasToday ? '编辑今日记录' : '记录今日睡眠'),
            ),
          ],
        ),
      ],
    );
  }
}

class _PrimaryRecordCard extends StatelessWidget {
  const _PrimaryRecordCard({
    required this.record,
    required this.isToday,
    required this.onAddToday,
    required this.onEdit,
  });

  final SleepRecord? record;
  final bool isToday;
  final VoidCallback onAddToday;
  final VoidCallback? onEdit;

  @override
  Widget build(BuildContext context) {
    final current = record;
    if (current == null) {
      return Container(
        padding: const EdgeInsets.all(28),
        decoration: BoxDecoration(
          color: AppColors.night,
          borderRadius: BorderRadius.circular(24),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Icon(
              Icons.nights_stay_rounded,
              color: AppColors.mint,
              size: 36,
            ),
            const SizedBox(height: 24),
            Text(
              '从第一晚开始',
              style: Theme.of(context).textTheme.headlineMedium
                  ?.copyWith(color: Colors.white),
            ),
            const SizedBox(height: 8),
            const Text(
              '记录手环睡眠时间与醒来后的状态。连续观察 14 天，更容易找到适合自己的睡眠时长。',
              style: TextStyle(color: Color(0xFFB7C9D0), height: 1.5),
            ),
            const SizedBox(height: 24),
            FilledButton.icon(
              onPressed: onAddToday,
              style: FilledButton.styleFrom(
                backgroundColor: AppColors.mint,
                foregroundColor: Colors.white,
              ),
              icon: const Icon(Icons.add_rounded),
              label: const Text('添加睡眠记录'),
            ),
          ],
        ),
      );
    }

    return Material(
      color: AppColors.night,
      borderRadius: BorderRadius.circular(24),
      child: InkWell(
        onTap: onEdit,
        borderRadius: BorderRadius.circular(24),
        child: Padding(
          padding: const EdgeInsets.all(28),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      isToday ? '昨夜睡眠' : '最近一次睡眠',
                      style: const TextStyle(
                        color: Color(0xFFB7C9D0),
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                  GradeBadge(grade: current.overallGrade),
                ],
              ),
              const SizedBox(height: 14),
              Row(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Text(
                    formatDuration(current.sleepDuration),
                    style: Theme.of(context).textTheme.displaySmall?.copyWith(
                      color: Colors.white,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(width: 18),
                  Padding(
                    padding: const EdgeInsets.only(bottom: 8),
                    child: Text(
                      '${current.totalScore} / 14 分',
                      style: const TextStyle(
                        color: Color(0xFFB7C9D0),
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 6),
              Text(
                '${formatDate(current.recordDate)} · '
                '${formatClock(current.wakeTime)} 醒来'
                '${current.naturalWake ? ' · 自然醒' : ''}',
                style: const TextStyle(color: Color(0xFFB7C9D0)),
              ),
              const SizedBox(height: 24),
              Wrap(
                spacing: 10,
                runSpacing: 10,
                children: [
                  _TimeChip(label: '上床', value: formatClock(current.bedtime)),
                  _TimeChip(
                    label: '放下手机',
                    value: formatClock(current.phoneDownTime),
                  ),
                  _TimeChip(
                    label: '手环入睡',
                    value: formatClock(current.sleepStart),
                  ),
                  _TimeChip(label: '醒来', value: formatClock(current.wakeTime)),
                ],
              ),
              if (current.notes.isNotEmpty) ...[
                const SizedBox(height: 18),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: const Color(0xFF243F4C),
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: Text(
                    current.notes,
                    maxLines: 3,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      color: Color(0xFFD8E2E6),
                      height: 1.45,
                    ),
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class _TimeChip extends StatelessWidget {
  const _TimeChip({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 10),
      decoration: BoxDecoration(
        color: const Color(0xFF294755),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            label,
            style: const TextStyle(color: Color(0xFF9BB0B9), fontSize: 12),
          ),
          const SizedBox(width: 8),
          Text(
            value,
            style: const TextStyle(
              color: Colors.white,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }
}

class _CycleCard extends StatelessWidget {
  const _CycleCard({
    required this.summary,
    required this.totalRecords,
    required this.onShowHistory,
  });

  final SleepSummary summary;
  final int totalRecords;
  final VoidCallback onShowHistory;

  @override
  Widget build(BuildContext context) {
    final progress = summary.recordCount / 14;
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  width: 42,
                  height: 42,
                  decoration: BoxDecoration(
                    color: AppColors.primarySoft,
                    borderRadius: BorderRadius.circular(13),
                  ),
                  child: const Icon(
                    Icons.timeline_rounded,
                    color: AppColors.primary,
                  ),
                ),
                const Spacer(),
                Text(
                  '${summary.recordCount}/14',
                  style: Theme.of(context).textTheme.titleLarge,
                ),
              ],
            ),
            const SizedBox(height: 18),
            Text('14 天观察周期', style: Theme.of(context).textTheme.titleLarge),
            const SizedBox(height: 6),
            Text(
              summary.recordCount >= 14
                  ? '本期记录已完成，可以查看综合分析。'
                  : '再记录 ${14 - summary.recordCount} 天形成完整观察周期。',
              style: Theme.of(context).textTheme.bodyMedium,
            ),
            const SizedBox(height: 18),
            ClipRRect(
              borderRadius: BorderRadius.circular(8),
              child: LinearProgressIndicator(
                value: progress.clamp(0, 1),
                minHeight: 10,
                backgroundColor: AppColors.background,
                color: AppColors.mint,
              ),
            ),
            const SizedBox(height: 20),
            Row(
              children: [
                _MiniStat(
                  value: formatDuration(summary.averageSleep, compact: true),
                  label: '近期平均',
                ),
                const SizedBox(width: 24),
                _MiniStat(
                  value: percentage(summary.naturalWakeRate),
                  label: '自然醒',
                ),
              ],
            ),
            const SizedBox(height: 22),
            OutlinedButton.icon(
              onPressed: onShowHistory,
              icon: const Icon(Icons.history_rounded),
              label: Text(
                totalRecords == 0 ? '暂未记录' : '查看全部 $totalRecords 条记录',
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _MiniStat extends StatelessWidget {
  const _MiniStat({required this.value, required this.label});

  final String value;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          value,
          style: Theme.of(context).textTheme.titleLarge
              ?.copyWith(color: AppColors.primary),
        ),
        const SizedBox(height: 2),
        Text(label, style: Theme.of(context).textTheme.bodySmall),
      ],
    );
  }
}

class _QuickStats extends StatelessWidget {
  const _QuickStats({required this.summary});

  final SleepSummary summary;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final columns = constraints.maxWidth >= 780 ? 3 : 1;
        final stats = [
          (
            icon: Icons.bedtime_rounded,
            title: '平均睡眠',
            value: formatDuration(summary.averageSleep),
            note: '近期最多 14 次记录',
          ),
          (
            icon: Icons.stars_rounded,
            title: '综合评分',
            value: summary.recordCount == 0
                ? '—'
                : '${summary.averageScore.toStringAsFixed(1)} / 14',
            note: 'A=2 · B=1 · C=0',
          ),
          (
            icon: Icons.check_circle_rounded,
            title: '指标 A 级率',
            value: percentage(summary.aRate),
            note: '七项指标中出现 A 的比例',
          ),
        ];
        if (columns == 1) {
          return Column(
            children: [
              for (var index = 0; index < stats.length; index++) ...[
                _StatCard(stat: stats[index]),
                if (index != stats.length - 1) const SizedBox(height: 12),
              ],
            ],
          );
        }
        return Row(
          children: [
            for (var index = 0; index < stats.length; index++) ...[
              Expanded(child: _StatCard(stat: stats[index])),
              if (index != stats.length - 1) const SizedBox(width: 14),
            ],
          ],
        );
      },
    );
  }
}

class _StatCard extends StatelessWidget {
  const _StatCard({required this.stat});

  final ({IconData icon, String title, String value, String note}) stat;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Row(
          children: [
            Container(
              width: 46,
              height: 46,
              decoration: BoxDecoration(
                color: AppColors.primarySoft,
                borderRadius: BorderRadius.circular(14),
              ),
              child: Icon(stat.icon, color: AppColors.primary),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    stat.title,
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                  const SizedBox(height: 2),
                  Text(
                    stat.value,
                    style: Theme.of(context).textTheme.titleLarge,
                  ),
                  const SizedBox(height: 2),
                  Text(stat.note, style: Theme.of(context).textTheme.bodySmall),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ObservationGuide extends StatelessWidget {
  const _ObservationGuide({required this.record});

  final SleepRecord? record;

  @override
  Widget build(BuildContext context) {
    final metric = _weakestMetric(record);
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(22),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              width: 44,
              height: 44,
              decoration: BoxDecoration(
                color: const Color(0xFFFAEFD9),
                borderRadius: BorderRadius.circular(13),
              ),
              child: const Icon(
                Icons.lightbulb_outline_rounded,
                color: AppColors.amber,
              ),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    record == null ? '连续记录的价值' : '今日观察',
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                  const SizedBox(height: 5),
                  Text(
                    record == null
                        ? '单晚数据只能作为参考。保持起床时间相对固定，连续记录至少 14 天后再比较睡眠时长与白天状态。'
                        : '${metric.metric.title}当前为 ${metric.grade.label} 级。今天可以留意这项指标是否与睡眠时长、咖啡因或压力有关。',
                    style: Theme.of(context).textTheme.bodyMedium,
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  static ({SleepMetric metric, SleepGrade grade}) _weakestMetric(
    SleepRecord? record,
  ) {
    if (record == null) {
      return (metric: SleepMetric.continuity, grade: SleepGrade.b);
    }
    final entries = record.grades.entries.toList()
      ..sort((a, b) => a.value.score.compareTo(b.value.score));
    return (metric: entries.first.key, grade: entries.first.value);
  }
}
