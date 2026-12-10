import 'package:flutter/material.dart';

import '../data/sleep_repository.dart';
import '../models/sleep_record.dart';
import '../theme/app_theme.dart';
import '../utils/formatters.dart';
import '../widgets/common.dart';

class RecordFormPage extends StatefulWidget {
  const RecordFormPage({
    required this.repository,
    this.record,
    this.initialDate,
    super.key,
  });

  final SleepRepository repository;
  final SleepRecord? record;
  final DateTime? initialDate;

  @override
  State<RecordFormPage> createState() => _RecordFormPageState();
}

class _RecordFormPageState extends State<RecordFormPage> {
  late DateTime _recordDate;
  late TimeOfDay _bedtime;
  late TimeOfDay _phoneDownTime;
  late TimeOfDay _sleepStart;
  late TimeOfDay _wakeTime;
  late bool _naturalWake;
  late Map<SleepMetric, SleepGrade> _grades;
  late final TextEditingController _notesController;
  bool _saving = false;

  SleepRecord? get _record => widget.record;
  bool get _editing => _record != null;

  @override
  void initState() {
    super.initState();
    final record = _record;
    _recordDate = dateOnly(
      record?.recordDate ?? widget.initialDate ?? DateTime.now(),
    );
    _bedtime = record == null
        ? const TimeOfDay(hour: 23, minute: 0)
        : TimeOfDay.fromDateTime(record.bedtime);
    _phoneDownTime = record == null
        ? const TimeOfDay(hour: 23, minute: 20)
        : TimeOfDay.fromDateTime(record.phoneDownTime);
    _sleepStart = record == null
        ? const TimeOfDay(hour: 23, minute: 40)
        : TimeOfDay.fromDateTime(record.sleepStart);
    _wakeTime = record == null
        ? const TimeOfDay(hour: 7, minute: 0)
        : TimeOfDay.fromDateTime(record.wakeTime);
    _naturalWake = record?.naturalWake ?? true;
    _grades =
        record?.grades ??
        {for (final metric in SleepMetric.values) metric: SleepGrade.b};
    _notesController = TextEditingController(text: record?.notes ?? '');
  }

  @override
  void dispose() {
    _notesController.dispose();
    super.dispose();
  }

  DateTime get _wakeDateTime => DateTime(
    _recordDate.year,
    _recordDate.month,
    _recordDate.day,
    _wakeTime.hour,
    _wakeTime.minute,
  );

  DateTime _nightTime(TimeOfDay time) {
    final wake = _wakeDateTime;
    final candidate = DateTime(
      _recordDate.year,
      _recordDate.month,
      _recordDate.day,
      time.hour,
      time.minute,
    );
    return candidate.isAfter(wake)
        ? candidate.subtract(const Duration(days: 1))
        : candidate;
  }

  Duration get _sleepDuration =>
      _wakeDateTime.difference(_nightTime(_sleepStart));

  int get _totalScore =>
      _grades.values.fold(0, (total, grade) => total + grade.score);

  SleepGrade get _overallGrade {
    if (_totalScore >= 12) return SleepGrade.a;
    if (_totalScore >= 8) return SleepGrade.b;
    return SleepGrade.c;
  }

  String get _dateLabel {
    final relative = dateOnly(DateTime.now()).difference(_recordDate).inDays;
    if (relative == 0) return '今天';
    if (relative == 1) return '昨天';
    return formatDate(_recordDate);
  }

  Future<void> _pickDate() async {
    final selected = await showDatePicker(
      context: context,
      initialDate: _recordDate,
      firstDate: DateTime(2020),
      lastDate: DateTime.now().add(const Duration(days: 365)),
      helpText: '选择起床日期',
    );
    if (selected != null && mounted) {
      setState(() => _recordDate = selected);
    }
  }

  Future<void> _pickTime(
    TimeOfDay current,
    ValueChanged<TimeOfDay> onSelected,
  ) async {
    final selected = await showTimePicker(
      context: context,
      initialTime: current,
      helpText: '选择时间',
    );
    if (selected != null && mounted) {
      setState(() => onSelected(selected));
    }
  }

  Future<void> _save() async {
    final bedtime = _nightTime(_bedtime);
    final phoneDown = _nightTime(_phoneDownTime);
    final sleepStart = _nightTime(_sleepStart);
    final wakeTime = _wakeDateTime;

    if (bedtime.isAfter(phoneDown)) {
      _showMessage('上床时间应早于或等于放下手机的时间');
      return;
    }
    if (phoneDown.isAfter(sleepStart)) {
      _showMessage('放下手机的时间应早于或等于正式入睡时间');
      return;
    }
    if (!sleepStart.isBefore(wakeTime)) {
      _showMessage('正式入睡时间应早于醒来时间');
      return;
    }

    setState(() => _saving = true);
    final now = DateTime.now();
    final record = SleepRecord(
      id: _record?.id,
      recordDate: _recordDate,
      bedtime: bedtime,
      phoneDownTime: phoneDown,
      sleepStart: sleepStart,
      wakeTime: wakeTime,
      naturalWake: _naturalWake,
      morningState: _grades[SleepMetric.morningState]!,
      daytimeSleepiness: _grades[SleepMetric.daytimeSleepiness]!,
      focus: _grades[SleepMetric.focus]!,
      mood: _grades[SleepMetric.mood]!,
      napNeed: _grades[SleepMetric.napNeed]!,
      continuity: _grades[SleepMetric.continuity]!,
      weekendRecovery: _grades[SleepMetric.weekendRecovery]!,
      notes: _notesController.text,
      createdAt: _record?.createdAt ?? now,
      updatedAt: now,
    );

    try {
      await widget.repository.save(record);
      if (!mounted) return;
      Navigator.of(context).pop(true);
    } catch (error) {
      if (!mounted) return;
      setState(() => _saving = false);
      _showMessage('保存失败：$error');
    }
  }

  Future<void> _delete() async {
    final record = _record;
    if (record?.id == null) return;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('删除这条记录？'),
        content: Text('${formatFullDate(record!.recordDate)} 的睡眠记录将被永久删除。'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('取消'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: Theme.of(context).colorScheme.error,
            ),
            onPressed: () => Navigator.of(context).pop(true),
            child: const Text('删除'),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;

    try {
      await widget.repository.delete(record!.id!);
      if (mounted) Navigator.of(context).pop(true);
    } catch (error) {
      if (mounted) _showMessage('删除失败：$error');
    }
  }

  void _showMessage(String message) {
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(message)));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(_editing ? '编辑睡眠记录' : '记录睡眠'),
        centerTitle: false,
        backgroundColor: AppColors.background,
        scrolledUnderElevation: 0,
        actions: [
          if (_editing)
            IconButton(
              tooltip: '删除记录',
              onPressed: _saving ? null : _delete,
              icon: const Icon(Icons.delete_outline_rounded),
            ),
          const SizedBox(width: 8),
        ],
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 40),
          child: PageContainer(
            maxWidth: 920,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                _buildOverview(),
                const SizedBox(height: 20),
                _buildTimeSection(),
                const SizedBox(height: 20),
                _buildNaturalWake(),
                const SizedBox(height: 20),
                _buildMetrics(),
                const SizedBox(height: 20),
                _buildNotes(),
                const SizedBox(height: 24),
                FilledButton.icon(
                  onPressed: _saving ? null : _save,
                  icon: _saving
                      ? const SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : const Icon(Icons.check_rounded),
                  label: Text(_saving ? '正在保存…' : '保存记录'),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildOverview() {
    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: AppColors.night,
        borderRadius: BorderRadius.circular(24),
      ),
      child: Wrap(
        spacing: 28,
        runSpacing: 18,
        crossAxisAlignment: WrapCrossAlignment.center,
        children: [
          SizedBox(
            width: 220,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '睡眠摘要',
                  style: Theme.of(context).textTheme.labelLarge
                      ?.copyWith(color: const Color(0xFFB7C9D0)),
                ),
                const SizedBox(height: 8),
                Text(
                  formatDuration(_sleepDuration),
                  style: Theme.of(context).textTheme.headlineLarge?.copyWith(
                    color: Colors.white,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 5),
                Text(
                  '$_dateLabel · 手环正式睡眠时长',
                  style: const TextStyle(color: Color(0xFFB7C9D0)),
                ),
              ],
            ),
          ),
          InkWell(
            onTap: _pickDate,
            borderRadius: BorderRadius.circular(16),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              decoration: BoxDecoration(
                color: const Color(0xFF294755),
                borderRadius: BorderRadius.circular(16),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(
                    Icons.calendar_today_rounded,
                    size: 18,
                    color: Colors.white,
                  ),
                  const SizedBox(width: 10),
                  Text(
                    formatFullDate(_recordDate),
                    style: const TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(width: 8),
                  const Icon(
                    Icons.expand_more_rounded,
                    size: 18,
                    color: Color(0xFFB7C9D0),
                  ),
                ],
              ),
            ),
          ),
          _ScoreSummary(score: _totalScore, grade: _overallGrade),
        ],
      ),
    );
  }

  Widget _buildTimeSection() {
    return _FormCard(
      title: '睡眠时间',
      subtitle: '日期以醒来那天为准；跨午夜时间会自动归到前一晚。',
      child: LayoutBuilder(
        builder: (context, constraints) {
          final twoColumns = constraints.maxWidth >= 620;
          final fields = [
            _TimeTile(
              icon: Icons.bedtime_outlined,
              label: '上床时间',
              value: _bedtime,
              onTap: () => _pickTime(_bedtime, (value) => _bedtime = value),
            ),
            _TimeTile(
              icon: Icons.phone_android_rounded,
              label: '放下手机',
              value: _phoneDownTime,
              onTap: () =>
                  _pickTime(_phoneDownTime, (value) => _phoneDownTime = value),
            ),
            _TimeTile(
              icon: Icons.nightlight_round,
              label: '手环入睡',
              value: _sleepStart,
              onTap: () =>
                  _pickTime(_sleepStart, (value) => _sleepStart = value),
            ),
            _TimeTile(
              icon: Icons.wb_sunny_outlined,
              label: '手环醒来',
              value: _wakeTime,
              onTap: () => _pickTime(_wakeTime, (value) => _wakeTime = value),
            ),
          ];
          if (!twoColumns) {
            return Column(
              children: [
                for (var i = 0; i < fields.length; i++) ...[
                  fields[i],
                  if (i != fields.length - 1) const SizedBox(height: 10),
                ],
              ],
            );
          }
          return Column(
            children: [
              Row(
                children: [
                  Expanded(child: fields[0]),
                  const SizedBox(width: 12),
                  Expanded(child: fields[1]),
                ],
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(child: fields[2]),
                  const SizedBox(width: 12),
                  Expanded(child: fields[3]),
                ],
              ),
            ],
          );
        },
      ),
    );
  }

  Widget _buildNaturalWake() {
    return Card(
      child: SwitchListTile(
        value: _naturalWake,
        onChanged: (value) => setState(() => _naturalWake = value),
        contentPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 6),
        secondary: Container(
          width: 44,
          height: 44,
          decoration: const BoxDecoration(
            color: Color(0xFFE3F1EC),
            shape: BoxShape.circle,
          ),
          child: const Icon(Icons.wb_twilight_rounded, color: AppColors.mint),
        ),
        title: const Text(
          '自然醒来',
          style: TextStyle(fontWeight: FontWeight.w700),
        ),
        subtitle: const Text('没有依靠闹钟醒来时开启'),
      ),
    );
  }

  Widget _buildMetrics() {
    return _FormCard(
      title: '睡眠后当天指标',
      subtitle: '根据当天的主观感受选择等级，七项指标将自动计分。',
      child: Column(
        children: [
          for (var index = 0; index < SleepMetric.values.length; index++) ...[
            _MetricRow(
              metric: SleepMetric.values[index],
              grade: _grades[SleepMetric.values[index]]!,
              onChanged: (grade) =>
                  setState(() => _grades[SleepMetric.values[index]] = grade),
            ),
            if (index != SleepMetric.values.length - 1)
              const Divider(height: 28),
          ],
        ],
      ),
    );
  }

  Widget _buildNotes() {
    return _FormCard(
      title: '补充说明',
      subtitle: '记录咖啡因、运动、压力或身体不适等可能影响睡眠的因素。',
      child: TextField(
        controller: _notesController,
        minLines: 4,
        maxLines: 8,
        textCapitalization: TextCapitalization.sentences,
        decoration: const InputDecoration(hintText: '例如：下午喝了咖啡，晚上运动 30 分钟……'),
      ),
    );
  }
}

class _FormCard extends StatelessWidget {
  const _FormCard({
    required this.title,
    required this.subtitle,
    required this.child,
  });

  final String title;
  final String subtitle;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(22),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            SectionHeading(title: title, subtitle: subtitle),
            const SizedBox(height: 20),
            child,
          ],
        ),
      ),
    );
  }
}

class _TimeTile extends StatelessWidget {
  const _TimeTile({
    required this.icon,
    required this.label,
    required this.value,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final TimeOfDay value;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppColors.background,
      borderRadius: BorderRadius.circular(16),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Row(
            children: [
              Icon(icon, color: AppColors.primary, size: 22),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      label,
                      style: Theme.of(context).textTheme.bodySmall
                          ?.copyWith(color: AppColors.muted),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      value.format(context),
                      style: Theme.of(context).textTheme.titleMedium,
                    ),
                  ],
                ),
              ),
              const Icon(
                Icons.schedule_rounded,
                size: 18,
                color: AppColors.muted,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _MetricRow extends StatelessWidget {
  const _MetricRow({
    required this.metric,
    required this.grade,
    required this.onChanged,
  });

  final SleepMetric metric;
  final SleepGrade grade;
  final ValueChanged<SleepGrade> onChanged;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    metric.title,
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                  const SizedBox(height: 2),
                  Text(
                    metric.hint,
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                ],
              ),
            ),
            Tooltip(
              message: metric.explanation,
              triggerMode: TooltipTriggerMode.tap,
              child: const Icon(
                Icons.info_outline_rounded,
                color: AppColors.muted,
                size: 20,
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        Row(
          children: [
            for (final option in SleepGrade.values) ...[
              Expanded(
                child: _GradeChoice(
                  grade: option,
                  selected: grade == option,
                  onTap: () => onChanged(option),
                ),
              ),
              if (option != SleepGrade.values.last) const SizedBox(width: 8),
            ],
          ],
        ),
      ],
    );
  }
}

class _GradeChoice extends StatelessWidget {
  const _GradeChoice({
    required this.grade,
    required this.selected,
    required this.onTap,
  });

  final SleepGrade grade;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final color = gradeColor(grade);
    return Material(
      color: selected ? gradeSoftColor(grade) : AppColors.background,
      borderRadius: BorderRadius.circular(12),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(12),
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 11),
          decoration: BoxDecoration(
            border: Border.all(
              color: selected ? color : Colors.transparent,
              width: 1.5,
            ),
            borderRadius: BorderRadius.circular(12),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Text(
                grade.label,
                style: TextStyle(
                  color: selected ? color : AppColors.muted,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(width: 5),
              Text(
                grade.description,
                style: TextStyle(
                  color: selected ? color : AppColors.muted,
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ScoreSummary extends StatelessWidget {
  const _ScoreSummary({required this.score, required this.grade});

  final int score;
  final SleepGrade grade;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 13),
      decoration: BoxDecoration(
        color: const Color(0xFF294755),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            '$score',
            style: const TextStyle(
              color: Colors.white,
              fontSize: 28,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(width: 3),
          const Text('/ 14', style: TextStyle(color: Color(0xFFB7C9D0))),
          const SizedBox(width: 14),
          GradeBadge(grade: grade),
        ],
      ),
    );
  }
}
