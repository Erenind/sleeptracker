import 'dart:convert';
import 'dart:io';

import 'package:flutter/services.dart';
import 'package:path/path.dart' as p;

import '../models/sleep_record.dart';

abstract final class SleepCsvExporter {
  static const _androidChannel = MethodChannel(
    'com.example.sleeptracker/export',
  );

  static const headers = [
    '记录日期',
    '上床时间',
    '放下手机时间',
    '手环入睡时间',
    '手环醒来时间',
    '自然醒',
    '正式睡眠时长（分钟）',
    '在床时间（分钟）',
    '放下手机到入睡（分钟）',
    '起床状态',
    '白天困倦',
    '注意力',
    '情绪',
    '午睡需求',
    '睡眠连续性',
    '周末补觉',
    '综合评分',
    '综合等级',
    '备注',
    '创建时间',
    '更新时间',
  ];

  static String encode(List<SleepRecord> source) {
    final records = [...source]
      ..sort((a, b) => a.recordDate.compareTo(b.recordDate));
    final output = StringBuffer('\uFEFF')..writeln(_row(headers));

    for (final record in records) {
      output.writeln(
        _row([
          _date(record.recordDate),
          _dateTime(record.bedtime),
          _dateTime(record.phoneDownTime),
          _dateTime(record.sleepStart),
          _dateTime(record.wakeTime),
          record.naturalWake ? '是' : '否',
          record.sleepDuration.inMinutes,
          record.timeInBed.inMinutes,
          record.phoneFreeWindDown.inMinutes,
          record.morningState.label,
          record.daytimeSleepiness.label,
          record.focus.label,
          record.mood.label,
          record.napNeed.label,
          record.continuity.label,
          record.weekendRecovery.label,
          record.totalScore,
          record.overallGrade.label,
          record.notes,
          record.createdAt == null ? '' : _dateTime(record.createdAt!),
          record.updatedAt == null ? '' : _dateTime(record.updatedAt!),
        ]),
      );
    }

    return output.toString();
  }

  static Future<String?> save(
    List<SleepRecord> records, {
    DateTime? exportTime,
    Directory? destinationDirectory,
  }) async {
    final timestamp = exportTime ?? DateTime.now();
    final fileName =
        'sleeptracker-${_date(timestamp)}-'
        '${timestamp.hour.toString().padLeft(2, '0')}'
        '${timestamp.minute.toString().padLeft(2, '0')}.csv';
    final content = encode(records);

    if (Platform.isAndroid) {
      return _androidChannel.invokeMethod<String>('saveCsv', {
        'fileName': fileName,
        'bytes': Uint8List.fromList(utf8.encode(content)),
      });
    }

    final directory = destinationDirectory ?? _downloadDirectory();
    await directory.create(recursive: true);
    final file = await _availableFile(directory, fileName);
    await file.writeAsString(content, flush: true);
    return file.path;
  }

  static Directory _downloadDirectory() {
    final home = Platform.environment['HOME'];
    if (home == null || home.isEmpty) {
      return Directory.systemTemp;
    }
    return Directory(p.join(home, 'Downloads'));
  }

  static Future<File> _availableFile(
    Directory directory,
    String fileName,
  ) async {
    var target = File(p.join(directory.path, fileName));
    if (!await target.exists()) return target;

    final stem = p.basenameWithoutExtension(fileName);
    var suffix = 2;
    while (await target.exists()) {
      target = File(p.join(directory.path, '$stem-$suffix.csv'));
      suffix++;
    }
    return target;
  }

  static String _row(List<Object?> fields) => fields.map(_escape).join(',');

  static String _escape(Object? value) {
    final text = value?.toString() ?? '';
    if (!text.contains(RegExp(r'[",\r\n]'))) return text;
    return '"${text.replaceAll('"', '""')}"';
  }

  static String _date(DateTime value) {
    final local = value.toLocal();
    return '${local.year.toString().padLeft(4, '0')}-'
        '${local.month.toString().padLeft(2, '0')}-'
        '${local.day.toString().padLeft(2, '0')}';
  }

  static String _dateTime(DateTime value) {
    final local = value.toLocal();
    return '${_date(local)} '
        '${local.hour.toString().padLeft(2, '0')}:'
        '${local.minute.toString().padLeft(2, '0')}';
  }
}
