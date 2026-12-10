import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sleeptracker/app.dart';
import 'package:sleeptracker/data/sleep_repository.dart';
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

  testWidgets('shows the empty dashboard and record action', (tester) async {
    await tester.pumpWidget(SleepTrackerApp(repository: repository));
    await _finishDatabaseLoad(tester);

    expect(find.text('准备好记录昨晚了吗？'), findsOneWidget);
    expect(find.text('记录今日睡眠'), findsOneWidget);
    expect(find.text('14 天观察周期'), findsOneWidget);
    expect(find.text('0/14'), findsOneWidget);
    expect(find.text('导出 CSV'), findsOneWidget);
  });

  testWidgets('opens the sleep record form', (tester) async {
    await tester.pumpWidget(SleepTrackerApp(repository: repository));
    await _finishDatabaseLoad(tester);

    await tester.tap(find.text('记录今日睡眠'));
    await tester.pumpAndSettle();

    expect(find.text('睡眠时间'), findsOneWidget);
    expect(find.text('上床时间'), findsOneWidget);
    expect(find.text('放下手机'), findsOneWidget);
    expect(find.text('手环入睡'), findsOneWidget);
    expect(find.text('手环醒来'), findsOneWidget);
    expect(find.text('睡眠后当天指标'), findsOneWidget);
  });

  testWidgets('keeps mobile content below status bar and camera cutout', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(400, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(SleepTrackerApp(repository: repository));
    await _finishDatabaseLoad(tester);

    expect(
      find.byKey(const ValueKey('mobile-content-safe-area')),
      findsOneWidget,
    );
  });
}

Future<void> _finishDatabaseLoad(WidgetTester tester) async {
  await tester.runAsync(() async {
    await Future<void>.delayed(const Duration(milliseconds: 100));
  });
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 500));
}
