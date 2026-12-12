import 'package:decimal/decimal.dart';
import 'package:finance_app/core/db/app_database.dart';
import 'package:finance_app/core/db/tables.dart';
import 'package:finance_app/core/money/currency.dart';
import 'package:finance_app/core/money/money.dart';
import 'package:finance_app/core/utils/dates.dart';

/// Converts money between currencies using stored exchange rates.
///
/// Rules (from the MVP plan):
/// - the rate for an operation is the one on its date or, if that day has
///   none (weekends, holidays), the closest earlier one; if there is no earlier
///   rate at all, the closest later one is used so reports are not empty;
/// - a manual rate always wins over a downloaded one for the same day;
/// - pairs are resolved directly, inversely or through one intermediate
///   currency (rates are usually downloaded against the main currency).
class CurrencyConverter {
  new(Iterable<ExchangeRateRow> rows) {
    for (final row in rows) {
      if (row.deletedAt != null) continue;
      final rate = Decimal.tryParse(row.rate);
      if (rate == null || rate <= Decimal.zero) continue;
      // Rate dates are stored as UTC midnight of their calendar day.
      final day = DateTime(row.date.year, row.date.month, row.date.day);
      final points = _pairs.putIfAbsent('${row.base}/${row.quote}', () => {});
      final existing = points[day];
      // Manual beats API for the same day.
      if (existing == null || row.source == RateSource.manual) {
        points[day] = _Point(day, rate, row.source);
      }
      _neighbours.putIfAbsent(row.base, () => {}).add(row.quote);
      _neighbours.putIfAbsent(row.quote, () => {}).add(row.base);
    }
    for (final entry in _pairs.entries) {
      _sorted[entry.key] = entry.value.values.toList()
        ..sort((a, b) => a.day.compareTo(b.day));
    }
  }

  /// An empty converter: only same-currency conversions succeed.
  factory empty() => CurrencyConverter(const []);

  final _pairs = <String, Map<DateTime, _Point>>{};
  final _sorted = <String, List<_Point>>{};
  final _neighbours = <String, Set<String>>{};

  /// Units of [to] per one unit of [from] on [date], or `null` if unknown.
  Decimal? rate(String from, String to, DateTime date) {
    if (from == to) return Decimal.one;
    final direct = _lookup(from, to, date);
    if (direct != null) return direct;
    for (final via in _neighbours[from] ?? const <String>{}) {
      if (via == to) continue;
      final first = _lookup(from, via, date);
      final second = _lookup(via, to, date);
      if (first != null && second != null) return first * second;
    }
    return null;
  }

  /// [money] in [to] at the rate of [date], or `null` without a rate.
  Money? convert(Money money, Currency to, DateTime date) {
    final r = rate(money.currency.code, to.code, date);
    return r == null ? null : money.convert(to, r);
  }

  /// Direct or inverse rate for a stored pair (both directions may exist:
  /// downloaded `UAH/USD` and a manual `USD/UAH`).
  Decimal? _lookup(String from, String to, DateTime date) {
    final day = dateOnly(date);
    final direct = _find(_sorted['$from/$to'], day);
    final inverse = _find(_sorted['$to/$from'], day);
    final pick = _better(direct, inverse);
    if (pick == null) return null;
    if (identical(pick, direct)) return pick.point.rate;
    return (Decimal.one / pick.point.rate).toDecimal(
      scaleOnInfinitePrecision: 12,
    );
  }

  static _Match? _better(_Match? a, _Match? b) {
    if (a == null) return b;
    if (b == null) return a;
    if (a.onOrBefore != b.onOrBefore) return a.onOrBefore ? a : b;
    final cmp = a.point.day.compareTo(b.point.day);
    if (cmp == 0) {
      return b.point.source == RateSource.manual &&
              a.point.source != RateSource.manual
          ? b
          : a;
    }
    // On or before: the later day is closer. After: the earlier day is.
    return (a.onOrBefore ? cmp > 0 : cmp < 0) ? a : b;
  }

  static _Match? _find(List<_Point>? points, DateTime day) {
    if (points == null || points.isEmpty) return null;
    _Point? best;
    for (final p in points) {
      if (p.day.isAfter(day)) break;
      best = p;
    }
    return best != null ? _Match(best, true) : _Match(points.first, false);
  }
}

class _Match {
  const new(this.point, this.onOrBefore);

  final _Point point;
  final bool onOrBefore;
}

class _Point {
  const new(this.day, this.rate, this.source);

  final DateTime day;
  final Decimal rate;
  final RateSource source;
}
