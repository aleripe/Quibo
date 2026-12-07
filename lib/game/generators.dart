import 'dart:math';

import 'challenge.dart';
import 'content/datasets.dart';
import 'content/facts.dart';
import 'flags.dart';
import 'modes.dart';
import 'questions.dart';

/// Stato del generatore per una partita: evita di ripetere i contenuti.
class GenContext {
  GenContext(this.rng);

  final Random rng;

  /// Giocatori collegati (id, nome), usati da "Chi è più probabile".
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

  /// Mescola le opzioni e restituisce dove è finita quella giusta.
  (List<String>, int) shuffle(List<String> options, int correct) {
    final idx = List.generate(options.length, (i) => i)..shuffle(rng);
    return ([for (final i in idx) options[i]], idx.indexOf(correct));
  }
}

Challenge generateChallenge(GameMode mode, GenContext g) => switch (mode) {
      GameMode.quiz => _quiz(g),
      GameMode.flags => _flags(g),
      GameMode.trueFalse => _trueFalse(g),
      GameMode.estimate => _estimate(g),
      GameMode.higherLower => _higherLower(g),
      GameMode.order => _order(g),
      GameMode.intruder => _intruder(g),
      GameMode.emoji => _emoji(g),
      GameMode.anagram => _anagram(g),
      GameMode.reaction => _reaction(g),
      GameMode.stroop => _stroop(g),
      GameMode.math => _math(g),
      GameMode.count => _count(g),
      GameMode.memory => _memory(g),
      GameMode.herd || GameMode.minority => _opinion(mode, g),
      GameMode.mostLikely => _mostLikely(g),
    };

Challenge _quiz(GenContext g) {
  final q = questionBank[g.pick('quiz', questionBank.length)];
  final (opts, ans) = g.shuffle(q.options, q.correct);
  return Challenge(mode: GameMode.quiz, prompt: q.text, options: opts, answer: ans);
}

Challenge _flags(GenContext g) {
  final q = flagQuestions[g.pick('flags', flagQuestions.length)];
  final (opts, ans) = g.shuffle(q.options, q.correct);
  return Challenge(
    mode: GameMode.flags,
    prompt: q.text,
    options: opts,
    answer: ans,
    visual: {'type': 'flag', 'id': q.flagId},
  );
}

Challenge _trueFalse(GenContext g) {
  final (text, isTrue, note) = trueFalseBank[g.pick('tf', trueFalseBank.length)];
  return Challenge(
    mode: GameMode.trueFalse,
    prompt: text,
    options: const ['Vero', 'Falso'],
    answer: isTrue ? 0 : 1,
    note: note,
    timeMs: 9000,
  );
}

Challenge _estimate(GenContext g) {
  final (text, value, unit) = estimateBank[g.pick('est', estimateBank.length)];
  return Challenge(mode: GameMode.estimate, prompt: text, answer: value, unit: unit, timeMs: 20000);
}

/// Sceglie [k] elementi del dataset tutti "abbastanza diversi" tra loro.
List<(String, num)> _distinctSample(Dataset d, int k, Random rng) {
  for (var attempt = 0; attempt < 300; attempt++) {
    final pool = List.of(d.items)..shuffle(rng);
    final chosen = <(String, num)>[];
    for (final it in pool) {
      if (chosen.every((c) => d.distinct(c.$2, it.$2))) chosen.add(it);
      if (chosen.length == k) return chosen;
    }
  }
  return d.items.take(k).toList();
}

Challenge _higherLower(GenContext g) {
  final d = datasets[g.rng.nextInt(datasets.length)];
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
  final d = datasets[g.rng.nextInt(datasets.length)];
  final items = _distinctSample(d, 4, g.rng)..shuffle(g.rng);
  // Soluzione: indici delle opzioni dal valore più alto al più basso.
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

Challenge _intruder(GenContext g) {
  final (opts, odd, note) = intruderBank[g.pick('odd', intruderBank.length)];
  final (shuffled, ans) = g.shuffle(opts, odd);
  return Challenge(mode: GameMode.intruder, prompt: 'Chi è l\'intruso?', options: shuffled, answer: ans, note: note);
}

Challenge _emoji(GenContext g) {
  final i = g.pick('emoji', rebusBank.length);
  final (emoji, solution, kind) = rebusBank[i];
  final others = [for (final r in rebusBank) if (r.$3 == kind && r.$2 != solution) r.$2]..shuffle(g.rng);
  final (opts, ans) = g.shuffle([solution, ...others.take(3)], 0);
  return Challenge(
    mode: GameMode.emoji,
    prompt: switch (kind) {
      RebusKind.proverb => 'Quale proverbio è?',
      RebusKind.place => 'Quale luogo è?',
      RebusKind.thing => "Che cos'è?",
    },
    options: opts,
    answer: ans,
    visual: {'type': 'emoji', 'text': emoji},
  );
}

Challenge _anagram(GenContext g) {
  final word = anagramWords[g.pick('anagram', anagramWords.length)];
  final letters = word.split('');
  var scrambled = word;
  for (var t = 0; t < 20 && scrambled == word; t++) {
    letters.shuffle(g.rng);
    scrambled = letters.join();
  }
  // Distrattori: parole di lunghezza simile, così non basta contare le lettere.
  final others = [for (final w in anagramWords) if (w != word) w]
    ..sort((a, b) => (a.length - word.length).abs().compareTo((b.length - word.length).abs()));
  final near = others.take(8).toList()..shuffle(g.rng);
  final (opts, ans) = g.shuffle([word, ...near.take(3)], 0);
  return Challenge(
    mode: GameMode.anagram,
    prompt: 'Quale parola si nasconde?',
    options: opts,
    answer: ans,
    visual: {'type': 'letters', 'text': scrambled},
  );
}

Challenge _reaction(GenContext g) {
  final delay = 1500 + g.rng.nextInt(3500);
  return Challenge(
    mode: GameMode.reaction,
    prompt: 'Tocca appena diventa verde!',
    visual: {'type': 'reaction', 'delayMs': delay},
    timeMs: delay + 3000,
  );
}

const stroopColors = <(String, int)>[
  ('Rosso', 0xFFFF1744),
  ('Blu', 0xFF2979FF),
  ('Verde', 0xFF00E676),
  ('Giallo', 0xFFFFEA00),
  ('Viola', 0xFFD500F9),
  ('Arancione', 0xFFFF9100),
];

Challenge _stroop(GenContext g) {
  final n = stroopColors.length;
  final word = g.rng.nextInt(n);
  var ink = g.rng.nextInt(n);
  while (ink == word) {
    ink = g.rng.nextInt(n);
  }
  final rest = [for (var i = 0; i < n; i++) if (i != word && i != ink) i]..shuffle(g.rng);
  final pickIdx = [ink, word, rest[0], rest[1]];
  final (opts, ans) = g.shuffle([for (final i in pickIdx) stroopColors[i].$1], 0);
  return Challenge(
    mode: GameMode.stroop,
    prompt: 'Di che COLORE è scritta la parola?',
    options: opts,
    answer: ans,
    visual: {'type': 'stroop', 'word': stroopColors[word].$1.toUpperCase(), 'color': stroopColors[ink].$2},
    timeMs: 6000,
  );
}

Challenge _math(GenContext g) {
  final r = g.rng;
  late String expr;
  late int result;
  switch (r.nextInt(4)) {
    case 0:
      final a = 12 + r.nextInt(78), b = 12 + r.nextInt(78);
      expr = '$a + $b';
      result = a + b;
    case 1:
      final a = 30 + r.nextInt(70), b = 5 + r.nextInt(a - 5);
      expr = '$a − $b';
      result = a - b;
    case 2:
      final a = 3 + r.nextInt(10), b = 3 + r.nextInt(10);
      expr = '$a × $b';
      result = a * b;
    default:
      final b = 2 + r.nextInt(9), q = 2 + r.nextInt(11);
      expr = '${b * q} ÷ $b';
      result = q;
  }
  final wrong = <int>{};
  const deltas = [1, 2, 10, -1, -2, -10, 3, -3, 11, -9];
  for (final d in List.of(deltas)..shuffle(r)) {
    final w = result + d;
    if (w >= 0 && w != result) wrong.add(w);
    if (wrong.length == 3) break;
  }
  final (opts, ans) = g.shuffle(['$result', for (final w in wrong) '$w'], 0);
  return Challenge(
    mode: GameMode.math,
    prompt: 'Quanto fa?',
    options: opts,
    answer: ans,
    visual: {'type': 'big', 'text': expr},
    timeMs: 10000,
  );
}

const _fruit = ['🍎', '🍌', '🍇', '🍓', '🍋', '🥝', '🍑', '🍒'];
const _animals = ['🐶', '🐱', '🐭', '🐰', '🦊', '🐻', '🐼', '🐸', '🐵', '🦁', '🐷', '🐮', '🐔', '🐧', '🦉', '🐙'];

Challenge _count(GenContext g) {
  final r = g.rng;
  final kinds = (List.of(_fruit)..shuffle(r)).take(4).toList();
  final target = kinds.first;
  const cells = 30;
  final n = 4 + r.nextInt(8);
  final grid = [
    for (var i = 0; i < cells; i++) i < n ? target : kinds[1 + r.nextInt(kinds.length - 1)],
  ]..shuffle(r);
  final opts = <int>{n};
  for (final d in [1, -1, 2, -2, 3]..shuffle(r)) {
    if (n + d > 0) opts.add(n + d);
    if (opts.length == 4) break;
  }
  final sorted = opts.toList()..sort();
  return Challenge(
    mode: GameMode.count,
    prompt: 'Quanti $target c\'erano?',
    options: [for (final o in sorted) '$o'],
    answer: sorted.indexOf(n),
    visual: {'type': 'grid', 'cells': grid, 'cols': 6},
    showMs: 3500,
    timeMs: 3500 + 10000,
  );
}

Challenge _memory(GenContext g) {
  final r = g.rng;
  final pool = List.of(_animals)..shuffle(r);
  final seq = pool.take(5).toList();
  final notShown = pool.skip(5).first;
  late String prompt;
  late List<String> options;
  late int answer;
  if (r.nextBool()) {
    final pos = r.nextInt(seq.length);
    final others = [for (var i = 0; i < seq.length; i++) if (i != pos) seq[i]]..shuffle(r);
    (options, answer) = g.shuffle([seq[pos], ...others.take(3)], 0);
    prompt = 'Quale animale era in posizione ${pos + 1}?';
  } else {
    final shown = List.of(seq)..shuffle(r);
    (options, answer) = g.shuffle([notShown, ...shown.take(3)], 0);
    prompt = 'Quale animale NON c\'era?';
  }
  return Challenge(
    mode: GameMode.memory,
    prompt: prompt,
    options: options,
    answer: answer,
    visual: {'type': 'sequence', 'items': seq},
    showMs: 5000,
    timeMs: 5000 + 10000,
  );
}

Challenge _opinion(GameMode mode, GenContext g) {
  final (text, opts) = opinionBank[g.pick('opinion', opinionBank.length)];
  return Challenge(mode: mode, prompt: text, options: opts, timeMs: 15000);
}

Challenge _mostLikely(GenContext g) {
  final phrase = mostLikelyBank[g.pick('likely', mostLikelyBank.length)];
  return Challenge(
    mode: GameMode.mostLikely,
    prompt: 'Chi è più probabile che $phrase?',
    options: [for (final p in g.players) p.$2],
    visual: {'type': 'players', 'ids': [for (final p in g.players) p.$1]},
    timeMs: 15000,
  );
}
