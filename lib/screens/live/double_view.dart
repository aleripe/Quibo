import 'package:material_ui/material_ui.dart';

import '../../game/game_session.dart';
import '../../l10n/l10n.dart';
import '../../ui/theme.dart';
import 'live_common.dart';

class DoubleView extends StatelessWidget {
  const DoubleView(this.s, {super.key});

  final GameSession s;

  @override
  Widget build(BuildContext context) {
    final st = s.st;
    final me = s.myId ?? '';
    final status = mapOf(st['status']);
    final pot = mapOf(st['pot']);
    final myStatus = status[me] as String? ?? 'bust';
    final myPot = intOf(pot[me]);
    final q = mapOf(st['q']);
    final decided = strsOf(st['decided']).toSet();

    String label(String id) => switch (status[id]) {
          'play' => coins(intOf(pot[id])),
          'cashed' => '✅ ${intOf(pot[id])}',
          _ => '💥',
        };

    final players = LivePlayers(s: s, label: label, dimmed: (id) => status[id] == 'bust');

    if (s.step == 'end') {
      return LiveFrame(
        s: s,
        title: tr.donEnd,
        child: LiveResults(s: s, detail: (id) => status[id] == 'cashed' ? tr.donCashed(coins(intOf(pot[id]))) : tr.donBust),
      );
    }

    if (s.step == 'decide') {
      final mine = s.mine['myD'] as String?;
      final playing = myStatus == 'play';
      return LiveFrame(
        s: s,
        title: playing ? (mine == null ? tr.donDecide : tr.waitingOthers) : tr.donWatching,
        subtitle: tr.donProgress('${st['qn']}', '${st['max']}'),
        bottom: playing && mine == null
            ? Row(
                children: [
                  Expanded(child: LiveButton(label: tr.donCash, color: Q.green, onTap: () => s.act({'d': 'cash'}))),
                  const SizedBox(width: 10),
                  Expanded(child: LiveButton(label: tr.donGo, color: Q.pink, foreground: Colors.white, onTap: () => s.act({'d': 'go'}))),
                ],
              )
            : null,
        child: Column(
          children: [
            const Spacer(),
            if (playing) ...[
              Text(coins(myPot), style: const TextStyle(fontSize: 54, fontWeight: FontWeight.w700, color: Q.yellow)),
              const SizedBox(height: 8),
              Text(tr.donNext(coins(myPot * 2)), textAlign: TextAlign.center, style: const TextStyle(fontSize: 18, color: Q.textDim)),
            ] else
              LiveBanner(text: myStatus == 'cashed' ? tr.donCashed(coins(myPot)) : tr.donBust),
            const Spacer(),
            LivePlayers(s: s, label: label, dimmed: (id) => status[id] == 'bust', ring: (id) => decided.contains(id)),
          ],
        ),
      );
    }

    final canAnswer = s.step == 'q' && myStatus == 'play';
    final reveal = s.step == 'qr';
    return LiveFrame(
      s: s,
      title: switch (myStatus) {
        'play' => reveal ? tr.donRight : tr.donProgress('${st['qn']}', '${st['max']}'),
        'cashed' => tr.donCashed(coins(myPot)),
        _ => reveal && q['right'] != null ? tr.donBust : tr.donWatching,
      },
      subtitle: myStatus == 'play' ? tr.donAtStake(coins(myPot)) : null,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Expanded(child: LiveQuestionView(s: s, q: q, canAnswer: canAnswer)),
          const SizedBox(height: 12),
          players,
        ],
      ),
    );
  }
}
