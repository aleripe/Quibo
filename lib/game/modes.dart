import 'dart:ui' show Color;

/// Come si risponde a una sfida.
enum AnswerKind {
  /// Una tra più opzioni, con una giusta.
  choice,

  /// Un numero: vince chi si avvicina di più.
  number,

  /// Mettere in ordine le opzioni.
  order,

  /// Toccare appena lo schermo diventa verde.
  reaction,

  /// Opinione: nessuna risposta giusta, conta cosa sceglie il gruppo.
  vote,

  /// Votare uno dei giocatori.
  players,
}

enum ModeFamily { knowledge, speed, party }

/// Le modalità di gioco. Ogni round della partita è una modalità ripetuta N volte.
enum GameMode {
  quiz('Quiz', '🧠', Color(0xFF7C4DFF), AnswerKind.choice, ModeFamily.knowledge,
      'Domande a risposta multipla su geografia, scienza e storia. Più sei veloce, più punti fai.'),
  flags('Bandiere', '🏳️', Color(0xFF00B0FF), AnswerKind.choice, ModeFamily.knowledge,
      'La bandiera si scopre una tessera alla volta. Indovina il paese prima degli altri.'),
  trueFalse('Vero o falso', '⚖️', Color(0xFF00C853), AnswerKind.choice, ModeFamily.knowledge,
      'Un\'affermazione, due tasti, pochi secondi. Attenti ai falsi miti!'),
  estimate('Il più vicino', '🎯', Color(0xFFFF6D00), AnswerKind.number, ModeFamily.knowledge,
      'Scrivi un numero. Nessuno lo sa di preciso: vince chi ci va più vicino.'),
  higherLower('Più o meno', '📈', Color(0xFFFFAB00), AnswerKind.choice, ModeFamily.knowledge,
      'Due paesi, città o montagne a confronto: quale ha di più?'),
  order('In ordine', '🔢', Color(0xFF26A69A), AnswerKind.order, ModeFamily.knowledge,
      'Metti in ordine quattro elementi: per data, grandezza o popolazione.'),
  intruder('L\'intruso', '🕵️', Color(0xFF8D6E63), AnswerKind.choice, ModeFamily.knowledge,
      'Quattro elementi, uno non c\'entra. Trovalo!'),
  emoji('Emoji rebus', '🧩', Color(0xFFFF4081), AnswerKind.choice, ModeFamily.knowledge,
      'Proverbi, città e parole nascosti dietro una fila di emoji.'),
  anagram('Anagramma', '🔤', Color(0xFF5C6BC0), AnswerKind.choice, ModeFamily.knowledge,
      'Le lettere sono mescolate: quale parola si nasconde?'),
  reaction('Riflessi', '⚡', Color(0xFFFFD600), AnswerKind.reaction, ModeFamily.speed,
      'Aspetta il verde e tocca più veloce che puoi. Se tocchi prima, falsa partenza!'),
  stroop('Colore traditore', '🎨', Color(0xFFE040FB), AnswerKind.choice, ModeFamily.speed,
      'Tocca il COLORE con cui è scritta la parola, non quello che dice. Più difficile di quanto sembri.'),
  math('Calcolo lampo', '➗', Color(0xFF00E5FF), AnswerKind.choice, ModeFamily.speed,
      'Calcoli a mente contro il tempo.'),
  count('Conta veloce', '👀', Color(0xFF76FF03), AnswerKind.choice, ModeFamily.speed,
      'Una griglia di emoji appare per pochi secondi. Quante ne hai contate?'),
  memory('Memoria', '💭', Color(0xFFFF5252), AnswerKind.choice, ModeFamily.speed,
      'Memorizza la sequenza prima che sparisca.'),
  herd('Gregge', '🐑', Color(0xFFB0BEC5), AnswerKind.vote, ModeFamily.party,
      'Domande senza risposta giusta: fai punti se scegli quello che sceglie la maggioranza.'),
  minority('Pecora nera', '🖤', Color(0xFF424242), AnswerKind.vote, ModeFamily.party,
      'Al contrario del Gregge: fai punti solo se scegli l\'opzione meno votata.'),
  mostLikely('Chi è più probabile', '👉', Color(0xFFFF7043), AnswerKind.players, ModeFamily.party,
      'Vota l\'amico più adatto alla frase. Fai punti se voti come la maggioranza.');

  const GameMode(this.label, this.emoji, this.color, this.kind, this.family, this.description);

  final String label;
  final String emoji;
  final Color color;
  final AnswerKind kind;
  final ModeFamily family;
  final String description;

  /// Le modalità sociali hanno senso solo con almeno due persone.
  int get minPlayers => kind == AnswerKind.players ? 2 : 1;

  static GameMode? byName(Object? name) {
    for (final m in values) {
      if (m.name == name) return m;
    }
    return null;
  }
}

String familyLabel(ModeFamily f) => switch (f) {
      ModeFamily.knowledge => 'Cultura',
      ModeFamily.speed => 'Velocità',
      ModeFamily.party => 'Party',
    };

/// Un round della partita: una modalità e quante sfide.
class RoundSpec {
  RoundSpec(this.mode, this.count);

  final GameMode mode;
  int count;

  Map<String, Object?> toJson() => {'mode': mode.name, 'count': count};

  static RoundSpec? fromJson(Object? j) {
    if (j is! Map) return null;
    final m = GameMode.byName(j['mode']);
    final c = j['count'];
    if (m == null || c is! int) return null;
    return RoundSpec(m, c);
  }
}

/// Partite pronte, per chi non vuole comporre.
final Map<String, List<RoundSpec> Function()> presets = {
  'Veloce': () => [
        RoundSpec(GameMode.quiz, 3),
        RoundSpec(GameMode.reaction, 3),
        RoundSpec(GameMode.higherLower, 3),
      ],
  'Classica': () => [
        RoundSpec(GameMode.quiz, 4),
        RoundSpec(GameMode.flags, 3),
        RoundSpec(GameMode.trueFalse, 4),
        RoundSpec(GameMode.estimate, 3),
        RoundSpec(GameMode.order, 2),
      ],
  'Party': () => [
        RoundSpec(GameMode.herd, 3),
        RoundSpec(GameMode.mostLikely, 3),
        RoundSpec(GameMode.reaction, 3),
        RoundSpec(GameMode.minority, 3),
        RoundSpec(GameMode.emoji, 3),
      ],
  'Sprint': () => [
        RoundSpec(GameMode.stroop, 4),
        RoundSpec(GameMode.math, 4),
        RoundSpec(GameMode.count, 3),
        RoundSpec(GameMode.memory, 3),
        RoundSpec(GameMode.reaction, 3),
      ],
};
