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

  String show(num v) => format?.call(v) ?? '${thousands(v)} $unit';
}

String thousands(num v) {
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
    id: 'peak',
    higherPrompt: 'Quale montagna è più alta?',
    orderPrompt: 'Dalla più alta alla più bassa',
    unit: 'm',
    items: [
      ('Everest', 8849), ('K2', 8611), ('Aconcagua', 6961), ('Denali', 6190),
      ('Kilimanjaro', 5895), ('Elbrus', 5642), ('Monte Bianco', 4806), ('Monte Rosa', 4634),
      ('Cervino', 4478), ('Fuji', 3776), ('Etna', 3357), ('Olimpo', 2918),
      ('Vesuvio', 1281), ('Kangchenjunga', 8586), ('Lhotse', 8516), ('Ararat', 5137), ('Monte Kenya', 5199),
      ('Massiccio Vinson', 4892), ('Kosciuszko', 2228), ('Teide', 3715), ('Mulhacén', 3479), ('Grossglockner', 3798),
      ('Zugspitze', 2962), ('Gran Paradiso', 4061), ('Marmolada', 3343), ('Corno Grande (Gran Sasso)', 2912),
      ('Stromboli', 924), ('Monte Amiata', 1738), ('Ben Nevis', 1345), ('Chimborazo', 6263), ('Popocatépetl', 5426),
      ('Mont Ventoux', 1909), ('Monte Cimone', 2165), ('Monte Terminillo', 2217),
    ],
    minRatio: 1.06,
  ),
  Dataset(
    id: 'river',
    higherPrompt: 'Quale fiume è più lungo?',
    orderPrompt: 'Dal più lungo al più corto',
    unit: 'km',
    items: [
      ('Nilo', 6650), ('Yangtze', 6300), ('Mississippi', 3730), ('Volga', 3530),
      ('Danubio', 2850), ('Reno', 1230), ('Loira', 1006), ('Senna', 777),
      ('Po', 652), ('Tevere', 405), ('Tamigi', 346), ('Arno', 241), ('Congo', 4700), ('Niger', 4180),
      ('Mekong', 4350), ('Gange', 2525), ('Indo', 3180), ('Ebro', 930), ('Rodano', 812), ('Elba', 1094),
      ('Vistola', 1047), ('Dnepr', 2201), ('Garonna', 529), ('Tago', 1007), ('Adige', 410), ('Piave', 220),
      ('Ticino', 248), ('Amur', 2824), ('Murray', 2508), ('Zambesi', 2574), ('Yukon', 3185),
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
      ('Battaglia di Waterloo', 1815), ('Breccia di Porta Pia', 1870), ('Inizio della Prima guerra mondiale', 1914),
      ('Fine della Seconda guerra mondiale', 1945), ('Nascita della Repubblica italiana', 1946), ('Nascita di Dante', 1265),
      ('Morte di Giulio Cesare', -44), ('Battaglia di Lepanto', 1571), ('Rivoluzione russa', 1917),
      ('Primo volo dei fratelli Wright', 1903), ('Primo Mondiale di calcio', 1930), ('Prime Olimpiadi moderne', 1896),
      ('Peste nera in Europa', 1347), ('Incoronazione di Carlo Magno', 800), ('Prima crociata', 1096),
      ('Magna Carta', 1215), ('Sacco di Roma dei Lanzichenecchi', 1527), ('Lancio dello Sputnik', 1957),
      ('Attentato alle Torri Gemelle', 2001), ('Nascita di Mozart', 1756), ("Dichiarazione d'indipendenza americana", 1776),
      ('Eruzione del Vesuvio che distrusse Pompei', 79), ('Nascita di Leonardo da Vinci', 1452),
      ('Fondazione di Google', 1998), ('Invenzione del telefono di Bell', 1876), ('Concilio di Trento (inizio)', 1545),
    ],
    minDiff: 15,
    format: _year,
  ),
];

String millionsLabel(num v) {
  if (v < 1) return '${(v * 1000).round()} mila abitanti';
  if (v != v.roundToDouble()) return '${v.toStringAsFixed(1).replaceAll('.', ',')} milioni';
  return '${thousands(v)} milioni';
}

String latitudeLabel(num v) => v >= 0
    ? '${v.toStringAsFixed(1).replaceAll('.', ',')}° N'
    : '${(-v).toStringAsFixed(1).replaceAll('.', ',')}° S';
