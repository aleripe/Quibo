import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../../game/challenge.dart';
import '../../game/game_session.dart';
import '../../ui/theme.dart';
import '../../ui/widgets.dart';
import '../common.dart';
import '../../l10n/l10n.dart';

/// Risposta scritta: campo di testo e invio. A tempo scaduto manda quanto scritto.
class TextAnswer extends StatefulWidget {
  const TextAnswer({super.key, required this.s, this.hint, this.maxLength = 40});

  final GameSession s;
  final String? hint;
  final int maxLength;

  @override
  State<TextAnswer> createState() => _TextAnswerState();
}

class _TextAnswerState extends State<TextAnswer> with AutoSubmit {
  final _ctrl = TextEditingController();

  @override
  GameSession get session => widget.s;

  @override
  void initState() {
    super.initState();
    armAutoSubmit();
  }

  @override
  void onDeadline() {
    if (_ctrl.text.trim().isNotEmpty) widget.s.submit(_ctrl.text.trim());
  }

  void _send() {
    final t = _ctrl.text.trim();
    if (t.isEmpty) return;
    FocusScope.of(context).unfocus();
    widget.s.submit(t);
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final sent = widget.s.myAnswer;
    if (sent is String) return WaitingOthers(value: sent);
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        TextField(
          controller: _ctrl,
          autofocus: true,
          maxLength: widget.maxLength,
          textAlign: TextAlign.center,
          textCapitalization: TextCapitalization.sentences,
          style: const TextStyle(fontSize: 26, fontWeight: FontWeight.w700, color: Colors.white),
          decoration: InputDecoration(hintText: widget.hint ?? tr.writeAnswer, counterText: ''),
          onSubmitted: (_) => _send(),
        ),
        const SizedBox(height: 12),
        ChunkyButton(onTap: _send, child: Text(tr.send)),
      ],
    );
  }
}

/// Anagramma: si toccano le lettere nell'ordine giusto per comporre la parola.
class LetterComposer extends StatefulWidget {
  const LetterComposer({super.key, required this.s, required this.letters});

  final GameSession s;
  final String letters;

  @override
  State<LetterComposer> createState() => _LetterComposerState();
}

class _LetterComposerState extends State<LetterComposer> with AutoSubmit {
  /// Indici delle tessere usate, nell'ordine in cui sono state toccate.
  final List<int> _used = [];

  @override
  GameSession get session => widget.s;

  @override
  void initState() {
    super.initState();
    armAutoSubmit();
  }

  @override
  void onDeadline() {
    if (_used.isNotEmpty) widget.s.submit(_word);
  }

  String get _word => _used.map((i) => widget.letters[i]).join();

  @override
  Widget build(BuildContext context) {
    final sent = widget.s.myAnswer;
    if (sent is String) return WaitingOthers(value: sent);
    final letters = widget.letters.split('');
    final complete = _used.length == letters.length;
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        // La parola che si sta componendo: toccare una lettera la toglie (e le successive).
        Container(
          constraints: const BoxConstraints(minHeight: 64),
          padding: const EdgeInsets.all(8),
          decoration: BoxDecoration(color: Q.card, borderRadius: BorderRadius.circular(18)),
          child: Wrap(
            alignment: WrapAlignment.center,
            spacing: 4,
            runSpacing: 4,
            children: [
              for (var k = 0; k < letters.length; k++)
                GestureDetector(
                  onTap: k < _used.length ? () => setState(() => _used.removeRange(k, _used.length)) : null,
                  child: _tile(k < _used.length ? letters[_used[k]] : '', filled: k < _used.length, small: letters.length > 9),
                ),
            ],
          ),
        ),
        const SizedBox(height: 18),
        Wrap(
          alignment: WrapAlignment.center,
          spacing: 6,
          runSpacing: 6,
          children: [
            for (var i = 0; i < letters.length; i++)
              AnimatedOpacity(
                duration: const Duration(milliseconds: 120),
                opacity: _used.contains(i) ? 0.15 : 1,
                child: GestureDetector(
                  onTap: _used.contains(i)
                      ? null
                      : () {
                          HapticFeedback.selectionClick();
                          setState(() => _used.add(i));
                        },
                  child: _tile(letters[i], filled: true, small: letters.length > 9, big: true),
                ),
              ),
          ],
        ),
        const SizedBox(height: 18),
        Row(
          children: [
            Expanded(
              child: ChunkyButton(
                color: Q.cardStrong,
                foreground: Colors.white,
                depth: 4,
                onTap: _used.isEmpty ? null : () => setState(_used.clear),
                child: Text(tr.clear),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(child: ChunkyButton(onTap: complete ? () => widget.s.submit(_word) : null, child: Text(tr.send))),
          ],
        ),
      ],
    );
  }

  Widget _tile(String ch, {required bool filled, bool small = false, bool big = false}) {
    final w = small ? 30.0 : (big ? 42.0 : 36.0);
    return Container(
      width: w,
      height: w * 1.15,
      decoration: BoxDecoration(
        color: filled ? const Color(0xFFFFE8B0) : const Color(0x22FFFFFF),
        borderRadius: BorderRadius.circular(8),
        boxShadow: filled ? const [BoxShadow(color: Color(0xFFB08A3C), offset: Offset(0, 3))] : null,
      ),
      alignment: Alignment.center,
      child: Text(ch, style: TextStyle(fontSize: w * 0.6, fontWeight: FontWeight.w700, color: const Color(0xFF3B2A06))),
    );
  }
}

/// Rivelazione di una risposta scritta: soluzione e risposte di tutti.
class TextResults extends StatelessWidget {
  const TextResults({super.key, required this.s, required this.c});

  final GameSession s;
  final Challenge c;

  @override
  Widget build(BuildContext context) {
    final rv = s.reveal!;
    final correct = (rv.extra?['correct'] as Map?)?.cast<String, bool>() ?? const {};
    final entries = rv.answers.entries.toList()..sort((a, b) => (rv.points[b.key] ?? 0).compareTo(rv.points[a.key] ?? 0));
    return Column(
      children: [
        Text(tr.answer, style: const TextStyle(color: Q.textDim, fontSize: 16)),
        BigTitle(rv.answer?.toString() ?? '', size: 36, color: Q.yellow),
        const SizedBox(height: 12),
        Expanded(
          child: ListView(
            children: [
              for (final (i, e) in entries.indexed)
                resultRow(s, e.key, i + 1, e.value.toString(), rv.points[e.key] ?? 0, ok: correct[e.key]),
            ],
          ),
        ),
      ],
    );
  }
}
