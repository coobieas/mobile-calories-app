import 'package:finance_app/core/utils/dates.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('month range is half-open and navigable', () {
    final m = DateRange.month(DateTime(2026, 12, 15, 10));
    expect(m.start, DateTime(2026, 12));
    expect(m.end, DateTime(2027));
    expect(m.contains(DateTime(2026, 12, 31, 23, 59)), isTrue);
    expect(m.contains(DateTime(2027)), isFalse);
    expect(m.nextMonth.start, DateTime(2027));
    expect(m.previousMonth.start, DateTime(2026, 11));
    expect(
      DateRange.month(DateTime(2026)).previousMonth.start,
      DateTime(2025, 12),
    );
  });

  test('contains works with UTC values', () {
    final m = DateRange.month(DateTime(2026, 12, 15));
    expect(m.contains(DateTime(2026, 12, 15).toUtc()), isTrue);
  });
}
