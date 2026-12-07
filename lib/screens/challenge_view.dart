import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../game/challenge.dart';
import '../game/game_session.dart';
import '../game/modes.dart';
import '../ui/theme.dart';
import '../ui/widgets.dart';
import 'visuals.dart';

/// Una sfida in corso o appena rivelata. La forma della risposta dipende da [AnswerKind].
class ChallengeView extends StatelessWidget {
  const ChallengeView(this.s, {super.key});

  final GameSession s;

  @override
  Widget build(BuildContext context) {
    final c = s.challenge;
    if (c == null) return Center(child: Text(s.error ?? 'Sfida non disponibile'));
    final revealed = s.phase == Phase.reveal && s.reveal != null;
    final showPhase = s.inShowPhase && !revealed;
    final connected = s.players.where((p) => p.connected).length;

    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              if (!revealed && c.kind != AnswerKind.reaction)
                CountdownRing(fraction: showPhase ? 1 : s.timeLeftFraction, seconds: s.secondsLeft, size: 50)
              else
                const SizedBox(height: 50),
              const Spacer(),
              if (!revealed)
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                  decoration: BoxDecoration(color: Q.card, borderRadius: BorderRadius.circular(20)),
                  child: Text('✋ ${s.answered.length}/$connected', style: const TextStyle(fontWeight: FontWeight.w700)),
                ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            showPhase ? 'Guarda bene! 👀' : c.prompt,
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: c.prompt.length > 70 ? 22 : 26, fontWeight: FontWeight.w700, height: 1.15),
          ),
          const SizedBox(height: 12),
          Expanded(child: _body(c, revealed, showPhase)),
          if (revealed) ...[
            const SizedBox(height: 10),
            _RevealFooter(s: s, c: c),
          ],
        ],
      ),
    );
  }

  Widget _body(Challenge c, bool revealed, bool showPhase) {
    final visual = ChallengeVisual(
      challenge: c,
      hidden: !showPhase && c.showMs > 0,
      progress: 1 - s.timeLeftFraction,
      revealed: revealed,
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
                neutral: c.mode == GameMode.stroop,
                onPick: s.submit,
              ),
            if (!hasVisual) const Spacer(),
          ],
        );
      case AnswerKind.number:
        return revealed ? _NumberResults(s: s, c: c) : _NumberInput(key: ValueKey(s.seq), s: s, unit: c.unit);
      case AnswerKind.order:
        return _OrderInput(key: ValueKey(s.seq), s: s, c: c, revealed: revealed);
      case AnswerKind.reaction:
        return revealed ? _ReactionResults(s: s) : _ReactionPad(s: s, c: c);
      case AnswerKind.vote:
        return _VoteAnswers(s: s, c: c, revealed: revealed);
      case AnswerKind.players:
        return _PlayerVote(s: s, c: c, revealed: revealed);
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
            BigTitle(_fmt(sent as num), size: 56, color: Q.yellow),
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

String _fmt(num v) {
  if (v == v.roundToDouble()) {
    final s = v.round().abs().toString();
    final b = StringBuffer(v < 0 ? '-' : '');
    for (var i = 0; i < s.length; i++) {
      if (i > 0 && (s.length - i) % 3 == 0) b.write('.');
      b.write(s[i]);
    }
    return b.toString();
  }
  return v.toString().replaceAll('.', ',');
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
        BigTitle('${_fmt(target)}${c.unit == null ? '' : ' ${c.unit}'}', size: 40, color: Q.yellow),
        const SizedBox(height: 12),
        Expanded(
          child: ListView(
            children: [
              for (final (i, e) in entries.indexed) _resultRow(s, e.key, i + 1, _fmt(e.value as num), rv.points[e.key] ?? 0),
            ],
          ),
        ),
      ],
    );
  }
}

/// Riga di classifica di una sfida: posizione, avatar, nome, valore, punti.
Widget _resultRow(GameSession s, String id, int pos, String value, int points) {
  final p = s.playerById(id);
  if (p == null) return const SizedBox.shrink();
  return Padding(
    padding: const EdgeInsets.only(bottom: 6),
    child: GlassCard(
      color: id == s.myId ? Q.cardStrong : Q.card,
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      child: Row(
        children: [
          SizedBox(width: 28, child: Text('$pos', style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 18))),
          AvatarBubble(player: p, size: 34),
          const SizedBox(width: 10),
          Expanded(child: Text(p.name, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 17))),
          Text(value, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 17)),
          const SizedBox(width: 12),
          Text('+$points', style: TextStyle(fontWeight: FontWeight.w700, color: points > 0 ? Q.green : Q.textDim)),
        ],
      ),
    ),
  );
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

// ------------------------------------------------------------------ riflessi

class _ReactionPad extends StatelessWidget {
  const _ReactionPad({required this.s, required this.c});

  final GameSession s;
  final Challenge c;

  @override
  Widget build(BuildContext context) {
    final delay = c.visual?['delayMs'] as int? ?? 3000;
    final mine = s.myAnswer as int?;
    final green = s.elapsedMs >= delay;
    late Color color;
    late String text;
    if (mine != null) {
      color = mine < 0 ? Q.red : Q.cyan;
      text = mine < 0 ? 'Falsa partenza! 😬' : '$mine ms';
    } else if (green) {
      color = Q.green;
      text = 'ORA!';
    } else {
      color = const Color(0xFFD7263D);
      text = 'Aspetta il verde…';
    }
    return Listener(
      // Listener reagisce al primo contatto, senza aspettare il rilascio del dito.
      onPointerDown: mine != null
          ? null
          : (_) {
              final t = s.elapsedMs - delay;
              HapticFeedback.heavyImpact();
              s.submit(t < 0 ? -1 : t);
            },
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 60),
        decoration: BoxDecoration(color: color, borderRadius: BorderRadius.circular(32)),
        alignment: Alignment.center,
        child: BigTitle(text, size: 44, shadow: Q.darker(color)),
      ),
    );
  }
}

class _ReactionResults extends StatelessWidget {
  const _ReactionResults({required this.s});

  final GameSession s;

  @override
  Widget build(BuildContext context) {
    final rv = s.reveal!;
    final entries = rv.answers.entries.toList()
      ..sort((a, b) {
        final x = a.value as int, y = b.value as int;
        if (x < 0) return 1;
        if (y < 0) return -1;
        return x.compareTo(y);
      });
    return ListView(
      children: [
        for (final (i, e) in entries.indexed)
          _resultRow(s, e.key, i + 1, (e.value as int) < 0 ? 'falsa partenza' : '${e.value} ms', rv.points[e.key] ?? 0),
      ],
    );
  }
}

// ------------------------------------------------------------------ voto

class _VoteAnswers extends StatelessWidget {
  const _VoteAnswers({required this.s, required this.c, required this.revealed});

  final GameSession s;
  final Challenge c;
  final bool revealed;

  @override
  Widget build(BuildContext context) {
    if (revealed) {
      return _VoteBars(
        labels: c.options,
        counts: s.reveal!.counts ?? List.filled(c.options.length, 0),
        mine: s.myAnswer as int?,
        minority: c.mode == GameMode.minority,
      );
    }
    return Column(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        _ChoiceAnswers(options: c.options, selected: s.myAnswer as int?, correct: null, neutral: false, onPick: s.submit),
      ],
    );
  }
}

class _VoteBars extends StatelessWidget {
  const _VoteBars({required this.labels, required this.counts, required this.mine, required this.minority, this.leading});

  final List<String> labels;
  final List<int> counts;
  final int? mine;
  final bool minority;
  final List<Widget>? leading;

  @override
  Widget build(BuildContext context) {
    final total = counts.fold<int>(0, (a, b) => a + b);
    final chosen = counts.where((c) => c > 0).toList();
    final target = chosen.isEmpty ? -1 : (minority ? chosen.reduce((a, b) => a < b ? a : b) : chosen.reduce((a, b) => a > b ? a : b));
    return ListView(
      children: [
        for (var i = 0; i < labels.length; i++)
          Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: _bar(i, total, counts[i] == target && counts[i] > 0),
          ),
      ],
    );
  }

  Widget _bar(int i, int total, bool winner) {
    final frac = total == 0 ? 0.0 : counts[i] / total;
    final color = winner ? Q.yellow : Q.answerColor(i);
    return Stack(
      children: [
        Container(height: 58, decoration: BoxDecoration(color: Q.card, borderRadius: BorderRadius.circular(18))),
        TweenAnimationBuilder<double>(
          tween: Tween(begin: 0, end: frac),
          duration: const Duration(milliseconds: 700),
          curve: Curves.easeOutCubic,
          builder: (context, v, _) => FractionallySizedBox(
            widthFactor: v.clamp(0.04, 1.0),
            child: Container(height: 58, decoration: BoxDecoration(color: color, borderRadius: BorderRadius.circular(18))),
          ),
        ),
        SizedBox(
          height: 58,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 14),
            child: Row(
              children: [
                if (leading != null) leading![i],
                if (leading != null) const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    labels[i] + (i == mine ? '  ← tu' : ''),
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.w700,
                      color: winner ? const Color(0xFF240046) : Colors.white,
                    ),
                  ),
                ),
                Text('${counts[i]}',
                    style: TextStyle(fontSize: 22, fontWeight: FontWeight.w700, color: winner ? const Color(0xFF240046) : Colors.white)),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

class _PlayerVote extends StatelessWidget {
  const _PlayerVote({required this.s, required this.c, required this.revealed});

  final GameSession s;
  final Challenge c;
  final bool revealed;

  @override
  Widget build(BuildContext context) {
    final ids = [for (final id in (c.visual?['ids'] as List? ?? const [])) id.toString()];
    final players = [for (final id in ids) s.playerById(id)];
    if (revealed) {
      return _VoteBars(
        labels: c.options,
        counts: s.reveal!.counts ?? List.filled(c.options.length, 0),
        mine: s.myAnswer as int?,
        minority: false,
        leading: [
          for (final p in players) p == null ? const SizedBox(width: 30) : AvatarBubble(player: p, size: 34),
        ],
      );
    }
    final mine = s.myAnswer as int?;
    return GridView.count(
      crossAxisCount: 3,
      mainAxisSpacing: 12,
      crossAxisSpacing: 12,
      childAspectRatio: 0.85,
      children: [
        for (var i = 0; i < c.options.length; i++)
          GestureDetector(
            onTap: mine == null
                ? () {
                    HapticFeedback.lightImpact();
                    s.submit(i);
                  }
                : null,
            child: AnimatedOpacity(
              duration: const Duration(milliseconds: 200),
              opacity: mine == null || mine == i ? 1 : 0.35,
              child: GlassCard(
                color: mine == i ? Q.yellow.withValues(alpha: 0.35) : Q.card,
                padding: const EdgeInsets.all(8),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    if (players[i] != null) AvatarBubble(player: players[i]!, size: 56),
                    const SizedBox(height: 6),
                    Text(c.options[i], maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontWeight: FontWeight.w700)),
                  ],
                ),
              ),
            ),
          ),
      ],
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
    final answeredMe = myId != null && rv.answers.containsKey(myId);
    final pts = myId == null ? 0 : (rv.points[myId] ?? 0);
    final note = rv.note;
    final showNote = note != null && c.kind != AnswerKind.number;
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (showNote)
          GlassCard(
            padding: const EdgeInsets.all(12),
            child: Text(note!, textAlign: TextAlign.center, style: const TextStyle(fontSize: 15)),
          ),
        if (showNote) const SizedBox(height: 10),
        Center(
          child: answeredMe
              ? PointsPop(points: pts)
              : const Text('Tempo scaduto ⏰', style: TextStyle(fontSize: 20, fontWeight: FontWeight.w700)),
        ),
      ],
    );
  }
}
