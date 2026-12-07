import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:math';

import '../game/game_session.dart';
import '../game/modes.dart';
import '../game/questions.dart';

/// Il telefono host: tiene il server WebSocket ed è l'arbitro della partita.
/// Gioca anche lui, come giocatore con id 'host'.
class HostSession extends GameSession {
  HostSession(String hostName) {
    myId = 'host';
    players = [Player('host', hostName)];
  }

  static const port = 4040;
  static const questionTime = Duration(seconds: 15);
  static const revealTime = Duration(seconds: 4);
  static const roundLength = 8;

  HttpServer? _server;
  final Map<String, WebSocket> _sockets = {};
  final Map<String, int> _pending = {};
  final Map<String, Duration> _answerTimes = {};
  List<Question> _round = [];
  DateTime? _questionStart;
  Timer? _timer;
  int _nextId = 1;

  /// Indirizzi IPv4 su cui gli altri possono raggiungerci, il più probabile per primo.
  List<String> addresses = [];

  @override
  bool get isHost => true;

  Future<void> start() async {
    _server = await HttpServer.bind(InternetAddress.anyIPv4, port, shared: true);
    _server!.listen(_handleRequest);
    addresses = await localAddresses();
    notifyListeners();
  }

  Future<void> refreshAddresses() async {
    addresses = await localAddresses();
    notifyListeners();
  }

  Future<void> _handleRequest(HttpRequest req) async {
    if (!WebSocketTransformer.isUpgradeRequest(req)) {
      req.response.statusCode = HttpStatus.notFound;
      await req.response.close();
      return;
    }
    if (phase != Phase.lobby) {
      // Prototipo: niente ingressi a partita iniziata.
      req.response.statusCode = HttpStatus.conflict;
      await req.response.close();
      return;
    }
    final ws = await WebSocketTransformer.upgrade(req);
    ws.pingInterval = const Duration(seconds: 5);
    String? id;

    ws.listen(
      (data) {
        final msg = _decode(data);
        if (msg == null) return;
        switch (msg['t']) {
          case 'join':
            if (id != null) return;
            final newId = 'p${_nextId++}';
            id = newId;
            _sockets[newId] = ws;
            players.add(Player(newId, _cleanName(msg['name'])));
            _send(ws, {'t': 'welcome', 'id': newId});
            _broadcastPlayers();
            notifyListeners();
          case 'answer':
            final pid = id;
            if (pid != null) _registerAnswer(pid, msg['i'], msg['c']);
        }
      },
      onDone: () => _onLeave(id),
      onError: (_) => _onLeave(id),
      cancelOnError: true,
    );
  }

  void _onLeave(String? id) {
    if (id == null || !_sockets.containsKey(id)) return;
    _sockets.remove(id);
    if (phase == Phase.lobby) {
      players.removeWhere((p) => p.id == id);
    } else {
      playerById(id)?.connected = false;
    }
    _broadcastPlayers();
    notifyListeners();
    if (phase == Phase.question) _maybeRevealEarly();
  }

  void setMode(GameMode m) {
    if (phase != Phase.lobby || m == mode) return;
    mode = m;
    _broadcastPlayers();
    notifyListeners();
  }

  void startGame() {
    if (phase != Phase.lobby) return;
    _round = (List.of(mode.questions)..shuffle()).take(roundLength).toList();
    totalQuestions = _round.length;
    _broadcast({'t': 'start', 'total': totalQuestions, 'mode': mode.name});
    _nextQuestion(0);
  }

  void _nextQuestion(int i) {
    if (i >= _round.length) {
      _finish();
      return;
    }
    questionIndex = i;
    question = _round[i];
    myAnswer = null;
    correctAnswer = null;
    answered = {};
    answers = {};
    _pending.clear();
    _answerTimes.clear();
    _questionStart = DateTime.now();
    questionDuration = questionTime;
    deadline = _questionStart!.add(questionTime);
    seed = Random().nextInt(1 << 30);
    phase = Phase.question;
    // Si manda la durata, non l'orario: gli orologi dei telefoni non sono allineati.
    // Il seed fa scoprire a tutti le stesse tessere dell'immagine.
    _broadcast({'t': 'question', 'i': i, 'qid': question!.id, 'ms': questionTime.inMilliseconds, 'seed': seed});
    notifyListeners();
    _timer?.cancel();
    // Piccolo margine per le risposte arrivate all'ultimo istante.
    _timer = Timer(questionTime + const Duration(milliseconds: 600), _reveal);
  }

  void _registerAnswer(String pid, Object? i, Object? c) {
    if (phase != Phase.question || i != questionIndex || c is! int) return;
    if (_pending.containsKey(pid)) return;
    if (c < 0 || c >= question!.options.length) return;
    _pending[pid] = c;
    _answerTimes[pid] = DateTime.now().difference(_questionStart!);
    answered.add(pid);
    _broadcast({'t': 'answered', 'id': pid});
    notifyListeners();
    _maybeRevealEarly();
  }

  void _maybeRevealEarly() {
    final active = players.where((p) => p.connected).length;
    if (_pending.length >= active) {
      _timer?.cancel();
      _reveal();
    }
  }

  @override
  void answer(int choice) {
    if (phase != Phase.question || myAnswer != null) return;
    myAnswer = choice;
    _registerAnswer(myId!, questionIndex, choice);
  }

  void _reveal() {
    if (phase != Phase.question) return;
    final q = question!;
    final totalMs = questionTime.inMilliseconds;
    for (final e in _pending.entries) {
      if (e.value != q.correct) continue;
      final ms = _answerTimes[e.key]!.inMilliseconds;
      final bonus = (500 * (1 - ms / totalMs)).clamp(0, 500).round();
      playerById(e.key)?.score += 500 + bonus;
    }
    correctAnswer = q.correct;
    answers = Map.of(_pending);
    deadline = null;
    phase = Phase.reveal;
    _broadcast({
      't': 'reveal',
      'i': questionIndex,
      'correct': q.correct,
      'answers': answers,
      'players': [for (final p in players) p.toJson()],
    });
    notifyListeners();
    _timer = Timer(revealTime, () => _nextQuestion(questionIndex! + 1));
  }

  void _finish() {
    phase = Phase.finished;
    deadline = null;
    _broadcast({'t': 'end', 'players': [for (final p in players) p.toJson()]});
    notifyListeners();
  }

  void _broadcastPlayers() => _broadcast({
        't': 'players',
        'mode': mode.name,
        'players': [for (final p in players) p.toJson()],
      });

  void _broadcast(Map<String, Object?> msg) {
    final s = jsonEncode(msg);
    for (final ws in _sockets.values) {
      ws.add(s);
    }
  }

  void _send(WebSocket ws, Map<String, Object?> msg) => ws.add(jsonEncode(msg));

  Map<String, dynamic>? _decode(Object? data) {
    if (data is! String) return null;
    try {
      final v = jsonDecode(data);
      return v is Map<String, dynamic> ? v : null;
    } on FormatException {
      return null;
    }
  }

  String _cleanName(Object? raw) {
    final s = (raw is String ? raw : '').trim();
    if (s.isEmpty) return 'Giocatore $_nextId';
    return s.length > 20 ? s.substring(0, 20) : s;
  }

  @override
  Future<void> close() async {
    _timer?.cancel();
    for (final ws in _sockets.values) {
      await ws.close();
    }
    _sockets.clear();
    await _server?.close(force: true);
  }
}

/// Gli IPv4 locali, con interfacce hotspot/Wi-Fi prima e rete cellulare esclusa.
Future<List<String>> localAddresses() async {
  final ifs = await NetworkInterface.list(type: InternetAddressType.IPv4);
  int rank(NetworkInterface i) {
    final n = i.name.toLowerCase();
    if (n.startsWith('rmnet') || n.startsWith('pdp_ip') || n.startsWith('ccmni') || n.startsWith('dummy')) {
      return 9; // cellulare o finte
    }
    if (n.startsWith('ap') || n.startsWith('swlan') || n.startsWith('softap') || n.startsWith('bridge')) {
      return 0; // hotspot Android (ap0, swlan0) e iPhone (bridge100)
    }
    if (n.startsWith('wlan') || n.startsWith('en')) return 1; // Wi-Fi normale
    return 5;
  }

  ifs.sort((a, b) => rank(a).compareTo(rank(b)));
  return [
    for (final i in ifs)
      if (rank(i) < 9)
        for (final a in i.addresses) a.address,
  ];
}
