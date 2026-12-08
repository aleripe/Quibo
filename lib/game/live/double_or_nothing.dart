import 'live_game.dart';

/// Lascia o raddoppia: tutti rispondono alla stessa domanda; chi indovina raddoppia il
/// gruzzolo e poi sceglie se incassare o rischiare ancora. Chi sbaglia perde tutto.
class DoubleOrNothingGame extends LiveGame {
  DoubleOrNothingGame(super.ctx);

  static const startPot = 100;
  static const pointsPerStep = 300;

  String step = 'start';
  int qn = 0;
  LiveQuestion? q;

  /// 'play', 'cashed' o 'bust'.
  final Map<String, String> status = {};
  final Map<String, int> pot = {};
  final Map<String, int> doubled = {};
  final Map<String, String> decision = {};

  Iterable<String> get playing => ids.where((id) => status[id] == 'play');

  @override
  void start() {
    for (final id in ids) {
      status[id] = ctx.connected(id) ? 'play' : 'bust';
      pot[id] = startPot;
      doubled[id] = 0;
    }
    _ask();
  }

  void _ask() {
    qn++;
    q = LiveQuestion(ctx.question());
    step = 'q';
    ctx.update();
    phase(const Duration(seconds: 15), _resolveQuestion);
  }

  @override
  void act(String pid, Map<String, dynamic> a) {
    if (status[pid] != 'play') return;
    if (step == 'q' && a.containsKey('a')) {
      if (q!.answer(pid, a['a'])) _checkAnswered();
    } else if (step == 'decide' && !decision.containsKey(pid)) {
      final d = a['d'];
      if (d != 'cash' && d != 'go') return;
      decision[pid] = d as String;
      _checkDecided();
    }
  }

  void _checkAnswered() {
    if (playing.where(ctx.connected).every(q!.answers.containsKey)) {
      endPhase();
      _resolveQuestion();
    } else {
      ctx.update();
    }
  }

  void _checkDecided() {
    if (playing.where(ctx.connected).every(decision.containsKey)) {
      endPhase();
      _resolveDecision();
    } else {
      ctx.update();
    }
  }

  @override
  void playerLeft(String pid) {
    if (step == 'q') _checkAnswered();
    if (step == 'decide') _checkDecided();
  }

  void _resolveQuestion() {
    if (step != 'q') return;
    final question = q!..revealed = true;
    for (final id in playing.toList()) {
      if (question.correct(id)) {
        pot[id] = pot[id]! * 2;
        doubled[id] = doubled[id]! + 1;
      } else {
        status[id] = 'bust';
        pot[id] = 0;
        doubled[id] = 0;
      }
    }
    step = 'qr';
    ctx.update();
    phase(const Duration(milliseconds: 3800), _afterQuestion);
  }

  void _afterQuestion() {
    if (playing.isEmpty) return _finish();
    if (qn >= ctx.count) {
      // Ultima domanda superata: si incassa per forza.
      for (final id in playing.toList()) {
        status[id] = 'cashed';
      }
      return _finish();
    }
    step = 'decide';
    decision.clear();
    ctx.update();
    phase(const Duration(seconds: 9), _resolveDecision);
  }

  void _resolveDecision() {
    if (step != 'decide') return;
    // Chi non decide (o se ne va) incassa: meglio non far perdere tutto a chi è distratto.
    for (final id in playing.toList()) {
      if (decision[id] != 'go' || !ctx.connected(id)) status[id] = 'cashed';
    }
    if (playing.isEmpty) return _finish();
    _ask();
  }

  void _finish() {
    step = 'end';
    end({for (final id in ids) id: status[id] == 'cashed' ? doubled[id]! * pointsPerStep : 0});
  }

  @override
  Map<String, Object?> publicState() => {
        'g': 'double',
        'step': step,
        'qn': qn,
        'max': ctx.count,
        if (q != null) 'q': q!.json(),
        'status': status,
        'pot': pot,
        'decided': decision.keys.toList(),
      };

  @override
  Map<String, Object?>? privateState(String pid) => {
        if (q != null && q!.answers.containsKey(pid)) 'myA': q!.answers[pid],
        'myD': decision[pid],
      };
}
