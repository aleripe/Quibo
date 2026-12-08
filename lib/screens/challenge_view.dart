import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../game/challenge.dart';
import '../game/game_session.dart';
import '../game/modes.dart';
import '../ui/theme.dart';
import '../ui/widgets.dart';
import 'common.dart';
import 'modes/categories_view.dart';
import 'modes/map_answer.dart';
import 'modes/puzzles.dart';
import 'modes/social_views.dart';
import 'modes/text_answer.dart';
import 'visuals.dart';

/// Una sfida in corso, in verifica o appena rivelata. La forma della risposta dipende da [AnswerKind].
class ChallengeView extends StatelessWidget {
  const ChallengeView(this.s, {super.key});

  final GameSession s;

  @override
  Widget build(BuildContext context) {
    final c = s.challenge;
    if (c == null) return Center(child: Text(s.error ?? 'Sfida non disponibile'));
    final revealed = s.phase == Phase.reveal && s.reveal != null;
    final review = s.phase == Phase.review;
    final showPhase = s.inShowPhase && !revealed;
    final connected = s.players.where((p) => p.connected).length;
    // I rompicapo e la mappa occupano tutto lo spazio: niente titolone.
    final compactPrompt = c.kind == AnswerKind.puzzle || c.kind == AnswerKind.categories || c.kind == AnswerKind.impostor;

    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              if (!revealed && !review)
                CountdownRing(fraction: showPhase ? 1 : s.timeLeftFraction, seconds: s.secondsLeft, size: 46)
              else
                const SizedBox(height: 46),
              const SizedBox(width: 10),
              Expanded(
                child: compactPrompt
                    ? Text(_stagePrompt(c), style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700))
                    : const SizedBox(),
              ),
              if (!revealed && !review)
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                  decoration: BoxDecoration(color: Q.card, borderRadius: BorderRadius.circular(20)),
                  child: Text('✋ ${s.answered.length}/$connected', style: const TextStyle(fontWeight: FontWeight.w700)),
                ),
            ],
          ),
          if (!compactPrompt) ...[
            const SizedBox(height: 6),
            Text(
              showPhase ? 'Guarda bene! 👀' : _stagePrompt(c),
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: c.prompt.length > 70 ? 21 : 25, fontWeight: FontWeight.w700, height: 1.15),
            ),
          ],
          const SizedBox(height: 10),
          Expanded(child: review ? CategoriesReview(s: s, c: c) : _body(c, revealed, showPhase)),
          if (revealed) ...[
            const SizedBox(height: 8),
            _RevealFooter(s: s, c: c),
          ],
        ],
      ),
    );
  }

  String _stagePrompt(Challenge c) {
    if (s.stage == 1) {
      return switch (c.kind) {
        AnswerKind.bluff => c.prompt,
        AnswerKind.wager => 'Su quale risposta scommetti?',
        AnswerKind.impostor => 'Chi è l\'impostore?',
        _ => c.prompt,
      };
    }
    return c.prompt;
  }

  Widget _body(Challenge c, bool revealed, bool showPhase) {
    final visual = ChallengeVisual(
      challenge: c,
      hidden: !showPhase && c.showMs > 0,
      progress: 1 - s.timeLeftFraction,
      revealed: revealed,
      elapsedMs: s.elapsedMs,
    );
    switch (c.kind) {
      case AnswerKind.choice:
        final hasVisual = c.visual != null;
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (hasVisual) Expanded(child: visual),
            if (hasVisual) const SizedBox(height: 12),
            if (!showPhase)
              _ChoiceAnswers(
                options: c.options,
                selected: s.myAnswer as int?,
                correct: revealed ? s.reveal!.answer as int? : null,
                neutral: false,
                onPick: s.submit,
              ),
            if (!hasVisual) const Spacer(),
          ],
        );
      case AnswerKind.number:
        return revealed ? _NumberResults(s: s, c: c) : _NumberInput(key: ValueKey(s.seq), s: s, unit: c.unit);
      case AnswerKind.order:
        return _OrderInput(key: ValueKey(s.seq), s: s, c: c, revealed: revealed);
      case AnswerKind.text:
        if (revealed) return TextResults(s: s, c: c);
        final anagram = c.mode == GameMode.anagram;
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (!anagram) Expanded(child: visual),
            const SizedBox(height: 10),
            if (anagram)
              Expanded(
                child: Center(
                  child: SingleChildScrollView(
                    child: LetterComposer(key: ValueKey(s.seq), s: s, letters: c.visual?['text'] as String? ?? ''),
                  ),
                ),
              )
            else
              TextAnswer(key: ValueKey(s.seq), s: s, hint: c.mode == GameMode.whoAmI ? 'Chi sono?' : 'Scrivi la risposta'),
          ],
        );
      case AnswerKind.map:
        return revealed ? MapReveal(s: s, c: c) : MapPicker(key: ValueKey(s.seq), s: s, c: c);
      case AnswerKind.puzzle:
        if (revealed) return PuzzleResults(s: s, c: c);
        return switch (c.visual?['type']) {
          'wordle' => WordleGame(key: ValueKey(s.seq), s: s, c: c),
          'memory' => MemoryGame(key: ValueKey(s.seq), s: s, c: c),
          'jigsaw' => JigsawGame(key: ValueKey(s.seq), s: s, c: c),
          'slide' => SlideGame(key: ValueKey(s.seq), s: s, c: c),
          'simon' => SimonGame(key: ValueKey(s.seq), s: s, c: c),
          _ => ConnectionsGame(key: ValueKey(s.seq), s: s, c: c),
        };
      case AnswerKind.categories:
        return revealed ? CategoriesResults(s: s, c: c) : CategoriesForm(key: ValueKey(s.seq), s: s, c: c);
      case AnswerKind.bluff:
        if (revealed) return BluffResults(s: s, c: c);
        if (s.stage == 1) return StageVote(s: s, title: 'Qual è la risposta vera?', disabled: s.stageMine);
        return Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Text('Scrivi una risposta FALSA ma credibile: gli altri dovranno sceglierla al posto di quella vera.',
                textAlign: TextAlign.center, style: TextStyle(color: Q.textDim)),
            const SizedBox(height: 14),
            TextAnswer(key: ValueKey('b${s.seq}'), s: s, hint: 'La tua bugia'),
          ],
        );
      case AnswerKind.wager:
        if (revealed) return WagerResults(s: s, c: c);
        if (s.stage == 1) return StageVote(s: s, title: 'Chi ci è andato più vicino? Scommetti!');
        return _NumberInput(key: ValueKey(s.seq), s: s, unit: c.unit);
      case AnswerKind.impostor:
        if (revealed) return ImpostorResults(s: s, c: c);
        if (s.stage == 1) {
          final myIdx = s.players.where((p) => p.connected).toList().indexWhere((p) => p.id == s.myId);
          return StageVote(s: s, title: 'Vota chi secondo te ha la parola diversa', disabled: myIdx);
        }
        return SecretCard(s: s);
    }
  }
}


// ------------------------------------------------------------------ scelta multipla

class _ChoiceAnswers extends StatelessWidget {
  const _ChoiceAnswers({required this.options, required this.selected, required this.correct, required this.neutral, required this.onPick});

  final List<String> options;
  final int? selected;
  final int? correct;
  final bool neutral;
  final void Function(int) onPick;

  @override
  Widget build(BuildContext context) {
    final short = options.every((o) => o.length <= 14);
    final buttons = [for (var i = 0; i < options.length; i++) _button(i)];
    if (options.length == 2 || (short && options.length == 4)) {
      final rows = <Widget>[];
      for (var i = 0; i < buttons.length; i += 2) {
        rows.add(Row(children: [
          Expanded(child: buttons[i]),
          const SizedBox(width: 10),
          if (i + 1 < buttons.length) Expanded(child: buttons[i + 1]) else const Spacer(),
        ]));
        if (i + 2 < buttons.length) rows.add(const SizedBox(height: 10));
      }
      return Column(mainAxisSize: MainAxisSize.min, children: rows);
    }
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        for (final (i, b) in buttons.indexed) ...[if (i > 0) const SizedBox(height: 10), b],
      ],
    );
  }

  Widget _button(int i) {
    final revealed = correct != null;
    final isCorrect = i == correct;
    final isMine = i == selected;
    var color = neutral ? const Color(0xFFEDE7F6) : Q.answerColor(i);
    var fg = neutral ? const Color(0xFF240046) : Colors.white;
    double opacity = 1;
    if (revealed) {
      if (isCorrect) {
        color = Q.green;
        fg = Colors.white;
      } else if (isMine) {
        color = Q.red;
        fg = Colors.white;
      } else {
        opacity = 0.35;
      }
    } else if (selected != null && !isMine) {
      opacity = 0.35;
    }
    final icon = revealed
        ? (isCorrect ? Icons.check_circle_rounded : (isMine ? Icons.cancel_rounded : Q.answerIcon(i)))
        : Q.answerIcon(i);
    return AnimatedOpacity(
      duration: const Duration(milliseconds: 200),
      opacity: opacity,
      child: AnimatedScale(
        duration: const Duration(milliseconds: 200),
        scale: isMine && !revealed ? 1.04 : 1,
        child: ChunkyButton(
          height: 68,
          color: color,
          foreground: fg,
          onTap: selected == null && !revealed ? () => onPick(i) : null,
          child: Row(
            children: [
              if (!neutral || revealed) Icon(icon, size: 26),
              if (!neutral || revealed) const SizedBox(width: 8),
              Expanded(
                child: Text(
                  options[i],
                  textAlign: neutral && !revealed ? TextAlign.center : TextAlign.start,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(fontSize: options[i].length > 22 ? 16 : 20),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// ------------------------------------------------------------------ numero

class _NumberInput extends StatefulWidget {
  const _NumberInput({super.key, required this.s, required this.unit});

  final GameSession s;
  final String? unit;

  @override
  State<_NumberInput> createState() => _NumberInputState();
}

class _NumberInputState extends State<_NumberInput> {
  final _ctrl = TextEditingController();

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  void _send() {
    final v = num.tryParse(_ctrl.text.replaceAll('.', '').replaceAll(',', '.'));
    if (v == null) return;
    FocusScope.of(context).unfocus();
    widget.s.submit(v);
  }

  @override
  Widget build(BuildContext context) {
    final sent = widget.s.myAnswer;
    if (sent != null) {
      return Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text('La tua risposta', style: TextStyle(color: Q.textDim, fontSize: 18)),
            BigTitle(fmtNum(sent as num), size: 56, color: Q.yellow),
            if (widget.unit != null) Text(widget.unit!, style: const TextStyle(fontSize: 20)),
            const SizedBox(height: 12),
            const Text('Aspettiamo gli altri…', style: TextStyle(color: Q.textDim)),
          ],
        ),
      );
    }
    return Column(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        TextField(
          controller: _ctrl,
          autofocus: true,
          textAlign: TextAlign.center,
          keyboardType: const TextInputType.numberWithOptions(decimal: true),
          inputFormatters: [FilteringTextInputFormatter.allow(RegExp(r'[0-9.,]'))],
          style: const TextStyle(fontSize: 44, fontWeight: FontWeight.w700, color: Colors.white),
          decoration: InputDecoration(hintText: '?', suffixText: widget.unit, suffixStyle: const TextStyle(fontSize: 20, color: Q.textDim)),
          onSubmitted: (_) => _send(),
        ),
        const SizedBox(height: 16),
        ChunkyButton(onTap: _send, child: const Text('Invia')),
      ],
    );
  }
}

class _NumberResults extends StatelessWidget {
  const _NumberResults({required this.s, required this.c});

  final GameSession s;
  final Challenge c;

  @override
  Widget build(BuildContext context) {
    final rv = s.reveal!;
    final target = rv.answer as num;
    final entries = rv.answers.entries.where((e) => e.value is num).toList()
      ..sort((a, b) => ((a.value as num) - target).abs().compareTo(((b.value as num) - target).abs()));
    return Column(
      children: [
        const Text('Risposta esatta', style: TextStyle(color: Q.textDim, fontSize: 16)),
        BigTitle('${fmtNum(target)}${c.unit == null ? '' : ' ${c.unit}'}', size: 40, color: Q.yellow),
        const SizedBox(height: 12),
        Expanded(
          child: ListView(
            children: [
              for (final (i, e) in entries.indexed) resultRow(s, e.key, i + 1, fmtNum(e.value as num), rv.points[e.key] ?? 0),
            ],
          ),
        ),
      ],
    );
  }
}

// ------------------------------------------------------------------ ordine

class _OrderInput extends StatefulWidget {
  const _OrderInput({super.key, required this.s, required this.c, required this.revealed});

  final GameSession s;
  final Challenge c;
  final bool revealed;

  @override
  State<_OrderInput> createState() => _OrderInputState();
}

class _OrderInputState extends State<_OrderInput> {
  /// Indici delle opzioni nell'ordine in cui le hai toccate.
  final List<int> _picked = [];

  @override
  Widget build(BuildContext context) {
    final c = widget.c;
    final sent = widget.s.myAnswer as List<int>?;
    final order = sent ?? _picked;
    final solution = widget.revealed ? (widget.s.reveal!.answer as List).cast<int>() : null;

    return Column(
      children: [
        if (!widget.revealed)
          Text(sent == null ? 'Tocca in ordine, dal primo all\'ultimo' : 'Inviato! Aspettiamo gli altri…',
              style: const TextStyle(color: Q.textDim)),
        const SizedBox(height: 8),
        Expanded(
          child: ListView(
            children: [
              for (var i = 0; i < c.options.length; i++) _tile(i, order, solution, sent != null),
            ],
          ),
        ),
        if (!widget.revealed && sent == null) ...[
          const SizedBox(height: 8),
          ChunkyButton(
            onTap: _picked.length == c.options.length ? () => widget.s.submit(List<int>.of(_picked)) : null,
            child: const Text('Conferma'),
          ),
        ],
      ],
    );
  }

  Widget _tile(int i, List<int> order, List<int>? solution, bool locked) {
    final rank = order.indexOf(i);
    Color bg = Q.card;
    Widget? trailing;
    if (solution != null) {
      final correctRank = solution.indexOf(i);
      final ok = rank == correctRank;
      bg = ok ? Q.green.withValues(alpha: 0.35) : Q.red.withValues(alpha: 0.3);
      trailing = Text('${correctRank + 1}°', style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 18));
    }
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: GestureDetector(
        onTap: locked || solution != null
            ? null
            : () => setState(() {
                  if (rank >= 0) {
                    _picked.removeRange(rank, _picked.length);
                  } else {
                    _picked.add(i);
                  }
                  HapticFeedback.selectionClick();
                }),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 150),
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: bg,
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: rank >= 0 ? Q.yellow : const Color(0x22FFFFFF), width: 2),
          ),
          child: Row(
            children: [
              Container(
                width: 36,
                height: 36,
                decoration: BoxDecoration(color: rank >= 0 ? Q.yellow : Q.card, shape: BoxShape.circle),
                alignment: Alignment.center,
                child: Text(rank >= 0 ? '${rank + 1}' : '',
                    style: const TextStyle(fontWeight: FontWeight.w700, color: Color(0xFF240046), fontSize: 18)),
              ),
              const SizedBox(width: 12),
              Expanded(child: Text(widget.c.options[i], style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w600))),
              ?trailing,
            ],
          ),
        ),
      ),
    );
  }
}


// ------------------------------------------------------------------ rivelazione

class _RevealFooter extends StatelessWidget {
  const _RevealFooter({required this.s, required this.c});

  final GameSession s;
  final Challenge c;

  @override
  Widget build(BuildContext context) {
    final rv = s.reveal!;
    final myId = s.myId;
    final played = myId != null && (rv.points.containsKey(myId) || rv.answers.containsKey(myId));
    final pts = myId == null ? 0 : (rv.points[myId] ?? 0);
    final note = rv.note;
    final showNote = note != null && (c.kind == AnswerKind.choice || c.kind == AnswerKind.order);
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (showNote)
          GlassCard(
            padding: const EdgeInsets.all(12),
            child: Text(note, textAlign: TextAlign.center, style: const TextStyle(fontSize: 15)),
          ),
        if (showNote) const SizedBox(height: 8),
        Center(
          child: played
              ? PointsPop(points: pts)
              : const Text('Tempo scaduto ⏰', style: TextStyle(fontSize: 20, fontWeight: FontWeight.w700)),
        ),
      ],
    );
  }
}
