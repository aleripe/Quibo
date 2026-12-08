import 'live_game.dart';

/// Rischia o scappa (ispirato a Diamant): si scoprono carte tesoro una alla volta e a ogni
/// carta ognuno sceglie in segreto se restare o tornare al campo col bottino. La seconda
/// trappola dello stesso tipo fa crollare la grotta: chi è rimasto perde quello che portava.
class DiamantGame extends LiveGame {
  DiamantGame(super.ctx);

  static const treasures = [1, 2, 3, 4, 5, 5, 7, 7, 9, 11, 11, 13, 14, 15, 17];
  static const hazardKinds = 5;
  static const pointsPerGem = 60;

  int expedition = 0;
  String step = 'start';

  /// Carte scoperte: {'t': 'g', 'v': valore, 'r': rimasti sul sentiero} o {'t': 'h', 'k': tipo}.
  List<Map<String, Object?>> path = [];
  Set<String> inside = {};
  final Map<String, int> bag = {};
  final Map<String, int> tent = {};
  final Map<String, String> choice = {};
  Map<String, String> lastChoice = {};
  int? collapse;
  final List<int> removed = List.filled(hazardKinds, 0);
  List<Map<String, Object?>> _deck = [];
  int _next = 0;

  @override
  void start() {
    for (final id in ids) {
      tent[id] = 0;
      bag[id] = 0;
    }
    _startExpedition();
  }

  void _startExpedition() {
    expedition++;
    path = [];
    collapse = null;
    lastChoice = {};
    inside = online.toSet();
    for (final id in ids) {
      bag[id] = 0;
    }
    _deck = [
      for (final v in treasures) {'t': 'g', 'v': v},
      for (var k = 0; k < hazardKinds; k++)
        for (var i = 0; i < 3 - removed[k]; i++) {'t': 'h', 'k': k},
    ]..shuffle(ctx.rng);
    _next = 0;
    _nextCard();
  }

  void _nextCard() {
    lastChoice = {};
    if (inside.isEmpty) {
      _endExpedition();
      return;
    }
    if (_next >= _deck.length) {
      // Mazzo finito: tutti tornano al campo sani e salvi.
      for (final id in inside) {
        tent[id] = tent[id]! + bag[id]!;
        bag[id] = 0;
      }
      inside.clear();
      _endExpedition();
      return;
    }
    final card = Map<String, Object?>.of(_deck[_next++]);
    if (card['t'] == 'g') {
      final v = card['v'] as int;
      final share = v ~/ inside.length;
      for (final id in inside) {
        bag[id] = bag[id]! + share;
      }
      card['r'] = v % inside.length;
      path.add(card);
    } else {
      final k = card['k'] as int;
      final twice = path.any((c) => c['t'] == 'h' && c['k'] == k);
      path.add(card);
      if (twice) {
        collapse = k;
        removed[k]++;
        for (final id in inside) {
          bag[id] = 0;
        }
        step = 'collapse';
        ctx.update();
        phase(const Duration(milliseconds: 4500), _endExpedition);
        return;
      }
    }
    step = 'decide';
    choice.clear();
    ctx.update();
    phase(const Duration(seconds: 12), _resolve);
  }

  @override
  void act(String pid, Map<String, dynamic> a) {
    if (step != 'decide' || !inside.contains(pid) || choice.containsKey(pid)) return;
    final c = a['c'];
    if (c != 'stay' && c != 'leave') return;
    choice[pid] = c as String;
    _checkAllDecided();
  }

  void _checkAllDecided() {
    if (inside.where(ctx.connected).every(choice.containsKey)) {
      endPhase();
      _resolve();
    } else {
      ctx.update();
    }
  }

  @override
  void playerLeft(String pid) {
    if (step == 'decide' && inside.contains(pid)) _checkAllDecided();
  }

  void _resolve() {
    if (step != 'decide') return;
    // Chi non sceglie resta: è lui che ha deciso di non tornare. Chi si è disconnesso torna.
    final leavers = [for (final id in inside) if (choice[id] == 'leave' || !ctx.connected(id)) id];
    lastChoice = {for (final id in inside) id: leavers.contains(id) ? 'leave' : 'stay'};
    if (leavers.isNotEmpty) {
      var pool = 0;
      for (final c in path) {
        if (c['t'] == 'g') {
          pool += c['r'] as int;
          c['r'] = 0;
        }
      }
      final share = pool ~/ leavers.length;
      final rest = pool % leavers.length;
      if (rest > 0) {
        final lastGem = path.lastWhere((c) => c['t'] == 'g');
        lastGem['r'] = rest;
      }
      for (final id in leavers) {
        tent[id] = tent[id]! + bag[id]! + share;
        bag[id] = 0;
        inside.remove(id);
      }
    }
    step = 'reveal';
    ctx.update();
    phase(const Duration(milliseconds: 2800), _nextCard);
  }

  void _endExpedition() {
    if (expedition >= ctx.count) {
      step = 'end';
      end({for (final id in ids) id: tent[id]! * pointsPerGem});
      return;
    }
    step = 'camp';
    ctx.update();
    phase(const Duration(seconds: 4), _startExpedition);
  }

  @override
  Map<String, Object?> publicState() => {
        'g': 'diamant',
        'step': step,
        'exp': expedition,
        'exps': ctx.count,
        'path': path,
        'in': inside.toList(),
        'bag': bag,
        'decided': choice.keys.toList(),
        'choices': lastChoice,
        'collapse': collapse,
        'deck': _deck.length - _next,
        if (step == 'end') 'tent': tent,
      };

  @override
  Map<String, Object?>? privateState(String pid) => {'tent': tent[pid] ?? 0, 'mine': choice[pid]};
}
