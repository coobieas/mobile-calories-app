import 'package:finance_app/core/db/tables.dart';
import 'package:finance_app/features/recurring/domain/schedule.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('monthly on the 31st clamps to short months without drifting', () {
    final s = Schedule(
      start: DateTime(2026, 1, 31),
      frequency: RecurrenceFrequency.month,
    );
    expect(s.between(until: DateTime(2026, 5, 31)), [
      DateTime(2026, 1, 31),
      DateTime(2026, 2, 28),
      DateTime(2026, 3, 31),
      DateTime(2026, 4, 30),
      DateTime(2026, 5, 31),
    ]);
  });

  test('yearly on 29 February', () {
    final s = Schedule(
      start: DateTime(2028, 2, 29),
      frequency: RecurrenceFrequency.year,
    );
    expect(s.occurrence(1), DateTime(2029, 2, 28));
    expect(s.occurrence(4), DateTime(2032, 2, 29));
  });

  test('every two weeks, after a date, until an end', () {
    final s = Schedule(
      start: DateTime(2026, 12, 1, 15, 30),
      frequency: RecurrenceFrequency.week,
      interval: 2,
      end: DateTime(2027, 1, 20),
    );
    expect(s.between(after: DateTime(2026, 12), until: DateTime(2027, 3)), [
      DateTime(2026, 12, 15),
      DateTime(2026, 12, 29),
      DateTime(2027, 1, 12),
    ]);
    expect(s.nextAfter(DateTime(2027, 1, 12)), isNull);
    expect(s.nextAfter(DateTime(2026, 11)), DateTime(2026, 12));
  });

  test('daily rule crosses month and year ends', () {
    final s = Schedule(
      start: DateTime(2026, 12, 30),
      frequency: RecurrenceFrequency.day,
    );
    expect(s.between(until: DateTime(2027, 1, 2)).last, DateTime(2027, 1, 2));
    expect(s.between(until: DateTime(2026, 12, 29)), isEmpty);
  });

  test('limit caps a long catch-up', () {
    final s = Schedule(
      start: DateTime(2000),
      frequency: RecurrenceFrequency.day,
    );
    expect(s.between(until: DateTime(2026), limit: 10), hasLength(10));
  });
}
