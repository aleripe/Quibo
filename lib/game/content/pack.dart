import 'dart:convert';

import 'package:flutter/services.dart';

import '../modes.dart';
import 'cities.dart';
import 'countries.dart';
import 'datasets.dart';
import 'geo_types.dart';

/// Lingue per cui esiste un pacchetto di contenuti (assets/content/<codice>/).
const contentLanguages = {'it': 'Italiano', 'en': 'English'};

class CountryNames {
  CountryNames(this.name, this.aliases, this.capital, this.capitalAliases);

  final String name;
  final List<String> aliases;
  final String? capital;
  final List<String> capitalAliases;

  List<String> get acceptedNames => [name, ...aliases];
  List<String> get acceptedCapitals => capital == null ? const [] : [capital!, ...capitalAliases];
}

/// Tutti i contenuti di una lingua: banche di domande, nomi geografici e testi delle sfide.
class ContentPack {
  ContentPack._(this.lang, this._strings, this._json, this._countries, this._cities, this.hasDictionary);

  final String lang;
  final Map<String, String> _strings;
  final Map<String, dynamic> _json;
  final Map<String, CountryNames> _countries;
  final Map<String, String> _cities;
  final bool hasDictionary;

  static final Map<String, Future<ContentPack>> _cache = {};

  static Future<ContentPack> load(String lang) => _cache.putIfAbsent(lang, () async {
        Future<Map<String, dynamic>> read(String f) async =>
            jsonDecode(await rootBundle.loadString('assets/content/$lang/$f')) as Map<String, dynamic>;
        final strings = (await read('strings.json')).map((k, v) => MapEntry(k, v.toString()));
        final pack = await read('pack.json');
        final geo = await read('geo.json');
        var dict = false;
        try {
          dict = (await rootBundle.loadString('assets/content/$lang/words5.txt')).isNotEmpty;
        } on Object {
          dict = false;
        }
        List<String> strs(Object? l) => [for (final x in (l as List? ?? const [])) x.toString()];
        return ContentPack._(
          lang,
          strings,
          pack,
          ((geo['countries'] as Map?) ?? {}).map((code, v) {
            final m = v as Map;
            return MapEntry(code as String, CountryNames(m['n'] as String, strs(m['al']), m['cap'] as String?, strs(m['capAl'])));
          }),
          ((geo['cities'] as Map?) ?? {}).map((k, v) => MapEntry(k as String, v as String)),
          dict,
        );
      });

  /// Testo della sfida con i segnaposto {nome} sostituiti.
  String s(String key, [Map<String, String> args = const {}]) {
    var t = _strings[key] ?? key;
    args.forEach((k, v) => t = t.replaceAll('{$k}', v));
    return t;
  }

  String get languageName => _strings['_name'] ?? lang;

  String fmtNum(num v, {int? decimals}) {
    final dec = _strings['decimal'] ?? ',';
    final th = _strings['thousands'] ?? '.';
    if (decimals != null || v != v.roundToDouble()) {
      return v.toStringAsFixed(decimals ?? 1).replaceAll('.', dec);
    }
    final digits = v.round().abs().toString();
    final b = StringBuffer(v < 0 ? '-' : '');
    for (var i = 0; i < digits.length; i++) {
      if (i > 0 && (digits.length - i) % 3 == 0) b.write(th);
      b.write(digits[i]);
    }
    return b.toString();
  }

  // ---------------------------------------------------------------- nomi geografici

  CountryNames? country(String code) => _countries[code];
  String countryName(String code) => _countries[code]?.name ?? code;
  String cityName(City c) => _cities[c.key] ?? c.key.split('|').last;

  // ---------------------------------------------------------------- banche

  List<Map<String, dynamic>> _list(String key) => [for (final x in (_json[key] as List? ?? const [])) (x as Map).cast<String, dynamic>()];

  late final List<(String, List<String>, int)> quiz = [
    for (final q in _list('quiz')) (q['q'] as String, [for (final o in q['o'] as List) o.toString()], q['a'] as int),
  ];
  late final List<(String, bool, String)> trueFalse = [
    for (final q in _list('truefalse')) (q['s'] as String, q['v'] as bool, q['n'] as String? ?? ''),
  ];
  late final List<(String, num, String?)> estimate = [
    for (final q in _list('estimate')) (q['q'] as String, q['a'] as num, q['u'] as String?),
  ];
  late final List<(List<String>, int, String)> intruder = [
    for (final q in _list('intruder')) ([for (final o in q['o'] as List) o.toString()], q['a'] as int, q['n'] as String? ?? ''),
  ];
  late final List<(String, List<String>, List<String>)> whoAmI = [
    for (final q in _list('whoami'))
      (q['a'] as String, [for (final x in q['al'] as List) x.toString()], [for (final x in q['c'] as List) x.toString()]),
  ];
  late final List<(String, String, List<String>)> bluff = [
    for (final q in _list('bluff')) (q['s'] as String, q['a'] as String, [for (final x in q['al'] as List) x.toString()]),
  ];
  late final List<List<(String, List<String>)>> connections = [
    for (final p in (_json['connections'] as List? ?? const []))
      [for (final g in p as List) ((g as Map)['n'] as String, [for (final w in g['w'] as List) w.toString()])],
  ];
  late final List<(String, String)> impostor = [
    for (final p in (_json['impostor'] as List? ?? const [])) ((p as List)[0] as String, p[1] as String),
  ];
  late final List<String> anagram = [for (final x in (_json['anagram'] as List? ?? const [])) x.toString()];
  late final List<String> categories = [for (final x in (_json['categories'] as List? ?? const [])) x.toString()];
  late final List<String> letters = [for (final x in (_json['letters'] as List? ?? const [])) x.toString()];
  late final List<String> wordle = [for (final x in (_json['wordle'] as List? ?? const [])) x.toString()];

  /// Tabelle scritte a mano più quelle generate da paesi e città, con i nomi nella lingua del pacchetto.
  late final List<Dataset> datasets = [
    for (final d in _list('datasets')) Dataset.fromJson(d),
    Dataset(
      id: 'pop',
      higherPrompt: s('ds_pop_higher'),
      orderPrompt: s('ds_pop_order'),
      unit: '',
      items: [for (final c in countries) if (c.sovereign && c.pop >= 1) (countryName(c.code), c.pop)],
      minRatio: 1.3,
      format: 'millions',
    ),
    Dataset(
      id: 'area',
      higherPrompt: s('ds_area_higher'),
      orderPrompt: s('ds_area_order'),
      unit: s('km2'),
      items: [for (final c in countries) if (c.sovereign && c.area >= 20000) (countryName(c.code), c.area)],
      minRatio: 1.3,
    ),
    Dataset(
      id: 'north',
      higherPrompt: s('ds_north_higher'),
      orderPrompt: s('ds_north_order'),
      unit: '°',
      items: [for (final c in cities) if (c.scope & 6 != 0) (cityName(c), c.lat)],
      minDiff: 0.8,
      format: 'lat',
    ),
    Dataset(
      id: 'north_it',
      higherPrompt: s('ds_northit_higher'),
      orderPrompt: s('ds_north_order'),
      unit: '°',
      items: [for (final c in cities) if (c.scope & 1 != 0) (cityName(c), c.lat)],
      minDiff: 0.4,
      format: 'lat',
    ),
    Dataset(
      id: 'east',
      higherPrompt: s('ds_east_higher'),
      orderPrompt: s('ds_east_order'),
      unit: '°',
      items: [for (final c in cities) if (c.scope & 2 != 0) (cityName(c), c.lon)],
      minDiff: 1.0,
      format: 'lon',
    ),
  ];

  /// Le modalità giocabili in questa lingua: quelle senza contenuti spariscono dalla lobby.
  late final Set<GameMode> availableModes = {
    for (final m in GameMode.values)
      if (switch (m) {
        // Senza domande scritte a mano si usano quelle generate da paesi e città.
        GameMode.quiz || GameMode.trueFalse || GameMode.estimate || GameMode.wager || GameMode.intruder =>
          _countries.isNotEmpty && _cities.isNotEmpty,
        GameMode.anagram => anagram.isNotEmpty,
        GameMode.whoAmI => whoAmI.isNotEmpty,
        GameMode.connections => connections.isNotEmpty,
        GameMode.bluff => bluff.isNotEmpty,
        GameMode.impostor => impostor.isNotEmpty,
        GameMode.categories => categories.length >= 5 && letters.isNotEmpty,
        GameMode.wordle => wordle.isNotEmpty && hasDictionary,
        GameMode.flags || GameMode.capitals || GameMode.shapes || GameMode.distance => _countries.isNotEmpty,
        GameMode.whereItaly || GameMode.whereEurope || GameMode.whereWorld => _cities.isNotEmpty,
        GameMode.higherLower || GameMode.order => datasets.isNotEmpty,
        GameMode.memory || GameMode.jigsaw || GameMode.slide || GameMode.simon => true,
        // Giochi lunghi: quelli con le domande usano le stesse fonti del Quiz.
        GameMode.diamant || GameMode.deal || GameMode.battleship || GameMode.merchant => true,
        GameMode.doubleOrNothing || GameMode.hotPotato || GameMode.lastStanding || GameMode.conquest =>
          _countries.isNotEmpty && _cities.isNotEmpty,
      })
        m,
  };
}
