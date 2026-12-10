import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:sleeptracker/data/sleep_csv_exporter.dart';
import 'package:sleeptracker/models/sleep_record.dart';

void main() {
  test('exports a UTF-8 CSV in chronological order', () {
    final csv = SleepCsvExporter.encode([
      _record(DateTime(2026, 12, 10), notes: '第二天'),
      _record(DateTime(2026, 12, 9), notes: '第一天'),
    ]);

    expect(csv.startsWith('\uFEFF记录日期,上床时间'), isTrue);
    expect(csv.indexOf('第一天'), lessThan(csv.indexOf('第二天')));
    expect(csv, contains('2026-12-10,2026-12-09 22:30'));
    expect(csv, contains(',465,540,45,'));
  });

  test('escapes commas, quotes and newlines in notes', () {
    final csv = SleepCsvExporter.encode([
      _record(DateTime(2026, 12, 10), notes: '状态好，"很放松"\n准备睡觉'),
    ]);

    expect(csv, contains('"状态好，""很放松""\n准备睡觉"'));
  });

  test('writes a CSV file without overwriting an existing export', () async {
    final directory = await Directory.systemTemp.createTemp(
      'sleeptracker-csv-',
    );
    addTearDown(() => directory.delete(recursive: true));
    final exportTime = DateTime(2026, 12, 10, 22, 5);
    final record = _record(DateTime(2026, 12, 10), notes: '导出测试');

    final first = await SleepCsvExporter.save(
      [record],
      exportTime: exportTime,
      destinationDirectory: directory,
    );
    final second = await SleepCsvExporter.save(
      [record],
      exportTime: exportTime,
      destinationDirectory: directory,
    );

    expect(first, endsWith('sleeptracker-2026-12-10-2205.csv'));
    expect(second, endsWith('sleeptracker-2026-12-10-2205-2.csv'));
    expect(await File(first!).readAsString(), contains('导出测试'));
  });
}

SleepRecord _record(DateTime wakeDate, {required String notes}) {
  return SleepRecord(
    recordDate: wakeDate,
    bedtime: DateTime(wakeDate.year, wakeDate.month, wakeDate.day - 1, 22, 30),
    phoneDownTime: DateTime(
      wakeDate.year,
      wakeDate.month,
      wakeDate.day - 1,
      23,
    ),
    sleepStart: DateTime(
      wakeDate.year,
      wakeDate.month,
      wakeDate.day - 1,
      23,
      45,
    ),
    wakeTime: DateTime(wakeDate.year, wakeDate.month, wakeDate.day, 7, 30),
    naturalWake: true,
    morningState: SleepGrade.a,
    daytimeSleepiness: SleepGrade.b,
    focus: SleepGrade.a,
    mood: SleepGrade.a,
    napNeed: SleepGrade.a,
    continuity: SleepGrade.b,
    weekendRecovery: SleepGrade.a,
    notes: notes,
  );
}
