import 'dart:math';

import '../challenge.dart';
import '../content/pack.dart';

// Giochi "lunghi": un round intero è una sola partita con il suo stato (spedizioni, aste,
// battaglie…) invece di una serie di sfide indipendenti. L'host esegue il gioco, i telefoni
// mandano azioni e ricevono lo stato pubblico più la propria parte segreta.

class LivePlayer {
  const LivePlayer(this.id, this.name);

  final String id;
  final String name;
}

/// Quello che l'host mette a disposizione di un gioco. Nei test lo sostituisce un finto.
abstract class LiveContext {
  Random get rng;
  ContentPack get pack;

  /// Lunghezza scelta nella lobby (spedizioni, bombe, domande…), già nei limiti della modalità.
  int get count;

  /// Giocatori all'inizio del round.
  List<LivePlayer> get players;
  bool connected(String id);

  /// Una domanda a scelta multipla presa dalle modalità di cultura e geografia disponibili.
  Challenge question();

  /// Manda lo stato aggiornato a tutti.
  void update();

  /// Timer con nome: uno nuovo con lo stesso nome sostituisce il precedente.
  void after(String key, Duration d, void Function() f);
  void cancel(String key);

  /// Fine del gioco: punti da aggiungere alla classifica.
  void finish(Map<String, int> points);
}

abstract class LiveGame {
  LiveGame(this.ctx);

  final LiveContext ctx;

  /// Scadenza della fase in corso, mostrata come conto alla rovescia (null = nessuna).
  DateTime? deadline;
  bool finished = false;

  /// Punti finali, inclusi nello stato quando il gioco finisce.
  Map<String, int> finalPoints = {};

  void start();
  void act(String pid, Map<String, dynamic> a);
  void playerLeft(String pid) {}

  Map<String, Object?> publicState();
  Map<String, Object?>? privateState(String pid) => null;

  Map<String, Object?> publicJson() {
    final m = publicState();
    final d = deadline;
    if (d != null) m['dl'] = max(0, d.difference(DateTime.now()).inMilliseconds);
    if (finished) m['points'] = finalPoints;
    return m;
  }

  List<String> get ids => [for (final p in ctx.players) p.id];
  List<String> get online => [for (final p in ctx.players) if (ctx.connected(p.id)) p.id];

  /// Fase a tempo: alla scadenza chiama [f].
  void phase(Duration d, void Function() f) {
    deadline = DateTime.now().add(d);
    ctx.after('phase', d, () {
      deadline = null;
      f();
    });
  }

  /// Chiude in anticipo la fase a tempo (tutti hanno già risposto).
  void endPhase() {
    deadline = null;
    ctx.cancel('phase');
  }

  void end(Map<String, int> points) {
    if (finished) return;
    endPhase();
    finished = true;
    finalPoints = {for (final id in ids) id: max(0, points[id] ?? 0)};
    ctx.update();
    ctx.finish(finalPoints);
  }

  static int? asInt(Object? v) => v is int ? v : (v is num ? v.toInt() : null);
}

/// Una domanda a scelta multipla dentro un gioco: raccoglie risposte e tempi.
class LiveQuestion {
  LiveQuestion(this.c) : started = DateTime.now();

  final Challenge c;
  final DateTime started;
  final Map<String, int> answers = {};
  final Map<String, int> ms = {};
  bool revealed = false;

  bool answer(String pid, Object? a) {
    if (revealed || answers.containsKey(pid)) return false;
    final v = c.validate(a);
    if (v is! int) return false;
    answers[pid] = v;
    ms[pid] = DateTime.now().difference(started).inMilliseconds;
    return true;
  }

  bool correct(String pid) => answers[pid] == c.answer;

  /// Chi ha risposto giusto, dal più veloce.
  List<String> get rightBySpeed => [for (final id in answers.keys) if (correct(id)) id]..sort((a, b) => ms[a]!.compareTo(ms[b]!));

  Map<String, Object?> json() => {
        'c': c.toPublicJson(),
        'got': answers.keys.toList(),
        if (revealed) 'ans': c.answer,
        if (revealed && c.note != null) 'note': c.note,
        if (revealed) 'right': [for (final id in answers.keys) if (correct(id)) id],
      };
}
