import 'dart:convert';
import 'dart:io';

import '../game/challenge.dart';
import '../game/game_session.dart';
import '../game/modes.dart';

/// Un giocatore collegato all'host: invia risposte, riceve lo stato.
class ClientSession extends GameSession {
  ClientSession._(this._ws);

  final WebSocket _ws;
  bool _closing = false;

  @override
  bool get isHost => false;

  static Future<ClientSession> connect(String url, String name, String avatar) async {
    final ws = await WebSocket.connect(url).timeout(const Duration(seconds: 6));
    ws.pingInterval = const Duration(seconds: 5);
    final s = ClientSession._(ws);
    ws.listen(s._onMessage, onDone: s._onDone, onError: (_) => s._onDone(), cancelOnError: true);
    ws.add(jsonEncode({'t': 'join', 'name': name, 'avatar': avatar}));
    return s;
  }

  void _onMessage(Object? data) {
    if (data is! String) return;
    final Map<String, dynamic> msg;
    try {
      msg = jsonDecode(data) as Map<String, dynamic>;
    } on Object {
      return;
    }

    switch (msg['t']) {
      case 'welcome':
        myId = msg['id'] as String;
      case 'lobby':
        if (phase == Phase.finished) phase = Phase.lobby;
        players = _parsePlayers(msg['players']);
        rounds = _parseRounds(msg['rounds']);
      case 'start':
        rounds = _parseRounds(msg['rounds']);
      case 'round':
        roundIndex = msg['r'] as int;
        indexInRound = 0;
        players = _parsePlayers(msg['players']);
        challenge = null;
        reveal = null;
        snapshotScores();
        phase = Phase.roundIntro;
      case 'q':
        final c = Challenge.fromPublicJson(msg['c']);
        if (c == null) {
          error = "Sfida sconosciuta: l'host ha una versione più nuova dell'app.";
          return;
        }
        seq = msg['seq'] as int;
        roundIndex = msg['r'] as int;
        indexInRound = msg['i'] as int;
        challenge = c;
        questionStart = DateTime.now();
        myAnswer = null;
        answered = {};
        reveal = null;
        phase = Phase.question;
      case 'answered':
        answered.add(msg['id'] as String);
      case 'reveal':
        if (msg['seq'] != seq) return;
        reveal = Reveal.fromJson(msg['rv'] as Map<String, dynamic>);
        players = _parsePlayers(msg['players']);
        phase = Phase.reveal;
      case 'board':
        roundIndex = msg['r'] as int;
        players = _parsePlayers(msg['players']);
        phase = Phase.leaderboard;
      case 'end':
        players = _parsePlayers(msg['players']);
        challenge = null;
        phase = Phase.finished;
    }
    notifyListeners();
  }

  List<Player> _parsePlayers(Object? raw) => [
        for (final p in (raw as List? ?? const [])) Player.fromJson(p as Map<String, dynamic>),
      ];

  List<RoundSpec> _parseRounds(Object? raw) => [
        for (final r in (raw as List? ?? const [])) ?RoundSpec.fromJson(r),
      ];

  void _onDone() {
    if (_closing || phase == Phase.finished) return;
    phase = Phase.disconnected;
    notifyListeners();
  }

  @override
  void submit(Object answer) {
    if (phase != Phase.question || myAnswer != null || challenge == null) return;
    myAnswer = answer;
    _ws.add(jsonEncode({'t': 'answer', 'seq': seq, 'a': answer}));
    notifyListeners();
  }

  @override
  Future<void> close() async {
    _closing = true;
    await _ws.close();
  }
}
