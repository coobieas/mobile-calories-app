import 'package:meta/meta.dart';

/// A half-open range of local time `[start, end)`.
@immutable
class DateRange {
  const new(this.start, this.end);

  /// The calendar month that contains [date] (local time).
  factory month(DateTime date) {
    final local = date.toLocal();
    return DateRange(
      DateTime(local.year, local.month),
      DateTime(local.year, local.month + 1),
    );
  }

  final DateTime start;
  final DateTime end;

  DateRange get previousMonth =>
      DateRange.month(DateTime(start.year, start.month - 1));
  DateRange get nextMonth =>
      DateRange.month(DateTime(start.year, start.month + 1));

  bool contains(DateTime date) {
    final local = date.toLocal();
    return !local.isBefore(start) && local.isBefore(end);
  }

  /// Bounds in UTC, for queries against stored values.
  DateTime get startUtc => start.toUtc();
  DateTime get endUtc => end.toUtc();

  @override
  bool operator ==(Object other) =>
      other is DateRange && other.start == start && other.end == end;

  @override
  int get hashCode => Object.hash(start, end);

  @override
  String toString() => 'DateRange($start, $end)';
}

/// Local midnight of [date].
DateTime dateOnly(DateTime date) {
  final local = date.toLocal();
  return DateTime(local.year, local.month, local.day);
}
