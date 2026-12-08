import 'dart:math';

import 'challenge.dart';
import 'content/cities.dart';
import 'content/countries.dart';
import 'content/datasets.dart';
import 'content/geo_types.dart';
import 'content/pack.dart';
import 'generated_questions.dart';
import 'modes.dart';

/// Stato del generatore per una partita: evita di ripetere i contenuti.
class GenContext {
  GenContext(this.rng, this.pack);

  final Random rng;

  /// Contenuti nella lingua scelta dall'host.
  ContentPack pack;

  /// Da chiamare quando si cambia lingua: i contenuti già usati non valgono più.
  void resetUsed() => _used.clear();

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
      GameMode.diamant ||
      GameMode.doubleOrNothing ||
      GameMode.deal ||
      GameMode.hotPotato ||
      GameMode.lastStanding ||
      GameMode.battleship ||
      GameMode.merchant ||
      GameMode.conquest =>
        throw StateError('${mode.name} è un gioco lungo: non genera sfide'),
    };

// ------------------------------------------------------------------ cultura

Challenge _quiz(GenContext g) {
  if (useGenerated(g, g.pack.quiz.length)) return generatedQuiz(g);
  final (text, options, correct) = g.pickFrom('quiz', g.pack.quiz);
  final (opts, ans) = g.shuffle(options, correct);
  return Challenge(mode: GameMode.quiz, prompt: text, options: opts, answer: ans);
}

Challenge _trueFalse(GenContext g) {
  if (useGenerated(g, g.pack.trueFalse.length)) return generatedTrueFalse(g);
  final (text, isTrue, note) = g.pickFrom('tf', g.pack.trueFalse);
  return Challenge(
    mode: GameMode.trueFalse,
    prompt: text,
    options: [g.pack.s('tf_true'), g.pack.s('tf_false')],
    answer: isTrue ? 0 : 1,
    note: note.isEmpty ? null : note,
    timeMs: 9000,
  );
}

Challenge _estimate(GenContext g, GameMode mode) {
  if (useGenerated(g, g.pack.estimate.length)) return generatedEstimate(g, mode);
  final (text, value, unit) = g.pickFrom('est', g.pack.estimate);
  return Challenge(mode: mode, prompt: text, answer: value, unit: unit, timeMs: 20000, stage2TimeMs: 20000);
}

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
  final d = g.pack.datasets[g.rng.nextInt(g.pack.datasets.length)];
  final pair = _distinctSample(d, 2, g.rng);
  final a = pair[0];
  final b = pair[1];
  return Challenge(
    mode: GameMode.higherLower,
    prompt: d.higherPrompt,
    options: [a.$1, b.$1],
    answer: a.$2 > b.$2 ? 0 : 1,
    note: '${a.$1}: ${d.show(a.$2, g.pack)} · ${b.$1}: ${d.show(b.$2, g.pack)}',
    timeMs: 9000,
  );
}

Challenge _order(GenContext g) {
  final d = g.pack.datasets[g.rng.nextInt(g.pack.datasets.length)];
  final items = _distinctSample(d, 4, g.rng)..shuffle(g.rng);
  final solution = List.generate(items.length, (i) => i)..sort((x, y) => items[y].$2.compareTo(items[x].$2));
  return Challenge(
    mode: GameMode.order,
    prompt: d.orderPrompt,
    options: [for (final it in items) it.$1],
    answer: solution,
    note: [for (final i in solution) '${items[i].$1}: ${d.show(items[i].$2, g.pack)}'].join('\n'),
    timeMs: 25000,
  );
}

Challenge _intruder(GenContext g) {
  if (useGenerated(g, g.pack.intruder.length)) return generatedIntruder(g);
  final (opts, odd, note) = g.pickFrom('odd', g.pack.intruder);
  final (shuffled, ans) = g.shuffle(opts, odd);
  return Challenge(mode: GameMode.intruder, prompt: g.pack.s('intruder_prompt'), options: shuffled, answer: ans, note: note);
}

// ------------------------------------------------------------------ geografia

final List<Country> _flagCountries = [for (final c in countries) if (c.flag) c];
final List<Country> _capitalCountries = [for (final c in countries) if (c.sovereign && c.hasCapital) c];
final List<Country> _shapeCountries = [
  for (final c in countries) if (c.sovereign && c.area >= 15000 && shapeCodes.contains(c.code)) c,
];

Challenge _flags(GenContext g) {
  final c = g.pickFrom('flags', _flagCountries);
  // Distrattori dallo stesso continente: così non basta riconoscere la zona del mondo.
  final same = [for (final o in _flagCountries) if (o.cont == c.cont && o.code != c.code) o]..shuffle(g.rng);
  final rest = [for (final o in _flagCountries) if (o.cont != c.cont) o]..shuffle(g.rng);
  final distractors = [...same, ...rest].take(3).map((o) => g.pack.countryName(o.code)).toList();
  final (opts, ans) = g.shuffle([g.pack.countryName(c.code), ...distractors], 0);
  return Challenge(
    mode: GameMode.flags,
    prompt: g.pack.s('flag_prompt'),
    options: opts,
    answer: ans,
    visual: {'type': 'flag', 'code': c.code},
  );
}

Challenge _capitals(GenContext g) {
  final c = g.pickFrom('capitals', _capitalCountries);
  final n = g.pack.country(c.code)!;
  if (g.rng.nextDouble() < 0.7) {
    return Challenge(
      mode: GameMode.capitals,
      prompt: g.pack.s('capital_of'),
      visual: {'type': 'place', 'text': n.name, 'flag': c.code},
      accepted: n.acceptedCapitals,
      answer: n.capital,
      timeMs: 20000,
    );
  }
  return Challenge(
    mode: GameMode.capitals,
    prompt: g.pack.s('capital_whose'),
    visual: {'type': 'place', 'text': n.capital},
    accepted: n.acceptedNames,
    answer: n.name,
    timeMs: 20000,
  );
}

final Map<int, List<City>> _citiesByScope = {
  for (final bit in [1, 2, 4]) bit: [for (final c in cities) if (c.inScope(bit)) c],
};

Challenge _where(GenContext g, GameMode mode, int bit, String region) {
  final c = g.pickFrom('where$bit', _citiesByScope[bit]!);
  final name = g.pack.cityName(c);
  final country = bit == 1 ? null : g.pack.countryName(c.country);
  return Challenge(
    mode: mode,
    prompt: g.pack.s('where', {'city': name}),
    visual: {'type': 'map', 'region': region, if (country != null && bit == 4) 'hint': country},
    answer: [c.lat, c.lon],
    note: country == null ? name : '$name · $country',
    timeMs: bit == 4 ? 25000 : 20000,
  );
}

Challenge _shapes(GenContext g) {
  final c = g.pickFrom('shapes', _shapeCountries);
  final n = g.pack.country(c.code)!;
  return Challenge(
    mode: GameMode.shapes,
    prompt: g.pack.s('shape_prompt'),
    visual: {'type': 'shape', 'code': c.code},
    accepted: n.acceptedNames,
    answer: n.name,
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
  } while (km < minKm || a.key == b.key);
  return Challenge(
    mode: GameMode.distance,
    prompt: g.pack.s('distance', {'a': g.pack.cityName(a), 'b': g.pack.cityName(b)}),
    answer: (km / 10).round() * 10,
    unit: g.pack.s('km'),
    timeMs: 20000,
  );
}

// ------------------------------------------------------------------ parole e deduzione

Challenge _anagram(GenContext g) {
  final word = g.pickFrom('anagram', g.pack.anagram);
  final letters = word.split('');
  var scrambled = word;
  for (var t = 0; t < 30 && scrambled == word; t++) {
    letters.shuffle(g.rng);
    scrambled = letters.join();
  }
  return Challenge(
    mode: GameMode.anagram,
    prompt: g.pack.s('anagram_prompt'),
    visual: {'type': 'letters', 'text': scrambled},
    accepted: [word],
    answer: word,
    timeMs: 30000,
  );
}

Challenge _whoAmI(GenContext g) {
  final (answer, aliases, clues) = g.pickFrom('who', g.pack.whoAmI);
  const clueMs = 7000;
  return Challenge(
    mode: GameMode.whoAmI,
    prompt: g.pack.s('whoami_prompt'),
    visual: {'type': 'clues', 'clues': clues, 'clueMs': clueMs},
    accepted: [answer, ...aliases],
    answer: answer,
    timeMs: clueMs * clues.length + 6000,
  );
}

Challenge _connections(GenContext g) {
  final groups = g.pickFrom('conn', g.pack.connections);
  return Challenge(
    mode: GameMode.connections,
    prompt: g.pack.s('conn_prompt'),
    visual: {
      'type': 'connections',
      'seed': g.rng.nextInt(1 << 30),
      'groups': [for (final (name, words) in groups) {'name': name, 'words': words}],
    },
    timeMs: 180000,
  );
}

Challenge _categories(GenContext g) {
  final letter = g.pack.letters[g.rng.nextInt(g.pack.letters.length)];
  final cats = (List.of(g.pack.categories)..shuffle(g.rng)).take(5).toList();
  return Challenge(
    mode: GameMode.categories,
    prompt: g.pack.s('categories_prompt', {'letter': letter}),
    options: cats,
    visual: {'type': 'letter', 'letter': letter},
    timeMs: 90000,
  );
}

Challenge _wordle(GenContext g) {
  final word = g.pickFrom('wordle', g.pack.wordle);
  return Challenge(
    mode: GameMode.wordle,
    prompt: g.pack.s('wordle_prompt'),
    visual: {'type': 'wordle', 'word': word, 'lang': g.pack.lang},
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
    prompt: g.pack.s('memory_prompt'),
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
    prompt: g.pack.s('jigsaw_prompt'),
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
    prompt: g.pack.s('slide_prompt'),
    visual: {'type': 'slide', 'n': n, 'tiles': tiles},
    timeMs: n == 3 ? 120000 : 240000,
  );
}

Challenge _simon(GenContext g) => Challenge(
      mode: GameMode.simon,
      prompt: g.pack.s('simon_prompt'),
      visual: {'type': 'simon', 'seed': g.rng.nextInt(1 << 30)},
      timeMs: 150000,
    );

// ------------------------------------------------------------------ sociali

Challenge _bluff(GenContext g) {
  final (text, truth, aliases) = g.pickFrom('bluff', g.pack.bluff);
  return Challenge(
    mode: GameMode.bluff,
    prompt: text,
    accepted: [truth, ...aliases],
    answer: truth,
    timeMs: 50000,
    stage2TimeMs: 25000,
  );
}

Challenge _impostor(GenContext g) {
  final (word, fake) = g.pickFrom('impostor', g.pack.impostor);
  final impostor = g.players.isEmpty ? '' : g.players[g.rng.nextInt(g.players.length)].$1;
  return Challenge(
    mode: GameMode.impostor,
    prompt: g.pack.s('impostor_prompt'),
    visual: {'type': 'impostor'},
    answer: impostor,
    note: g.pack.s('impostor_note', {'word': word, 'fake': fake}),
    accepted: [word, fake],
    timeMs: 150000,
    stage2TimeMs: 30000,
  );
}
