String formatDuration(Duration duration, {bool compact = false}) {
  final totalMinutes = duration.inMinutes;
  final hours = totalMinutes ~/ 60;
  final minutes = totalMinutes % 60;
  if (compact) {
    return minutes == 0 ? '${hours}h' : '${hours}h ${minutes}m';
  }
  if (minutes == 0) return '$hours 小时';
  return '$hours 小时 $minutes 分';
}

String formatClock(DateTime dateTime) {
  final local = dateTime.toLocal();
  return '${local.hour.toString().padLeft(2, '0')}:'
      '${local.minute.toString().padLeft(2, '0')}';
}

String formatDate(DateTime date) {
  final local = date.toLocal();
  return '${local.month}月${local.day}日';
}

String formatFullDate(DateTime date) {
  final local = date.toLocal();
  const weekdays = ['一', '二', '三', '四', '五', '六', '日'];
  return '${local.year}年${local.month}月${local.day}日 '
      '星期${weekdays[local.weekday - 1]}';
}

String formatDateKey(DateTime date) {
  final local = date.toLocal();
  return '${local.year.toString().padLeft(4, '0')}-'
      '${local.month.toString().padLeft(2, '0')}-'
      '${local.day.toString().padLeft(2, '0')}';
}

DateTime dateOnly(DateTime date) {
  final local = date.toLocal();
  return DateTime(local.year, local.month, local.day);
}

bool isSameDate(DateTime a, DateTime b) {
  return a.year == b.year && a.month == b.month && a.day == b.day;
}

String greetingFor(DateTime time) {
  if (time.hour < 6) return '夜深了';
  if (time.hour < 11) return '早上好';
  if (time.hour < 14) return '中午好';
  if (time.hour < 18) return '下午好';
  return '晚上好';
}

String percentage(double value) => '${(value * 100).round()}%';
