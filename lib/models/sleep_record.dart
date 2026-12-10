enum SleepGrade { a, b, c }

extension SleepGradeInfo on SleepGrade {
  String get label => switch (this) {
    SleepGrade.a => 'A',
    SleepGrade.b => 'B',
    SleepGrade.c => 'C',
  };

  int get score => switch (this) {
    SleepGrade.a => 2,
    SleepGrade.b => 1,
    SleepGrade.c => 0,
  };

  String get description => switch (this) {
    SleepGrade.a => '良好',
    SleepGrade.b => '一般',
    SleepGrade.c => '较差',
  };

  static SleepGrade fromStorage(String value) {
    return SleepGrade.values.firstWhere(
      (grade) => grade.name == value,
      orElse: () => SleepGrade.b,
    );
  }
}

enum SleepMetric {
  morningState,
  daytimeSleepiness,
  focus,
  mood,
  napNeed,
  continuity,
  weekendRecovery,
}

extension SleepMetricInfo on SleepMetric {
  String get title => switch (this) {
    SleepMetric.morningState => '起床状态',
    SleepMetric.daytimeSleepiness => '白天困倦',
    SleepMetric.focus => '注意力',
    SleepMetric.mood => '情绪',
    SleepMetric.napNeed => '午睡需求',
    SleepMetric.continuity => '睡眠连续性',
    SleepMetric.weekendRecovery => '周末补觉',
  };

  String get hint => switch (this) {
    SleepMetric.morningState => '起床后的精神状态',
    SleepMetric.daytimeSleepiness => '白天是否容易犯困',
    SleepMetric.focus => '专注力与学习效率',
    SleepMetric.mood => '情绪是否平稳',
    SleepMetric.napNeed => '白天恢复精力是否需要午睡',
    SleepMetric.continuity => '入睡和夜醒情况',
    SleepMetric.weekendRecovery => '周末比工作日多睡的程度',
  };

  String get explanation => switch (this) {
    SleepMetric.morningState => 'A 自然醒且精神良好；B 稍困但活动后恢复；C 起床困难、长时间疲惫',
    SleepMetric.daytimeSleepiness => 'A 基本不困；B 偶尔困倦但不影响活动；C 经常犯困或需要休息',
    SleepMetric.focus => 'A 注意力稳定；B 偶尔走神；C 经常走神、难以集中',
    SleepMetric.mood => 'A 情绪稳定；B 偶尔烦躁；C 明显易怒、低落或难以调节',
    SleepMetric.napNeed => 'A 不需要或短休即可；B 经常需要午睡；C 午睡后仍明显疲惫',
    SleepMetric.continuity => 'A 基本不醒；B 偶尔夜醒或入睡偏长；C 经常夜醒、明显影响休息',
    SleepMetric.weekendRecovery => 'A 与工作日相近；B 多睡约 1 小时；C 经常多睡 2 小时以上且仍疲惫',
  };
}

class SleepRecord {
  const SleepRecord({
    this.id,
    required this.recordDate,
    required this.bedtime,
    required this.phoneDownTime,
    required this.sleepStart,
    required this.wakeTime,
    required this.naturalWake,
    required this.morningState,
    required this.daytimeSleepiness,
    required this.focus,
    required this.mood,
    required this.napNeed,
    required this.continuity,
    required this.weekendRecovery,
    required this.notes,
    this.createdAt,
    this.updatedAt,
  });

  final int? id;
  final DateTime recordDate;
  final DateTime bedtime;
  final DateTime phoneDownTime;
  final DateTime sleepStart;
  final DateTime wakeTime;
  final bool naturalWake;
  final SleepGrade morningState;
  final SleepGrade daytimeSleepiness;
  final SleepGrade focus;
  final SleepGrade mood;
  final SleepGrade napNeed;
  final SleepGrade continuity;
  final SleepGrade weekendRecovery;
  final String notes;
  final DateTime? createdAt;
  final DateTime? updatedAt;

  Map<SleepMetric, SleepGrade> get grades => {
    SleepMetric.morningState: morningState,
    SleepMetric.daytimeSleepiness: daytimeSleepiness,
    SleepMetric.focus: focus,
    SleepMetric.mood: mood,
    SleepMetric.napNeed: napNeed,
    SleepMetric.continuity: continuity,
    SleepMetric.weekendRecovery: weekendRecovery,
  };

  int get totalScore =>
      grades.values.fold(0, (total, grade) => total + grade.score);

  SleepGrade get overallGrade {
    if (totalScore >= 12) return SleepGrade.a;
    if (totalScore >= 8) return SleepGrade.b;
    return SleepGrade.c;
  }

  Duration get sleepDuration => wakeTime.difference(sleepStart);

  Duration get timeInBed => wakeTime.difference(bedtime);

  Duration get phoneFreeWindDown => sleepStart.difference(phoneDownTime);

  int get gradeACount =>
      grades.values.where((grade) => grade == SleepGrade.a).length;

  Map<String, Object?> toDatabase() {
    return {
      if (id != null) 'id': id,
      'record_date': _dateOnly(recordDate),
      'bedtime': bedtime.toIso8601String(),
      'phone_down_time': phoneDownTime.toIso8601String(),
      'sleep_start': sleepStart.toIso8601String(),
      'wake_time': wakeTime.toIso8601String(),
      'natural_wake': naturalWake ? 1 : 0,
      'morning_state': morningState.name,
      'daytime_sleepiness': daytimeSleepiness.name,
      'focus': focus.name,
      'mood': mood.name,
      'nap_need': napNeed.name,
      'continuity': continuity.name,
      'weekend_recovery': weekendRecovery.name,
      'notes': notes.trim(),
      'created_at': (createdAt ?? DateTime.now().toUtc()).toIso8601String(),
      'updated_at': DateTime.now().toUtc().toIso8601String(),
    };
  }

  factory SleepRecord.fromDatabase(Map<String, Object?> row) {
    return SleepRecord(
      id: row['id'] as int?,
      recordDate: DateTime.parse(row['record_date'] as String),
      bedtime: DateTime.parse(row['bedtime'] as String),
      phoneDownTime: DateTime.parse(row['phone_down_time'] as String),
      sleepStart: DateTime.parse(row['sleep_start'] as String),
      wakeTime: DateTime.parse(row['wake_time'] as String),
      naturalWake: (row['natural_wake'] as int) == 1,
      morningState: SleepGradeInfo.fromStorage(row['morning_state'] as String),
      daytimeSleepiness: SleepGradeInfo.fromStorage(
        row['daytime_sleepiness'] as String,
      ),
      focus: SleepGradeInfo.fromStorage(row['focus'] as String),
      mood: SleepGradeInfo.fromStorage(row['mood'] as String),
      napNeed: SleepGradeInfo.fromStorage(row['nap_need'] as String),
      continuity: SleepGradeInfo.fromStorage(row['continuity'] as String),
      weekendRecovery: SleepGradeInfo.fromStorage(
        row['weekend_recovery'] as String,
      ),
      notes: (row['notes'] as String?) ?? '',
      createdAt: _tryParseDate(row['created_at']),
      updatedAt: _tryParseDate(row['updated_at']),
    );
  }

  static DateTime? _tryParseDate(Object? value) {
    if (value is! String || value.isEmpty) return null;
    return DateTime.tryParse(value);
  }

  static String _dateOnly(DateTime date) {
    final local = date.toLocal();
    return '${local.year.toString().padLeft(4, '0')}-'
        '${local.month.toString().padLeft(2, '0')}-'
        '${local.day.toString().padLeft(2, '0')}';
  }
}

class SleepSummary {
  const SleepSummary({
    required this.recordCount,
    required this.averageSleep,
    required this.averageScore,
    required this.naturalWakeRate,
    required this.aRate,
    required this.aGradeDays,
    required this.bGradeDays,
    required this.cGradeDays,
  });

  final int recordCount;
  final Duration averageSleep;
  final double averageScore;
  final double naturalWakeRate;
  final double aRate;
  final int aGradeDays;
  final int bGradeDays;
  final int cGradeDays;

  factory SleepSummary.fromRecords(List<SleepRecord> source) {
    final records = source.take(14).toList(growable: false);
    if (records.isEmpty) {
      return const SleepSummary(
        recordCount: 0,
        averageSleep: Duration.zero,
        averageScore: 0,
        naturalWakeRate: 0,
        aRate: 0,
        aGradeDays: 0,
        bGradeDays: 0,
        cGradeDays: 0,
      );
    }

    final totalSleepMinutes = records.fold<int>(
      0,
      (total, record) => total + record.sleepDuration.inMinutes,
    );
    final totalScore = records.fold<int>(
      0,
      (total, record) => total + record.totalScore,
    );
    final naturalWakeCount = records
        .where((record) => record.naturalWake)
        .length;
    final aCount = records.fold<int>(
      0,
      (total, record) => total + record.gradeACount,
    );

    return SleepSummary(
      recordCount: records.length,
      averageSleep: Duration(minutes: totalSleepMinutes ~/ records.length),
      averageScore: totalScore / records.length,
      naturalWakeRate: naturalWakeCount / records.length,
      aRate: aCount / (records.length * SleepMetric.values.length),
      aGradeDays: records
          .where((record) => record.overallGrade == SleepGrade.a)
          .length,
      bGradeDays: records
          .where((record) => record.overallGrade == SleepGrade.b)
          .length,
      cGradeDays: records
          .where((record) => record.overallGrade == SleepGrade.c)
          .length,
    );
  }
}
