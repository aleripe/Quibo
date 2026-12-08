import 'dart:math';

import 'challenge.dart';
import 'content/geo_types.dart';
import 'modes.dart';
import 'text_match.dart';

/// Dati della seconda fase (voto/scommessa), costruiti dall'host.
class Stage2 {
  Stage2({required this.options, required this.authors, this.correct = const {}, this.ids = const []});

  /// Etichette mostrate ai giocatori.
  final List<String> options;

  /// Per ogni opzione, chi l'ha scritta (Bluff) o chi ha dato quel numero (Scommessa).
  final List<List<String>> authors;

  /// Indici delle opzioni "giuste" (la verità nel Bluff, le più vicine nella Scommessa).
  final Set<int> correct;

  /// Impostore: id del giocatore per ogni opzione.
  final List<String> ids;
}

/// Calcola i punti di una sfida.
/// [a0]: risposte della prima fase, [elapsed]: tempi di risposta, [a1]: voti della seconda fase.
Reveal scoreChallenge(
  Challenge c,
  Map<String, Object> a0,
  Map<String, int> elapsed, {
  Map<String, Object> a1 = const {},
  Stage2? stage2,
  Set<String> rejected = const {},
  Set<String> foundTruth = const {},
}) {
  final pts = <String, int>{};
  List<int>? counts;
  Map<String, Object?>? extra;

  int speed(String id) {
    final win = max(1, c.answerWindowMs);
    final t = elapsed[id] ?? win;
    return (500 * (1 - t / win)).clamp(0, 500).round();
  }

  switch (c.kind) {
    case AnswerKind.choice:
      a0.forEach((id, a) => pts[id] = a == c.answer ? 500 + speed(id) : 0);

    case AnswerKind.number:
      final target = c.answer as num;
      final dist = {for (final e in a0.entries) e.key: ((e.value as num) - target).abs()};
      final ranked = rankPoints(dist);
      final exactTol = c.mode == GameMode.distance ? max(10, target * 0.02) : 0;
      dist.forEach((id, d) => pts[id] = ranked[id]! + (d <= exactTol ? 500 : 0));

    case AnswerKind.order:
      final sol = (c.answer as List).cast<int>();
      a0.forEach((id, a) {
        final l = (a as List).cast<int>();
        var ok = 0;
        for (var i = 0; i < sol.length; i++) {
          if (l[i] == sol[i]) ok++;
        }
        pts[id] = ok * 200 + (ok == sol.length ? 200 : 0);
      });

    case AnswerKind.text:
      final exact = c.mode == GameMode.anagram;
      final clueMs = c.visual?['clueMs'] as int?;
      final correct = <String, bool>{};
      a0.forEach((id, a) {
        final ok = matches(a as String, c.accepted, exact: exact);
        correct[id] = ok;
        if (!ok) {
          pts[id] = 0;
        } else if (clueMs != null) {
          // Chi sono?: vale di più chi risponde con meno indizi.
          final clue = min(4, (elapsed[id] ?? 0) ~/ clueMs);
          pts[id] = 1000 - 180 * clue;
        } else {
          pts[id] = 500 + speed(id);
        }
      });
      extra = {'correct': correct};

    case AnswerKind.map:
      final t = (c.answer as List).cast<num>();
      final k = switch (c.mode) {
        GameMode.whereItaly => 60.0,
        GameMode.whereEurope => 250.0,
        _ => 900.0,
      };
      final km = <String, int>{};
      a0.forEach((id, a) {
        final p = (a as List).cast<num>();
        final d = haversineKm(t[0].toDouble(), t[1].toDouble(), p[0].toDouble(), p[1].toDouble());
        km[id] = d.round();
        pts[id] = (1000 * exp(-d / k)).round();
      });
      extra = {'km': km};

    case AnswerKind.puzzle:
      final solved = <String, num>{};
      a0.forEach((id, a) {
        final m = a as Map;
        if (m['ok'] == true) {
          solved[id] = (m['steps'] as int) * 100000 + (m['ms'] as int);
        } else {
          pts[id] = (m['progress'] as int) * 100;
        }
      });
      final ranked = rankPoints(solved);
      ranked.forEach((id, r) => pts[id] = 500 + r ~/ 2);

    case AnswerKind.categories:
      final letter = normalize(c.visual?['letter'] as String? ?? '');
      final n = c.options.length;
      final valid = <String, List<String?>>{};
      a0.forEach((id, a) {
        final l = (a as List).cast<String>();
        valid[id] = [
          for (var i = 0; i < n; i++)
            () {
              final w = normalize(l[i]);
              final ok = w.length >= 2 && w.startsWith(letter) && !rejected.contains('$id:$i');
              return ok ? w : null;
            }(),
        ];
      });
      for (final id in a0.keys) {
        pts[id] = 0;
      }
      for (var i = 0; i < n; i++) {
        final freq = <String, int>{};
        for (final v in valid.values) {
          final w = v[i];
          if (w != null) freq[w] = (freq[w] ?? 0) + 1;
        }
        valid.forEach((id, v) {
          final w = v[i];
          if (w != null) pts[id] = pts[id]! + (freq[w]! > 1 ? 50 : 100);
        });
      }
      extra = {'rejected': rejected.toList()};

    case AnswerKind.bluff:
      final s = stage2!;
      final truth = s.correct.isEmpty ? -1 : s.correct.first;
      final fooled = <String, int>{};
      for (final id in {...a0.keys, ...a1.keys}) {
        pts[id] = foundTruth.contains(id) ? 500 : 0;
      }
      a1.forEach((voter, v) {
        final i = v as int;
        if (i == truth) {
          pts[voter] = (pts[voter] ?? 0) + 500;
        } else {
          for (final author in s.authors[i]) {
            if (author == voter) continue;
            pts[author] = (pts[author] ?? 0) + 300;
            fooled[author] = (fooled[author] ?? 0) + 1;
          }
        }
      });
      counts = List.filled(s.options.length, 0);
      for (final v in a1.values) {
        counts[v as int]++;
      }
      extra = {'options': s.options, 'authors': s.authors, 'truth': truth, 'fooled': fooled, 'foundTruth': foundTruth.toList()};

    case AnswerKind.wager:
      final s = stage2!;
      final target = c.answer as num;
      final dist = {for (final e in a0.entries) e.key: ((e.value as num) - target).abs()};
      final ranked = rankPoints(dist);
      for (final id in {...a0.keys, ...a1.keys}) {
        pts[id] = (ranked[id] ?? 0) ~/ 2;
      }
      a1.forEach((voter, v) {
        if (s.correct.contains(v as int)) pts[voter] = (pts[voter] ?? 0) + 500;
      });
      counts = List.filled(s.options.length, 0);
      for (final v in a1.values) {
        counts[v as int]++;
      }
      extra = {'options': s.options, 'best': s.correct.toList()};

    case AnswerKind.live:
      break;

    case AnswerKind.impostor:
      final s = stage2!;
      final impostor = c.answer as String;
      counts = List.filled(s.options.length, 0);
      for (final v in a1.values) {
        counts[v as int]++;
      }
      final top = counts.isEmpty ? 0 : counts.reduce(max);
      final topIds = [for (var i = 0; i < counts.length; i++) if (counts[i] == top && top > 0) s.ids[i]];
      final caught = topIds.length == 1 && topIds.first == impostor;
      for (final id in s.ids) {
        pts[id] = 0;
      }
      if (caught) {
        a1.forEach((voter, v) {
          if (s.ids[v as int] == impostor && voter != impostor) pts[voter] = 500;
        });
      } else {
        pts[impostor] = 1000;
      }
      extra = {'impostor': impostor, 'caught': caught, 'ids': s.ids, 'options': s.options};
  }

  final allAnswers = <String, Object?>{...a0};
  if (c.hasStage2) {
    allAnswers
      ..clear()
      ..addAll({for (final e in a0.entries) e.key: e.value})
      ..addAll({for (final e in a1.entries) '${e.key}#2': e.value});
  }

  return Reveal(answer: c.answer, note: c.note, answers: allAnswers, points: pts, counts: counts, extra: extra);
}

/// Punti in base alla classifica (valore più basso = migliore): da 1000 a 200, pari merito condiviso.
Map<String, int> rankPoints(Map<String, num> metric) {
  final ids = metric.keys.toList()..sort((a, b) => metric[a]!.compareTo(metric[b]!));
  final n = ids.length;
  final out = <String, int>{};
  var rank = 0;
  for (var i = 0; i < n; i++) {
    if (i > 0 && metric[ids[i]] != metric[ids[i - 1]]) rank = i;
    out[ids[i]] = n == 1 ? 1000 : (1000 - rank * 800 / (n - 1)).round();
  }
  return out;
}
