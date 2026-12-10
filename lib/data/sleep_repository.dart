import 'dart:io';

import 'package:path/path.dart' as p;
// Imported directly so Android still registers the sqlite plugin factory.
// ignore: unnecessary_import
import 'package:sqflite/sqflite.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import '../models/sleep_record.dart';

class SleepRepository {
  SleepRepository(this._database);

  final Database _database;

  Future<List<SleepRecord>> getRecords({int? limit}) async {
    final rows = await _database.query(
      'sleep_records',
      orderBy: 'record_date DESC',
      limit: limit,
    );
    return rows.map(SleepRecord.fromDatabase).toList(growable: false);
  }

  Future<SleepRecord?> getRecordForDate(DateTime date) async {
    final dateKey = _dateOnly(date);
    final rows = await _database.query(
      'sleep_records',
      where: 'record_date = ?',
      whereArgs: [dateKey],
      limit: 1,
    );
    return rows.isEmpty ? null : SleepRecord.fromDatabase(rows.first);
  }

  Future<int> save(SleepRecord record) async {
    final values = record.toDatabase();
    if (record.id != null) {
      await _database.update(
        'sleep_records',
        values,
        where: 'id = ?',
        whereArgs: [record.id],
      );
      return record.id!;
    }

    return _database.insert(
      'sleep_records',
      values,
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  Future<void> delete(int id) {
    return _database.delete('sleep_records', where: 'id = ?', whereArgs: [id]);
  }

  Future<void> close() => _database.close();

  static Future<SleepRepository> open({
    String? databasePath,
    DatabaseFactory? factory,
  }) async {
    final selectedFactory = factory ?? _platformFactory();
    final path = databasePath ?? await _defaultDatabasePath(selectedFactory);
    final database = await selectedFactory.openDatabase(
      path,
      options: OpenDatabaseOptions(
        version: 1,
        onConfigure: (db) => db.execute('PRAGMA foreign_keys = ON'),
        onCreate: (db, version) async {
          await db.execute('''
            CREATE TABLE sleep_records (
              id INTEGER PRIMARY KEY AUTOINCREMENT,
              record_date TEXT NOT NULL UNIQUE,
              bedtime TEXT NOT NULL,
              phone_down_time TEXT NOT NULL,
              sleep_start TEXT NOT NULL,
              wake_time TEXT NOT NULL,
              natural_wake INTEGER NOT NULL DEFAULT 0,
              morning_state TEXT NOT NULL,
              daytime_sleepiness TEXT NOT NULL,
              focus TEXT NOT NULL,
              mood TEXT NOT NULL,
              nap_need TEXT NOT NULL,
              continuity TEXT NOT NULL,
              weekend_recovery TEXT NOT NULL,
              notes TEXT NOT NULL DEFAULT '',
              created_at TEXT NOT NULL,
              updated_at TEXT NOT NULL
            )
          ''');
          await db.execute(
            'CREATE INDEX idx_sleep_records_date '
            'ON sleep_records(record_date DESC)',
          );
        },
      ),
    );
    return SleepRepository(database);
  }

  static DatabaseFactory _platformFactory() {
    if (Platform.isLinux || Platform.isWindows) {
      sqfliteFfiInit();
      return databaseFactoryFfi;
    }
    return databaseFactorySqflitePlugin;
  }

  static Future<String> _defaultDatabasePath(DatabaseFactory factory) async {
    if (Platform.isAndroid || Platform.isIOS) {
      return p.join(await factory.getDatabasesPath(), 'sleep_tracker.db');
    }

    final dataHome = Platform.environment['XDG_DATA_HOME'];
    final home = Platform.environment['HOME'];
    final base =
        dataHome ??
        (home == null
            ? Directory.systemTemp.path
            : p.join(home, '.local', 'share'));
    final directory = Directory(p.join(base, 'sleeptracker'));
    await directory.create(recursive: true);
    return p.join(directory.path, 'sleep_tracker.db');
  }

  static String _dateOnly(DateTime date) {
    final local = date.toLocal();
    return '${local.year.toString().padLeft(4, '0')}-'
        '${local.month.toString().padLeft(2, '0')}-'
        '${local.day.toString().padLeft(2, '0')}';
  }
}
