import 'package:intl/intl.dart';

bool isSameDay(DateTime a, DateTime b) {
  return a.year == b.year && a.month == b.month && a.day == b.day;
}

DateTime startOfDay(DateTime value) {
  return DateTime(value.year, value.month, value.day);
}

String greetingFor(DateTime now) {
  if (now.hour < 12) return 'Good morning';
  if (now.hour < 17) return 'Good afternoon';
  return 'Good evening';
}

String formatDay(DateTime value) {
  return DateFormat('EEEE, d MMM').format(value);
}

String formatClock(DateTime value) {
  return DateFormat('h:mm a').format(value);
}

String formatDuration(Duration duration) {
  final hours = duration.inHours;
  final minutes = duration.inMinutes.remainder(60);
  if (hours > 0 && minutes > 0) return '${hours}h ${minutes}m';
  if (hours > 0) return '${hours}h';
  if (duration.inSeconds >= 30 && minutes == 0) return '1m';
  return '${minutes}m';
}

String formatTimer(Duration duration) {
  final safe = duration.isNegative ? Duration.zero : duration;
  final minutes = safe.inMinutes.remainder(60).toString().padLeft(2, '0');
  final seconds = safe.inSeconds.remainder(60).toString().padLeft(2, '0');
  final hours = safe.inHours;
  if (hours > 0) {
    return '$hours:$minutes:$seconds';
  }
  return '$minutes:$seconds';
}

String formatAgo(DateTime at, DateTime now) {
  final delta = now.difference(at);
  if (delta.isNegative) return formatClock(at);
  if (delta.inMinutes < 1) return 'Just now';
  if (delta.inMinutes < 60) return '${delta.inMinutes}m ago';
  if (isSameDay(at, now) && delta.inHours < 12) return '${delta.inHours}h ago';
  if (isSameDay(at, now)) return formatClock(at);
  final yesterday = now.subtract(const Duration(days: 1));
  if (isSameDay(at, yesterday)) return 'Yesterday';
  return DateFormat('d MMM').format(at);
}

String formatSchedule(DateTime value) {
  return DateFormat('EEE, d MMM · h:mm a').format(value);
}

/// The device zone, written the same way on every callback time.
String formatTimezone(DateTime value) {
  final offset = value.timeZoneOffset;
  final totalMinutes = offset.inMinutes.abs();
  final hours = (totalMinutes ~/ 60).toString().padLeft(2, '0');
  final minutes = (totalMinutes % 60).toString().padLeft(2, '0');
  final sign = offset.isNegative ? '-' : '+';
  return '${value.timeZoneName} (UTC$sign$hours:$minutes)';
}

String formatScheduleInZone(DateTime value) {
  return '${formatSchedule(value)} · ${formatTimezone(value)}';
}

String formatDue(DateTime due, DateTime now) {
  if (due.isBefore(now)) {
    final late = now.difference(due);
    if (late.inMinutes < 60) return 'Overdue ${late.inMinutes}m';
    if (late.inHours < 24) return 'Overdue ${late.inHours}h';
    return 'Overdue ${late.inDays}d';
  }
  final delta = due.difference(now);
  if (delta.inMinutes < 60) return 'Due in ${delta.inMinutes}m';
  if (isSameDay(due, now)) return 'Due ${formatClock(due)}';
  final tomorrow = now.add(const Duration(days: 1));
  if (isSameDay(due, tomorrow)) return 'Tomorrow ${formatClock(due)}';
  return DateFormat('EEE, d MMM · h:mm a').format(due);
}

String initialsFor(String name) {
  final parts = name
      .trim()
      .split(RegExp(r'\s+'))
      .where((part) => part.isNotEmpty)
      .toList();
  if (parts.isEmpty) return '?';
  String letter(String value) => value[0].toUpperCase();
  if (parts.length == 1) return letter(parts.first);
  return '${letter(parts.first)}${letter(parts.last)}';
}

String plural(int count, String singular, String pluralForm) {
  return count == 1 ? '$count $singular' : '$count $pluralForm';
}

Duration untilTomorrowMorning(DateTime now) {
  final morning = startOfDay(now).add(const Duration(days: 1, hours: 10));
  final delta = morning.difference(now);
  if (delta.isNegative || delta.inMinutes < 30) {
    return const Duration(hours: 12);
  }
  return delta;
}
