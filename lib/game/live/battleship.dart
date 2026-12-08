import 'dart:math';

import 'live_game.dart';

/// Battaglia navale tutti contro tutti: un solo mare condiviso, ognuno vede solo le proprie
/// navi. A ogni turno tutti sparano insieme. Ci sono anche due navi pirata, così si può
/// giocare da soli e c'è sempre qualcosa da cacciare.
class BattleshipGame extends LiveGame {
  BattleshipGame(super.ctx);

  static const fleet = [3, 2, 2];
  static const pirateFleet = [3, 2];
  static const pirates = '~';
  static const maxRounds = 25;
  static const hitPoints = 300;
  static const sinkPoints = 500;
  static const surviveBonus = 800;

  late int size;
  String step = 'start';
  int round = 0;

  /// Navi: proprietario → elenco di navi (indici di casella).
  final Map<String, List<List<int>>> ships = {};
  final Map<int, String> occupied = {};

  /// Caselle colpite: casella → 'm' (acqua) o 'h' (colpito).
  final Map<int, String> shots = {};
  final List<Map<String, Object?>> sunk = [];
  final Map<String, int> score = {};
  final Set<String> ready = {};
  final Map<String, int> aim = {};
  List<Map<String, Object?>> results = [];

  @override
  void start() {
    final owners = ids.length + 1;
    size = sqrt(28 * owners).ceil().clamp(7, 16);
    for (final id in ids) {
      score[id] = 0;
      _place(id, fleet);
    }
    _place(pirates, pirateFleet);
    step = 'place';
    ctx.update();
    phase(const Duration(seconds: 25), _startRound);
  }

  /// Piazza (o ripiazza) la flotta di [owner] in caselle libere, orizzontali o verticali.
  void _place(String owner, List<int> lengths) {
    for (final s in ships[owner] ?? const <List<int>>[]) {
      for (final c in s) {
        occupied.remove(c);
      }
    }
    final placed = <List<int>>[];
    for (final len in lengths) {
      for (var attempt = 0; attempt < 500; attempt++) {
        final horizontal = ctx.rng.nextBool();
        final x = ctx.rng.nextInt(horizontal ? size - len + 1 : size);
        final y = ctx.rng.nextInt(horizontal ? size : size - len + 1);
        final cells = [for (var i = 0; i < len; i++) horizontal ? y * size + x + i : (y + i) * size + x];
        if (cells.any((c) => occupied.containsKey(c) || shots.containsKey(c))) continue;
        for (final c in cells) {
          occupied[c] = owner;
        }
        placed.add(cells);
        break;
      }
    }
    ships[owner] = placed;
  }

  bool _isSunk(List<int> ship) => ship.every((c) => shots[c] == 'h');
  bool _afloat(String owner) => (ships[owner] ?? const []).any((s) => !_isSunk(s));

  @override
  void act(String pid, Map<String, dynamic> a) {
    if (!score.containsKey(pid)) return;
    if (step == 'place') {
      if (a['shuffle'] == true && !ready.contains(pid)) {
        _place(pid, fleet);
        ctx.update();
      } else if (a['ready'] == true) {
        ready.add(pid);
        _checkReady();
      }
    } else if (step == 'aim' && !aim.containsKey(pid)) {
      final c = LiveGame.asInt(a['shot']);
      if (c == null || c < 0 || c >= size * size || shots.containsKey(c) || occupied[c] == pid) return;
      aim[pid] = c;
      _checkAimed();
    }
  }

  void _checkReady() {
    if (online.every(ready.contains)) {
      endPhase();
      _startRound();
    } else {
      ctx.update();
    }
  }

  void _checkAimed() {
    if (online.every(aim.containsKey)) {
      endPhase();
      _resolve();
    } else {
      ctx.update();
    }
  }

  @override
  void playerLeft(String pid) {
    if (step == 'place') _checkReady();
    if (step == 'aim') _checkAimed();
  }

  void _startRound() {
    round++;
    aim.clear();
    step = 'aim';
    ctx.update();
    phase(const Duration(seconds: 15), _resolve);
  }

  void _resolve() {
    if (step != 'aim') return;
    results = [];
    final byCell = <int, List<String>>{};
    aim.forEach((id, c) => byCell.putIfAbsent(c, () => []).add(id));
    byCell.forEach((cell, shooters) {
      final owner = occupied[cell];
      if (owner == null) {
        shots[cell] = 'm';
        results.add({'cell': cell, 'by': shooters, 'r': 'm'});
        return;
      }
      shots[cell] = 'h';
      final ship = ships[owner]!.firstWhere((s) => s.contains(cell));
      final isSunk = _isSunk(ship);
      for (final id in shooters) {
        score[id] = score[id]! + hitPoints + (isSunk ? sinkPoints : 0);
      }
      if (isSunk) sunk.add({'owner': owner, 'cells': ship});
      results.add({'cell': cell, 'by': shooters, 'r': isSunk ? 's' : 'h', if (isSunk) 'owner': owner});
    });
    step = 'result';
    ctx.update();
    final owners = [...ids, pirates].where(_afloat).length;
    phase(const Duration(milliseconds: 3500), owners <= 1 || round >= maxRounds ? _finish : _startRound);
  }

  void _finish() {
    step = 'end';
    end({for (final id in ids) id: score[id]! + (_afloat(id) ? surviveBonus : 0)});
  }

  @override
  Map<String, Object?> publicState() => {
        'g': 'ships',
        'step': step,
        'size': size,
        'round': round,
        'shots': {for (final e in shots.entries) '${e.key}': e.value},
        'sunk': sunk,
        'score': score,
        'afloat': [for (final id in ids) if (_afloat(id)) id],
        'pirates': _afloat(pirates),
        'ready': ready.toList(),
        'aimed': aim.keys.toList(),
        'results': results,
        if (step == 'end') 'fleets': ships,
      };

  @override
  Map<String, Object?>? privateState(String pid) => {'ships': ships[pid] ?? const [], 'aim': aim[pid]};
}
