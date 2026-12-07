import 'package:flutter/foundation.dart';

import 'challenge.dart';
import 'modes.dart';

enum Phase { lobby, roundIntro, question, reveal, leaderboard, finished, disconnected }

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

  /// La scaletta della partita.
  List<RoundSpec> rounds = [];
  int roundIndex = 0;
  int indexInRound = 0;
  int seq = 0;

  Challenge? challenge;

  /// Momento (locale) in cui è arrivata la sfida: i timer partono da qui.
  DateTime? questionStart;
  Object? myAnswer;
  Set<String> answered = {};
  Reveal? reveal;

  /// Punteggi all'inizio del round, per mostrare quanto ha fatto ognuno.
  Map<String, int> scoresBeforeRound = {};

  String? error;

  bool get isHost;

  /// Invia la propria risposta alla sfida in corso.
  void submit(Object answer);
  Future<void> close();

  RoundSpec? get currentRound => roundIndex < rounds.length ? rounds[roundIndex] : null;

  int get elapsedMs => questionStart == null ? 0 : DateTime.now().difference(questionStart!).inMilliseconds;

  /// Durante la fase iniziale (es. memoria) si guarda e basta.
  bool get inShowPhase => challenge != null && elapsedMs < challenge!.showMs;

  /// Frazione di tempo rimasto per rispondere, da 1 a 0.
  double get timeLeftFraction {
    final c = challenge;
    if (c == null || phase != Phase.question) return 0;
    final win = c.answerWindowMs;
    if (win <= 0) return 0;
    final used = elapsedMs - c.showMs;
    if (used <= 0) return 1;
    return (1 - used / win).clamp(0.0, 1.0);
  }

  int get secondsLeft {
    final c = challenge;
    if (c == null) return 0;
    final left = c.timeMs - elapsedMs;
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
