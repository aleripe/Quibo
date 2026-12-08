import 'live_game.dart';

/// Ultimo in piedi: quiz a eliminazione. Chi sbaglia è fuori, ma da fuori può sabotare
/// chi è rimasto (nebbia sulla domanda, risposte che si mescolano, testo minuscolo).
/// Se sbagliano tutti quelli rimasti, nessuno esce.
class LastStandingGame extends LiveGame {
  LastStandingGame(super.ctx);

  static const maxQuestions = 25;
  static const topPoints = 2500;
  static const sabotageBonus = 200;
  static const sabotages = ['fog', 'shuffle', 'tiny'];

  String step = 'start';
  int qn = 0;
  LiveQuestion? q;
  final Set<String> alive = {};

  /// Domanda a cui ognuno è stato eliminato.
  final Map<String, int> outAt = {};

  /// Sabotaggi della domanda in corso: bersaglio → [(tipo, autore)].
  final Map<String, List<(String, String)>> sab = {};
  final Set<String> usedSabotage = {};
  final Map<String, int> bonus = {};
  List<String> justOut = [];

  bool get solo => ids.length == 1;

  @override
  void start() {
    alive.addAll(online);
    for (final id in ids) {
      bonus[id] = 0;
      if (!alive.contains(id)) outAt[id] = 0;
    }
    _ask();
  }

  void _ask() {
    qn++;
    q = LiveQuestion(ctx.question());
    sab.clear();
    usedSabotage.clear();
    justOut = [];
    step = 'q';
    ctx.update();
    phase(const Duration(seconds: 13), _resolve);
  }

  @override
  void act(String pid, Map<String, dynamic> a) {
    if (step != 'q') return;
    if (a.containsKey('a') && alive.contains(pid)) {
      if (q!.answer(pid, a['a'])) _check();
    } else if (a.containsKey('sab') && !alive.contains(pid) && ctx.connected(pid) && !usedSabotage.contains(pid)) {
      final type = a['sab'];
      final to = a['to'];
      if (!sabotages.contains(type) || to is! String || !alive.contains(to)) return;
      usedSabotage.add(pid);
      sab.putIfAbsent(to, () => []).add((type as String, pid));
      ctx.update();
    }
  }

  void _check() {
    if (alive.where(ctx.connected).every(q!.answers.containsKey)) {
      endPhase();
      _resolve();
    } else {
      ctx.update();
    }
  }

  @override
  void playerLeft(String pid) {
    if (step == 'q') _check();
  }

  void _resolve() {
    if (step != 'q') return;
    q!.revealed = true;
    final wrong = [for (final id in alive) if (!q!.correct(id)) id];
    // Se sbagliano tutti si salvano tutti, tranne quando si gioca da soli.
    if (wrong.length < alive.length || solo) {
      for (final id in wrong) {
        alive.remove(id);
        outAt[id] = qn;
        for (final (_, by) in sab[id] ?? const <(String, String)>[]) {
          bonus[by] = bonus[by]! + sabotageBonus;
        }
      }
      justOut = wrong;
    }
    step = 'qr';
    ctx.update();
    final over = solo ? alive.isEmpty : alive.length <= 1;
    phase(const Duration(milliseconds: 4000), over || qn >= maxQuestions ? _finish : _ask);
  }

  void _finish() {
    step = 'end';
    final n = ids.length;
    int out(String id) => outAt[id] ?? 1 << 30;
    end({
      for (final id in ids)
        id: (solo
                ? 100 * (out(id) == 1 << 30 ? qn : out(id) - 1)
                : (topPoints * ids.where((o) => out(o) < out(id)).length / (n - 1)).round()) +
            bonus[id]!,
    });
  }

  @override
  Map<String, Object?> publicState() => {
        'g': 'last',
        'step': step,
        'qn': qn,
        if (q != null) 'q': q!.json(),
        'alive': alive.toList(),
        'outAt': outAt,
        'justOut': justOut,
        'sabUsed': usedSabotage.toList(),
      };

  @override
  Map<String, Object?>? privateState(String pid) => {
        if (q != null && q!.answers.containsKey(pid)) 'myA': q!.answers[pid],
        'sab': [for (final (t, by) in sab[pid] ?? const <(String, String)>[]) {'t': t, 'by': by}],
      };
}
