import 'dart:math';

import 'challenge.dart';
import 'content/cities.dart';
import 'content/countries.dart';
import 'content/datasets.dart';
import 'content/facts.dart';
import 'content/facts_more.dart';
import 'content/geo_types.dart';
import 'content/quiz_more.dart';
import 'content/truefalse_more.dart';
import 'content/whoami_more.dart';
import 'content/words.dart';
import 'content/words_more.dart';
import 'modes.dart';
import 'questions.dart';

/// Stato del generatore per una partita: evita di ripetere i contenuti.
class GenContext {
  GenContext(this.rng);

  final Random rng;

  /// Giocatori collegati (id, nome).
  List<(String, String)> players = [];

  final Map<String, Set<int>> _used = {};

  /// Un indice in [0, n) non ancora uscito per [key]; ricomincia quando li ha usati tutti.
  int pick(String key, int n) {
    final used = _used.putIfAbsent(key, () => <int>{});
    if (used.length >= n) used.clear();
    int i;
    do {
      i = rng.nextInt(n);
    } while (used.contains(i));
    used.add(i);
    return i;
  }

  T pickFrom<T>(String key, List<T> list) => list[pick(key, list.length)];

  /// Mescola le opzioni e restituisce dove è finita quella giusta.
  (List<String>, int) shuffle(List<String> options, int correct) {
    final idx = List.generate(options.length, (i) => i)..shuffle(rng);
    return ([for (final i in idx) options[i]], idx.indexOf(correct));
  }
}

Challenge generateChallenge(GameMode mode, GenContext g) => switch (mode) {
      GameMode.quiz => _quiz(g),
      GameMode.trueFalse => _trueFalse(g),
      GameMode.estimate => _estimate(g, GameMode.estimate),
      GameMode.higherLower => _higherLower(g),
      GameMode.order => _order(g),
      GameMode.intruder => _intruder(g),
      GameMode.flags => _flags(g),
      GameMode.capitals => _capitals(g),
      GameMode.whereItaly => _where(g, GameMode.whereItaly, 1, 'italy'),
      GameMode.whereEurope => _where(g, GameMode.whereEurope, 2, 'europe'),
      GameMode.whereWorld => _where(g, GameMode.whereWorld, 4, 'world'),
      GameMode.shapes => _shapes(g),
      GameMode.distance => _distance(g),
      GameMode.anagram => _anagram(g),
      GameMode.whoAmI => _whoAmI(g),
      GameMode.connections => _connections(g),
      GameMode.categories => _categories(g),
      GameMode.wordle => _wordle(g),
      GameMode.memory => _memory(g),
      GameMode.jigsaw => _jigsaw(g),
      GameMode.slide => _slide(g),
      GameMode.simon => _simon(g),
      GameMode.bluff => _bluff(g),
      GameMode.impostor => _impostor(g),
      GameMode.wager => _estimate(g, GameMode.wager),
    };

// ------------------------------------------------------------------ cultura

final List<(String, List<String>, int)> _quizAll = [
  for (final q in questionBank) (q.text, q.options, q.correct),
  ...quizMore,
];

Challenge _quiz(GenContext g) {
  final (text, options, correct) = g.pickFrom('quiz', _quizAll);
  final (opts, ans) = g.shuffle(options, correct);
  return Challenge(mode: GameMode.quiz, prompt: text, options: opts, answer: ans);
}

final _tfAll = [...trueFalseBank, ...trueFalseMore];

Challenge _trueFalse(GenContext g) {
  final (text, isTrue, note) = g.pickFrom('tf', _tfAll);
  return Challenge(
    mode: GameMode.trueFalse,
    prompt: text,
    options: const ['Vero', 'Falso'],
    answer: isTrue ? 0 : 1,
    note: note,
    timeMs: 9000,
  );
}

final _estimateAll = [...estimateBank, ...estimateMore];

Challenge _estimate(GenContext g, GameMode mode) {
  final (text, value, unit) = g.pickFrom('est', _estimateAll);
  return Challenge(mode: mode, prompt: text, answer: value, unit: unit, timeMs: 20000, stage2TimeMs: 20000);
}

/// Dataset generati da paesi e città, più quelli scritti a mano.
final List<Dataset> _allDatasets = [
  ...datasets,
  Dataset(
    id: 'pop',
    higherPrompt: 'Quale paese ha più abitanti?',
    orderPrompt: 'Dal più popoloso al meno popoloso',
    unit: 'milioni',
    items: [for (final c in countries) if (c.sovereign && c.pop >= 1) (c.name, c.pop)],
    minRatio: 1.3,
    format: millionsLabel,
  ),
  Dataset(
    id: 'area',
    higherPrompt: 'Quale paese è più grande?',
    orderPrompt: 'Dal più grande al più piccolo',
    unit: 'km²',
    items: [for (final c in countries) if (c.sovereign && c.area >= 20000) (c.name, c.area)],
    minRatio: 1.3,
  ),
  Dataset(
    id: 'north',
    higherPrompt: 'Quale città è più a nord?',
    orderPrompt: 'Dalla più a nord alla più a sud',
    unit: '°',
    items: [for (final c in cities) if (c.scope & 6 != 0) (c.name, c.lat)],
    minDiff: 0.8,
    format: latitudeLabel,
  ),
  Dataset(
    id: 'north_it',
    higherPrompt: 'Quale città italiana è più a nord?',
    orderPrompt: 'Dalla più a nord alla più a sud',
    unit: '°',
    items: [for (final c in cities) if (c.scope & 1 != 0) (c.name, c.lat)],
    minDiff: 0.4,
    format: latitudeLabel,
  ),
  Dataset(
    id: 'east',
    higherPrompt: 'Quale città è più a est?',
    orderPrompt: 'Da est a ovest',
    unit: '°',
    items: [for (final c in cities) if (c.scope & 2 != 0) (c.name, c.lon)],
    minDiff: 1.0,
    format: (v) => '${v.abs().toStringAsFixed(1).replaceAll('.', ',')}° ${v >= 0 ? 'E' : 'O'}',
  ),
];

/// Sceglie [k] elementi del dataset tutti "abbastanza diversi" tra loro.
List<(String, num)> _distinctSample(Dataset d, int k, Random rng) {
  for (var attempt = 0; attempt < 300; attempt++) {
    final pool = List.of(d.items)..shuffle(rng);
    final chosen = <(String, num)>[];
    for (final it in pool) {
      if (chosen.every((c) => c.$1 != it.$1 && d.distinct(c.$2, it.$2))) chosen.add(it);
      if (chosen.length == k) return chosen;
    }
  }
  return d.items.take(k).toList();
}

Challenge _higherLower(GenContext g) {
  final d = _allDatasets[g.rng.nextInt(_allDatasets.length)];
  final pair = _distinctSample(d, 2, g.rng);
  final a = pair[0];
  final b = pair[1];
  return Challenge(
    mode: GameMode.higherLower,
    prompt: d.higherPrompt,
    options: [a.$1, b.$1],
    answer: a.$2 > b.$2 ? 0 : 1,
    note: '${a.$1}: ${d.show(a.$2)} · ${b.$1}: ${d.show(b.$2)}',
    timeMs: 9000,
  );
}

Challenge _order(GenContext g) {
  final d = _allDatasets[g.rng.nextInt(_allDatasets.length)];
  final items = _distinctSample(d, 4, g.rng)..shuffle(g.rng);
  final solution = List.generate(items.length, (i) => i)..sort((x, y) => items[y].$2.compareTo(items[x].$2));
  return Challenge(
    mode: GameMode.order,
    prompt: d.orderPrompt,
    options: [for (final it in items) it.$1],
    answer: solution,
    note: [for (final i in solution) '${items[i].$1}: ${d.show(items[i].$2)}'].join('\n'),
    timeMs: 25000,
  );
}

final _intruderAll = [...intruderBank, ...intruderMore];

Challenge _intruder(GenContext g) {
  final (opts, odd, note) = g.pickFrom('odd', _intruderAll);
  final (shuffled, ans) = g.shuffle(opts, odd);
  return Challenge(mode: GameMode.intruder, prompt: 'Chi è l\'intruso?', options: shuffled, answer: ans, note: note);
}

// ------------------------------------------------------------------ geografia

final List<Country> _flagCountries = [for (final c in countries) if (c.flag) c];
final List<Country> _capitalCountries = [for (final c in countries) if (c.sovereign && c.capital != null) c];
final List<Country> _shapeCountries = [
  for (final c in countries) if (c.sovereign && c.area >= 15000 && shapeCodes.contains(c.code)) c,
];

Challenge _flags(GenContext g) {
  final c = g.pickFrom('flags', _flagCountries);
  // Distrattori dallo stesso continente: così non basta riconoscere la zona del mondo.
  final same = [for (final o in _flagCountries) if (o.cont == c.cont && o.code != c.code) o]..shuffle(g.rng);
  final rest = [for (final o in _flagCountries) if (o.cont != c.cont) o]..shuffle(g.rng);
  final distractors = [...same, ...rest].take(3).map((o) => o.name).toList();
  final (opts, ans) = g.shuffle([c.name, ...distractors], 0);
  return Challenge(
    mode: GameMode.flags,
    prompt: 'Di quale paese è questa bandiera?',
    options: opts,
    answer: ans,
    visual: {'type': 'flag', 'code': c.code},
  );
}

Challenge _capitals(GenContext g) {
  final c = g.pickFrom('capitals', _capitalCountries);
  if (g.rng.nextDouble() < 0.7) {
    return Challenge(
      mode: GameMode.capitals,
      prompt: 'Qual è la capitale?',
      visual: {'type': 'place', 'text': c.name, 'flag': c.code},
      accepted: c.acceptedCapitals,
      answer: c.capital,
      timeMs: 20000,
    );
  }
  return Challenge(
    mode: GameMode.capitals,
    prompt: 'Di quale paese è la capitale?',
    visual: {'type': 'place', 'text': c.capital},
    accepted: c.acceptedNames,
    answer: c.name,
    timeMs: 20000,
  );
}

final Map<int, List<City>> _citiesByScope = {
  for (final bit in [1, 2, 4]) bit: [for (final c in cities) if (c.inScope(bit)) c],
};

Challenge _where(GenContext g, GameMode mode, int bit, String region) {
  final list = _citiesByScope[bit]!;
  final c = g.pickFrom('where$bit', list);
  final country = bit == 1 ? null : countries.where((k) => k.code == c.country).firstOrNull?.name;
  return Challenge(
    mode: mode,
    prompt: 'Dov\'è ${c.name}?',
    visual: {'type': 'map', 'region': region, if (country != null && bit == 4) 'hint': country},
    answer: [c.lat, c.lon],
    note: country == null ? c.name : '${c.name} · $country',
    timeMs: bit == 4 ? 25000 : 20000,
  );
}

Challenge _shapes(GenContext g) {
  final c = g.pickFrom('shapes', _shapeCountries);
  return Challenge(
    mode: GameMode.shapes,
    prompt: 'Che paese è?',
    visual: {'type': 'shape', 'code': c.code},
    accepted: c.acceptedNames,
    answer: c.name,
    timeMs: 25000,
  );
}

Challenge _distance(GenContext g) {
  final italy = g.rng.nextDouble() < 0.3;
  final pool = italy ? _citiesByScope[1]! : [for (final c in cities) if (c.scope & 6 != 0) c];
  final minKm = italy ? 150.0 : 400.0;
  late City a, b;
  late double km;
  do {
    a = pool[g.rng.nextInt(pool.length)];
    b = pool[g.rng.nextInt(pool.length)];
    km = haversineKm(a.lat, a.lon, b.lat, b.lon);
  } while (km < minKm || a.name == b.name);
  final rounded = (km / 10).round() * 10;
  return Challenge(
    mode: GameMode.distance,
    prompt: 'Quanti km in linea d\'aria tra ${a.name} e ${b.name}?',
    answer: rounded,
    unit: 'km',
    timeMs: 20000,
  );
}

// ------------------------------------------------------------------ parole e deduzione

final _anagramAll = {...anagramWords, ...anagramMore}.toList();

Challenge _anagram(GenContext g) {
  final word = g.pickFrom('anagram', _anagramAll);
  final letters = word.split('');
  var scrambled = word;
  for (var t = 0; t < 30 && scrambled == word; t++) {
    letters.shuffle(g.rng);
    scrambled = letters.join();
  }
  return Challenge(
    mode: GameMode.anagram,
    prompt: 'Ricomponi la parola',
    visual: {'type': 'letters', 'text': scrambled},
    accepted: [word],
    answer: word,
    timeMs: 30000,
  );
}

final _whoAll = [...whoAmIBank, ...whoAmIMore];

Challenge _whoAmI(GenContext g) {
  final (answer, aliases, clues) = g.pickFrom('who', _whoAll);
  const clueMs = 7000;
  return Challenge(
    mode: GameMode.whoAmI,
    prompt: 'Chi sono?',
    visual: {'type': 'clues', 'clues': clues, 'clueMs': clueMs},
    accepted: [answer, ...aliases],
    answer: answer,
    timeMs: clueMs * clues.length + 6000,
  );
}

final _connAll = [...connectionsBank, ...connectionsMore];

Challenge _connections(GenContext g) {
  final groups = g.pickFrom('conn', _connAll);
  return Challenge(
    mode: GameMode.connections,
    prompt: 'Trova i 4 gruppi',
    visual: {
      'type': 'connections',
      'seed': g.rng.nextInt(1 << 30),
      'groups': [for (final (name, words) in groups) {'name': name, 'words': words}],
    },
    timeMs: 180000,
  );
}

Challenge _categories(GenContext g) {
  final letter = categoryLetters[g.rng.nextInt(categoryLetters.length)];
  final cats = ([...categoryBank, ...categoryMore]..shuffle(g.rng)).take(5).toList();
  return Challenge(
    mode: GameMode.categories,
    prompt: 'Lettera $letter',
    options: cats,
    visual: {'type': 'letter', 'letter': letter},
    timeMs: 90000,
  );
}

final _wordleAll = {...wordleTargets, ...wordleMore}.toList();

Challenge _wordle(GenContext g) {
  final word = g.pickFrom('wordle', _wordleAll);
  return Challenge(
    mode: GameMode.wordle,
    prompt: 'Indovina la parola',
    visual: {'type': 'wordle', 'word': word},
    answer: word,
    timeMs: 240000,
  );
}

// ------------------------------------------------------------------ rompicapo

/// Temi delle carte del Memory: emoji ben distinguibili tra loro.
const _memoryThemes = <List<String>>[
  ['🐶', '🐱', '🦊', '🐻', '🐼', '🐸', '🐵', '🦁', '🐷', '🐮', '🐔', '🐧', '🦉', '🐙', '🦄', '🐝'],
  ['🍎', '🍌', '🍇', '🍓', '🍋', '🥝', '🍑', '🍒', '🍍', '🥥', '🍉', '🥑', '🌽', '🥕', '🍆', '🍄'],
  ['⚽', '🏀', '🏈', '⚾', '🎾', '🏐', '🏉', '🎱', '🏓', '🏸', '🥊', '⛳', '🎳', '🏒', '🛹', '🎯'],
  ['🚗', '🚕', '🚌', '🚑', '🚒', '🚜', '🚲', '🛵', '🚂', '✈️', '🚀', '🚁', '⛵', '🚢', '🛸', '🚤'],
  ['🍕', '🍔', '🍟', '🌭', '🍿', '🥐', '🥨', '🧀', '🍣', '🍩', '🍪', '🎂', '🍦', '🍫', '🍝', '🥞'],
  ['☀️', '🌙', '⭐', '⚡', '❄️', '🔥', '🌈', '☔', '🌊', '🌵', '🌻', '🍁', '🌴', '🌋', '⛄', '🌪️'],
  ['🎸', '🎹', '🎺', '🎻', '🥁', '🎷', '🎤', '🎧', '📷', '💡', '🔑', '⏰', '📚', '✏️', '🎁', '🧸'],
];

Challenge _memory(GenContext g) {
  final theme = _memoryThemes[g.rng.nextInt(_memoryThemes.length)];
  // Alternanza di difficoltà: 8 o 10 coppie.
  final pairs = g.rng.nextBool() ? 8 : 10;
  final picks = (List.of(theme)..shuffle(g.rng)).take(pairs).toList();
  final cards = [...picks, ...picks]..shuffle(g.rng);
  return Challenge(
    mode: GameMode.memory,
    prompt: 'Trova tutte le coppie',
    visual: {'type': 'memory', 'cards': cards, 'cols': 4},
    timeMs: pairs == 8 ? 120000 : 150000,
  );
}

Challenge _jigsaw(GenContext g) {
  final n = g.rng.nextInt(3) == 0 ? 4 : 3;
  final order = List.generate(n * n, (i) => i);
  do {
    order.shuffle(g.rng);
  } while ([for (var i = 0; i < order.length; i++) order[i] == i].where((x) => x).length > n - 1);
  return Challenge(
    mode: GameMode.jigsaw,
    prompt: 'Ricomponi l\'immagine',
    visual: {'type': 'jigsaw', 'n': n, 'order': order, 'seed': g.rng.nextInt(1 << 30)},
    timeMs: n == 3 ? 120000 : 180000,
  );
}

/// Gioco del 15 (o dell'8): si mescola con mosse casuali partendo dalla soluzione,
/// così lo schema è sempre risolvibile.
Challenge _slide(GenContext g) {
  final n = g.rng.nextInt(5) < 3 ? 3 : 4;
  final tiles = List.generate(n * n, (i) => (i + 1) % (n * n)); // 0 = casella vuota, in fondo
  var empty = n * n - 1;
  var prev = -1;
  for (var k = 0; k < (n == 3 ? 120 : 200); k++) {
    final r = empty ~/ n, c = empty % n;
    final moves = [
      if (r > 0) empty - n,
      if (r < n - 1) empty + n,
      if (c > 0) empty - 1,
      if (c < n - 1) empty + 1,
    ]..remove(prev);
    final m = moves[g.rng.nextInt(moves.length)];
    tiles[empty] = tiles[m];
    tiles[m] = 0;
    prev = empty;
    empty = m;
  }
  return Challenge(
    mode: GameMode.slide,
    prompt: 'Rimetti in ordine i numeri',
    visual: {'type': 'slide', 'n': n, 'tiles': tiles},
    timeMs: n == 3 ? 120000 : 240000,
  );
}

Challenge _simon(GenContext g) => Challenge(
      mode: GameMode.simon,
      prompt: 'Ripeti la sequenza',
      visual: {'type': 'simon', 'seed': g.rng.nextInt(1 << 30)},
      timeMs: 150000,
    );

// ------------------------------------------------------------------ sociali

final _bluffAll = [...bluffBank, ...bluffMore];

Challenge _bluff(GenContext g) {
  final (text, truth, aliases) = g.pickFrom('bluff', _bluffAll);
  return Challenge(
    mode: GameMode.bluff,
    prompt: text,
    accepted: [truth, ...aliases],
    answer: truth,
    timeMs: 50000,
    stage2TimeMs: 25000,
  );
}

final _impostorAll = [...impostorBank, ...impostorMore];

Challenge _impostor(GenContext g) {
  final (word, fake) = g.pickFrom('impostor', _impostorAll);
  final impostor = g.players.isEmpty ? '' : g.players[g.rng.nextInt(g.players.length)].$1;
  return Challenge(
    mode: GameMode.impostor,
    prompt: 'Descrivete la vostra parola a turno, con una parola o una frase breve',
    visual: {'type': 'impostor'},
    answer: impostor,
    note: 'La parola era "$word", l\'impostore aveva "$fake"',
    accepted: [word, fake],
    timeMs: 150000,
    stage2TimeMs: 30000,
  );
}
