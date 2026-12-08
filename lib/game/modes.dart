import 'dart:ui' show Color;

/// Come si risponde a una sfida.
enum AnswerKind {
  /// Una tra più opzioni, con una giusta.
  choice,

  /// Un numero: vince chi si avvicina di più.
  number,

  /// Mettere in ordine le opzioni.
  order,

  /// Risposta scritta, confrontata in modo tollerante.
  text,

  /// Un punto toccato su una mappa (latitudine, longitudine).
  map,

  /// Rompicapo risolto sul proprio telefono (Connessioni, Parola segreta):
  /// si manda il risultato e l'host stila la classifica.
  puzzle,

  /// Nomi, cose, città: una parola per categoria, poi verifica dell'host.
  categories,

  /// Bluff: prima si scrive una risposta falsa, poi si cerca quella vera.
  bluff,

  /// Scommessa: prima un numero, poi si punta sulla risposta migliore.
  wager,

  /// Impostore: parola segreta, discussione a voce, poi voto.
  impostor,

  /// Gioco lungo: un round intero è una partita con il suo stato (lib/game/live).
  live,
}

enum ModeFamily { games, knowledge, geography, words, puzzles, social }

/// Le modalità di gioco. Ogni round della partita è una modalità ripetuta N volte.
enum GameMode {
  quiz('Quiz', '🧠', Color(0xFF7C4DFF), AnswerKind.choice, ModeFamily.knowledge,
      'Domande a risposta multipla di ogni genere. Più sei veloce, più punti fai.'),
  trueFalse('Vero o falso', '⚖️', Color(0xFF00C853), AnswerKind.choice, ModeFamily.knowledge,
      "Un'affermazione, due tasti, pochi secondi. Attenti ai falsi miti!"),
  estimate('Il più vicino', '🎯', Color(0xFFFF6D00), AnswerKind.number, ModeFamily.knowledge,
      'Scrivi un numero. Nessuno lo sa di preciso: vince chi ci va più vicino.'),
  higherLower('Più o meno', '📈', Color(0xFFFFAB00), AnswerKind.choice, ModeFamily.knowledge,
      'Due paesi, città, montagne o eventi a confronto: quale ha di più?'),
  order('In ordine', '🔢', Color(0xFF26A69A), AnswerKind.order, ModeFamily.knowledge,
      'Metti in ordine quattro elementi: per data, grandezza o popolazione.'),
  intruder('L\'intruso', '🕵️', Color(0xFF8D6E63), AnswerKind.choice, ModeFamily.knowledge,
      'Quattro elementi, uno non c\'entra. Trovalo!'),
  flags('Bandiere', '🏳️', Color(0xFF00B0FF), AnswerKind.choice, ModeFamily.geography,
      'Tutte le bandiere del mondo, che si scoprono una tessera alla volta.'),
  capitals('Capitali', '🏛️', Color(0xFFAB47BC), AnswerKind.text, ModeFamily.geography,
      'Scrivi la capitale del paese, o il paese della capitale. Gli errori di battitura piccoli sono perdonati.'),
  whereItaly('Dov\'è? Italia', '📍', Color(0xFF43A047), AnswerKind.map, ModeFamily.geography,
      'Tocca la città sulla mappa muta dell\'Italia. Più ci vai vicino, più punti.'),
  whereEurope('Dov\'è? Europa', '🗺️', Color(0xFF1E88E5), AnswerKind.map, ModeFamily.geography,
      'Tocca la città sulla mappa muta dell\'Europa.'),
  whereWorld('Dov\'è? Mondo', '🌍', Color(0xFF00897B), AnswerKind.map, ModeFamily.geography,
      'Tocca la città sul planisfero. Si può zoomare con due dita.'),
  shapes('Sagome', '🗾', Color(0xFF5D4037), AnswerKind.text, ModeFamily.geography,
      'Solo il contorno di un paese: riconoscilo e scrivi il nome.'),
  distance('Quanti km?', '📏', Color(0xFF3949AB), AnswerKind.number, ModeFamily.geography,
      'Quanti km in linea d\'aria tra due città? Vince chi ci va più vicino.'),
  anagram('Anagramma', '🔤', Color(0xFF5C6BC0), AnswerKind.text, ModeFamily.words,
      'Le lettere sono mescolate: ricomponi la parola toccandole nell\'ordine giusto.'),
  whoAmI('Chi sono?', '🎭', Color(0xFFD81B60), AnswerKind.text, ModeFamily.words,
      'Personaggi, luoghi e opere da indovinare con cinque indizi, dal più difficile al più facile. Prima rispondi, più punti.'),
  connections('Connessioni', '🔗', Color(0xFFF4511E), AnswerKind.puzzle, ModeFamily.words,
      '16 parole da dividere in 4 gruppi di 4. Hai 4 errori a disposizione: vince chi finisce prima.'),
  categories('Nomi, cose, città', '✍️', Color(0xFF6D4C41), AnswerKind.categories, ModeFamily.words,
      'Esce una lettera: una parola per ogni categoria. Le risposte uguali valgono metà.'),
  wordle('Parola segreta', '🟩', Color(0xFF2E7D32), AnswerKind.puzzle, ModeFamily.words,
      'Indovina la parola di 5 lettere in 6 tentativi. Verde: lettera giusta al posto giusto, giallo: al posto sbagliato.'),
  memory('Memory', '🎴', Color(0xFF8E24AA), AnswerKind.puzzle, ModeFamily.puzzles,
      'Gira le carte due alla volta e ritrova tutte le coppie. Vince chi usa meno mosse.'),
  jigsaw('Puzzle', '🧩', Color(0xFF00ACC1), AnswerKind.puzzle, ModeFamily.puzzles,
      "Un'immagine tagliata a tessere e mescolata: tocca due tessere per scambiarle e ricomponila."),
  slide('Gioco del 15', '🧮', Color(0xFF6D4C41), AnswerKind.puzzle, ModeFamily.puzzles,
      'Le tessere numerate sono mescolate: falle scorrere nella casella vuota per rimetterle in ordine.'),
  simon('Simon', '🚦', Color(0xFFE53935), AnswerKind.puzzle, ModeFamily.puzzles,
      'Guarda la sequenza di colori e ripetila. Ogni volta si allunga di uno: chi arriva più lontano vince.'),
  bluff('Bluff', '🃏', Color(0xFFC2185B), AnswerKind.bluff, ModeFamily.social,
      'Inventa una risposta falsa ma credibile, poi trova quella vera tra tutte. Punti per chi indovina e per chi inganna.'),
  impostor('Impostore', '🥸', Color(0xFF263238), AnswerKind.impostor, ModeFamily.social,
      'Tutti hanno la stessa parola tranne uno. Descrivetela a voce a turno, poi votate l\'impostore. Da 3 giocatori.'),
  wager('Scommessa', '💰', Color(0xFFFFB300), AnswerKind.wager, ModeFamily.social,
      'Rispondi con un numero, poi scommetti su chi ci è andato più vicino: si vince anche senza sapere la risposta.'),
  diamant('Rischia o scappa', '💎', Color(0xFF00897B), AnswerKind.live, ModeFamily.games, ''),
  doubleOrNothing('Lascia o raddoppia', '🎰', Color(0xFFE65100), AnswerKind.live, ModeFamily.games, ''),
  deal('Affari tuoi', '📦', Color(0xFFC62828), AnswerKind.live, ModeFamily.games, ''),
  hotPotato('Patata bollente', '💣', Color(0xFFD84315), AnswerKind.live, ModeFamily.games, ''),
  lastStanding('Ultimo in piedi', '👑', Color(0xFF6A1B9A), AnswerKind.live, ModeFamily.games, ''),
  battleship('Battaglia navale', '🚢', Color(0xFF1565C0), AnswerKind.live, ModeFamily.games, ''),
  merchant('Mercante in fiera', '🐓', Color(0xFFAD1457), AnswerKind.live, ModeFamily.games, ''),
  conquest('Conquista', '⚔️', Color(0xFF2E7D32), AnswerKind.live, ModeFamily.games, '');

  const GameMode(this.label, this.emoji, this.color, this.kind, this.family, this.description);

  final String label;
  final String emoji;
  final Color color;
  final AnswerKind kind;
  final ModeFamily family;
  final String description;

  int get minPlayers => switch (this) {
        GameMode.impostor => 3,
        GameMode.bluff || GameMode.wager || GameMode.hotPotato || GameMode.battleship || GameMode.merchant => 2,
        _ => 1,
      };

  bool get isLive => kind == AnswerKind.live;

  /// Lunghezza di un round: sfide, oppure spedizioni/bombe/domande per i giochi lunghi.
  /// I giochi con min == max hanno una durata fissa e nella lobby non si regolano.
  (int, int, int) get countRange => switch (this) {
        GameMode.diamant => (1, 3, 5),
        GameMode.doubleOrNothing => (3, 6, 10),
        GameMode.hotPotato => (1, 3, 6),
        GameMode.conquest => (4, 8, 15),
        GameMode.deal || GameMode.lastStanding || GameMode.battleship || GameMode.merchant => (1, 1, 1),
        _ => (1, 3, 15),
      };

  int get defaultCount => countRange.$2;
  bool get fixedLength => countRange.$1 == countRange.$3;

  /// Durata stimata di un'unità di [count], in secondi, per la stima nella lobby.
  int get secondsPerUnit => switch (this) {
        GameMode.diamant => 150,
        GameMode.doubleOrNothing => 30,
        GameMode.deal => 240,
        GameMode.hotPotato => 60,
        GameMode.lastStanding => 240,
        GameMode.battleship => 300,
        GameMode.merchant => 300,
        GameMode.conquest => 30,
        _ => 17,
      };

  static GameMode? byName(Object? name) {
    for (final m in values) {
      if (m.name == name) return m;
    }
    return null;
  }
}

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
  'games': () => [
        RoundSpec(GameMode.diamant, 2),
        RoundSpec(GameMode.conquest, 8),
        RoundSpec(GameMode.hotPotato, 2),
        RoundSpec(GameMode.doubleOrNothing, 6),
      ],
  'classic': () => [
        RoundSpec(GameMode.quiz, 4),
        RoundSpec(GameMode.flags, 3),
        RoundSpec(GameMode.trueFalse, 4),
        RoundSpec(GameMode.estimate, 3),
        RoundSpec(GameMode.whoAmI, 2),
      ],
  'world': () => [
        RoundSpec(GameMode.capitals, 4),
        RoundSpec(GameMode.whereEurope, 3),
        RoundSpec(GameMode.shapes, 3),
        RoundSpec(GameMode.distance, 2),
        RoundSpec(GameMode.whereWorld, 3),
      ],
  'italy': () => [
        RoundSpec(GameMode.whereItaly, 5),
        RoundSpec(GameMode.quiz, 3),
        RoundSpec(GameMode.categories, 1),
        RoundSpec(GameMode.higherLower, 3),
      ],
  'brains': () => [
        RoundSpec(GameMode.connections, 1),
        RoundSpec(GameMode.wordle, 1),
        RoundSpec(GameMode.anagram, 4),
        RoundSpec(GameMode.order, 3),
        RoundSpec(GameMode.intruder, 3),
      ],
  'puzzles': () => [
        RoundSpec(GameMode.memory, 2),
        RoundSpec(GameMode.jigsaw, 2),
        RoundSpec(GameMode.slide, 1),
        RoundSpec(GameMode.simon, 1),
        RoundSpec(GameMode.connections, 1),
        RoundSpec(GameMode.wordle, 1),
      ],
  'evening': () => [
        RoundSpec(GameMode.bluff, 3),
        RoundSpec(GameMode.wager, 3),
        RoundSpec(GameMode.impostor, 2),
        RoundSpec(GameMode.categories, 1),
        RoundSpec(GameMode.whoAmI, 2),
      ],
};
