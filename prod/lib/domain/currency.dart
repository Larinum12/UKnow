import 'dart:convert';

import 'package:http/http.dart' as http;

import '../data/db.dart';

/// Official exchange rates of the Central Bank of Uzbekistan (cbu.uz, free,
/// JSON). These are official CBU rates against UZS — not market quotes;
/// the UI labels them accordingly. Cross rates (e.g. USD/EUR) are derived
/// from the two CBU rates and marked as such.
class CurrencyService {
  CurrencyService(this.db, {http.Client? client}) : _http = client ?? http.Client();
  final Db db;
  final http.Client _http;
  static const endpoint = 'https://cbu.uz/ru/arkhiv-kursov-valyut/json/';
  static const popular = ['USD', 'EUR', 'RUB', 'GBP', 'CNY', 'JPY', 'KZT', 'TRY', 'AED', 'CHF'];

  Map<String, dynamic>? get cached => db.getKv<Map<String, dynamic>>('fx.cbu');

  List<String> get pairs => (db.getKv<List<dynamic>>('fx.pairs') ?? const ['USD/UZS', 'EUR/UZS', 'RUB/UZS', 'USD/EUR']).cast<String>();
  set pairs(List<String> v) => db.setKv('fx.pairs', v);

  /// Refreshes at most every 3 hours unless [force]. Returns null on success, error text otherwise.
  Future<String?> refresh({bool force = false}) async {
    final c = cached;
    if (!force && c != null && DateTime.now().millisecondsSinceEpoch - (c['fetched'] as int) < 3 * 3600 * 1000) return null;
    try {
      final res = await _http.get(Uri.parse(endpoint)).timeout(const Duration(seconds: 15));
      if (res.statusCode != 200) return 'ЦБ вернул код ${res.statusCode}';
      final list = (jsonDecode(utf8.decode(res.bodyBytes)) as List).cast<Map<String, dynamic>>();
      final rates = <String, Map<String, Object?>>{};
      String? date;
      for (final r in list) {
        final nominal = double.tryParse('${r['Nominal']}') ?? 1;
        final rate = double.tryParse('${r['Rate']}');
        if (rate == null) continue;
        rates[r['Ccy'] as String] = {'rate': rate / nominal, 'diff': (double.tryParse('${r['Diff']}') ?? 0) / nominal, 'name': r['CcyNm_RU']};
        date ??= r['Date'] as String?;
      }
      if (rates.isEmpty) return 'Пустой ответ ЦБ';
      db.setKv('fx.cbu', {'fetched': DateTime.now().millisecondsSinceEpoch, 'date': date, 'rates': rates});
      // Daily history accumulates locally for week change and charts.
      final hist = Map<String, dynamic>.of(db.getKv<Map<String, dynamic>>('fx.history') ?? {});
      hist[dayKey(DateTime.now())] = {for (final e in rates.entries) e.key: e.value['rate']};
      final keys = hist.keys.toList()..sort();
      for (final k in keys.take((keys.length - 120).clamp(0, keys.length))) {
        hist.remove(k);
      }
      db.setKv('fx.history', hist);
      return null;
    } catch (e) {
      return 'Нет соединения с cbu.uz';
    }
  }

  /// UZS per 1 unit of [ccy]. UZS itself = 1.
  double? uzsPer(String ccy) {
    if (ccy == 'UZS') return 1;
    return ((cached?['rates'] as Map?)?[ccy] as Map?)?['rate'] as double?;
  }

  /// Value of 1 [base] in [quote].
  double? rate(String base, String quote) {
    final b = uzsPer(base), q = uzsPer(quote);
    if (b == null || q == null || q == 0) return null;
    return b / q;
  }

  /// Day change in % for X/UZS pairs (from CBU's Diff field).
  double? dayChangePct(String base, String quote) {
    if (quote != 'UZS') return null;
    final m = (cached?['rates'] as Map?)?[base] as Map?;
    if (m == null) return null;
    final rate = m['rate'] as double, diff = m['diff'] as double;
    final prev = rate - diff;
    return prev == 0 ? null : diff / prev * 100;
  }

  /// Series of the pair over locally stored days (oldest → newest).
  List<double> history(String base, String quote, {int days = 30}) {
    final hist = db.getKv<Map<String, dynamic>>('fx.history') ?? {};
    final keys = hist.keys.toList()..sort();
    final out = <double>[];
    for (final k in keys.skip((keys.length - days).clamp(0, keys.length))) {
      final m = (hist[k] as Map).cast<String, dynamic>();
      final b = base == 'UZS' ? 1.0 : (m[base] as num?)?.toDouble();
      final q = quote == 'UZS' ? 1.0 : (m[quote] as num?)?.toDouble();
      if (b != null && q != null && q != 0) out.add(b / q);
    }
    return out;
  }
}
