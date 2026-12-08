import 'package:material_ui/material_ui.dart';

import '../../game/game_session.dart';
import '../../l10n/l10n.dart';
import '../../ui/theme.dart';
import 'live_common.dart';

class ShipsView extends StatelessWidget {
  const ShipsView(this.s, {super.key});

  final GameSession s;

  @override
  Widget build(BuildContext context) {
    final st = s.st;
    final me = s.myId ?? '';
    final size = intOf(st['size'], 8);
    final score = mapOf(st['score']);
    final afloat = strsOf(st['afloat']).toSet();
    final ready = strsOf(st['ready']).toSet();
    final aimed = strsOf(st['aimed']).toSet();
    final myAim = intOrNull(s.mine['aim']);
    final results = [for (final r in listOf(st['results'])) mapOf(r)];

    final strip = LivePlayers(
      s: s,
      dimmed: (id) => !afloat.contains(id),
      ring: (id) => switch (s.step) {
        'place' => ready.contains(id),
        'aim' => aimed.contains(id),
        _ => false,
      },
      label: (id) => '${afloat.contains(id) ? '🚢' : '☠️'} ${intOf(score[id])}',
    );

    if (s.step == 'end') {
      return LiveFrame(
        s: s,
        title: tr.shipsEnd,
        child: LiveResults(s: s, detail: (id) => afloat.contains(id) ? tr.shipsAfloat : tr.shipsSunk),
      );
    }

    final hits = results.where((r) => r['r'] != 'm').length;
    final title = switch (s.step) {
      'place' => ready.contains(me) ? waitingText(s.players.length - ready.length) : tr.shipsPlace,
      'aim' => myAim == null ? tr.shipsAim : waitingText(s.players.where((p) => p.connected).length - aimed.length),
      'result' => hits == 0 ? tr.shipsAllMiss : tr.shipsHits('$hits'),
      _ => '',
    };

    return LiveFrame(
      s: s,
      title: title,
      subtitle: s.step == 'place'
          ? tr.shipsPlaceHint
          : '${tr.shipsRound('${st['round']}')}${st['pirates'] == true ? ' · ${tr.shipsPirates}' : ''}',
      bottom: s.step == 'place' && !ready.contains(me)
          ? Row(
              children: [
                Expanded(child: LiveButton(label: tr.shipsShuffle, color: Q.cyan, onTap: () => s.act({'shuffle': true}))),
                const SizedBox(width: 10),
                Expanded(child: LiveButton(label: tr.shipsReady, color: Q.green, onTap: () => s.act({'ready': true}))),
              ],
            )
          : null,
      child: Column(
        children: [
          Expanded(
            child: Center(
              child: AspectRatio(
                aspectRatio: 1,
                child: InteractiveViewer(
                  maxScale: 3,
                  child: LayoutBuilder(
                    builder: (context, box) {
                      final cell = box.maxWidth / size;
                      return GestureDetector(
                        onTapUp: (d) {
                          if (s.step != 'aim' || myAim != null) return;
                          final x = (d.localPosition.dx / cell).floor();
                          final y = (d.localPosition.dy / cell).floor();
                          if (x < 0 || y < 0 || x >= size || y >= size) return;
                          s.act({'shot': y * size + x});
                        },
                        child: CustomPaint(size: box.biggest, painter: _SeaPainter(s, size, me)),
                      );
                    },
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(height: 12),
          strip,
        ],
      ),
    );
  }
}

class _SeaPainter extends CustomPainter {
  _SeaPainter(this.s, this.size, this.me);

  final GameSession s;
  final int size;
  final String me;

  @override
  void paint(Canvas canvas, Size sz) {
    final st = s.st;
    final cell = sz.width / size;
    final shots = mapOf(st['shots']);
    final mine = {for (final ship in listOf(s.mine['ships'])) ...[for (final c in listOf(ship)) intOf(c)]};
    final sunkOwner = <int, String>{};
    for (final x in listOf(st['sunk'])) {
      final m = mapOf(x);
      for (final c in listOf(m['cells'])) {
        sunkOwner[intOf(c)] = m['owner'] as String? ?? '~';
      }
    }
    final fleets = mapOf(st['fleets']);
    final revealed = <int, String>{};
    fleets.forEach((owner, ships) {
      for (final ship in listOf(ships)) {
        for (final c in listOf(ship)) {
          revealed[intOf(c)] = owner;
        }
      }
    });
    final lastCells = {for (final r in listOf(st['results'])) intOf(mapOf(r)['cell'])};
    final aim = intOrNull(s.mine['aim']);

    canvas.drawRRect(RRect.fromRectAndRadius(Offset.zero & sz, const Radius.circular(12)), Paint()..color = const Color(0xFF0D47A1));
    final grid = Paint()
      ..color = Colors.white12
      ..strokeWidth = 1;
    for (var i = 1; i < size; i++) {
      canvas.drawLine(Offset(i * cell, 0), Offset(i * cell, sz.height), grid);
      canvas.drawLine(Offset(0, i * cell), Offset(sz.width, i * cell), grid);
    }
    Color ownerColor(String o) => o == '~' ? Colors.black87 : Q.playerColor(o);
    for (var c = 0; c < size * size; c++) {
      final r = Rect.fromLTWH((c % size) * cell, (c ~/ size) * cell, cell, cell).deflate(cell * 0.08);
      final owner = sunkOwner[c] ?? revealed[c];
      if (owner != null) {
        canvas.drawRRect(RRect.fromRectAndRadius(r, Radius.circular(cell * 0.2)), Paint()..color = ownerColor(owner).withValues(alpha: 0.85));
      } else if (mine.contains(c)) {
        canvas.drawRRect(RRect.fromRectAndRadius(r, Radius.circular(cell * 0.2)), Paint()..color = Q.playerColor(me).withValues(alpha: 0.75));
      }
      final shot = shots['$c'];
      final center = r.center;
      if (shot == 'm') {
        canvas.drawCircle(center, cell * 0.12, Paint()..color = Colors.white54);
      } else if (shot == 'h') {
        final p = Paint()
          ..color = Q.red
          ..strokeWidth = cell * 0.14
          ..strokeCap = StrokeCap.round;
        final d = cell * 0.25;
        canvas.drawLine(center - Offset(d, d), center + Offset(d, d), p);
        canvas.drawLine(center + Offset(-d, d), center + Offset(d, -d), p);
      }
      if (lastCells.contains(c) && s.step == 'result') {
        canvas.drawRect(r.inflate(cell * 0.05), Paint()
          ..color = Q.yellow
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2);
      }
      if (c == aim) {
        final p = Paint()
          ..color = Q.yellow
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2.5;
        canvas.drawCircle(center, cell * 0.32, p);
        canvas.drawLine(center - Offset(cell * 0.45, 0), center + Offset(cell * 0.45, 0), p);
        canvas.drawLine(center - Offset(0, cell * 0.45), center + Offset(0, cell * 0.45), p);
      }
    }
  }

  @override
  bool shouldRepaint(_SeaPainter old) => true;
}
