import 'package:meta/meta.dart';

/// An ISO 4217 currency with the number of minor-unit digits.
///
/// All amounts in the app are stored as integers in minor units
/// (`amount_minor`), so the number of [decimals] defines how an integer maps to
/// a human-readable value: 1250 UAH (2 decimals) is 12.50 UAH, while
/// 1250 JPY (0 decimals) is 1250 JPY.
@immutable
class Currency {
  const new(this.code, this.decimals);

  /// ISO 4217 alphabetic code, e.g. `UAH`.
  final String code;

  /// Number of digits after the decimal separator (ISO 4217 minor unit).
  final int decimals;

  /// Looks up a currency by its ISO code.
  ///
  /// Throws [ArgumentError] for unknown codes: silently guessing the number of
  /// decimals would corrupt stored amounts.
  static Currency of(String code) {
    final currency = _byCode[code.toUpperCase()];
    if (currency == null) {
      throw ArgumentError.value(code, 'code', 'Unknown currency');
    }
    return currency;
  }

  /// Whether [code] is a supported currency.
  static bool isSupported(String code) =>
      _byCode.containsKey(code.toUpperCase());

  /// All supported currencies, sorted by code.
  static List<Currency> get all =>
      _byCode.values.toList()..sort((a, b) => a.code.compareTo(b.code));

  static const uah = Currency('UAH', 2);
  static const usd = Currency('USD', 2);
  static const eur = Currency('EUR', 2);

  static final Map<String, Currency> _byCode = {
    for (final c in const [
      uah,
      usd,
      eur,
      Currency('GBP', 2),
      Currency('PLN', 2),
      Currency('CHF', 2),
      Currency('CZK', 2),
      Currency('CAD', 2),
      Currency('AUD', 2),
      Currency('SEK', 2),
      Currency('NOK', 2),
      Currency('DKK', 2),
      Currency('HUF', 2),
      Currency('RON', 2),
      Currency('BGN', 2),
      Currency('TRY', 2),
      Currency('GEL', 2),
      Currency('KZT', 2),
      Currency('CNY', 2),
      Currency('INR', 2),
      Currency('ILS', 2),
      Currency('AED', 2),
      Currency('JPY', 0),
      Currency('KRW', 0),
      Currency('KWD', 3),
      Currency('BHD', 3),
    ])
      c.code: c,
  };

  @override
  bool operator ==(Object other) => other is Currency && other.code == code;

  @override
  int get hashCode => code.hashCode;

  @override
  String toString() => code;
}
