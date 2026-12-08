import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:math';

import '../game/game_session.dart';
import '../game/generators.dart';
import '../game/modes.dart';
import '../game/challenge.dart';
import '../game/content/pack.dart';
import '../game/scoring.dart';
import '../game/text_match.dart';
import '../game/live/live_game.dart';
import '../game/live/registry.dart';

/// Il telefono host: tiene il server WebSocket, genera le sfide e assegna i punti.
/// Gioca anche lui, come giocatore con id 'host'. Nessun limite di giocatori.
class HostSession extends GameSession {
  HostSession(String hostName, String avatar, {String lang = 'it'}) {
    myId = 'host';
    players = [Player('host', hostName, avatar)];
    contentLang = contentLanguages.containsKey(lang) ? lang : 'it';
  }

  static const port = 4040;
  static const introTime = Duration(milliseconds: 3500);
  static const leaderboardTime = Duration(seconds: 6);
  static const maxPerRound = 15;

  HttpServer? _server;
  final Map<String, WebSocket> _sockets = {};
  late final GenContext _gen;

  /// Contenuti nella lingua scelta per la partita.
  late ContentPack pack;
  final Map<String, Object> _answers = {};
  final Map<String, int> _elapsed = {};
  Timer? _timer;
  int _nextId = 1;

  /// Indirizzi IPv4 su cui gli altri possono raggiungerci, il più probabile per primo.
  List<String> addresses = [];

  @override
  bool get isHost => true;

  Future<void> start() async {
    pack = await ContentPack.load(contentLang);
    _gen = GenContext(Random(), pack);
    rounds = _available(presets.values.first());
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

  List<RoundSpec> _available(List<RoundSpec> r) => [for (final x in r) if (pack.availableModes.contains(x.mode)) x];

  /// Cambia la lingua dei contenuti: le modalità che non esistono in quella lingua escono dalla scaletta.
  Future<void> setLanguage(String lang) async {
    if (phase != Phase.lobby || lang == contentLang || !contentLanguages.containsKey(lang)) return;
    pack = await ContentPack.load(lang);
    contentLang = lang;
    _gen
      ..pack = pack
      ..resetUsed();
    rounds = _available(rounds);
    if (rounds.isEmpty) rounds = _available(presets.values.first());
    _lobbyChanged();
  }

  void addRound(GameMode m) {
    if (phase != Phase.lobby || !pack.availableModes.contains(m)) return;
    rounds.add(RoundSpec(m, m.defaultCount));
    _lobbyChanged();
  }

  void removeRound(int i) {
    if (phase != Phase.lobby || i < 0 || i >= rounds.length) return;
    rounds.removeAt(i);
    _lobbyChanged();
  }

  void moveRound(int from, int to) {
    if (phase != Phase.lobby) return;
    rounds.insert(to, rounds.removeAt(from));
    _lobbyChanged();
  }

  void setCount(int i, int count) {
    if (phase != Phase.lobby || i < 0 || i >= rounds.length) return;
    final (lo, _, hi) = rounds[i].mode.countRange;
    rounds[i].count = count.clamp(lo, hi);
    _lobbyChanged();
  }

  void applyPreset(String name) {
    final p = presets[name];
    if (phase != Phase.lobby || p == null) return;
    rounds = _available(p());
    _lobbyChanged();
  }

  void randomRounds() {
    if (phase != Phase.lobby) return;
    final modes = List.of(pack.availableModes)..shuffle(_gen.rng);
    rounds = [for (final m in modes.take(5)) RoundSpec(m, m.isLive ? m.defaultCount : 2 + _gen.rng.nextInt(3))];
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
          case 'act':
            final pid = id;
            final a = msg['a'];
            if (pid != null && phase == Phase.live && msg['seq'] == seq && a is Map<String, dynamic>) _live?.act(pid, a);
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
    if (phase == Phase.question) _maybeEndEarly();
    if (phase == Phase.live) _live?.playerLeft(id);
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
    _schedule(introTime, rounds[roundIndex].mode.isLive ? _startLive : _nextChallenge);
  }

  // ---------------------------------------------------------------- giochi lunghi

  LiveGame? _live;
  final Map<String, Timer> _liveTimers = {};

  void _startLive() {
    final mode = rounds[roundIndex].mode;
    seq++;
    final game = createLiveGame(mode, _HostLiveContext(this, rounds[roundIndex].count));
    if (game == null) {
      _endRound();
      return;
    }
    _live = game;
    phase = Phase.live;
    game.start();
  }

  void _pushLive() {
    final game = _live;
    if (game == null) return;
    final pub = game.publicJson();
    setLive(pub, game.privateState(myId!));
    final players = _playersJson();
    for (final e in _sockets.entries) {
      _send(e.value, {'t': 'live', 'seq': seq, 'r': roundIndex, 'players': players, 's': pub, 'p': game.privateState(e.key)});
    }
    notifyListeners();
  }

  void _liveFinished(Map<String, int> points) {
    points.forEach((id, pts) => playerById(id)?.score += pts);
    _pushLive();
    _schedule(const Duration(seconds: 8), () {
      _stopLive();
      _endRound();
    });
  }

  void _stopLive() {
    for (final t in _liveTimers.values) {
      t.cancel();
    }
    _liveTimers.clear();
    _live = null;
  }

  Challenge _liveQuestion() {
    final modes = [for (final m in liveQuestionModes) if (pack.availableModes.contains(m)) m];
    _gen.players = [for (final p in players) if (p.connected) (p.id, p.name)];
    return generateChallenge(modes[_gen.rng.nextInt(modes.length)], _gen);
  }

  @override
  void act(Map<String, Object?> action) {
    if (phase == Phase.live) _live?.act(myId!, Map<String, dynamic>.of(action));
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
    _a0 = {};
    _e0 = {};
    _stage2 = null;
    _foundTruth = {};
    resetChallengeState();
    questionStart = DateTime.now();
    phase = Phase.question;
    _broadcast({'t': 'q', 'seq': seq, 'r': roundIndex, 'i': indexInRound, 'c': c.toPublicJson()});
    if (c.kind == AnswerKind.impostor) _sendSecrets(c);
    notifyListeners();
    // Piccolo margine per le risposte arrivate all'ultimo istante.
    _schedule(Duration(milliseconds: c.timeMs + 700), _endStage);
  }

  /// Impostore: ognuno riceve la sua parola in privato.
  void _sendSecrets(Challenge c) {
    final word = c.accepted[0], fake = c.accepted[1];
    final impostor = c.answer as String;
    for (final p in players.where((p) => p.connected)) {
      final w = p.id == impostor ? fake : word;
      if (p.id == myId) {
        secretWord = w;
      } else {
        final ws = _sockets[p.id];
        if (ws != null) _send(ws, {'t': 'secret', 'seq': seq, 'word': w});
      }
    }
  }

  void _register(String pid, Object? s, Object? a) {
    final c = challenge;
    if (phase != Phase.question || c == null || s != seq || _answers.containsKey(pid)) return;
    final v = c.validate(a, stage: stage, stage2Options: stageOptions.length);
    if (v == null) return;
    if (stage == 1 && c.kind == AnswerKind.bluff && v == _mineOf(pid)) return; // non si vota la propria
    final now = DateTime.now().difference(questionStart!).inMilliseconds;
    _answers[pid] = v;
    _elapsed[pid] = max(0, now - (stage == 0 ? c.showMs : 0));
    answered.add(pid);
    _broadcast({'t': 'answered', 'id': pid});
    notifyListeners();
    _maybeEndEarly();
  }

  void _maybeEndEarly() {
    final active = players.where((p) => p.connected).length;
    if (_answers.length >= active) _endStage();
  }

  @override
  void submit(Object answer) {
    if (phase != Phase.question || myAnswer != null) return;
    myAnswer = answer;
    _register(myId!, seq, answer);
    notifyListeners();
  }

  /// Fine della fase in corso: seconda fase, verifica o rivelazione.
  void _endStage() {
    final c = challenge;
    if (phase != Phase.question || c == null) return;
    _timer?.cancel();
    if (stage == 0 && c.hasStage2) {
      _startStage2(c);
    } else if (stage == 0 && c.kind == AnswerKind.categories) {
      _startReview();
    } else {
      _reveal();
    }
  }

  Map<String, Object> _a0 = {};
  Map<String, int> _e0 = {};
  Stage2? _stage2;
  Set<String> _foundTruth = {};
  final Map<String, int> _mine = {};

  int _mineOf(String pid) => _mine[pid] ?? -1;

  void _startStage2(Challenge c) {
    _a0 = Map.of(_answers);
    _e0 = Map.of(_elapsed);
    _answers.clear();
    _elapsed.clear();
    _mine.clear();
    final s2 = switch (c.kind) {
      AnswerKind.bluff => _bluffStage(c),
      AnswerKind.wager => _wagerStage(c),
      _ => _impostorStage(),
    };
    if (s2.options.isEmpty) {
      _reveal();
      return;
    }
    _stage2 = s2;
    stage = 1;
    stageOptions = s2.options;
    myAnswer = null;
    answered = {};
    questionStart = DateTime.now();
    _broadcast({'t': 'stage', 'seq': seq, 'options': s2.options});
    // Bluff: ognuno sa qual è la propria risposta, per non poterla votare.
    if (c.kind == AnswerKind.bluff) {
      for (var i = 0; i < s2.authors.length; i++) {
        for (final a in s2.authors[i]) {
          _mine[a] = i;
        }
      }
      for (final id in _foundTruth) {
        _mine[id] = s2.correct.first;
      }
      stageMine = _mineOf(myId!);
      _mine.forEach((pid, i) {
        final ws = _sockets[pid];
        if (ws != null) _send(ws, {'t': 'mine', 'seq': seq, 'i': i});
      });
    }
    notifyListeners();
    _schedule(Duration(milliseconds: c.stage2TimeMs + 700), _endStage);
  }

  Stage2 _bluffStage(Challenge c) {
    final options = <String>[c.answer as String];
    final authors = <List<String>>[[]];
    final byNorm = <String, int>{normalize(c.answer as String): 0};
    _a0.forEach((pid, a) {
      final text = a as String;
      if (matches(text, c.accepted)) {
        _foundTruth.add(pid);
        return;
      }
      final n = normalize(text);
      final i = byNorm[n];
      if (i != null) {
        authors[i].add(pid);
      } else {
        byNorm[n] = options.length;
        options.add(text);
        authors.add([pid]);
      }
    });
    final order = List.generate(options.length, (i) => i)..shuffle(_gen.rng);
    return Stage2(
      options: [for (final i in order) options[i]],
      authors: [for (final i in order) authors[i]],
      correct: {order.indexOf(0)},
    );
  }

  Stage2 _wagerStage(Challenge c) {
    final target = c.answer as num;
    final byValue = <num, List<String>>{};
    _a0.forEach((pid, a) => byValue.putIfAbsent(a as num, () => []).add(pid));
    final values = byValue.keys.toList()..sort();
    final best = values.isEmpty ? 0 : values.map((v) => (v - target).abs()).reduce(min);
    return Stage2(
      options: [
        for (final v in values)
          '${pack.fmtNum(v)}${c.unit == null ? '' : ' ${c.unit}'} · ${byValue[v]!.map((id) => playerById(id)?.name ?? '?').join(', ')}',
      ],
      authors: [for (final v in values) byValue[v]!],
      correct: {for (var i = 0; i < values.length; i++) if ((values[i] - target).abs() == best) i},
    );
  }

  Stage2 _impostorStage() {
    final ps = players.where((p) => p.connected).toList();
    return Stage2(options: [for (final p in ps) p.name], authors: [for (final p in ps) [p.id]], ids: [for (final p in ps) p.id]);
  }

  /// Nomi, cose, città: l'host controlla le risposte prima dei punti.
  void _startReview() {
    _a0 = Map.of(_answers);
    reviewAnswers = {for (final e in _a0.entries) e.key: (e.value as List).cast<String>()};
    rejected = {};
    phase = Phase.review;
    _broadcastReview();
    notifyListeners();
  }

  void _broadcastReview() => _broadcast({'t': 'review', 'seq': seq, 'answers': reviewAnswers, 'rejected': rejected.toList()});

  void toggleReject(String pid, int index) {
    if (phase != Phase.review) return;
    final key = '$pid:$index';
    if (!rejected.remove(key)) rejected.add(key);
    _broadcastReview();
    notifyListeners();
  }

  void confirmReview() {
    if (phase != Phase.review) return;
    phase = Phase.question; // _reveal parte dalla fase di gioco
    _answers
      ..clear()
      ..addAll(_a0);
    _reveal();
  }

  void _reveal() {
    final c = challenge;
    if (phase != Phase.question || c == null) return;
    _timer?.cancel();
    final staged = c.hasStage2 && _stage2 != null;
    final rv = scoreChallenge(
      c,
      staged ? _a0 : Map.of(_answers),
      staged ? _e0 : Map.of(_elapsed),
      a1: staged ? Map.of(_answers) : const {},
      stage2: _stage2 ?? (c.hasStage2 ? Stage2(options: const [], authors: const [], ids: const []) : null),
      rejected: rejected,
      foundTruth: _foundTruth,
    );
    rv.points.forEach((id, pts) => playerById(id)?.score += pts);
    reveal = rv;
    phase = Phase.reveal;
    _broadcast({'t': 'reveal', 'seq': seq, 'rv': rv.toJson(), 'players': _playersJson()});
    notifyListeners();
    indexInRound++;
    final wait = switch (c.kind) {
      AnswerKind.choice => c.note == null ? 3500 : 5500,
      AnswerKind.text => 4500,
      AnswerKind.map || AnswerKind.number || AnswerKind.order || AnswerKind.puzzle => 7000,
      AnswerKind.categories || AnswerKind.bluff || AnswerKind.wager || AnswerKind.impostor || AnswerKind.live => 9000,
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
    _stopLive();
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
        'lang': contentLang,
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
    _stopLive();
    for (final ws in _sockets.values) {
      await ws.close();
    }
    _sockets.clear();
    await _server?.close(force: true);
  }
}

/// Il contesto che l'host offre a un gioco lungo.
class _HostLiveContext implements LiveContext {
  _HostLiveContext(this.host, this.count);

  final HostSession host;

  @override
  final int count;

  @override
  late final List<LivePlayer> players = [for (final p in host.players) LivePlayer(p.id, p.name)];

  @override
  Random get rng => host._gen.rng;

  @override
  ContentPack get pack => host.pack;

  @override
  bool connected(String id) => host.playerById(id)?.connected ?? false;

  @override
  Challenge question() => host._liveQuestion();

  @override
  void update() => host._pushLive();

  @override
  void after(String key, Duration d, void Function() f) {
    host._liveTimers.remove(key)?.cancel();
    host._liveTimers[key] = Timer(d, () {
      host._liveTimers.remove(key);
      if (host.phase == Phase.live) f();
    });
  }

  @override
  void cancel(String key) => host._liveTimers.remove(key)?.cancel();

  @override
  void finish(Map<String, int> points) => host._liveFinished(points);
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
