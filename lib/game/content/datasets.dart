// Dati numerici per "Più o meno" e "In ordine". I valori sono arrotondati;
// [minGap] evita confronti troppo tirati, in cui l'arrotondamento conterebbe.

class Dataset {
  const Dataset({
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

  /// Domanda per il confronto a due ("Quale ha più abitanti?").
  final String higherPrompt;

  /// Domanda per l'ordinamento ("Dal più popoloso al meno popoloso").
  final String orderPrompt;
  final String unit;
  final List<(String, num)> items;

  /// Due valori sono "abbastanza diversi" se il rapporto supera [minRatio]
  /// oppure la differenza supera [minDiff] (per i dati in cui il rapporto non ha senso).
  final double minRatio;
  final num minDiff;
  final String Function(num)? format;

  bool distinct(num a, num b) {
    if (minDiff > 0) return (a - b).abs() >= minDiff;
    final hi = a > b ? a : b;
    final lo = a > b ? b : a;
    return lo > 0 && hi / lo >= minRatio;
  }

  String show(num v) => format?.call(v) ?? '${_thousands(v)} $unit';
}

String _thousands(num v) {
  final s = v.round().abs().toString();
  final b = StringBuffer(v < 0 ? '-' : '');
  for (var i = 0; i < s.length; i++) {
    if (i > 0 && (s.length - i) % 3 == 0) b.write('.');
    b.write(s[i]);
  }
  return b.toString();
}

String _year(num v) => v < 0 ? '${-v} a.C.' : '$v';

const datasets = <Dataset>[
  Dataset(
    id: 'pop',
    higherPrompt: 'Quale paese ha più abitanti?',
    orderPrompt: 'Dal più popoloso al meno popoloso',
    unit: 'milioni',
    items: [
      ('India', 1441), ('Cina', 1419), ('Stati Uniti', 342), ('Indonesia', 281),
      ('Pakistan', 251), ('Nigeria', 229), ('Brasile', 212), ('Bangladesh', 174),
      ('Russia', 144), ('Messico', 130), ('Giappone', 123), ('Egitto', 114),
      ('Vietnam', 100), ('Germania', 84), ('Francia', 68), ('Regno Unito', 68),
      ('Italia', 59), ('Spagna', 48), ('Argentina', 46), ('Canada', 40),
      ('Polonia', 37), ('Australia', 27), ('Paesi Bassi', 18), ('Grecia', 10),
      ('Svizzera', 9), ('Norvegia', 5.5), ('Irlanda', 5.2), ('Islanda', 0.4),
    ],
    format: _millions,
  ),
  Dataset(
    id: 'area',
    higherPrompt: 'Quale paese è più grande?',
    orderPrompt: 'Dal più grande al più piccolo',
    unit: 'km²',
    items: [
      ('Russia', 17098000), ('Canada', 9985000), ('Cina', 9597000), ('Brasile', 8516000),
      ('Australia', 7692000), ('India', 3287000), ('Argentina', 2780000), ('Algeria', 2382000),
      ('Messico', 1964000), ('Egitto', 1002000), ('Francia', 552000), ('Spagna', 506000),
      ('Svezia', 450000), ('Giappone', 378000), ('Germania', 357000), ('Italia', 302000),
      ('Regno Unito', 243000), ('Grecia', 132000), ('Islanda', 103000), ('Portogallo', 92000),
      ('Austria', 84000), ('Irlanda', 70000), ('Svizzera', 41000), ('Belgio', 31000),
    ],
  ),
  Dataset(
    id: 'peak',
    higherPrompt: 'Quale montagna è più alta?',
    orderPrompt: 'Dalla più alta alla più bassa',
    unit: 'm',
    items: [
      ('Everest', 8849), ('K2', 8611), ('Aconcagua', 6961), ('Denali', 6190),
      ('Kilimanjaro', 5895), ('Elbrus', 5642), ('Monte Bianco', 4806), ('Monte Rosa', 4634),
      ('Cervino', 4478), ('Fuji', 3776), ('Etna', 3357), ('Olimpo', 2918),
      ('Vesuvio', 1281),
    ],
    minRatio: 1.06,
  ),
  Dataset(
    id: 'north',
    higherPrompt: 'Quale città è più a nord?',
    orderPrompt: 'Dalla più a nord alla più a sud',
    unit: '° N',
    items: [
      ('Reykjavík', 64.1), ('Helsinki', 60.2), ('Oslo', 59.9), ('Mosca', 55.8),
      ('Berlino', 52.5), ('Londra', 51.5), ('Parigi', 48.9), ('Milano', 45.5),
      ('Montréal', 45.5), ('Roma', 41.9), ('New York', 40.7), ('Madrid', 40.4),
      ('Pechino', 39.9), ('Lisbona', 38.7), ('Atene', 38.0), ('Tokyo', 35.7),
      ('Il Cairo', 30.0), ('Dubai', 25.2),
    ],
    minDiff: 0.6,
    format: _latitude,
  ),
  Dataset(
    id: 'river',
    higherPrompt: 'Quale fiume è più lungo?',
    orderPrompt: 'Dal più lungo al più corto',
    unit: 'km',
    items: [
      ('Nilo', 6650), ('Yangtze', 6300), ('Mississippi', 3730), ('Volga', 3530),
      ('Danubio', 2850), ('Reno', 1230), ('Loira', 1006), ('Senna', 777),
      ('Po', 652), ('Tevere', 405), ('Tamigi', 346), ('Arno', 241),
    ],
  ),
  Dataset(
    id: 'year',
    higherPrompt: 'Quale evento è più recente?',
    orderPrompt: 'Dal più recente al più antico',
    unit: '',
    items: [
      ('Fondazione di Roma', -753), ("Caduta dell'Impero romano d'Occidente", 476),
      ('Stampa a caratteri mobili di Gutenberg', 1455), ("Arrivo di Colombo in America", 1492),
      ('Rivoluzione francese', 1789), ("Unità d'Italia", 1861), ('Affondamento del Titanic', 1912),
      ('Scoperta della penicillina', 1928), ("Primo uomo sulla Luna", 1969),
      ('Caduta del muro di Berlino', 1989), ("Arrivo dell'euro in tasca", 2002), ('Primo iPhone', 2007),
    ],
    minDiff: 15,
    format: _year,
  ),
];

String _millions(num v) {
  if (v < 1) return '${(v * 1000).round()} mila abitanti';
  if (v != v.roundToDouble()) return '${v.toStringAsFixed(1).replaceAll('.', ',')} milioni';
  return '${_thousands(v)} milioni';
}

String _latitude(num v) => '${v.toStringAsFixed(1).replaceAll('.', ',')}° N';
