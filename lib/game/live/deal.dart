import 'dart:math';

import 'live_game.dart';

/// Affari tuoi: ognuno sceglie il proprio pacco tra 12 con premi nascosti (in un ordine
/// diverso per ogni giocatore) e apre gli altri a ondate. Dopo ogni ondata il dottore fa
/// un'offerta a tutti insieme: accettare o continuare? Alla fine si può cambiare pacco.
class DealGame extends LiveGame {
  DealGame(super.ctx);

  static const values = [0, 10, 25, 50, 100, 200, 300, 500, 750, 1000, 1500, 2500];
  static const waves = [3, 3, 2, 1, 1];
  static const factors = [0.35, 0.5, 0.65, 0.8, 0.95];

  String step = 'start';
  int wave = -1;
  final Map<String, List<int>> perm = {};
  final Map<String, int> own = {};
  final Map<String, Set<int>> opened = {};
  final Map<String, int> openedThisWave = {};

  /// 'play' o 'deal' (ha accettato un'offerta).
  final Map<String, String> status = {};
  final Map<String, int> offer = {};
  final Map<String, int> dealt = {};
  final Map<String, bool> answer = {};
  final Map<String, int> result = {};

  Iterable<String> get playing => ids.where((id) => status[id] == 'play');

  @override
  void start() {
    for (final id in ids) {
      perm[id] = List.of(values)..shuffle(ctx.rng);
      opened[id] = {};
      status[id] = 'play';
    }
    step = 'pick';
    ctx.update();
    phase(const Duration(seconds: 15), _afterPick);
  }

  int _random(String id, bool Function(int) ok) {
    final free = [for (var i = 0; i < values.length; i++) if (ok(i)) i];
    return free[ctx.rng.nextInt(free.length)];
  }

  bool _canOpen(String id, int i) => i >= 0 && i < values.length && i != own[id] && !opened[id]!.contains(i);

  @override
  void act(String pid, Map<String, dynamic> a) {
    if (!perm.containsKey(pid)) return;
    switch (step) {
      case 'pick':
        final i = LiveGame.asInt(a['pick']);
        if (own.containsKey(pid) || i == null || i < 0 || i >= values.length) return;
        own[pid] = i;
        _check(() => ids.where(ctx.connected).every(own.containsKey), _afterPick);
      case 'open':
        final i = LiveGame.asInt(a['open']);
        if (status[pid] != 'play' || i == null || !_canOpen(pid, i) || openedThisWave[pid]! >= waves[wave]) return;
        opened[pid]!.add(i);
        openedThisWave[pid] = openedThisWave[pid]! + 1;
        _check(_waveDone, _afterWave);
      case 'offer' || 'swap':
        if (status[pid] != 'play' || answer.containsKey(pid) || a['yes'] is! bool) return;
        answer[pid] = a['yes'] as bool;
        _check(() => playing.where(ctx.connected).every(answer.containsKey), step == 'offer' ? _afterOffer : _afterSwap);
    }
  }

  bool _waveDone() => playing.where(ctx.connected).every((id) => openedThisWave[id]! >= waves[wave]);

  void _check(bool Function() done, void Function() next) {
    if (done()) {
      endPhase();
      next();
    } else {
      ctx.update();
    }
  }

  @override
  void playerLeft(String pid) {
    switch (step) {
      case 'pick':
        _check(() => ids.where(ctx.connected).every(own.containsKey), _afterPick);
      case 'open':
        _check(_waveDone, _afterWave);
      case 'offer':
        _check(() => playing.where(ctx.connected).every(answer.containsKey), _afterOffer);
      case 'swap':
        _check(() => playing.where(ctx.connected).every(answer.containsKey), _afterSwap);
    }
  }

  void _afterPick() {
    if (step != 'pick') return;
    for (final id in ids) {
      own.putIfAbsent(id, () => _random(id, (_) => true));
    }
    _startWave();
  }

  void _startWave() {
    wave++;
    for (final id in ids) {
      openedThisWave[id] = 0;
    }
    step = 'open';
    ctx.update();
    phase(const Duration(seconds: 30), _afterWave);
  }

  void _afterWave() {
    if (step != 'open') return;
    // Chi non ha finito di aprire: il resto lo apre il caso.
    for (final id in playing) {
      while (openedThisWave[id]! < waves[wave]) {
        opened[id]!.add(_random(id, (i) => _canOpen(id, i)));
        openedThisWave[id] = openedThisWave[id]! + 1;
      }
    }
    answer.clear();
    if (wave == waves.length - 1) {
      step = 'swap';
      ctx.update();
      phase(const Duration(seconds: 12), _afterSwap);
      return;
    }
    for (final id in playing) {
      final left = [for (var i = 0; i < values.length; i++) if (!opened[id]!.contains(i)) perm[id]![i]];
      final mean = left.reduce((a, b) => a + b) / left.length;
      offer[id] = max(10, (mean * factors[wave] / 10).round() * 10);
    }
    step = 'offer';
    ctx.update();
    phase(const Duration(seconds: 12), _afterOffer);
  }

  void _afterOffer() {
    if (step != 'offer') return;
    for (final id in playing.toList()) {
      if (answer[id] == true) {
        status[id] = 'deal';
        dealt[id] = offer[id]!;
      }
    }
    if (playing.isEmpty) return _finish();
    _startWave();
  }

  void _afterSwap() {
    if (step != 'swap') return;
    for (final id in playing) {
      if (answer[id] == true) {
        own[id] = _random(id, (i) => i != own[id] && !opened[id]!.contains(i));
      }
    }
    _finish();
  }

  void _finish() {
    for (final id in ids) {
      result[id] = status[id] == 'deal' ? dealt[id]! : perm[id]![own[id]!];
    }
    step = 'end';
    end(result);
  }

  @override
  Map<String, Object?> publicState() => {
        'g': 'deal',
        'step': step,
        'wave': wave,
        'waves': waves.length,
        'need': wave >= 0 && wave < waves.length ? waves[wave] : 0,
        'status': status,
        'dealt': dealt,
        'picked': own.keys.toList(),
        'progress': openedThisWave,
        'answered': answer.keys.toList(),
        if (step == 'end') 'result': result,
        if (step == 'end') 'ownValue': {for (final id in ids) id: perm[id]![own[id]!]},
        'values': values,
      };

  @override
  Map<String, Object?>? privateState(String pid) {
    final p = perm[pid];
    if (p == null) return null;
    final open = opened[pid]!;
    return {
      'own': own[pid],
      'boxes': [for (var i = 0; i < values.length; i++) open.contains(i) || step == 'end' ? p[i] : null],
      'offer': offer[pid],
      'my': answer[pid],
    };
  }
}
