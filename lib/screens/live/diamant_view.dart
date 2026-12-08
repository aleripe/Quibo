import 'package:material_ui/material_ui.dart';

import '../../game/game_session.dart';
import '../../l10n/l10n.dart';
import '../../ui/theme.dart';
import 'live_common.dart';

const hazardEmoji = ['🐍', '🕷️', '🔥', '🪨', '💀'];

class DiamantView extends StatelessWidget {
  const DiamantView(this.s, {super.key});

  final GameSession s;

  @override
  Widget build(BuildContext context) {
    final st = s.st;
    final me = s.myId ?? '';
    final inside = strsOf(st['in']).toSet();
    final bag = mapOf(st['bag']);
    final choices = mapOf(st['choices']);
    final decided = strsOf(st['decided']).toSet();
    final path = [for (final c in listOf(st['path'])) mapOf(c)];
    final collapse = intOrNull(st['collapse']);
    final myChoice = s.mine['mine'] as String?;
    final amIn = inside.contains(me);

    if (s.step == 'end') {
      final tent = mapOf(st['tent']);
      return LiveFrame(
        s: s,
        title: tr.diamantEnd,
        child: LiveResults(s: s, detail: (id) => tr.diamantGems('${intOf(tent[id])}')),
      );
    }

    final title = switch (s.step) {
      'decide' => amIn ? (myChoice == null ? tr.diamantDecide : waitingText(inside.where((i) => !decided.contains(i)).length)) : tr.diamantSafe,
      'reveal' => tr.diamantReveal,
      'collapse' => tr.diamantCollapse(hazardEmoji[collapse ?? 0]),
      'camp' => tr.diamantCamp,
      _ => '',
    };

    return LiveFrame(
      s: s,
      title: title,
      subtitle: tr.diamantExp('${st['exp']}', '${st['exps']}'),
      bottom: s.step == 'decide' && amIn && myChoice == null
          ? Row(
              children: [
                Expanded(child: LiveButton(label: tr.diamantStay, color: Q.cyan, onTap: () => s.act({'c': 'stay'}))),
                const SizedBox(width: 10),
                Expanded(child: LiveButton(label: tr.diamantLeave, color: Q.green, onTap: () => s.act({'c': 'leave'}))),
              ],
            )
          : null,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Expanded(
            child: SingleChildScrollView(
              reverse: true,
              child: Wrap(
                alignment: WrapAlignment.center,
                spacing: 8,
                runSpacing: 8,
                children: [for (final (i, c) in path.indexed) _card(c, i == path.length - 1)],
              ),
            ),
          ),
          const SizedBox(height: 12),
          LiveBanner(
            text: amIn ? tr.diamantBag('${intOf(bag[me])}') : tr.diamantAtCamp,
            sub: tr.diamantTent('${intOf(s.mine['tent'])}'),
            color: amIn ? Q.cardStrong : Q.card,
          ),
          const SizedBox(height: 12),
          LivePlayers(
            s: s,
            dimmed: (id) => !inside.contains(id) && !choices.containsKey(id),
            ring: (id) => s.step == 'decide' && decided.contains(id),
            label: (id) {
              final c = choices[id];
              if (c != null) return c == 'leave' ? '🏕️ ${s.nameOf(id)}' : '🔦 ${s.nameOf(id)}';
              return inside.contains(id) ? '💎 ${intOf(bag[id])}' : '🏕️';
            },
          ),
        ],
      ),
    );
  }

  Widget _card(Map<String, dynamic> c, bool last) {
    final gem = c['t'] == 'g';
    final rest = intOf(c['r']);
    final card = Container(
      width: 64,
      height: 84,
      decoration: BoxDecoration(
        color: gem ? const Color(0xFF1DE9B6) : const Color(0xFFFF5252),
        borderRadius: BorderRadius.circular(12),
        border: last ? Border.all(color: Q.yellow, width: 3) : null,
        boxShadow: const [BoxShadow(color: Colors.black26, offset: Offset(0, 4))],
      ),
      alignment: Alignment.center,
      child: gem
          ? Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text('${c['v']}', style: const TextStyle(fontSize: 26, fontWeight: FontWeight.w700, color: Color(0xFF004D40))),
                const Text('💎', style: TextStyle(fontSize: 18)),
                if (rest > 0) Text('+$rest', style: const TextStyle(fontSize: 12, color: Color(0xFF004D40))),
              ],
            )
          : Text(hazardEmoji[intOf(c['k']) % hazardEmoji.length], style: const TextStyle(fontSize: 34)),
    );
    if (!last) return card;
    return TweenAnimationBuilder<double>(
      key: ValueKey(c.hashCode),
      tween: Tween(begin: 0.3, end: 1),
      duration: const Duration(milliseconds: 500),
      curve: Curves.elasticOut,
      builder: (context, v, child) => Transform.scale(scale: v, child: child),
      child: card,
    );
  }
}
