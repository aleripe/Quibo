import 'dart:math';

import 'live_game.dart';

/// Mercante in fiera: prima un'asta a buste chiuse delle carte, poi dal secondo mazzo si
/// estraggono le carte che eliminano quelle in mano. Le carte premio sono state messe da
/// parte in segreto all'inizio: chi tiene le ultime carte rimaste vince il piatto.
/// Durante l'estrazione si può vendere una carta al banco a un prezzo che sale.
class MerchantGame extends LiveGame {
  MerchantGame(super.ctx);

  static const cards = [
    '🐓', '🐴', '🐷', '🐮', '🐑', '🦆', '🐟', '🦀', '🍎', '🍐', '🍇', '🍋', '🍒', '🍉', '🌽', '🥕', '🍄', '🌻', '🌹', '🌵', //
    '🌙', '⭐', '☀️', '🌈', '⚓', '🔔', '🎺', '🥁', '🎻', '👑', '💍', '🎩', '🧸', '🪁', '🚲', '⛵', '🏰', '🗝️', '🕰️', '🏺',
  ];
  static const startCoins = 100;
  static const baseFee = 20;
  static const pointsPerCoin = 10;

  String step = 'start';
  final Map<String, int> coins = {};
  final Map<String, List<int>> hand = {};
  late List<int> lots;
  int lot = -1;
  final Map<String, int> bids = {};
  final Map<String, int> bidAt = {};
  Map<String, Object?>? lastSale;

  /// Carte premio (indici), in ordine di premio crescente, e quote del piatto.
  late List<int> prizes;
  late List<int> prizeValues;
  int pot = 0;

  /// Carte ancora da estrarre (non premio) e carte già estratte.
  List<int> drawPile = [];
  final List<int> drawn = [];
  int revealed = 0;
  final Map<int, String> prizeWinners = {};

  int get n => ids.length;

  @override
  void start() {
    for (final id in ids) {
      coins[id] = startCoins;
      hand[id] = [];
    }
    final all = List.generate(cards.length, (i) => i)..shuffle(ctx.rng);
    lots = all.take(min(cards.length, max(8, n * 3))).toList();
    final p = n <= 3 ? 3 : (n <= 6 ? 4 : 5);
    // I premi si scelgono tra tutte le 40 carte: qualcuno può finire su una carta invenduta.
    prizes = (List.generate(cards.length, (i) => i)..shuffle(ctx.rng)).take(p).toList();
    pot = baseFee * n;
    _nextLot();
  }

  void _nextLot() {
    lot++;
    if (lot >= lots.length) return _startDraw();
    bids.clear();
    bidAt.clear();
    step = 'bid';
    ctx.update();
    phase(const Duration(seconds: 9), _sell);
  }

  @override
  void act(String pid, Map<String, dynamic> a) {
    if (!coins.containsKey(pid)) return;
    if (step == 'bid' && !bids.containsKey(pid)) {
      final b = LiveGame.asInt(a['bid']);
      if (b == null || b < 0 || b > coins[pid]!) return;
      bids[pid] = b;
      bidAt[pid] = bids.length;
      _checkBids();
    } else if (step == 'draw' && a.containsKey('sell')) {
      final c = LiveGame.asInt(a['sell']);
      if (c == null || !hand[pid]!.contains(c)) return;
      final price = bankPrice;
      hand[pid]!.remove(c);
      coins[pid] = coins[pid]! + price;
      lastSale = {'card': c, 'by': pid, 'price': price, 'bank': true};
      ctx.update();
    }
  }

  void _checkBids() {
    if (online.every(bids.containsKey)) {
      endPhase();
      _sell();
    } else {
      ctx.update();
    }
  }

  @override
  void playerLeft(String pid) {
    if (step == 'bid') _checkBids();
  }

  void _sell() {
    if (step != 'bid') return;
    final card = lots[lot];
    final best = bids.entries.where((e) => e.value > 0).toList()
      ..sort((a, b) => b.value != a.value ? b.value.compareTo(a.value) : bidAt[a.key]!.compareTo(bidAt[b.key]!));
    if (best.isEmpty) {
      lastSale = {'card': card, 'by': null, 'price': 0};
    } else {
      final w = best.first;
      coins[w.key] = coins[w.key]! - w.value;
      pot += w.value;
      hand[w.key]!.add(card);
      lastSale = {'card': card, 'by': w.key, 'price': w.value};
    }
    step = 'sold';
    ctx.update();
    phase(const Duration(milliseconds: 2500), _nextLot);
  }

  /// Prezzo del banco: l'80% del valore atteso di una carta ancora in gioco.
  int get bankPrice {
    final alive = prizes.length + drawPile.length;
    final total = prizeValues.fold(0, (a, b) => a + b);
    return (total / max(1, alive) * 0.8).floor();
  }

  void _startDraw() {
    // Quote del piatto: premi crescenti, l'ultimo vale di più.
    final weights = List.generate(prizes.length, (i) => i + 1);
    final sum = weights.reduce((a, b) => a + b);
    prizeValues = [for (final w in weights) pot * w ~/ sum];
    // Si estraggono le carte in mano che non sono premi (le altre non cambiano nulla) più qualche
    // carta a vuoto per non far capire troppo presto quali sono rimaste.
    final owned = {for (final h in hand.values) ...h};
    final losing = [for (var i = 0; i < cards.length; i++) if (!prizes.contains(i)) i];
    final ownedLosing = losing.where(owned.contains).toList();
    final filler = (losing.where((c) => !owned.contains(c)).toList()..shuffle(ctx.rng)).take(max(3, ownedLosing.length ~/ 2));
    drawPile = [...ownedLosing, ...filler]..shuffle(ctx.rng);
    lastSale = null;
    step = 'draw';
    ctx.update();
    phase(const Duration(seconds: 3), _drawOne);
  }

  void _drawOne() {
    if (drawPile.isEmpty) return _reveal();
    final c = drawPile.removeLast();
    drawn.add(c);
    for (final h in hand.values) {
      h.remove(c);
    }
    ctx.update();
    phase(const Duration(milliseconds: 2200), _drawOne);
  }

  void _reveal() {
    if (revealed >= prizes.length) return _finish();
    final c = prizes[revealed];
    for (final id in ids) {
      if (hand[id]!.contains(c)) {
        coins[id] = coins[id]! + prizeValues[revealed];
        prizeWinners[revealed] = id;
      }
    }
    revealed++;
    step = 'reveal';
    ctx.update();
    phase(const Duration(milliseconds: 3200), _reveal);
  }

  void _finish() {
    step = 'end';
    end({for (final id in ids) id: coins[id]! * pointsPerCoin});
  }

  @override
  Map<String, Object?> publicState() => {
        'g': 'merchant',
        'step': step,
        'lot': lot,
        'lots': lots.length,
        if (step == 'bid' || step == 'sold') 'card': lots[min(lot, lots.length - 1)],
        'bidders': bids.keys.toList(),
        if (step == 'sold') 'bids': bids,
        'sale': lastSale,
        'coins': coins,
        'hands': hand,
        'pot': pot,
        'prizes': prizes.length,
        if (step == 'draw' || step == 'reveal' || step == 'end') 'values': prizeValues,
        if (step == 'draw') 'price': bankPrice,
        'drawn': drawn.length > 8 ? drawn.sublist(drawn.length - 8) : drawn,
        'left': drawPile.length,
        'revealed': [for (var i = 0; i < revealed; i++) prizes[i]],
        'winners': {for (final e in prizeWinners.entries) '${e.key}': e.value},
      };

  @override
  Map<String, Object?>? privateState(String pid) => {'bid': bids[pid]};
}
