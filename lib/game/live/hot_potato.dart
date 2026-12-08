import 'live_game.dart';

/// Patata bollente: una bomba con la miccia nascosta passa da un telefono all'altro.
/// Chi ce l'ha deve rispondere giusto a una domanda per poterla lanciare a qualcun altro;
/// se sbaglia gliene arriva un'altra. Quando esplode, chi la tiene perde.
class HotPotatoGame extends LiveGame {
  HotPotatoGame(super.ctx);

  static const pointsPerSurvivedBomb = 900;
  static const pointsPerRight = 40;

  String step = 'start';
  int bomb = 0;
  String? holder;
  String? from;
  LiveQuestion? q;
  int passes = 0;
  final Map<String, int> booms = {};
  final Map<String, int> right = {};

  @override
  void start() {
    for (final id in ids) {
      booms[id] = 0;
      right[id] = 0;
    }
    _nextBomb();
  }

  List<String> _others(String id) => [for (final o in online) if (o != id) o];

  void _nextBomb() {
    bomb++;
    passes = 0;
    from = null;
    final candidates = online;
    if (candidates.isEmpty) return _finish();
    holder = candidates[ctx.rng.nextInt(candidates.length)];
    // Miccia segreta: nessuno sa quando scoppierà.
    final fuse = Duration(seconds: 22 + ctx.rng.nextInt(26));
    ctx.after('fuse', fuse, _boom);
    _ask();
  }

  void _ask() {
    q = LiveQuestion(ctx.question());
    step = 'q';
    ctx.update();
  }

  @override
  void act(String pid, Map<String, dynamic> a) {
    if (pid != holder) return;
    if (step == 'q' && a.containsKey('a')) {
      if (!q!.answer(pid, a['a'])) return;
      q!.revealed = true;
      if (q!.correct(pid)) {
        right[pid] = right[pid]! + 1;
        if (_others(pid).isEmpty) {
          // Da soli la bomba torna subito indietro.
          step = 'right';
          ctx.update();
          phase(const Duration(milliseconds: 1200), _ask);
        } else {
          step = 'throw';
          ctx.update();
          phase(const Duration(seconds: 6), () => _throw(null));
        }
      } else {
        step = 'wrong';
        ctx.update();
        phase(const Duration(milliseconds: 1800), _ask);
      }
    } else if (step == 'throw') {
      final to = a['to'];
      if (to is String && _others(pid).contains(to)) {
        endPhase();
        _throw(to);
      }
    }
  }

  void _throw(String? to) {
    if (step != 'throw') return;
    final others = _others(holder!);
    if (others.isEmpty) return _ask();
    from = holder;
    holder = to ?? others[ctx.rng.nextInt(others.length)];
    passes++;
    _ask();
  }

  @override
  void playerLeft(String pid) {
    if (pid != holder || step == 'boom' || step == 'end') return;
    endPhase();
    final others = _others(pid);
    if (others.isEmpty) return;
    from = pid;
    holder = others[ctx.rng.nextInt(others.length)];
    _ask();
  }

  void _boom() {
    if (step == 'end') return;
    endPhase();
    final h = holder;
    if (h != null) booms[h] = booms[h]! + 1;
    step = 'boom';
    ctx.update();
    phase(const Duration(milliseconds: 4500), () {
      if (bomb >= ctx.count) {
        _finish();
      } else {
        _nextBomb();
      }
    });
  }

  void _finish() {
    ctx.cancel('fuse');
    step = 'end';
    end({for (final id in ids) id: (bomb - booms[id]!) * pointsPerSurvivedBomb + right[id]! * pointsPerRight});
  }

  @override
  Map<String, Object?> publicState() => {
        'g': 'potato',
        'step': step,
        'bomb': bomb,
        'bombs': ctx.count,
        'holder': holder,
        'from': from,
        'passes': passes,
        if (q != null) 'q': q!.json(),
        'booms': booms,
      };

  @override
  Map<String, Object?>? privateState(String pid) => {if (q != null && q!.answers.containsKey(pid)) 'myA': q!.answers[pid]};
}
