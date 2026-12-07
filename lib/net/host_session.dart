import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:math';

import '../game/game_session.dart';
import '../game/generators.dart';
import '../game/modes.dart';
import '../game/scoring.dart';

/// Il telefono host: tiene il server WebSocket, genera le sfide e assegna i punti.
/// Gioca anche lui, come giocatore con id 'host'. Nessun limite di giocatori.
class HostSession extends GameSession {
  HostSession(String hostName, String avatar) {
    myId = 'host';
    players = [Player('host', hostName, avatar)];
    rounds = presets['Classica']!();
  }

  static const port = 4040;
  static const introTime = Duration(milliseconds: 3500);
  static const leaderboardTime = Duration(seconds: 6);
  static const maxPerRound = 15;

  HttpServer? _server;
  final Map<String, WebSocket> _sockets = {};
  final GenContext _gen = GenContext(Random());
  final Map<String, Object> _answers = {};
  final Map<String, int> _elapsed = {};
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

  // ---------------------------------------------------------------- composizione

  void _lobbyChanged() {
    _broadcastLobby();
    notifyListeners();
  }

  void addRound(GameMode m) {
    if (phase != Phase.lobby) return;
    rounds.add(RoundSpec(m, 3));
    _lobbyChanged();
  }

  void removeRound(int i) {
    if (phase != Phase.lobby || i < 0 || i >= rounds.length) return;
    rounds.removeAt(i);
    _lobbyChanged();
  }

  void moveRound(int from, int to) {
    if (phase != Phase.lobby) return;
    if (to > from) to--; // convenzione di ReorderableListView
    rounds.insert(to, rounds.removeAt(from));
    _lobbyChanged();
  }

  void setCount(int i, int count) {
    if (phase != Phase.lobby || i < 0 || i >= rounds.length) return;
    rounds[i].count = count.clamp(1, maxPerRound);
    _lobbyChanged();
  }

  void applyPreset(String name) {
    final p = presets[name];
    if (phase != Phase.lobby || p == null) return;
    rounds = p();
    _lobbyChanged();
  }

  void randomRounds() {
    if (phase != Phase.lobby) return;
    final modes = List.of(GameMode.values)..shuffle(_gen.rng);
    rounds = [for (final m in modes.take(5)) RoundSpec(m, 2 + _gen.rng.nextInt(3))];
    _lobbyChanged();
  }

  // ---------------------------------------------------------------- rete

  Future<void> _handleRequest(HttpRequest req) async {
    if (!WebSocketTransformer.isUpgradeRequest(req)) {
      req.response.statusCode = HttpStatus.notFound;
      await req.response.close();
      return;
    }
    if (phase != Phase.lobby) {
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
            final av = msg['avatar'];
            players.add(Player(newId, _cleanName(msg['name']), av is String && av.length <= 16 ? av : '🙂'));
            _send(ws, {'t': 'welcome', 'id': newId});
            _lobbyChanged();
          case 'answer':
            final pid = id;
            if (pid != null) _register(pid, msg['seq'], msg['a']);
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
    _lobbyChanged();
    if (phase == Phase.question) _maybeRevealEarly();
  }

  // ---------------------------------------------------------------- partita

  void startGame() {
    if (phase != Phase.lobby || rounds.isEmpty) return;
    for (final p in players) {
      p.score = 0;
    }
    roundIndex = 0;
    _broadcast({'t': 'start', 'rounds': [for (final r in rounds) r.toJson()]});
    _startRound();
  }

  void _startRound() {
    if (roundIndex >= rounds.length) {
      _finish();
      return;
    }
    indexInRound = 0;
    challenge = null;
    reveal = null;
    snapshotScores();
    phase = Phase.roundIntro;
    _broadcast({'t': 'round', 'r': roundIndex, 'players': _playersJson()});
    notifyListeners();
    _schedule(introTime, _nextChallenge);
  }

  void _nextChallenge() {
    final round = rounds[roundIndex];
    if (indexInRound >= round.count) {
      _endRound();
      return;
    }
    _gen.players = [for (final p in players) if (p.connected) (p.id, p.name)];
    final c = generateChallenge(round.mode, _gen);
    challenge = c;
    seq++;
    _answers.clear();
    _elapsed.clear();
    answered = {};
    myAnswer = null;
    reveal = null;
    questionStart = DateTime.now();
    phase = Phase.question;
    _broadcast({'t': 'q', 'seq': seq, 'r': roundIndex, 'i': indexInRound, 'c': c.toPublicJson()});
    notifyListeners();
    // Piccolo margine per le risposte arrivate all'ultimo istante.
    _schedule(Duration(milliseconds: c.timeMs + 700), _reveal);
  }

  void _register(String pid, Object? s, Object? a) {
    final c = challenge;
    if (phase != Phase.question || c == null || s != seq || _answers.containsKey(pid)) return;
    final v = c.validate(a);
    if (v == null) return;
    final now = DateTime.now().difference(questionStart!).inMilliseconds;
    _answers[pid] = v;
    _elapsed[pid] = max(0, now - c.showMs);
    answered.add(pid);
    _broadcast({'t': 'answered', 'id': pid});
    notifyListeners();
    _maybeRevealEarly();
  }

  void _maybeRevealEarly() {
    final active = players.where((p) => p.connected).length;
    if (_answers.length >= active) _reveal();
  }

  @override
  void submit(Object answer) {
    if (phase != Phase.question || myAnswer != null) return;
    myAnswer = answer;
    _register(myId!, seq, answer);
    notifyListeners();
  }

  void _reveal() {
    final c = challenge;
    if (phase != Phase.question || c == null) return;
    _timer?.cancel();
    final rv = scoreChallenge(c, _answers, _elapsed);
    rv.points.forEach((id, pts) => playerById(id)?.score += pts);
    reveal = rv;
    phase = Phase.reveal;
    _broadcast({'t': 'reveal', 'seq': seq, 'rv': rv.toJson(), 'players': _playersJson()});
    notifyListeners();
    indexInRound++;
    final wait = switch (c.kind) {
      AnswerKind.vote || AnswerKind.players || AnswerKind.number || AnswerKind.order => 6500,
      AnswerKind.reaction => 4500,
      AnswerKind.choice => c.note == null ? 3500 : 5500,
    };
    _schedule(Duration(milliseconds: wait), _nextChallenge);
  }

  void _endRound() {
    roundIndex++;
    if (roundIndex >= rounds.length) {
      _finish();
      return;
    }
    phase = Phase.leaderboard;
    _broadcast({'t': 'board', 'r': roundIndex, 'players': _playersJson()});
    notifyListeners();
    _schedule(leaderboardTime, _startRound);
  }

  void _finish() {
    phase = Phase.finished;
    challenge = null;
    _broadcast({'t': 'end', 'players': _playersJson()});
    notifyListeners();
  }

  /// Dopo la classifica finale: si torna nella sala con gli stessi giocatori.
  void backToLobby() {
    if (phase != Phase.finished) return;
    for (final p in players) {
      p.score = 0;
    }
    players.removeWhere((p) => !p.connected);
    phase = Phase.lobby;
    challenge = null;
    reveal = null;
    _lobbyChanged();
  }

  void _schedule(Duration d, void Function() f) {
    _timer?.cancel();
    _timer = Timer(d, f);
  }

  // ---------------------------------------------------------------- utilità

  List<Map<String, Object?>> _playersJson() => [for (final p in players) p.toJson()];

  void _broadcastLobby() => _broadcast({
        't': 'lobby',
        'players': _playersJson(),
        'rounds': [for (final r in rounds) r.toJson()],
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
    return s.length > 16 ? s.substring(0, 16) : s;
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
