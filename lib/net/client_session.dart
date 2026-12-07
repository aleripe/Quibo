import 'dart:async';
import 'dart:convert';
import 'dart:io';

import '../game/game_session.dart';
import '../game/modes.dart';
import '../game/questions.dart';

/// Un giocatore collegato all'host: invia risposte, riceve lo stato.
class ClientSession extends GameSession {
  ClientSession._(this._ws);

  final WebSocket _ws;
  bool _closing = false;

  @override
  bool get isHost => false;

  static Future<ClientSession> connect(String url, String name) async {
    final ws = await WebSocket.connect(url).timeout(const Duration(seconds: 6));
    ws.pingInterval = const Duration(seconds: 5);
    final s = ClientSession._(ws);
    ws.listen(s._onMessage, onDone: s._onDone, onError: (_) => s._onDone(), cancelOnError: true);
    ws.add(jsonEncode({'t': 'join', 'name': name}));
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
      case 'players':
        players = _parsePlayers(msg['players']);
        mode = GameMode.byName(msg['mode']);
      case 'start':
        totalQuestions = msg['total'] as int;
        mode = GameMode.byName(msg['mode']);
      case 'question':
        final q = questionById(msg['qid'] as String);
        if (q == null) {
          error = "Domanda sconosciuta: l'host ha una versione diversa dell'app.";
        }
        question = q;
        questionIndex = msg['i'] as int;
        questionDuration = Duration(milliseconds: msg['ms'] as int);
        deadline = DateTime.now().add(questionDuration);
        seed = msg['seed'] as int? ?? 0;
        myAnswer = null;
        correctAnswer = null;
        answered = {};
        answers = {};
        phase = Phase.question;
      case 'answered':
        answered.add(msg['id'] as String);
      case 'reveal':
        correctAnswer = msg['correct'] as int;
        answers = (msg['answers'] as Map<String, dynamic>).map((k, v) => MapEntry(k, v as int));
        players = _parsePlayers(msg['players']);
        deadline = null;
        phase = Phase.reveal;
      case 'end':
        players = _parsePlayers(msg['players']);
        deadline = null;
        phase = Phase.finished;
    }
    notifyListeners();
  }

  List<Player> _parsePlayers(Object? raw) => [
        for (final p in raw as List) Player.fromJson(p as Map<String, dynamic>),
      ];

  void _onDone() {
    if (_closing || phase == Phase.finished) return;
    phase = Phase.disconnected;
    deadline = null;
    notifyListeners();
  }

  @override
  void answer(int choice) {
    if (phase != Phase.question || myAnswer != null || question == null) return;
    myAnswer = choice;
    _ws.add(jsonEncode({'t': 'answer', 'i': questionIndex, 'c': choice}));
    notifyListeners();
  }

  @override
  Future<void> close() async {
    _closing = true;
    await _ws.close();
  }
}
