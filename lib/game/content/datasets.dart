import 'pack.dart';

/// Tabella di valori per "Più o meno" e "In ordine". I valori sono arrotondati;
/// [minRatio] e [minDiff] evitano confronti troppo tirati.
class Dataset {
  Dataset({
    required this.id,
    required this.higherPrompt,
    required this.orderPrompt,
    required this.unit,
    required this.items,
    this.minRatio = 1.15,
    this.minDiff = 0,
    this.format,
  });

  final String id;
  final String higherPrompt;
  final String orderPrompt;
  final String unit;
  final List<(String, num)> items;
  final double minRatio;
  final num minDiff;

  /// Formato del valore: year, millions, lat, lon; altrimenti numero + unità.
  final String? format;

  bool distinct(num a, num b) {
    if (minDiff > 0) return (a - b).abs() >= minDiff;
    final hi = a > b ? a : b;
    final lo = a > b ? b : a;
    return lo > 0 && hi / lo >= minRatio;
  }

  String show(num v, ContentPack p) => switch (format) {
        'year' => v < 0 ? p.s('bc', {'n': '${-v}'}) : '$v',
        'millions' => v < 1 ? p.s('thousand_people', {'n': '${(v * 1000).round()}'}) : p.s('millions', {'n': p.fmtNum(v)}),
        'lat' => '${p.fmtNum(v.abs(), decimals: 1)}° ${p.s(v >= 0 ? 'dir_n' : 'dir_s')}',
        'lon' => '${p.fmtNum(v.abs(), decimals: 1)}° ${p.s(v >= 0 ? 'dir_e' : 'dir_w')}',
        _ => '${p.fmtNum(v)} $unit'.trim(),
      };

  factory Dataset.fromJson(Map<String, dynamic> j) => Dataset(
        id: j['id'] as String,
        higherPrompt: j['higher'] as String,
        orderPrompt: j['order'] as String,
        unit: j['unit'] as String? ?? '',
        items: [for (final it in j['items'] as List) ((it as List)[0] as String, it[1] as num)],
        minRatio: (j['minRatio'] as num?)?.toDouble() ?? 1.15,
        minDiff: j['minDiff'] as num? ?? 0,
        format: j['format'] as String?,
      );
}
