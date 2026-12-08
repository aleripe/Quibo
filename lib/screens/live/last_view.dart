import 'package:material_ui/material_ui.dart';

import '../../game/game_session.dart';
import '../../l10n/l10n.dart';
import '../../ui/theme.dart';
import 'live_common.dart';

class LastStandingView extends StatefulWidget {
  const LastStandingView(this.s, {super.key});

  final GameSession s;

  @override
  State<LastStandingView> createState() => _LastStandingViewState();
}

class _LastStandingViewState extends State<LastStandingView> {
  String _sabotage = 'fog';

  GameSession get s => widget.s;

  @override
  Widget build(BuildContext context) {
    final st = s.st;
    final me = s.myId ?? '';
    final alive = strsOf(st['alive']).toSet();
    final outAt = mapOf(st['outAt']);
    final justOut = strsOf(st['justOut']);
    final q = mapOf(st['q']);
    final amAlive = alive.contains(me);
    final qn = '${st['qn']}';

    final strip = LivePlayers(
      s: s,
      dimmed: (id) => !alive.contains(id),
      label: (id) => alive.contains(id) ? s.nameOf(id) : '☠️ ${intOf(outAt[id])}',
    );

    if (s.step == 'end') {
      return LiveFrame(
        s: s,
        title: alive.length == 1 ? tr.lastWinner(s.nameOf(alive.first)) : tr.lastEnd,
        child: LiveResults(
          s: s,
          detail: (id) => alive.contains(id) ? tr.lastSurvived : tr.lastOutAt('${intOf(outAt[id])}'),
        ),
      );
    }

    if (s.step == 'qr') {
      return LiveFrame(
        s: s,
        title: justOut.isEmpty ? tr.lastNobodyOut : tr.lastOut(justOut.map(s.nameOf).join(', ')),
        subtitle: tr.lastAlive('${alive.length}'),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Expanded(child: LiveQuestionView(s: s, q: q, canAnswer: false)),
            const SizedBox(height: 12),
            strip,
          ],
        ),
      );
    }

    if (amAlive) {
      final sab = [for (final x in listOf(s.mine['sab'])) mapOf(x)];
      final types = {for (final x in sab) x['t'] as String};
      final elapsed = s.liveTotalMs - s.liveMsLeft;
      List<int>? order;
      if (types.contains('shuffle')) {
        final c = listOf(mapOf(q['c'])['options']).length;
        final shift = elapsed ~/ 1200;
        order = [for (var i = 0; i < c; i++) (i + shift) % c];
      }
      return LiveFrame(
        s: s,
        title: tr.lastQuestion(qn),
        subtitle: sab.isEmpty ? tr.lastAlive('${alive.length}') : tr.lastSabotaged(sab.map((x) => s.nameOf(x['by'] as String?)).join(', ')),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Expanded(
              child: LiveQuestionView(
                s: s,
                q: q,
                canAnswer: true,
                fog: types.contains('fog') && elapsed < 4500,
                tiny: types.contains('tiny'),
                order: order,
              ),
            ),
            const SizedBox(height: 12),
            strip,
          ],
        ),
      );
    }

    // Eliminato: sabotaggio.
    final used = strsOf(st['sabUsed']).contains(me);
    final targets = [for (final p in s.players) if (alive.contains(p.id)) p.id];
    return LiveFrame(
      s: s,
      title: used ? tr.lastSabSent : tr.lastSabotage,
      subtitle: tr.lastQuestion(qn),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Expanded(child: LiveQuestionView(s: s, q: q, canAnswer: false)),
          const SizedBox(height: 12),
          if (!used) ...[
            Row(
              children: [
                for (final (t, label) in [('fog', tr.sabFog), ('shuffle', tr.sabShuffle), ('tiny', tr.sabTiny)])
                  Expanded(
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 3),
                      child: ChoiceChip(
                        label: Text(label, textAlign: TextAlign.center),
                        selected: _sabotage == t,
                        onSelected: (_) => setState(() => _sabotage = t),
                      ),
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 8),
            Text(tr.lastSabTarget, textAlign: TextAlign.center, style: const TextStyle(color: Q.textDim)),
            const SizedBox(height: 6),
          ],
          LivePlayers(
            s: s,
            dimmed: (id) => !alive.contains(id),
            ring: (id) => !used && targets.contains(id),
            onTap: used
                ? null
                : (id) {
                    if (targets.contains(id)) s.act({'sab': _sabotage, 'to': id});
                  },
          ),
        ],
      ),
    );
  }
}
