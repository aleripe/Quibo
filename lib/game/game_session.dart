import 'package:flutter/foundation.dart';

import 'modes.dart';
import 'questions.dart';

enum Phase { lobby, question, reveal, finished, disconnected }

class Player {
  Player(this.id, this.name, {this.score = 0, this.connected = true});

  final String id;
  final String name;
  int score;
  bool connected;

  Map<String, Object?> toJson() =>
      {'id': id, 'name': name, 'score': score, 'connected': connected};

  factory Player.fromJson(Map<String, dynamic> j) => Player(
        j['id'] as String,
        j['name'] as String,
        score: j['score'] as int,
        connected: j['connected'] as bool? ?? true,
      );
}

/// Stato di gioco osservato dalla UI, identico per host e client.
abstract class GameSession extends ChangeNotifier {
  Phase phase = Phase.lobby;
  List<Player> players = [];
  String? myId;
  GameMode mode = GameMode.quiz;

  int totalQuestions = 0;
  int seed = 0;
  int? questionIndex;
  Question? question;
  DateTime? deadline;
  Duration questionDuration = Duration.zero;

  int? myAnswer;
  int? correctAnswer;
  Set<String> answered = {};
  Map<String, int> answers = {};

  String? error;

  bool get isHost;
  void answer(int choice);
  Future<void> close();

  Duration get remaining {
    final d = deadline;
    if (d == null) return Duration.zero;
    final r = d.difference(DateTime.now());
    return r.isNegative ? Duration.zero : r;
  }

  List<Player> get ranking =>
      List.of(players)..sort((a, b) => b.score.compareTo(a.score));

  Player? playerById(String id) {
    for (final p in players) {
      if (p.id == id) return p;
    }
    return null;
  }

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
