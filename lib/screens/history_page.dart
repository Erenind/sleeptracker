import 'package:flutter/material.dart';

import '../models/sleep_record.dart';
import '../theme/app_theme.dart';
import '../utils/formatters.dart';
import '../widgets/common.dart';

class HistoryPage extends StatelessWidget {
  const HistoryPage({
    required this.records,
    required this.loading,
    required this.error,
    required this.onRefresh,
    required this.onAdd,
    required this.onEdit,
    required this.onExport,
    required this.exporting,
    super.key,
  });

  final List<SleepRecord> records;
  final bool loading;
  final Object? error;
  final Future<void> Function() onRefresh;
  final VoidCallback onAdd;
  final ValueChanged<SleepRecord> onEdit;
  final VoidCallback onExport;
  final bool exporting;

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
    if (records.isEmpty) {
      return EmptyState(
        icon: Icons.calendar_month_rounded,
        title: '还没有睡眠记录',
        message: '记录昨晚的上床、手环睡眠时间和今天的七项状态，数据会安全保存在本地 SQLite 数据库。',
        action: FilledButton.icon(
          onPressed: onAdd,
          icon: const Icon(Icons.add_rounded),
          label: const Text('记录第一晚'),
        ),
      );
    }

    return RefreshIndicator(
      onRefresh: onRefresh,
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(22, 28, 22, 96),
        children: [
          PageContainer(
            maxWidth: 1000,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _HistoryHeader(
                  records: records,
                  onAdd: onAdd,
                  onExport: onExport,
                  exporting: exporting,
                ),
                const SizedBox(height: 24),
                for (var index = 0; index < records.length; index++) ...[
                  _HistoryTile(
                    record: records[index],
                    onTap: () => onEdit(records[index]),
                  ),
                  if (index != records.length - 1) const SizedBox(height: 12),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _HistoryHeader extends StatelessWidget {
  const _HistoryHeader({
    required this.records,
    required this.onAdd,
    required this.onExport,
    required this.exporting,
  });

  final List<SleepRecord> records;
  final VoidCallback onAdd;
  final VoidCallback onExport;
  final bool exporting;

  @override
  Widget build(BuildContext context) {
    final summary = SleepSummary.fromRecords(records);
    return Wrap(
      alignment: WrapAlignment.spaceBetween,
      crossAxisAlignment: WrapCrossAlignment.end,
      spacing: 24,
      runSpacing: 18,
      children: [
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('睡眠记录', style: Theme.of(context).textTheme.headlineLarge),
            const SizedBox(height: 6),
            Text(
              '共 ${records.length} 条 · 每条记录都可以点开编辑',
              style: Theme.of(context).textTheme.bodyMedium,
            ),
          ],
        ),
        Wrap(
          spacing: 12,
          runSpacing: 10,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            MetricPill(
              label: '近期平均',
              value: formatDuration(summary.averageSleep, compact: true),
              icon: Icons.bedtime_rounded,
            ),
            MetricPill(
              label: 'A 级天数',
              value: '${summary.aGradeDays} 天',
              icon: Icons.stars_rounded,
            ),
            OutlinedButton.icon(
              onPressed: exporting ? null : onExport,
              icon: exporting
                  ? const SizedBox.square(
                      dimension: 18,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Icon(Icons.file_download_outlined),
              label: Text(exporting ? '正在导出' : '导出 CSV'),
            ),
            FilledButton.icon(
              onPressed: onAdd,
              icon: const Icon(Icons.add_rounded),
              label: const Text('新增'),
            ),
          ],
        ),
      ],
    );
  }
}

class _HistoryTile extends StatelessWidget {
  const _HistoryTile({required this.record, required this.onTap});

  final SleepRecord record;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(24),
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: LayoutBuilder(
            builder: (context, constraints) {
              final dateBlock = _DateBlock(record: record);
              final mainInfo = _RecordInfo(record: record);
              if (constraints.maxWidth < 700) {
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        dateBlock,
                        const SizedBox(width: 16),
                        Expanded(child: mainInfo),
                        GradeBadge(grade: record.overallGrade),
                      ],
                    ),
                    if (record.notes.isNotEmpty) ...[
                      const SizedBox(height: 14),
                      Container(
                        width: double.infinity,
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: AppColors.background,
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Text(
                          record.notes,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: Theme.of(context).textTheme.bodySmall,
                        ),
                      ),
                    ],
                  ],
                );
              }
              return Row(
                children: [
                  dateBlock,
                  const SizedBox(width: 20),
                  Expanded(child: mainInfo),
                  if (record.notes.isNotEmpty)
                    SizedBox(
                      width: 220,
                      child: Text(
                        record.notes,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: Theme.of(context).textTheme.bodySmall,
                      ),
                    ),
                  const SizedBox(width: 22),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      GradeBadge(grade: record.overallGrade),
                      const SizedBox(height: 7),
                      Text(
                        '${record.totalScore} / 14 分',
                        style: Theme.of(context).textTheme.bodySmall,
                      ),
                    ],
                  ),
                  const SizedBox(width: 8),
                  const Icon(
                    Icons.chevron_right_rounded,
                    color: AppColors.muted,
                  ),
                ],
              );
            },
          ),
        ),
      ),
    );
  }
}

class _DateBlock extends StatelessWidget {
  const _DateBlock({required this.record});

  final SleepRecord record;

  @override
  Widget build(BuildContext context) {
    final date = record.recordDate;
    const weekdays = ['一', '二', '三', '四', '五', '六', '日'];
    return Container(
      width: 74,
      padding: const EdgeInsets.symmetric(vertical: 12),
      decoration: BoxDecoration(
        color: AppColors.primarySoft,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        children: [
          Text(
            '${date.month}月',
            style: Theme.of(context).textTheme.bodySmall?.copyWith(
              color: AppColors.primary,
              fontWeight: FontWeight.w600,
            ),
          ),
          Text(
            '${date.day}',
            style: Theme.of(context).textTheme.headlineMedium
                ?.copyWith(color: AppColors.primary, height: 1.1),
          ),
          Text(
            '周${weekdays[date.weekday - 1]}',
            style: Theme.of(context).textTheme.bodySmall
                ?.copyWith(color: AppColors.primary),
          ),
        ],
      ),
    );
  }
}

class _RecordInfo extends StatelessWidget {
  const _RecordInfo({required this.record});

  final SleepRecord record;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Text(
              formatDuration(record.sleepDuration),
              style: Theme.of(context).textTheme.titleLarge,
            ),
            const SizedBox(width: 10),
            if (record.naturalWake)
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: const Color(0xFFE3F1EC),
                  borderRadius: BorderRadius.circular(100),
                ),
                child: const Text(
                  '自然醒',
                  style: TextStyle(
                    color: AppColors.mint,
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
          ],
        ),
        const SizedBox(height: 6),
        Text(
          '${formatClock(record.sleepStart)} 入睡  ·  '
          '${formatClock(record.wakeTime)} 醒来  ·  '
          '上床 ${formatClock(record.bedtime)}',
          style: Theme.of(context).textTheme.bodyMedium,
        ),
      ],
    );
  }
}
