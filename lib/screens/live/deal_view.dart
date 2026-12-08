import 'package:material_ui/material_ui.dart';

import '../../game/game_session.dart';
import '../../l10n/l10n.dart';
import '../../ui/theme.dart';
import '../common.dart';
import 'live_common.dart';

class DealView extends StatelessWidget {
  const DealView(this.s, {super.key});

  final GameSession s;

  @override
  Widget build(BuildContext context) {
    final st = s.st;
    final me = s.myId ?? '';
    final values = [for (final v in listOf(st['values'])) intOf(v)];
    final boxes = [for (final v in listOf(s.mine['boxes'])) intOrNull(v)];
    final own = intOrNull(s.mine['own']);
    final status = mapOf(st['status']);
    final dealt = mapOf(st['dealt']);
    final playing = status[me] == 'play';
    final need = intOf(st['need']);
    final progress = mapOf(st['progress']);
    final left = need - intOf(progress[me]);
    final my = s.mine['my'];
    final gone = {for (final v in boxes) ?v};

    if (s.step == 'end') {
      final result = mapOf(st['result']);
      final ownValue = mapOf(st['ownValue']);
      return LiveFrame(
        s: s,
        title: tr.dealEnd,
        child: LiveResults(
          s: s,
          header: own == null ? null : LiveBanner(text: tr.dealYourBox(coins(intOf(ownValue[me]))), color: Q.cardStrong),
          detail: (id) => status[id] == 'deal'
              ? tr.dealTook(coins(intOf(dealt[id])), coins(intOf(ownValue[id])))
              : tr.dealKept(coins(intOf(result[id]))),
        ),
      );
    }

    final title = switch (s.step) {
      'pick' => own == null ? tr.dealPick : waitingText(s.players.length - strsOf(st['picked']).length),
      'open' => !playing ? tr.dealWatching(coins(intOf(dealt[me]))) : (left > 0 ? tr.dealOpen('$left') : tr.waitingOthers),
      'offer' => !playing ? tr.dealWatching(coins(intOf(dealt[me]))) : (my == null ? tr.dealOffer : tr.waitingOthers),
      'swap' => !playing ? tr.dealWatching(coins(intOf(dealt[me]))) : (my == null ? tr.dealSwap : tr.waitingOthers),
      _ => '',
    };

    Widget? bottom;
    if (playing && my == null && s.step == 'offer') {
      bottom = Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          LiveBanner(text: tr.dealOfferIs(coins(intOf(s.mine['offer']))), color: Q.cardStrong),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(child: LiveButton(label: tr.dealAccept, color: Q.green, onTap: () => s.act({'yes': true}))),
              const SizedBox(width: 10),
              Expanded(child: LiveButton(label: tr.dealRefuse, color: Q.red, foreground: Colors.white, onTap: () => s.act({'yes': false}))),
            ],
          ),
        ],
      );
    } else if (playing && my == null && s.step == 'swap') {
      bottom = Row(
        children: [
          Expanded(child: LiveButton(label: tr.dealKeep, color: Q.cyan, onTap: () => s.act({'yes': false}))),
          const SizedBox(width: 10),
          Expanded(child: LiveButton(label: tr.dealChange, color: Q.pink, foreground: Colors.white, onTap: () => s.act({'yes': true}))),
        ],
      );
    }

    return LiveFrame(
      s: s,
      title: title,
      subtitle: s.step == 'pick' ? null : tr.dealRound('${intOf(st['wave']) + 1}', '${st['waves']}'),
      bottom: bottom,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SizedBox(
            width: 92,
            child: Column(
              mainAxisAlignment: MainAxisAlignment.spaceEvenly,
              children: [
                for (final v in values)
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.symmetric(vertical: 2),
                    decoration: BoxDecoration(
                      color: gone.contains(v) ? Colors.white10 : (v >= 750 ? const Color(0xFFFFD60A) : const Color(0xFF64B5F6)),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Text(
                      fmtNum(v),
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontWeight: FontWeight.w700,
                        color: gone.contains(v) ? Colors.white24 : const Color(0xFF240046),
                        decoration: gone.contains(v) ? TextDecoration.lineThrough : null,
                      ),
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: LayoutBuilder(
              builder: (context, box) {
                final w = (box.maxWidth - 16) / 3;
                final h = (box.maxHeight - 24) / 4;
                return Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [for (var i = 0; i < 12; i++) SizedBox(width: w, height: h, child: _box(i, boxes, own, left, playing))],
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  Widget _box(int i, List<int?> boxes, int? own, int left, bool playing) {
    final value = i < boxes.length ? boxes[i] : null;
    final isOwn = i == own;
    final canTap = (s.step == 'pick' && own == null) || (s.step == 'open' && playing && left > 0 && !isOwn && value == null);
    return GestureDetector(
      onTap: canTap ? () => s.act(s.step == 'pick' ? {'pick': i} : {'open': i}) : null,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 250),
        decoration: BoxDecoration(
          color: value != null && !isOwn ? Colors.white10 : (isOwn ? Q.yellow : const Color(0xFFD84315)),
          borderRadius: BorderRadius.circular(12),
          border: canTap ? Border.all(color: Colors.white, width: 2) : null,
        ),
        alignment: Alignment.center,
        child: value != null && (!isOwn || s.step == 'end')
            ? Text(fmtNum(value), style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 16, color: Colors.white70))
            : Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Text('📦', style: TextStyle(fontSize: 26)),
                  Text('${i + 1}',
                      style: TextStyle(fontWeight: FontWeight.w700, color: isOwn ? const Color(0xFF240046) : Colors.white)),
                ],
              ),
      ),
    );
  }
}
