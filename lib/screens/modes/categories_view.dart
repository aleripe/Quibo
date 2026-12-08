import 'package:material_ui/material_ui.dart';

import '../../game/challenge.dart';
import '../../game/game_session.dart';
import '../../net/host_session.dart';
import '../../ui/theme.dart';
import '../../ui/widgets.dart';

/// Nomi, cose, città: un campo per categoria.
class CategoriesForm extends StatefulWidget {
  const CategoriesForm({super.key, required this.s, required this.c});

  final GameSession s;
  final Challenge c;

  @override
  State<CategoriesForm> createState() => _CategoriesFormState();
}

class _CategoriesFormState extends State<CategoriesForm> {
  late final List<TextEditingController> _ctrls = [for (final _ in widget.c.options) TextEditingController()];
  bool _sentAtDeadline = false;

  @override
  void dispose() {
    for (final c in _ctrls) {
      c.dispose();
    }
    super.dispose();
  }

  void _send() {
    FocusScope.of(context).unfocus();
    widget.s.submit([for (final c in _ctrls) c.text.trim()]);
  }

  @override
  Widget build(BuildContext context) {
    final letter = widget.c.visual?['letter'] as String? ?? '?';
    // A tempo quasi scaduto si manda quello che c'è: niente risposte perse.
    if (!_sentAtDeadline && widget.s.myAnswer == null && widget.s.stageTimeMs - widget.s.elapsedMs < 700) {
      _sentAtDeadline = true;
      WidgetsBinding.instance.addPostFrameCallback((_) => widget.s.submit([for (final c in _ctrls) c.text.trim()]));
    }
    if (widget.s.myAnswer != null) {
      return const Center(child: Text('Inviato! Aspettiamo gli altri…', style: TextStyle(color: Q.textDim, fontSize: 18)));
    }
    return Column(
      children: [
        Container(
          width: 84,
          height: 84,
          decoration: BoxDecoration(
            color: Q.yellow,
            borderRadius: BorderRadius.circular(22),
            boxShadow: [BoxShadow(color: Q.darker(Q.yellow), offset: const Offset(0, 6))],
          ),
          alignment: Alignment.center,
          child: Text(letter, style: const TextStyle(fontSize: 54, fontWeight: FontWeight.w700, color: Color(0xFF240046))),
        ),
        const SizedBox(height: 12),
        Expanded(
          child: ListView(
            children: [
              for (var i = 0; i < widget.c.options.length; i++)
                Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: TextField(
                    controller: _ctrls[i],
                    textCapitalization: TextCapitalization.words,
                    textInputAction: i == widget.c.options.length - 1 ? TextInputAction.done : TextInputAction.next,
                    style: const TextStyle(fontSize: 20, color: Colors.white, fontWeight: FontWeight.w600),
                    decoration: InputDecoration(labelText: widget.c.options[i], hintText: '$letter…'),
                  ),
                ),
            ],
          ),
        ),
        ChunkyButton(onTap: _send, child: const Text('Ho finito!')),
      ],
    );
  }
}

/// Verifica: tutti vedono le risposte, l'host scarta quelle non valide toccandole.
class CategoriesReview extends StatelessWidget {
  const CategoriesReview({super.key, required this.s, required this.c});

  final GameSession s;
  final Challenge c;

  @override
  Widget build(BuildContext context) {
    final host = s is HostSession ? s as HostSession : null;
    return Column(
      children: [
        Text(
          host != null ? 'Tocca le risposte da scartare, poi conferma' : "L'host sta controllando le risposte",
          style: const TextStyle(color: Q.textDim),
        ),
        const SizedBox(height: 8),
        Expanded(child: CategoriesTable(s: s, c: c, onTap: host?.toggleReject)),
        if (host != null) ...[
          const SizedBox(height: 8),
          ChunkyButton(onTap: host.confirmReview, child: const Text('Conferma punteggi')),
        ],
      ],
    );
  }
}

/// Tabella categoria per categoria con le risposte di ciascuno.
class CategoriesTable extends StatelessWidget {
  const CategoriesTable({super.key, required this.s, required this.c, this.onTap, this.answers, this.rejected});

  final GameSession s;
  final Challenge c;
  final void Function(String pid, int index)? onTap;
  final Map<String, List<String>>? answers;
  final Set<String>? rejected;

  @override
  Widget build(BuildContext context) {
    final ans = answers ?? s.reviewAnswers;
    final rej = rejected ?? s.rejected;
    final letter = (c.visual?['letter'] as String? ?? '').toLowerCase();
    return ListView(
      children: [
        for (var i = 0; i < c.options.length; i++) ...[
          Padding(
            padding: const EdgeInsets.only(top: 8, bottom: 4),
            child: Text(c.options[i].toUpperCase(),
                style: const TextStyle(letterSpacing: 1.5, fontWeight: FontWeight.w700, color: Q.yellow)),
          ),
          Wrap(
            spacing: 6,
            runSpacing: 6,
            children: [
              for (final e in ans.entries)
                if (s.playerById(e.key) != null)
                  _chip(s.playerById(e.key)!, e.value.length > i ? e.value[i] : '', rej.contains('${e.key}:$i'), letter,
                      onTap == null ? null : () => onTap!(e.key, i)),
            ],
          ),
        ],
      ],
    );
  }

  Widget _chip(Player p, String word, bool rejected, String letter, VoidCallback? tap) {
    final empty = word.trim().isEmpty;
    final wrongLetter = !empty && !word.trim().toLowerCase().startsWith(letter);
    final bad = rejected || empty || wrongLetter;
    return GestureDetector(
      onTap: empty ? null : tap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
        decoration: BoxDecoration(
          color: bad ? const Color(0x33FF4D6D) : Q.card,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: bad ? Q.red : const Color(0x22FFFFFF)),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(p.avatar, style: const TextStyle(fontSize: 16)),
            const SizedBox(width: 6),
            Text(
              empty ? '—' : word,
              style: TextStyle(
                fontWeight: FontWeight.w600,
                decoration: rejected ? TextDecoration.lineThrough : null,
                color: bad ? const Color(0xFFFFB3C1) : Colors.white,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Rivelazione: tabella definitiva e punti.
class CategoriesResults extends StatelessWidget {
  const CategoriesResults({super.key, required this.s, required this.c});

  final GameSession s;
  final Challenge c;

  @override
  Widget build(BuildContext context) {
    final rv = s.reveal!;
    final answers = {
      for (final e in rv.answers.entries) e.key: [for (final x in (e.value as List? ?? const [])) x.toString()],
    };
    final rejected = {for (final r in (rv.extra?['rejected'] as List? ?? const [])) r.toString()};
    final ranking = rv.points.entries.toList()..sort((a, b) => b.value.compareTo(a.value));
    return Column(
      children: [
        Wrap(
          spacing: 12,
          runSpacing: 6,
          alignment: WrapAlignment.center,
          children: [
            for (final e in ranking)
              if (s.playerById(e.key) != null)
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    AvatarBubble(player: s.playerById(e.key)!, size: 28),
                    const SizedBox(width: 4),
                    Text('+${e.value}', style: const TextStyle(fontWeight: FontWeight.w700, color: Q.green)),
                  ],
                ),
          ],
        ),
        const SizedBox(height: 8),
        Expanded(child: CategoriesTable(s: s, c: c, answers: answers, rejected: rejected)),
      ],
    );
  }
}
