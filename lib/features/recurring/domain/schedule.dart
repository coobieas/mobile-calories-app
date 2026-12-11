import 'package:finance_app/core/db/tables.dart';

/// When a recurring operation happens.
///
/// Dates are local calendar days. A monthly rule started on the 31st happens
/// on the last day of shorter months and returns to the 31st afterwards, so
/// it never drifts.
class Schedule {
  const new({
    required this.start,
    required this.frequency,
    this.interval = 1,
    this.end,
  }) : assert(interval > 0, 'interval must be positive');

  /// First occurrence (local day; the time of day is ignored).
  final DateTime start;
  final RecurrenceFrequency frequency;

  /// Every [interval] days / weeks / months / years.
  final int interval;

  /// Last day an occurrence may fall on, inclusive.
  final DateTime? end;

  /// The [n]-th occurrence, counted from 0, as a local date at midnight.
  DateTime occurrence(int n) {
    final s = DateTime(start.year, start.month, start.day);
    final step = n * interval;
    switch (frequency) {
      case RecurrenceFrequency.day:
        return DateTime(s.year, s.month, s.day + step);
      case RecurrenceFrequency.week:
        return DateTime(s.year, s.month, s.day + 7 * step);
      case RecurrenceFrequency.month:
        return _clampedDay(s.year, s.month + step, s.day);
      case RecurrenceFrequency.year:
        return _clampedDay(s.year + step, s.month, s.day);
    }
  }

  /// Occurrences strictly after [after] (if given) and on or before [until],
  /// at most [limit] of them.
  List<DateTime> between({
    required DateTime until,
    DateTime? after,
    int limit = 400,
  }) {
    final last = _day(end != null && end!.isBefore(until) ? end! : until);
    final first = after == null ? null : _day(after);
    final result = <DateTime>[];
    for (var n = 0; result.length < limit; n++) {
      final date = occurrence(n);
      if (date.isAfter(last)) break;
      if (first == null || date.isAfter(first)) result.add(date);
    }
    return result;
  }

  /// The first occurrence after [after], or `null` when the rule has ended.
  DateTime? nextAfter(DateTime after) {
    final first = _day(after);
    for (var n = 0; ; n++) {
      final date = occurrence(n);
      if (end != null && date.isAfter(_day(end!))) return null;
      if (date.isAfter(first)) return date;
    }
  }

  static DateTime _day(DateTime d) => DateTime(d.year, d.month, d.day);

  static DateTime _clampedDay(int year, int month, int day) {
    // Day 0 of the next month is the last day of this one.
    final lastDay = DateTime(year, month + 1, 0).day;
    return DateTime(year, month, day > lastDay ? lastDay : day);
  }
}
