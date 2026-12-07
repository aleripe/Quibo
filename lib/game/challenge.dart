import 'modes.dart';

/// Una singola sfida. La genera l'host e la manda a tutti senza la soluzione;
/// [answer] e [note] viaggiano solo al momento della rivelazione.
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
    AnswerKind? kind,
  }) : kind = kind ?? mode.kind;

  final GameMode mode;
  final AnswerKind kind;
  final String prompt;
  final List<String> options;

  /// Contenuto grafico opzionale, interpretato dalla UI in base a 'type':
  /// flag, stroop, emoji, letters, grid, sequence, reaction.
  final Map<String, Object?>? visual;

  /// Tempo totale, inclusa la fase iniziale [showMs] in cui si guarda e basta.
  final int timeMs;
  final int showMs;
  final String? unit;

  /// Soluzione: indice (choice), numero (number), lista di indici (order).
  /// Nulla per le modalità di opinione e per i riflessi.
  final Object? answer;
  final String? note;

  int get answerWindowMs => timeMs - showMs;

  Map<String, Object?> toPublicJson() => {
        'mode': mode.name,
        'kind': kind.name,
        'prompt': prompt,
        'options': options,
        'visual': visual,
        'timeMs': timeMs,
        'showMs': showMs,
        'unit': unit,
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
    );
  }

  /// Controlla che una risposta ricevuta dalla rete abbia la forma giusta.
  Object? validate(Object? a) {
    switch (kind) {
      case AnswerKind.choice || AnswerKind.vote || AnswerKind.players:
        return (a is int && a >= 0 && a < options.length) ? a : null;
      case AnswerKind.number:
        return (a is num && a.isFinite) ? a : null;
      case AnswerKind.order:
        if (a is! List || a.length != options.length) return null;
        final ints = a.whereType<int>().toList();
        if (ints.length != options.length) return null;
        final sorted = List.of(ints)..sort();
        for (var i = 0; i < sorted.length; i++) {
          if (sorted[i] != i) return null;
        }
        return ints;
      case AnswerKind.reaction:
        return (a is int && a >= -1 && a < 10000) ? a : null;
    }
  }
}

/// Esito di una sfida, mandato a tutti alla rivelazione.
class Reveal {
  Reveal({required this.answer, required this.note, required this.answers, required this.points, required this.counts});

  final Object? answer;
  final String? note;

  /// Risposta di ciascun giocatore (id → risposta).
  final Map<String, Object?> answers;

  /// Punti guadagnati in questa sfida (id → punti).
  final Map<String, int> points;

  /// Voti per opzione, per le modalità di voto.
  final List<int>? counts;

  Map<String, Object?> toJson() => {
        'answer': answer,
        'note': note,
        'answers': answers,
        'points': points,
        'counts': counts,
      };

  static Reveal fromJson(Map<String, dynamic> j) => Reveal(
        answer: j['answer'],
        note: j['note'] as String?,
        answers: (j['answers'] as Map?)?.cast<String, Object?>() ?? {},
        points: ((j['points'] as Map?) ?? {}).map((k, v) => MapEntry(k as String, v as int)),
        counts: (j['counts'] as List?)?.cast<int>(),
      );
}
