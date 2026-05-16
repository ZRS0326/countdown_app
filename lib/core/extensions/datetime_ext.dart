// lib/core/extensions/datetime_ext.dart
extension DateTimeExt on DateTime {
  /// 返回与今天相差的天数（正数=未来，负数=过去，0=今天）
  int daysUntil() {
    final today = DateTime(DateTime.now().year, DateTime.now().month, DateTime.now().day);
    final target = DateTime(year, month, day);
    return target.difference(today).inDays;
  }

  /// 格式化为 yyyy-MM-dd
  String toDateString() {
    return '$year-${month.toString().padLeft(2, '0')}-${day.toString().padLeft(2, '0')}';
  }

  /// 从 yyyy-MM-dd 解析
  static DateTime fromDateString(String s) {
    final parts = s.split('-');
    return DateTime(int.parse(parts[0]), int.parse(parts[1]), int.parse(parts[2]));
  }
}

extension StringDateExt on String {
  DateTime toDateTime() => DateTimeExt.fromDateString(this);
}
