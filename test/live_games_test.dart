import 'dart:convert';
import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:quibo/game/challenge.dart';
import 'package:quibo/game/content/pack.dart';
import 'package:quibo/game/live/conquest.dart';
import 'package:quibo/game/live/live_game.dart';
import 'package:quibo/game/live/registry.dart';
import 'package:quibo/game/modes.dart';

/// Contesto finto: i timer non scattano da soli, li fa scattare il test.
class FakeContext implements LiveContext {
  FakeContext(this.rng, int n, this.count) : players = [for (var i = 0; i < n; i++) LivePlayer('p$i', 'P$i')];

  @override
  final Random rng;
  @override
  final int count;
  @override
  final List<LivePlayer> players;
  final Set<String> gone = {};
  final Map<String, void Function()> timers = {};
  Map<String, int>? result;
  LiveGame? game;
  int updates = 0;

  @override
  ContentPack get pack => throw UnimplementedError();

  @override
  bool connected(String id) => !gone.contains(id);

  @override
  Challenge question() => Challenge(
        mode: GameMode.quiz,
        prompt: 'Domanda?',
        options: const ['A', 'B', 'C', 'D'],
        answer: rng.nextInt(4),
      );

  @override
  void update() {
    updates++;
    final g = game!;
    // Tutto deve poter viaggiare in JSON.
    jsonEncode(g.publicJson());
    for (final p in players) {
      jsonEncode(g.privateState(p.id));
    }
  }

  @override
  void after(String key, Duration d, void Function() f) => timers[key] = f;

  @override
  void cancel(String key) => timers.remove(key);

  @override
  void finish(Map<String, int> points) => result = points;

  /// Fa scattare un timer: prima la fase, poi gli altri (es. la miccia).
  bool fire() {
    if (timers.isEmpty) return false;
    final key = timers.containsKey('phase') && rng.nextInt(4) > 0 ? 'phase' : timers.keys.elementAt(rng.nextInt(timers.length));
    timers.remove(key)!();
    return true;
  }
}

Map<String, dynamic> randomAction(Random r, List<String> ids) {
  final who = ids[r.nextInt(ids.length)];
  return switch (r.nextInt(14)) {
    0 => {'c': r.nextBool() ? 'stay' : 'leave'},
    1 => {'a': r.nextInt(4)},
    2 => {'d': r.nextBool() ? 'cash' : 'go'},
    3 => {'pick': r.nextInt(12)},
    4 => {'open': r.nextInt(12)},
    5 => {'yes': r.nextBool()},
    6 => {'to': who},
    7 => {'sab': ['fog', 'shuffle', 'tiny'][r.nextInt(3)], 'to': who},
    8 => r.nextBool() ? {'shuffle': true} : {'ready': true},
    9 => {'shot': r.nextInt(260)},
    10 => {'bid': r.nextInt(60)},
    11 => {'sell': r.nextInt(40)},
    12 => {'claim': ConquestGame.regions[r.nextInt(ConquestGame.regions.length)]},
    _ => {'a': 'sbagliato', 'bid': -5, 'shot': 'x'},
  };
}

void simulate(GameMode mode, int players, int seed, {bool dropOne = false}) {
  final rng = Random(seed);
  final ctx = FakeContext(rng, players, mode.defaultCount);
  final game = createLiveGame(mode, ctx)!;
  ctx.game = game;
  game.start();
  final ids = [for (final p in ctx.players) p.id];
  for (var step = 0; step < 20000 && ctx.result == null; step++) {
    if (dropOne && step == 40 && players > 1) {
      ctx.gone.add('p1');
      game.playerLeft('p1');
    }
    for (var k = rng.nextInt(players * 3); k > 0; k--) {
      game.act(ids[rng.nextInt(ids.length)], randomAction(rng, ids));
    }
    if (ctx.result == null && !ctx.fire()) break;
  }
  expect(ctx.result, isNotNull, reason: '$mode con $players giocatori (seed $seed) non è finito');
  expect(ctx.result!.keys.toSet(), ids.toSet());
  expect(ctx.result!.values.every((v) => v >= 0), isTrue);
  expect(game.publicJson()['points'], isNotNull);
}

void main() {
  final modes = [for (final m in GameMode.values) if (m.isLive) m];
  for (final mode in modes) {
    test('${mode.name} arriva alla fine', () {
      for (final n in [1, 2, 3, 6, 12]) {
        for (var seed = 0; seed < 12; seed++) {
          simulate(mode, n, seed * 31 + n);
          simulate(mode, n, seed * 17 + n, dropOne: true);
        }
      }
    });
  }

  test('Rischia o scappa: chi esce da solo prende tutto quello che resta', () {
    final ctx = FakeContext(Random(1), 2, 1);
    final game = createLiveGame(GameMode.diamant, ctx)!;
    ctx.game = game;
    final dynamic g = game;
    game.start();
    // Avanza finché c'è una scelta da fare.
    while (g.step != 'decide' && ctx.result == null) {
      ctx.fire();
    }
    if (ctx.result != null) return;
    final before = (g.tent as Map<String, int>)['p0']!;
    final bag = (g.bag as Map<String, int>)['p0']!;
    final rests = (g.path as List).where((c) => c['t'] == 'g').fold<int>(0, (a, c) => a + (c['r'] as int));
    g.act('p0', {'c': 'leave'});
    g.act('p1', {'c': 'stay'});
    expect((g.tent as Map<String, int>)['p0'], before + bag + rests);
  });
}
