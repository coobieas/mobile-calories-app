import 'package:decimal/decimal.dart';
import 'package:finance_app/core/money/currency.dart';
import 'package:intl/intl.dart';
import 'package:meta/meta.dart';

/// An exact amount of money: an integer number of minor units plus a currency.
///
/// Never use `double` for money. All arithmetic here is integer-based, and
/// currency conversion goes through [Decimal] and rounds exactly once.
@immutable
class Money implements Comparable<Money> {
  const new(this.minor, this.currency);

  /// Zero in the given currency.
  const new zero(this.currency) : minor = 0;

  /// Builds money from a decimal amount, e.g. `Money.fromDecimal(
  /// Decimal.parse('12.5'), Currency.uah)` is 1250 minor units.
  ///
  /// Throws [ArgumentError] if [amount] has more fractional digits than the
  /// currency allows, so that user input is never silently rounded.
  factory fromDecimal(Decimal amount, Currency currency) {
    final shifted = amount.shift(currency.decimals);
    if (!shifted.isInteger) {
      throw ArgumentError.value(
        amount,
        'amount',
        'Too many decimals for ${currency.code} (max ${currency.decimals})',
      );
    }
    return Money(shifted.toBigInt().toInt(), currency);
  }

  /// Parses user input such as `12.50`, `12,5` or `1 250,00`.
  ///
  /// Returns `null` when the input is not a valid amount for [currency].
  static Money? tryParse(String input, Currency currency) {
    final normalized = input
        .trim()
        .replaceAll(RegExp(r'[\s  ]'), '')
        .replaceAll(',', '.');
    if (!RegExp(r'^-?\d+(\.\d+)?$').hasMatch(normalized)) return null;
    final value = Decimal.tryParse(normalized);
    if (value == null || !value.shift(currency.decimals).isInteger) {
      return null;
    }
    return Money.fromDecimal(value, currency);
  }

  /// Amount in minor units (kopecks, cents).
  final int minor;
  final Currency currency;

  /// Exact decimal value, e.g. 12.50 for 1250 minor units of UAH.
  Decimal get amount => Decimal.fromInt(minor).shift(-currency.decimals);

  bool get isZero => minor == 0;
  bool get isNegative => minor < 0;

  Money operator +(Money other) {
    _checkSameCurrency(other);
    return Money(minor + other.minor, currency);
  }

  Money operator -(Money other) {
    _checkSameCurrency(other);
    return Money(minor - other.minor, currency);
  }

  Money operator -() => Money(-minor, currency);

  Money abs() => Money(minor.abs(), currency);

  /// Converts to [target] using [rate] = units of [target] per one unit of
  /// this currency (e.g. USD→UAH rate `41.50`).
  ///
  /// The result is rounded half away from zero to the target's minor unit.
  Money convert(Currency target, Decimal rate) {
    if (target == currency) return this;
    final exact = (amount * rate).shift(target.decimals);
    final rounded = exact.abs().round();
    final value = rounded.toBigInt().toInt();
    return Money(exact.sign < 0 ? -value : value, target);
  }

  /// Formats for display, e.g. `1 250,00 UAH` in the `uk` locale.
  String format({String? locale, bool withCode = true}) {
    final formatter = NumberFormat.currency(
      locale: locale,
      name: withCode ? currency.code : '',
      decimalDigits: currency.decimals,
    );
    return formatter.format(amount.toDouble()).trim();
  }

  void _checkSameCurrency(Money other) {
    if (other.currency != currency) {
      throw ArgumentError(
        'Currency mismatch: ${currency.code} vs ${other.currency.code}',
      );
    }
  }

  @override
  int compareTo(Money other) {
    _checkSameCurrency(other);
    return minor.compareTo(other.minor);
  }

  @override
  bool operator ==(Object other) =>
      other is Money && other.minor == minor && other.currency == currency;

  @override
  int get hashCode => Object.hash(minor, currency);

  @override
  String toString() => '${amount.toStringAsFixed(currency.decimals)} $currency';
}
