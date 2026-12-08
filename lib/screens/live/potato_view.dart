import 'dart:math';

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../../game/game_session.dart';
import '../../l10n/l10n.dart';
import '../../ui/theme.dart';
import '../../ui/widgets.dart';
import 'live_common.dart';

class PotatoView extends StatefulWidget {
  const PotatoView(this.s, {super.key});

  final GameSession s;

  @override
  State<PotatoView> createState() => _PotatoViewState();
}

class _PotatoViewState extends State<PotatoView> {
  String? _lastHolder;
  String? _lastStep;

  GameSession get s => widget.s;

  @override
  Widget build(BuildContext context) {
    final st = s.st;
    final me = s.myId ?? '';
    final holder = st['holder'] as String?;
    final booms = mapOf(st['booms']);
    final mine = holder == me;

    // Vibrazione quando la bomba arriva o scoppia.
    if (holder != _lastHolder && mine) HapticFeedback.heavyImpact();
    if (s.step == 'boom' && _lastStep != 'boom') HapticFeedback.vibrate();
    _lastHolder = holder;
    _lastStep = s.step;

    if (s.step == 'end') {
      return LiveFrame(
        s: s,
        title: tr.potatoEnd,
        child: LiveResults(s: s, detail: (id) => tr.potatoBooms('${intOf(booms[id])}')),
      );
    }

    final sub = tr.potatoBomb('${st['bomb']}', '${st['bombs']}');
    if (s.step == 'boom') {
      return LiveFrame(
        s: s,
        title: tr.potatoBoom(s.nameOf(holder)),
        subtitle: sub,
        child: Center(
          child: TweenAnimationBuilder<double>(
            tween: Tween(begin: 0.2, end: 1),
            duration: const Duration(milliseconds: 700),
            curve: Curves.elasticOut,
            builder: (context, v, child) => Transform.scale(scale: v, child: child),
            child: const Text('💥', style: TextStyle(fontSize: 160)),
          ),
        ),
      );
    }

    final bomb = _bomb(mine ? 90 : 120);
    if (!mine) {
      return LiveFrame(
        s: s,
        title: tr.potatoHolder(s.nameOf(holder)),
        subtitle: sub,
        child: Column(
          children: [
            const Spacer(),
            bomb,
            const SizedBox(height: 16),
            if (s.playerById(holder ?? '') case final p?) AvatarBubble(player: p, size: 72, ring: true),
            const Spacer(),
            LivePlayers(s: s, label: (id) => '💥 ${intOf(booms[id])}', ring: (id) => id == holder),
          ],
        ),
      );
    }

    if (s.step == 'throw') {
      final others = [for (final p in s.players) if (p.id != me && p.connected) p];
      return LiveFrame(
        s: s,
        title: tr.potatoThrow,
        subtitle: sub,
        child: Column(
          children: [
            bomb,
            const SizedBox(height: 16),
            Expanded(
              child: GridView.count(
                crossAxisCount: 3,
                mainAxisSpacing: 10,
                crossAxisSpacing: 10,
                children: [
                  for (final p in others)
                    GestureDetector(
                      onTap: () => s.act({'to': p.id}),
                      child: GlassCard(
                        padding: const EdgeInsets.all(8),
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            AvatarBubble(player: p, size: 48),
                            Text(p.name, maxLines: 1, overflow: TextOverflow.ellipsis),
                          ],
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ],
        ),
      );
    }

    return LiveFrame(
      s: s,
      title: switch (s.step) {
        'wrong' => tr.potatoWrong,
        'right' => tr.potatoRight,
        _ => tr.potatoAnswer,
      },
      subtitle: sub,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Center(child: bomb),
          const SizedBox(height: 8),
          Expanded(child: LiveQuestionView(s: s, q: mapOf(st['q']), canAnswer: s.step == 'q')),
        ],
      ),
    );
  }

  /// Bomba che pulsa: la vista si ridisegna di continuo durante i giochi lunghi.
  Widget _bomb(double size) {
    final t = DateTime.now().millisecondsSinceEpoch / 1000;
    final passes = intOf(s.st['passes']);
    final speed = 4 + passes * 0.8;
    return Transform.rotate(
      angle: sin(t * speed * 2) * 0.12,
      child: Transform.scale(
        scale: 1 + 0.08 * sin(t * speed),
        child: Text('💣', style: TextStyle(fontSize: size, color: Q.red)),
      ),
    );
  }
}
