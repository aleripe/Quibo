import 'modes.dart';

/// Una singola sfida. La genera l'host e la manda a tutti senza la soluzione;
/// [answer] e [note] viaggiano solo al momento della rivelazione.
/// Fanno eccezione i rompicapo ([AnswerKind.puzzle]), che si risolvono sul telefono.
class Challenge {
  Challenge({
    required this.mode,
    required this.prompt,
    this.options = const [],
    this.visual,
    this.timeMs = 15000,
    this.showMs = 0,
    this.unit,
    this.answer,
    this.note,
    this.accepted = const [],
    this.stage2TimeMs = 20000,
    AnswerKind? kind,
  }) : kind = kind ?? mode.kind;

  final GameMode mode;
  final AnswerKind kind;
  final String prompt;
  final List<String> options;

  /// Contenuto grafico o dati extra, interpretati dalla UI in base a 'type'.
  final Map<String, Object?>? visual;

  /// Tempo della prima fase, inclusa la fase iniziale [showMs] in cui si guarda e basta.
  final int timeMs;
  final int showMs;
  final String? unit;

  /// Soluzione (privata dell'host fino alla rivelazione).
  final Object? answer;
  final String? note;

  /// Risposte scritte accettate (solo host).
  final List<String> accepted;

  /// Durata della seconda fase (voto, scommessa).
  final int stage2TimeMs;

  int get answerWindowMs => timeMs - showMs;

  /// Le modalità a due fasi.
  bool get hasStage2 => kind == AnswerKind.bluff || kind == AnswerKind.wager || kind == AnswerKind.impostor;

  Map<String, Object?> toPublicJson() => {
        'mode': mode.name,
        'kind': kind.name,
        'prompt': prompt,
        'options': options,
        'visual': visual,
        'timeMs': timeMs,
        'showMs': showMs,
        'unit': unit,
        'stage2TimeMs': stage2TimeMs,
      };

  static Challenge? fromPublicJson(Object? raw) {
    if (raw is! Map) return null;
    final mode = GameMode.byName(raw['mode']);
    if (mode == null) return null;
    final kindName = raw['kind'];
    final kind = AnswerKind.values.where((k) => k.name == kindName).firstOrNull ?? mode.kind;
    final v = raw['visual'];
    return Challenge(
      mode: mode,
      kind: kind,
      prompt: raw['prompt'] as String? ?? '',
      options: [for (final o in (raw['options'] as List? ?? const [])) o.toString()],
      visual: v is Map ? v.cast<String, Object?>() : null,
      timeMs: raw['timeMs'] as int? ?? 15000,
      showMs: raw['showMs'] as int? ?? 0,
      unit: raw['unit'] as String?,
      stage2TimeMs: raw['stage2TimeMs'] as int? ?? 20000,
    );
  }

  /// Controlla che una risposta ricevuta dalla rete abbia la forma giusta.
  /// [stage2Options]: quante opzioni ci sono nella seconda fase.
  Object? validate(Object? a, {int stage = 0, int stage2Options = 0}) {
    if (stage == 1) {
      return (a is int && a >= 0 && a < stage2Options) ? a : null;
    }
    switch (kind) {
      case AnswerKind.choice:
        return (a is int && a >= 0 && a < options.length) ? a : null;
      case AnswerKind.number || AnswerKind.wager:
        return (a is num && a.isFinite && a.abs() < 1e12) ? a : null;
      case AnswerKind.order:
        if (a is! List || a.length != options.length) return null;
        final ints = a.whereType<int>().toList();
        if (ints.length != options.length) return null;
        final sorted = List.of(ints)..sort();
        for (var i = 0; i < sorted.length; i++) {
          if (sorted[i] != i) return null;
        }
        return ints;
      case AnswerKind.text || AnswerKind.bluff:
        if (a is! String) return null;
        final t = a.trim();
        return t.isEmpty || t.length > 80 ? null : t;
      case AnswerKind.map:
        if (a is! List || a.length != 2 || a[0] is! num || a[1] is! num) return null;
        final lat = (a[0] as num).toDouble(), lon = (a[1] as num).toDouble();
        return (lat.abs() <= 90 && lon.abs() <= 180) ? [lat, lon] : null;
      case AnswerKind.puzzle:
        if (a is! Map) return null;
        final ok = a['ok'], steps = a['steps'], ms = a['ms'], progress = a['progress'];
        if (ok is! bool || steps is! int || ms is! int || progress is! int) return null;
        return {'ok': ok, 'steps': steps, 'ms': ms, 'progress': progress};
      case AnswerKind.categories:
        if (a is! List || a.length != options.length) return null;
        return [for (final s in a) s is String ? (s.trim().length > 30 ? s.trim().substring(0, 30) : s.trim()) : ''];
      case AnswerKind.impostor:
        return a == true ? true : null; // "pronto a votare"
      case AnswerKind.live:
        return null; // i giochi lunghi non passano dalle sfide
    }
  }
}

/// Esito di una sfida, mandato a tutti alla rivelazione.
class Reveal {
  Reveal({
    required this.answer,
    required this.note,
    required this.answers,
    required this.points,
    this.counts,
    this.extra,
  });

  final Object? answer;
  final String? note;

  /// Risposta di ciascun giocatore (id → risposta).
  final Map<String, Object?> answers;

  /// Punti guadagnati in questa sfida (id → punti).
  final Map<String, int> points;

  /// Voti per opzione, per le fasi di voto.
  final List<int>? counts;

  /// Dati aggiuntivi specifici della modalità (es. chi era l'impostore).
  final Map<String, Object?>? extra;

  Map<String, Object?> toJson() => {
        'answer': answer,
        'note': note,
        'answers': answers,
        'points': points,
        'counts': counts,
        'extra': extra,
      };

  static Reveal fromJson(Map<String, dynamic> j) => Reveal(
        answer: j['answer'],
        note: j['note'] as String?,
        answers: (j['answers'] as Map?)?.cast<String, Object?>() ?? {},
        points: ((j['points'] as Map?) ?? {}).map((k, v) => MapEntry(k as String, v as int)),
        counts: (j['counts'] as List?)?.cast<int>(),
        extra: (j['extra'] as Map?)?.cast<String, Object?>(),
      );
}
