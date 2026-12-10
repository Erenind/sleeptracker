import 'package:flutter_test/flutter_test.dart';
import 'package:sleeptracker/data/sleep_repository.dart';
import 'package:sleeptracker/models/sleep_record.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

void main() {
  late SleepRepository repository;

  setUpAll(sqfliteFfiInit);

  setUp(() async {
    repository = await SleepRepository.open(
      databasePath: inMemoryDatabasePath,
      factory: databaseFactoryFfi,
    );
  });

  tearDown(() => repository.close());

  test('saves, reads, updates and deletes a sleep record', () async {
    final record = _sampleRecord();

    final id = await repository.save(record);
    final loaded = await repository.getRecordForDate(record.recordDate);

    expect(id, greaterThan(0));
    expect(loaded, isNotNull);
    expect(loaded!.id, id);
    expect(loaded.sleepDuration, const Duration(hours: 7, minutes: 45));
    expect(loaded.timeInBed, const Duration(hours: 8, minutes: 30));
    expect(loaded.totalScore, 13);
    expect(loaded.overallGrade, SleepGrade.a);

    await repository.save(
      SleepRecord(
        id: loaded.id,
        recordDate: loaded.recordDate,
        bedtime: loaded.bedtime,
        phoneDownTime: loaded.phoneDownTime,
        sleepStart: loaded.sleepStart,
        wakeTime: loaded.wakeTime,
        naturalWake: false,
        morningState: SleepGrade.b,
        daytimeSleepiness: SleepGrade.b,
        focus: SleepGrade.b,
        mood: SleepGrade.b,
        napNeed: SleepGrade.b,
        continuity: SleepGrade.b,
        weekendRecovery: SleepGrade.b,
        notes: '更新后的备注',
        createdAt: loaded.createdAt,
      ),
    );

    final updated = await repository.getRecordForDate(record.recordDate);
    expect(updated!.naturalWake, isFalse);
    expect(updated.notes, '更新后的备注');
    expect(updated.totalScore, 7);
    expect(updated.overallGrade, SleepGrade.c);

    await repository.delete(id);
    expect(await repository.getRecordForDate(record.recordDate), isNull);
  });

  test('orders records by wake date descending', () async {
    await repository.save(_sampleRecord(date: DateTime(2026, 12, 8)));
    await repository.save(_sampleRecord(date: DateTime(2026, 12, 10)));
    await repository.save(_sampleRecord(date: DateTime(2026, 12, 9)));

    final records = await repository.getRecords();

    expect(records.map((record) => record.recordDate.day), [10, 9, 8]);
    expect(records, hasLength(3));
  });
}

SleepRecord _sampleRecord({DateTime? date}) {
  final wakeDate = date ?? DateTime(2026, 12, 10);
  final bedtime = DateTime(
    wakeDate.year,
    wakeDate.month,
    wakeDate.day - 1,
    22,
    30,
  );
  return SleepRecord(
    recordDate: wakeDate,
    bedtime: bedtime,
    phoneDownTime: bedtime.add(const Duration(minutes: 30)),
    sleepStart: bedtime.add(const Duration(minutes: 45)),
    wakeTime: DateTime(wakeDate.year, wakeDate.month, wakeDate.day, 7, 0),
    naturalWake: true,
    morningState: SleepGrade.a,
    daytimeSleepiness: SleepGrade.a,
    focus: SleepGrade.a,
    mood: SleepGrade.a,
    napNeed: SleepGrade.a,
    continuity: SleepGrade.a,
    weekendRecovery: SleepGrade.b,
    notes: '精力不错',
  );
}
