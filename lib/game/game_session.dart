import 'dart:math';

import 'package:flutter/foundation.dart';

import 'challenge.dart';
import 'modes.dart';

enum Phase { lobby, roundIntro, question, review, reveal, live, leaderboard, finished, disconnected }

/// Avatar tra cui scegliere nella home.
const avatars = ['🦊', '🐼', '🐸', '🦁', '🐙', '🦄', '🐧', '🐯', '🐵', '🐨', '🦖', '🐝', '🦉', '🐬', '🐲', '🤖'];

class Player {
  Player(this.id, this.name, this.avatar, {this.score = 0, this.connected = true});

  final String id;
  final String name;
  final String avatar;
  int score;
  bool connected;

  Map<String, Object?> toJson() => {'id': id, 'name': name, 'avatar': avatar, 'score': score, 'connected': connected};

  factory Player.fromJson(Map<String, dynamic> j) => Player(
        j['id'] as String,
        j['name'] as String,
        j['avatar'] as String? ?? '🙂',
        score: j['score'] as int? ?? 0,
        connected: j['connected'] as bool? ?? true,
      );
}

/// Stato di gioco osservato dalla UI, identico per host e client.
abstract class GameSession extends ChangeNotifier {
  Phase phase = Phase.lobby;
  List<Player> players = [];
  String? myId;

  /// Lingua dei contenuti scelta dall'host (l'interfaccia segue invece la lingua del telefono).
  String contentLang = 'it';

  /// La scaletta della partita.
  List<RoundSpec> rounds = [];
  int roundIndex = 0;
  int indexInRound = 0;
  int seq = 0;

  Challenge? challenge;

  /// Fase della sfida: 0 = risposta, 1 = voto/scommessa (Bluff, Scommessa, Impostore).
  int stage = 0;

  /// Opzioni della seconda fase.
  List<String> stageOptions = [];

  /// Bluff: indice della propria risposta tra le opzioni (non votabile), -1 se nessuna.
  int stageMine = -1;

  /// Impostore: la parola segreta di questo telefono.
  String? secretWord;

  /// Nomi, cose, città: risposte di tutti in verifica e voci scartate dall'host ("id:indice").
  Map<String, List<String>> reviewAnswers = {};
  Set<String> rejected = {};

  /// Momento (locale) in cui è arrivata la sfida: i timer partono da qui.
  DateTime? questionStart;
  Object? myAnswer;
  Set<String> answered = {};
  Reveal? reveal;

  /// Punteggi all'inizio del round, per mostrare quanto ha fatto ognuno.
  Map<String, int> scoresBeforeRound = {};

  String? error;

  /// Gioco lungo in corso: stato pubblico e parte riservata a questo telefono.
  Map<String, dynamic> liveState = {};
  Map<String, dynamic> livePrivate = {};
  DateTime? liveDeadline;

  /// Durata totale della fase a tempo in corso, per l'anello del conto alla rovescia.
  int liveTotalMs = 0;

  bool get isHost;

  /// Invia la propria risposta alla sfida in corso.
  void submit(Object answer);

  /// Invia un'azione al gioco lungo in corso.
  void act(Map<String, Object?> action);

  void setLive(Map<String, dynamic> state, Map<String, dynamic>? private) {
    liveState = state;
    livePrivate = private ?? {};
    final dl = state['dl'];
    if (dl is int) {
      final d = DateTime.now().add(Duration(milliseconds: dl));
      // Stessa scadenza di prima (aggiornamento a metà fase): il totale non cambia.
      if (liveDeadline == null || d.difference(liveDeadline!).inMilliseconds.abs() > 400) liveTotalMs = dl;
      liveDeadline = d;
    } else {
      liveDeadline = null;
    }
  }

  int get liveMsLeft => liveDeadline == null ? 0 : max(0, liveDeadline!.difference(DateTime.now()).inMilliseconds);
  double get liveFraction => liveTotalMs <= 0 ? 0 : (liveMsLeft / liveTotalMs).clamp(0.0, 1.0);
  Future<void> close();

  RoundSpec? get currentRound => roundIndex < rounds.length ? rounds[roundIndex] : null;

  int get elapsedMs => questionStart == null ? 0 : DateTime.now().difference(questionStart!).inMilliseconds;

  /// Durante la fase iniziale (es. memoria) si guarda e basta.
  bool get inShowPhase => challenge != null && stage == 0 && elapsedMs < challenge!.showMs;

  /// Durata della fase in corso.
  int get stageTimeMs {
    final c = challenge;
    if (c == null) return 0;
    return stage == 1 ? c.stage2TimeMs : c.timeMs;
  }

  /// Frazione di tempo rimasto per rispondere, da 1 a 0.
  double get timeLeftFraction {
    final c = challenge;
    if (c == null || phase != Phase.question) return 0;
    if (stage == 1) return (1 - elapsedMs / max(1, c.stage2TimeMs)).clamp(0.0, 1.0);
    final win = c.answerWindowMs;
    if (win <= 0) return 0;
    final used = elapsedMs - c.showMs;
    if (used <= 0) return 1;
    return (1 - used / win).clamp(0.0, 1.0);
  }

  int get secondsLeft {
    final c = challenge;
    if (c == null) return 0;
    final left = stageTimeMs - elapsedMs;
    return left <= 0 ? 0 : (left / 1000).ceil();
  }

  List<Player> get ranking => List.of(players)..sort((a, b) => b.score.compareTo(a.score));

  Player? playerById(String id) {
    for (final p in players) {
      if (p.id == id) return p;
    }
    return null;
  }

  Player? get me => myId == null ? null : playerById(myId!);

  /// Azzera lo stato della sfida all'arrivo di una nuova.
  void resetChallengeState() {
    stage = 0;
    stageOptions = [];
    stageMine = -1;
    secretWord = null;
    reviewAnswers = {};
    rejected = {};
    myAnswer = null;
    answered = {};
    reveal = null;
  }

  void snapshotScores() => scoresBeforeRound = {for (final p in players) p.id: p.score};

  int roundGain(Player p) => p.score - (scoresBeforeRound[p.id] ?? 0);

  bool _disposed = false;

  @override
  void notifyListeners() {
    if (!_disposed) super.notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }
}
