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
  static Future<Set<String>>? _words;

  static Future<Set<String>> words() => _words ??= rootBundle
      .loadString('assets/words/it5.txt')
      .then((t) => t.split('\n').map((w) => w.trim().toUpperCase()).where((w) => w.length == 5).toSet());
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
    Dictionary.words().then((d) {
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
    final wordle = c.visual?['type'] == 'wordle';
    final entries = rv.answers.entries.toList()..sort((a, b) => (rv.points[b.key] ?? 0).compareTo(rv.points[a.key] ?? 0));
    String label(Map m) {
      final secs = ((m['ms'] as int? ?? 0) / 1000).round();
      if (m['ok'] == true) {
        return wordle ? 'In ${m['steps']} tentativi · ${secs}s' : 'Risolto con ${m['steps']} errori · ${secs}s';
      }
      return wordle ? 'Non trovata' : '${m['progress']} gruppi su 4';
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
