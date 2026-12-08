import 'dart:math';

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../../game/challenge.dart';
import '../../game/game_session.dart';
import '../../ui/theme.dart';
import '../../ui/widgets.dart';
import '../common.dart';

const _groupColors = [Color(0xFFFFC300), Color(0xFF06D6A0), Color(0xFF4CC9F0), Color(0xFFB388FF)];

// ================================================================== Connessioni

class ConnectionsGame extends StatefulWidget {
  const ConnectionsGame({super.key, required this.s, required this.c});

  final GameSession s;
  final Challenge c;

  @override
  State<ConnectionsGame> createState() => _ConnectionsGameState();
}

class _ConnectionsGameState extends State<ConnectionsGame> with AutoSubmit {
  late final List<(String, List<String>)> _groups;
  late List<String> _words;
  final Set<String> _selected = {};
  final List<int> _solved = [];
  int _mistakes = 0;
  String? _message;
  static const maxMistakes = 4;

  @override
  GameSession get session => widget.s;

  @override
  void initState() {
    super.initState();
    final v = widget.c.visual ?? const {};
    _groups = [
      for (final g in (v['groups'] as List? ?? const []))
        ((g as Map)['name'].toString(), [for (final w in g['words'] as List) w.toString()]),
    ];
    _words = [for (final g in _groups) ...g.$2]..shuffle(Random(v['seed'] as int? ?? 0));
    armAutoSubmit();
  }

  @override
  void onDeadline() => _finish();

  void _finish() {
    if (widget.s.myAnswer != null) return;
    widget.s.submit({
      'ok': _solved.length == _groups.length,
      'steps': _mistakes,
      'ms': widget.s.elapsedMs,
      'progress': _solved.length,
    });
  }

  void _check() {
    final sel = _selected.toList();
    for (var gi = 0; gi < _groups.length; gi++) {
      final g = _groups[gi].$2;
      final hit = sel.where(g.contains).length;
      if (hit == 4) {
        HapticFeedback.mediumImpact();
        setState(() {
          _solved.add(gi);
          _words.removeWhere(g.contains);
          _selected.clear();
          _message = null;
        });
        if (_solved.length == _groups.length) _finish();
        return;
      }
    }
    final best = _groups.map((g) => sel.where(g.$2.contains).length).reduce(max);
    HapticFeedback.heavyImpact();
    final found = _solved.length;
    setState(() {
      _mistakes++;
      _message = best == 3 ? 'Quasi! Ne manca una' : 'No, non sono un gruppo';
      if (_mistakes >= maxMistakes) {
        _message = 'Errori finiti!';
        for (var gi = 0; gi < _groups.length; gi++) {
          if (!_solved.contains(gi)) _solved.add(gi);
        }
        _words.clear();
      }
    });
    if (_mistakes >= maxMistakes) {
      // Si manda il risultato reale: i gruppi trovati prima degli errori.
      widget.s.submit({'ok': false, 'steps': _mistakes, 'ms': widget.s.elapsedMs, 'progress': found});
    }
  }

  @override
  Widget build(BuildContext context) {
    final done = widget.s.myAnswer != null;
    return Column(
      children: [
        for (final gi in _solved)
          Padding(
            padding: const EdgeInsets.only(bottom: 6),
            child: Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 10),
              decoration: BoxDecoration(color: _groupColors[gi % 4], borderRadius: BorderRadius.circular(14)),
              child: Column(
                children: [
                  Text(_groups[gi].$1.toUpperCase(),
                      style: const TextStyle(fontWeight: FontWeight.w700, color: Color(0xFF240046))),
                  Text(_groups[gi].$2.join(', '), textAlign: TextAlign.center, style: const TextStyle(color: Color(0xFF240046))),
                ],
              ),
            ),
          ),
        Expanded(
          child: GridView.count(
            crossAxisCount: 4,
            mainAxisSpacing: 6,
            crossAxisSpacing: 6,
            childAspectRatio: 1.05,
            children: [
              for (final w in _words)
                GestureDetector(
                  onTap: done
                      ? null
                      : () => setState(() {
                            if (!_selected.remove(w) && _selected.length < 4) _selected.add(w);
                            HapticFeedback.selectionClick();
                          }),
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 120),
                    decoration: BoxDecoration(
                      color: _selected.contains(w) ? Q.yellow : const Color(0xFFEDE7F6),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    alignment: Alignment.center,
                    padding: const EdgeInsets.all(2),
                    child: FittedBox(
                      child: Text(w,
                          style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 15, color: Color(0xFF240046))),
                    ),
                  ),
                ),
            ],
          ),
        ),
        const SizedBox(height: 6),
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Text('Errori: ', style: TextStyle(color: Q.textDim)),
            for (var i = 0; i < maxMistakes; i++)
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 3),
                child: Icon(Icons.circle, size: 14, color: i < maxMistakes - _mistakes ? Q.pink : const Color(0x33FFFFFF)),
              ),
          ],
        ),
        if (_message != null) Text(_message!, style: const TextStyle(fontWeight: FontWeight.w700, color: Q.yellow)),
        const SizedBox(height: 6),
        if (done)
          Text(_solved.length == _groups.length && _mistakes < maxMistakes ? 'Risolto! Aspettiamo gli altri…' : 'Aspettiamo gli altri…',
              style: const TextStyle(color: Q.textDim))
        else
          Row(
            children: [
              Expanded(
                child: ChunkyButton(
                  color: Q.cardStrong,
                  foreground: Colors.white,
                  depth: 4,
                  height: 52,
                  onTap: () => setState(() => _words.shuffle()),
                  child: const Text('Mescola'),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: ChunkyButton(height: 52, onTap: _selected.length == 4 ? _check : null, child: const Text('Prova')),
              ),
            ],
          ),
      ],
    );
  }
}

// ================================================================== Parola segreta

/// Dizionario per validare i tentativi (caricato una volta).
abstract final class Dictionary {
  static final Map<String, Future<Set<String>>> _words = {};

  static Future<Set<String>> words(String lang) => _words.putIfAbsent(
        lang,
        () => rootBundle
            .loadString('assets/content/$lang/words5.txt')
            .then((t) => t.split('\n').map((w) => w.trim().toUpperCase()).where((w) => w.length == 5).toSet()),
      );
}

enum _Hit { none, miss, present, exact }

List<_Hit> _score(String guess, String word) {
  final res = List.filled(5, _Hit.miss);
  final left = <String, int>{};
  for (var i = 0; i < 5; i++) {
    if (guess[i] == word[i]) {
      res[i] = _Hit.exact;
    } else {
      left[word[i]] = (left[word[i]] ?? 0) + 1;
    }
  }
  for (var i = 0; i < 5; i++) {
    if (res[i] == _Hit.exact) continue;
    final n = left[guess[i]] ?? 0;
    if (n > 0) {
      res[i] = _Hit.present;
      left[guess[i]] = n - 1;
    }
  }
  return res;
}

Color _hitColor(_Hit h) => switch (h) {
      _Hit.exact => const Color(0xFF2E7D32),
      _Hit.present => const Color(0xFFF9A825),
      _Hit.miss => const Color(0xFF4A3B5C),
      _Hit.none => const Color(0x22FFFFFF),
    };

class WordleGame extends StatefulWidget {
  const WordleGame({super.key, required this.s, required this.c});

  final GameSession s;
  final Challenge c;

  @override
  State<WordleGame> createState() => _WordleGameState();
}

class _WordleGameState extends State<WordleGame> with AutoSubmit {
  late final String _word = (widget.c.visual?['word'] as String? ?? 'CARTA').toUpperCase();
  final List<String> _guesses = [];
  String _current = '';
  String? _message;
  Set<String>? _dict;

  @override
  GameSession get session => widget.s;

  @override
  void initState() {
    super.initState();
    Dictionary.words(widget.c.visual?['lang'] as String? ?? 'it').then((d) {
      if (mounted) setState(() => _dict = d);
    });
    armAutoSubmit();
  }

  @override
  void onDeadline() => widget.s.submit({'ok': false, 'steps': 7, 'ms': widget.s.elapsedMs, 'progress': 0});

  bool get _won => _guesses.isNotEmpty && _guesses.last == _word;
  bool get _over => _won || _guesses.length >= 6;

  void _key(String k) {
    if (_over || widget.s.myAnswer != null) return;
    HapticFeedback.selectionClick();
    setState(() {
      _message = null;
      if (k == '⌫') {
        if (_current.isNotEmpty) _current = _current.substring(0, _current.length - 1);
      } else if (k == 'INVIO') {
        if (_current.length < 5) {
          _message = 'Servono 5 lettere';
        } else if (_dict != null && !_dict!.contains(_current) && _current != _word) {
          _message = 'Parola non nel dizionario';
        } else {
          _guesses.add(_current);
          _current = '';
          if (_over) {
            widget.s.submit({'ok': _won, 'steps': _guesses.length, 'ms': widget.s.elapsedMs, 'progress': 0});
          }
        }
      } else if (_current.length < 5) {
        _current += k;
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final keyHits = <String, _Hit>{};
    for (final g in _guesses) {
      final sc = _score(g, _word);
      for (var i = 0; i < 5; i++) {
        final prev = keyHits[g[i]] ?? _Hit.none;
        if (sc[i].index > prev.index) keyHits[g[i]] = sc[i];
      }
    }
    return Column(
      children: [
        Expanded(
          child: Center(
            child: AspectRatio(
              aspectRatio: 5 / 6,
              child: Column(
                children: [
                  for (var r = 0; r < 6; r++)
                    Expanded(
                      child: Row(
                        children: [
                          for (var i = 0; i < 5; i++) Expanded(child: _cell(r, i)),
                        ],
                      ),
                    ),
                ],
              ),
            ),
          ),
        ),
        SizedBox(
          height: 24,
          child: Text(
            _message ?? (_over ? (_won ? 'Trovata in ${_guesses.length}! Aspettiamo gli altri…' : 'Era $_word') : ''),
            style: const TextStyle(fontWeight: FontWeight.w700, color: Q.yellow),
          ),
        ),
        for (final row in const ['QWERTYUIOP', 'ASDFGHJKL', '⏎ZXCVBNM⌫'])
          Padding(
            padding: const EdgeInsets.only(bottom: 4),
            child: Row(
              children: [
                for (final k in row.split(''))
                  Expanded(
                    flex: k == '⏎' || k == '⌫' ? 3 : 2,
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 2),
                      child: GestureDetector(
                        onTap: () => _key(k == '⏎' ? 'INVIO' : k),
                        child: Container(
                          height: 46,
                          decoration: BoxDecoration(
                            color: k == '⏎' ? Q.yellow : (keyHits[k] == null ? const Color(0xFF7E6A99) : _hitColor(keyHits[k]!)),
                            borderRadius: BorderRadius.circular(8),
                          ),
                          alignment: Alignment.center,
                          child: Text(k == '⏎' ? 'INVIO' : k,
                              style: TextStyle(
                                fontWeight: FontWeight.w700,
                                fontSize: k == '⏎' ? 12 : 17,
                                color: k == '⏎' ? const Color(0xFF240046) : Colors.white,
                              )),
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ),
      ],
    );
  }

  Widget _cell(int r, int i) {
    String ch = '';
    var hit = _Hit.none;
    if (r < _guesses.length) {
      ch = _guesses[r][i];
      hit = _score(_guesses[r], _word)[i];
    } else if (r == _guesses.length && i < _current.length) {
      ch = _current[i];
    }
    return Padding(
      padding: const EdgeInsets.all(3),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 250),
        decoration: BoxDecoration(
          color: _hitColor(hit),
          borderRadius: BorderRadius.circular(8),
          border: Border.all(color: ch.isNotEmpty && hit == _Hit.none ? Colors.white54 : Colors.transparent, width: 2),
        ),
        alignment: Alignment.center,
        child: Text(ch, style: const TextStyle(fontSize: 26, fontWeight: FontWeight.w700, color: Colors.white)),
      ),
    );
  }
}

/// Classifica dei rompicapo.
class PuzzleResults extends StatelessWidget {
  const PuzzleResults({super.key, required this.s, required this.c});

  final GameSession s;
  final Challenge c;

  @override
  Widget build(BuildContext context) {
    final rv = s.reveal!;
    final type = c.visual?['type'];
    final wordle = type == 'wordle';
    final entries = rv.answers.entries.toList()..sort((a, b) => (rv.points[b.key] ?? 0).compareTo(rv.points[a.key] ?? 0));
    String label(Map m) {
      final secs = ((m['ms'] as int? ?? 0) / 1000).round();
      final ok = m['ok'] == true;
      return switch (type) {
        'wordle' => ok ? 'In ${m['steps']} tentativi · ${secs}s' : 'Non trovata',
        'memory' => ok ? 'In ${m['steps']} mosse · ${secs}s' : 'Non finito',
        'jigsaw' => ok ? 'In ${m['steps']} scambi · ${secs}s' : 'Non finito',
        'slide' => ok ? 'In ${m['steps']} mosse · ${secs}s' : 'Non finito',
        'simon' => ok ? 'Livello ${100 - (m['steps'] as int)}' : 'Livello 0',
        _ => ok ? 'Risolto con ${m['steps']} errori · ${secs}s' : '${m['progress']} gruppi su 4',
      };
    }

    return Column(
      children: [
        if (wordle) ...[
          const Text('La parola era', style: TextStyle(color: Q.textDim)),
          BigTitle(c.visual?['word'] as String? ?? '', size: 40, color: Q.yellow),
          const SizedBox(height: 10),
        ],
        Expanded(
          child: ListView(
            children: [
              for (final (i, e) in entries.indexed)
                resultRow(s, e.key, i + 1, label(e.value as Map), rv.points[e.key] ?? 0, ok: (e.value as Map)['ok'] == true),
            ],
          ),
        ),
      ],
    );
  }
}

// ================================================================== Memory

class MemoryGame extends StatefulWidget {
  const MemoryGame({super.key, required this.s, required this.c});

  final GameSession s;
  final Challenge c;

  @override
  State<MemoryGame> createState() => _MemoryGameState();
}

class _MemoryGameState extends State<MemoryGame> with AutoSubmit {
  late final List<String> _cards = [for (final x in (widget.c.visual?['cards'] as List? ?? const [])) x.toString()];
  late final int _cols = widget.c.visual?['cols'] as int? ?? 4;
  final Set<int> _matched = {};
  final List<int> _open = [];
  int _moves = 0;
  bool _busy = false;

  @override
  GameSession get session => widget.s;

  @override
  void initState() {
    super.initState();
    armAutoSubmit();
  }

  @override
  void onDeadline() => widget.s.submit({
        'ok': false,
        'steps': _moves,
        'ms': widget.s.elapsedMs,
        // Progressi in quarti (0-3), come gli altri rompicapo.
        'progress': (_matched.length * 4 ~/ max(1, _cards.length)).clamp(0, 3),
      });

  Future<void> _tap(int i) async {
    if (_busy || _matched.contains(i) || _open.contains(i) || widget.s.myAnswer != null) return;
    HapticFeedback.selectionClick();
    setState(() => _open.add(i));
    if (_open.length < 2) return;
    _moves++;
    final a = _open[0], b = _open[1];
    if (_cards[a] == _cards[b]) {
      HapticFeedback.mediumImpact();
      setState(() {
        _matched.addAll([a, b]);
        _open.clear();
      });
      if (_matched.length == _cards.length) {
        widget.s.submit({'ok': true, 'steps': _moves, 'ms': widget.s.elapsedMs, 'progress': 4});
      }
    } else {
      _busy = true;
      await Future<void>.delayed(const Duration(milliseconds: 750));
      if (!mounted) return;
      setState(() {
        _open.clear();
        _busy = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final rows = (_cards.length / _cols).ceil();
    final done = widget.s.myAnswer != null;
    return Column(
      children: [
        Text('Mosse: $_moves · Coppie: ${_matched.length ~/ 2}/${_cards.length ~/ 2}',
            style: const TextStyle(fontWeight: FontWeight.w700, color: Q.textDim)),
        const SizedBox(height: 8),
        Expanded(
          child: Center(
            child: AspectRatio(
              aspectRatio: _cols / rows,
              child: GridView.count(
                crossAxisCount: _cols,
                mainAxisSpacing: 8,
                crossAxisSpacing: 8,
                physics: const NeverScrollableScrollPhysics(),
                children: [for (var i = 0; i < _cards.length; i++) _card(i)],
              ),
            ),
          ),
        ),
        const SizedBox(height: 8),
        if (done)
          Text(_matched.length == _cards.length ? 'Fatto in $_moves mosse! Aspettiamo gli altri…' : 'Aspettiamo gli altri…',
              style: const TextStyle(color: Q.textDim)),
      ],
    );
  }

  Widget _card(int i) {
    final faceUp = _matched.contains(i) || _open.contains(i);
    return GestureDetector(
      onTap: () => _tap(i),
      child: TweenAnimationBuilder<double>(
        tween: Tween(begin: 0, end: faceUp ? 1 : 0),
        duration: const Duration(milliseconds: 220),
        builder: (context, t, _) {
          // Effetto "giro della carta": si stringe fino a metà, poi mostra l'altra faccia.
          final showFace = t >= 0.5;
          return Transform(
            alignment: Alignment.center,
            transform: Matrix4.diagonal3Values((1 - 2 * t).abs().clamp(0.05, 1.0), 1.0, 1.0),
            child: Container(
              decoration: BoxDecoration(
                color: showFace ? (_matched.contains(i) ? const Color(0xFFB9F6CA) : Colors.white) : Q.pink,
                borderRadius: BorderRadius.circular(12),
                boxShadow: [BoxShadow(color: showFace ? const Color(0x55000000) : Q.darker(Q.pink), offset: const Offset(0, 4))],
              ),
              alignment: Alignment.center,
              child: showFace
                  ? FittedBox(child: Padding(padding: const EdgeInsets.all(6), child: Text(_cards[i], style: const TextStyle(fontSize: 40))))
                  : const Icon(Icons.question_mark_rounded, color: Colors.white70, size: 28),
            ),
          );
        },
      ),
    );
  }
}

// ================================================================== Puzzle

/// Immagine astratta generata da un seme: uguale su tutti i telefoni, diversa in ogni punto
/// (sfumature in due direzioni + forme), così ogni tessera è riconoscibile.
class _ArtPainter extends CustomPainter {
  _ArtPainter(this.seed);

  final int seed;

  @override
  void paint(Canvas canvas, Size s) {
    final r = Random(seed);
    final palette = (List.of(Q.answerColors)..addAll(const [Q.pink, Q.cyan, Q.yellow, Color(0xFF7B2CBF)]))..shuffle(r);
    final rect = Offset.zero & s;
    canvas.drawRect(rect, Paint()..shader = LinearGradient(colors: [palette[0], palette[1]]).createShader(rect));
    canvas.drawRect(
      rect,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Colors.white.withValues(alpha: 0.35), Colors.black.withValues(alpha: 0.35)],
        ).createShader(rect),
    );
    final p = Paint();
    for (var k = 0; k < 14; k++) {
      p.color = palette[2 + r.nextInt(palette.length - 2)].withValues(alpha: 0.75);
      final c = Offset(r.nextDouble() * s.width, r.nextDouble() * s.height);
      final size = s.shortestSide * (0.08 + r.nextDouble() * 0.25);
      switch (r.nextInt(3)) {
        case 0:
          canvas.drawCircle(c, size, p);
        case 1:
          canvas.save();
          canvas.translate(c.dx, c.dy);
          canvas.rotate(r.nextDouble() * pi);
          canvas.drawRRect(RRect.fromRectAndRadius(Rect.fromCenter(center: Offset.zero, width: size * 2, height: size * 0.8), Radius.circular(size * 0.2)), p);
          canvas.restore();
        default:
          final path = Path()
            ..moveTo(c.dx, c.dy - size)
            ..lineTo(c.dx + size, c.dy + size * 0.8)
            ..lineTo(c.dx - size, c.dy + size * 0.8)
            ..close();
          canvas.drawPath(path, p);
      }
    }
    // Una griglia sottile di puntini rende diversi anche i tratti di colore uniforme.
    final dot = Paint()..color = Colors.white.withValues(alpha: 0.25);
    for (var x = 0.0; x < s.width; x += s.width / 9) {
      for (var y = 0.0; y < s.height; y += s.height / 9) {
        canvas.drawCircle(Offset(x + s.width / 18, y + s.height / 18), 1.5 + (x + y) / (s.width + s.height) * 3, dot);
      }
    }
  }

  @override
  bool shouldRepaint(_ArtPainter old) => old.seed != seed;
}

class JigsawGame extends StatefulWidget {
  const JigsawGame({super.key, required this.s, required this.c});

  final GameSession s;
  final Challenge c;

  @override
  State<JigsawGame> createState() => _JigsawGameState();
}

class _JigsawGameState extends State<JigsawGame> with AutoSubmit {
  late final int _n = widget.c.visual?['n'] as int? ?? 3;
  late final int _seed = widget.c.visual?['seed'] as int? ?? 1;

  /// _order[cella] = tessera che c'è in quella cella.
  late final List<int> _order = [for (final x in (widget.c.visual?['order'] as List? ?? const [])) x as int];
  int? _selected;
  int _moves = 0;
  bool _peek = false;

  @override
  GameSession get session => widget.s;

  @override
  void initState() {
    super.initState();
    armAutoSubmit();
  }

  int get _inPlace => [for (var i = 0; i < _order.length; i++) _order[i] == i].where((x) => x).length;

  @override
  void onDeadline() => widget.s.submit({
        'ok': false,
        'steps': _moves,
        'ms': widget.s.elapsedMs,
        'progress': (_inPlace * 4 ~/ max(1, _order.length)).clamp(0, 3),
      });

  void _tap(int cell) {
    if (widget.s.myAnswer != null) return;
    HapticFeedback.selectionClick();
    setState(() {
      final sel = _selected;
      if (sel == null) {
        _selected = cell;
      } else if (sel == cell) {
        _selected = null;
      } else {
        final t = _order[sel];
        _order[sel] = _order[cell];
        _order[cell] = t;
        _selected = null;
        _moves++;
      }
    });
    if (_inPlace == _order.length) {
      HapticFeedback.mediumImpact();
      widget.s.submit({'ok': true, 'steps': _moves, 'ms': widget.s.elapsedMs, 'progress': 4});
    }
  }

  @override
  Widget build(BuildContext context) {
    final done = widget.s.myAnswer != null;
    return Column(
      children: [
        Row(
          children: [
            Expanded(
              child: Text('Scambi: $_moves · Al posto giusto: $_inPlace/${_order.length}',
                  style: const TextStyle(fontWeight: FontWeight.w700, color: Q.textDim)),
            ),
            GestureDetector(
              onTapDown: (_) => setState(() => _peek = true),
              onTapUp: (_) => setState(() => _peek = false),
              onTapCancel: () => setState(() => _peek = false),
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                decoration: BoxDecoration(color: Q.card, borderRadius: BorderRadius.circular(20)),
                child: const Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [Icon(Icons.visibility_rounded, size: 18, color: Colors.white), SizedBox(width: 6), Text('Tieni premuto')],
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 10),
        Expanded(
          child: Center(
            child: AspectRatio(
              aspectRatio: 1,
              child: ClipRRect(
                borderRadius: BorderRadius.circular(16),
                child: _peek || done && _inPlace == _order.length
                    ? CustomPaint(painter: _ArtPainter(_seed), size: Size.infinite)
                    : LayoutBuilder(
                        builder: (context, box) {
                          final cell = box.maxWidth / _n;
                          return Stack(
                            children: [
                              for (var i = 0; i < _order.length; i++)
                                AnimatedPositioned(
                                  key: ValueKey(_order[i]),
                                  duration: const Duration(milliseconds: 180),
                                  left: (i % _n) * cell,
                                  top: (i ~/ _n) * cell,
                                  width: cell,
                                  height: cell,
                                  child: GestureDetector(onTap: () => _tap(i), child: _tile(_order[i], cell, i == _selected)),
                                ),
                            ],
                          );
                        },
                      ),
              ),
            ),
          ),
        ),
        const SizedBox(height: 8),
        if (done)
          Text(_inPlace == _order.length ? 'Ricomposto in $_moves scambi! Aspettiamo gli altri…' : 'Aspettiamo gli altri…',
              style: const TextStyle(color: Q.textDim))
        else
          const Text('Tocca due tessere per scambiarle', style: TextStyle(color: Q.textDim)),
      ],
    );
  }

  /// Ritaglio della tessera [tile] dall'immagine intera.
  Widget _tile(int tile, double cell, bool selected) {
    final full = cell * _n;
    return Container(
      margin: const EdgeInsets.all(1),
      foregroundDecoration: BoxDecoration(
        border: Border.all(color: selected ? Q.yellow : const Color(0x33FFFFFF), width: selected ? 4 : 1),
      ),
      child: ClipRect(
        child: OverflowBox(
          alignment: Alignment.topLeft,
          minWidth: full,
          maxWidth: full,
          minHeight: full,
          maxHeight: full,
          child: Transform.translate(
            offset: Offset(-(tile % _n) * cell, -(tile ~/ _n) * cell),
            child: CustomPaint(painter: _ArtPainter(_seed), size: Size(full, full)),
          ),
        ),
      ),
    );
  }
}

// ================================================================== Gioco del 15

class SlideGame extends StatefulWidget {
  const SlideGame({super.key, required this.s, required this.c});

  final GameSession s;
  final Challenge c;

  @override
  State<SlideGame> createState() => _SlideGameState();
}

class _SlideGameState extends State<SlideGame> with AutoSubmit {
  late final int _n = widget.c.visual?['n'] as int? ?? 3;

  /// _tiles[cella] = numero (0 = casella vuota).
  late final List<int> _tiles = [for (final x in (widget.c.visual?['tiles'] as List? ?? const [])) x as int];
  int _moves = 0;

  @override
  GameSession get session => widget.s;

  @override
  void initState() {
    super.initState();
    armAutoSubmit();
  }

  int get _inPlace => [for (var i = 0; i < _tiles.length - 1; i++) _tiles[i] == i + 1].where((x) => x).length;
  bool get _solved => _inPlace == _tiles.length - 1;

  @override
  void onDeadline() => widget.s.submit({
        'ok': false,
        'steps': _moves,
        'ms': widget.s.elapsedMs,
        'progress': (_inPlace * 4 ~/ max(1, _tiles.length - 1)).clamp(0, 3),
      });

  /// Toccando una tessera sulla stessa riga o colonna della casella vuota, scorre tutta la fila.
  void _tap(int cell) {
    if (widget.s.myAnswer != null) return;
    final empty = _tiles.indexOf(0);
    final er = empty ~/ _n, ec = empty % _n, r = cell ~/ _n, c = cell % _n;
    if ((er != r && ec != c) || cell == empty) return;
    final step = er == r ? (c > ec ? 1 : -1) : (r > er ? _n : -_n);
    setState(() {
      var e = empty;
      while (e != cell) {
        _tiles[e] = _tiles[e + step];
        e += step;
        _moves++;
      }
      _tiles[cell] = 0;
    });
    HapticFeedback.selectionClick();
    if (_solved) {
      HapticFeedback.mediumImpact();
      widget.s.submit({'ok': true, 'steps': _moves, 'ms': widget.s.elapsedMs, 'progress': 4});
    }
  }

  @override
  Widget build(BuildContext context) {
    final done = widget.s.myAnswer != null;
    return Column(
      children: [
        Text('Mosse: $_moves · Al posto giusto: $_inPlace/${_tiles.length - 1}',
            style: const TextStyle(fontWeight: FontWeight.w700, color: Q.textDim)),
        const SizedBox(height: 10),
        Expanded(
          child: Center(
            child: AspectRatio(
              aspectRatio: 1,
              child: Container(
                padding: const EdgeInsets.all(6),
                decoration: BoxDecoration(color: const Color(0xFF14002B), borderRadius: BorderRadius.circular(18)),
                child: LayoutBuilder(
                  builder: (context, box) {
                    final cell = box.maxWidth / _n;
                    return Stack(
                      children: [
                        for (var i = 0; i < _tiles.length; i++)
                          if (_tiles[i] != 0)
                            AnimatedPositioned(
                              key: ValueKey(_tiles[i]),
                              duration: const Duration(milliseconds: 120),
                              left: (i % _n) * cell,
                              top: (i ~/ _n) * cell,
                              width: cell,
                              height: cell,
                              child: GestureDetector(
                                onTap: () => _tap(i),
                                child: Container(
                                  margin: const EdgeInsets.all(3),
                                  decoration: BoxDecoration(
                                    color: _tiles[i] == i + 1 ? Q.green : Q.yellow,
                                    borderRadius: BorderRadius.circular(12),
                                    boxShadow: [
                                      BoxShadow(color: Q.darker(_tiles[i] == i + 1 ? Q.green : Q.yellow), offset: const Offset(0, 4)),
                                    ],
                                  ),
                                  alignment: Alignment.center,
                                  child: Text('${_tiles[i]}',
                                      style: TextStyle(
                                          fontSize: cell * 0.4, fontWeight: FontWeight.w700, color: const Color(0xFF240046))),
                                ),
                              ),
                            ),
                      ],
                    );
                  },
                ),
              ),
            ),
          ),
        ),
        const SizedBox(height: 8),
        Text(
          done
              ? (_solved ? 'Fatto in $_moves mosse! Aspettiamo gli altri…' : 'Aspettiamo gli altri…')
              : 'Tocca una tessera vicina alla casella vuota per farla scorrere',
          textAlign: TextAlign.center,
          style: const TextStyle(color: Q.textDim),
        ),
      ],
    );
  }
}

// ================================================================== Simon

class SimonGame extends StatefulWidget {
  const SimonGame({super.key, required this.s, required this.c});

  final GameSession s;
  final Challenge c;

  @override
  State<SimonGame> createState() => _SimonGameState();
}

class _SimonGameState extends State<SimonGame> with AutoSubmit {
  static const _colors = [Color(0xFF06D6A0), Color(0xFFFF4D6D), Color(0xFFFFC300), Color(0xFF4CC9F0)];
  static const maxLevel = 40;

  /// Stessa sequenza per tutti: dipende solo dal seme dell'host.
  late final List<int> _seq = () {
    final r = Random(widget.c.visual?['seed'] as int? ?? 1);
    return [for (var i = 0; i < maxLevel; i++) r.nextInt(4)];
  }();

  int _level = 1; // lunghezza della sequenza in corso
  int _pos = 0; // quanti colori ha già ripetuto in questo livello
  int? _lit;
  bool _showing = true;
  bool _failed = false;

  @override
  GameSession get session => widget.s;

  @override
  void initState() {
    super.initState();
    armAutoSubmit();
    _play();
  }

  /// Livelli completati: si invia come "passi" (meno = meglio) per riusare la classifica dei rompicapo.
  void _send() {
    if (widget.s.myAnswer != null) return;
    final done = _level - 1;
    widget.s.submit(done <= 0
        ? {'ok': false, 'steps': 0, 'ms': widget.s.elapsedMs, 'progress': 0}
        : {'ok': true, 'steps': 100 - done, 'ms': widget.s.elapsedMs, 'progress': 4});
  }

  @override
  void onDeadline() => _send();

  Future<void> _play() async {
    setState(() => _showing = true);
    await Future<void>.delayed(const Duration(milliseconds: 700));
    // Più si va avanti, più la sequenza è veloce.
    final on = max(220, 520 - _level * 18);
    for (var i = 0; i < _level; i++) {
      if (!mounted) return;
      setState(() => _lit = _seq[i]);
      await Future<void>.delayed(Duration(milliseconds: on));
      if (!mounted) return;
      setState(() => _lit = null);
      await Future<void>.delayed(Duration(milliseconds: on ~/ 2));
    }
    if (mounted) setState(() => _showing = false);
  }

  Future<void> _tap(int k) async {
    if (_showing || _failed || widget.s.myAnswer != null) return;
    HapticFeedback.selectionClick();
    setState(() => _lit = k);
    Future<void>.delayed(const Duration(milliseconds: 180), () {
      if (mounted && _lit == k) setState(() => _lit = null);
    });
    if (_seq[_pos] != k) {
      HapticFeedback.heavyImpact();
      setState(() => _failed = true);
      _send();
      return;
    }
    _pos++;
    if (_pos == _level) {
      _pos = 0;
      _level++;
      if (_level > maxLevel) {
        _send();
        return;
      }
      await _play();
    }
  }

  @override
  Widget build(BuildContext context) {
    final done = widget.s.myAnswer != null;
    final status = _failed
        ? 'Sbagliato! Sei arrivato al livello ${_level - 1}'
        : done
            ? 'Aspettiamo gli altri…'
            : (_showing ? 'Guarda… (livello $_level)' : 'Tocca a te! ${_pos + 1}/$_level');
    return Column(
      children: [
        Text(status, style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w700)),
        const SizedBox(height: 12),
        Expanded(
          child: Center(
            child: AspectRatio(
              aspectRatio: 1,
              child: GridView.count(
                crossAxisCount: 2,
                mainAxisSpacing: 14,
                crossAxisSpacing: 14,
                physics: const NeverScrollableScrollPhysics(),
                children: [
                  for (var k = 0; k < 4; k++)
                    Listener(
                      onPointerDown: (_) => _tap(k),
                      child: AnimatedContainer(
                        duration: const Duration(milliseconds: 90),
                        decoration: BoxDecoration(
                          color: _lit == k ? Color.lerp(_colors[k], Colors.white, 0.55) : _colors[k].withValues(alpha: 0.55),
                          borderRadius: BorderRadius.circular(28),
                          boxShadow: _lit == k ? [BoxShadow(color: _colors[k], blurRadius: 30, spreadRadius: 4)] : null,
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ),
        ),
        if (done && !_failed && _level > maxLevel) const Text('Sequenza completata! 🏆', style: TextStyle(color: Q.yellow)),
      ],
    );
  }
}
