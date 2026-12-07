import 'dart:math';

import 'challenge.dart';
import 'modes.dart';

/// Calcola i punti di una sfida.
/// [answers]: risposte valide; [elapsedMs]: tempo di risposta dall'inizio della finestra utile.
Reveal scoreChallenge(Challenge c, Map<String, Object> answers, Map<String, int> elapsedMs) {
  final pts = <String, int>{};
  List<int>? counts;

  switch (c.kind) {
    case AnswerKind.choice:
      final win = max(1, c.answerWindowMs);
      answers.forEach((id, a) {
        if (a == c.answer) {
          final t = elapsedMs[id] ?? win;
          pts[id] = 500 + (500 * (1 - t / win)).clamp(0, 500).round();
        } else {
          pts[id] = 0;
        }
      });

    case AnswerKind.number:
      final target = c.answer as num;
      final dist = {for (final e in answers.entries) e.key: ((e.value as num) - target).abs()};
      final ranked = rankPoints(dist);
      dist.forEach((id, d) => pts[id] = ranked[id]! + (d == 0 ? 500 : 0));

    case AnswerKind.order:
      final sol = (c.answer as List).cast<int>();
      answers.forEach((id, a) {
        final l = (a as List).cast<int>();
        var ok = 0;
        for (var i = 0; i < sol.length; i++) {
          if (l[i] == sol[i]) ok++;
        }
        pts[id] = ok * 200 + (ok == sol.length ? 200 : 0);
      });

    case AnswerKind.reaction:
      final valid = <String, num>{
        for (final e in answers.entries)
          if ((e.value as int) >= 0) e.key: e.value as int,
      };
      final ranked = rankPoints(valid);
      for (final id in answers.keys) {
        pts[id] = ranked[id] ?? 0;
      }

    case AnswerKind.vote || AnswerKind.players:
      final cs = List.filled(c.options.length, 0);
      for (final a in answers.values) {
        cs[a as int]++;
      }
      counts = cs;
      final chosen = [for (var i = 0; i < cs.length; i++) if (cs[i] > 0) cs[i]];
      if (chosen.isEmpty) break;
      final minority = c.mode == GameMode.minority;
      final target = minority ? chosen.reduce(min) : chosen.reduce(max);
      // Pecora nera: se tutti scelgono la stessa cosa non vince nessuno.
      final noContest = minority && chosen.length == 1 && answers.length > 1;
      final prize = c.kind == AnswerKind.players ? 500 : 700;
      answers.forEach((id, a) => pts[id] = (!noContest && cs[a as int] == target) ? prize : 0);
  }

  return Reveal(answer: c.answer, note: c.note, answers: Map.of(answers), points: pts, counts: counts);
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
