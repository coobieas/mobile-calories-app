import 'dart:convert';

import 'package:http/http.dart' as http;

/// One downloaded rate: units of [quote] per one unit of [base] on [date].
class RateQuote {
  const new(this.date, this.base, this.quote, this.rate);

  final DateTime date;
  final String base;
  final String quote;

  /// Decimal as text, exactly as received.
  final String rate;
}

/// Client for the free Frankfurter API (no key): https://frankfurter.dev
///
/// Uses `GET /v2/rates`, which returns a JSON array of
/// `{date, base, quote, rate}` objects.
class FrankfurterClient {
  new(this._http, {Uri? baseUri})
    : _baseUri = baseUri ?? Uri.parse('https://api.frankfurter.dev/v2/');

  final http.Client _http;
  final Uri _baseUri;

  /// Latest available rates from [base] to each of [quotes].
  Future<List<RateQuote>> latest(String base, Iterable<String> quotes) {
    return _get({'base': base, 'quotes': quotes.join(',')});
  }

  /// Weekly rates between [from] and [to] (inclusive), for history.
  Future<List<RateQuote>> range(
    String base,
    Iterable<String> quotes,
    DateTime from,
    DateTime to,
  ) {
    return _get({
      'base': base,
      'quotes': quotes.join(','),
      'from': _day(from),
      'to': _day(to),
      'group': 'week',
    });
  }

  Future<List<RateQuote>> _get(Map<String, String> query) async {
    final uri = _baseUri.resolve('rates').replace(queryParameters: query);
    final response = await _http
        .get(uri, headers: {'Accept': 'application/json'})
        .timeout(const Duration(seconds: 15));
    if (response.statusCode != 200) {
      throw http.ClientException('HTTP ${response.statusCode}', uri);
    }
    final body = jsonDecode(utf8.decode(response.bodyBytes));
    if (body is! List) throw const FormatException('Expected a JSON array');
    final result = <RateQuote>[];
    for (final item in body) {
      if (item is! Map) continue;
      final date = DateTime.tryParse('${item['date']}');
      final base = item['base'];
      final quote = item['quote'];
      final rate = item['rate'];
      if (date == null || base is! String || quote is! String) continue;
      if (rate is! num || rate <= 0 || base == quote) continue;
      result.add(
        RateQuote(
          DateTime(date.year, date.month, date.day),
          base.toUpperCase(),
          quote.toUpperCase(),
          rate.toString(),
        ),
      );
    }
    return result;
  }

  static String _day(DateTime d) =>
      '${d.year.toString().padLeft(4, '0')}-'
      '${d.month.toString().padLeft(2, '0')}-'
      '${d.day.toString().padLeft(2, '0')}';
}
