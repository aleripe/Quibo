import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../../game/challenge.dart';
import '../../game/game_session.dart';
import '../../ui/theme.dart';
import '../../ui/widgets.dart';
import '../common.dart';

/// Lista di opzioni da votare nella seconda fase. [disabled]: opzione non votabile.
class StageVote extends StatelessWidget {
  const StageVote({super.key, required this.s, required this.title, this.disabled = -1});

  final GameSession s;
  final String title;
  final int disabled;

  @override
  Widget build(BuildContext context) {
    final mine = s.myAnswer as int?;
    return Column(
      children: [
        Text(title, style: const TextStyle(color: Q.textDim, fontSize: 16)),
        const SizedBox(height: 8),
        Expanded(
          child: ListView(
            children: [
              for (var i = 0; i < s.stageOptions.length; i++)
                Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: AnimatedOpacity(
                    duration: const Duration(milliseconds: 150),
                    opacity: i == disabled ? 0.35 : (mine == null || mine == i ? 1 : 0.4),
                    child: ChunkyButton(
                      height: null,
                      color: mine == i ? Q.yellow : Q.answerColor(i),
                      foreground: mine == i ? const Color(0xFF240046) : Colors.white,
                      onTap: mine != null || i == disabled
                          ? null
                          : () {
                              HapticFeedback.lightImpact();
                              s.submit(i);
                            },
                      child: Padding(
                        padding: const EdgeInsets.symmetric(vertical: 14),
                        child: Row(
                          children: [
                            Expanded(child: Text(s.stageOptions[i], style: const TextStyle(fontSize: 18))),
                            if (i == disabled) const Text('la tua', style: TextStyle(fontSize: 13)),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ),
      ],
    );
  }
}

// ================================================================== Bluff

class BluffResults extends StatelessWidget {
  const BluffResults({super.key, required this.s, required this.c});

  final GameSession s;
  final Challenge c;

  @override
  Widget build(BuildContext context) {
    final rv = s.reveal!;
    final ex = rv.extra ?? const {};
    final options = [for (final o in (ex['options'] as List? ?? const [])) o.toString()];
    final authors = [for (final a in (ex['authors'] as List? ?? const [])) [for (final x in a as List) x.toString()]];
    final truth = ex['truth'] as int? ?? -1;
    final found = {for (final f in (ex['foundTruth'] as List? ?? const [])) f.toString()};
    final voters = <int, List<String>>{};
    rv.answers.forEach((k, v) {
      if (k.endsWith('#2') && v is int) voters.putIfAbsent(v, () => []).add(k.substring(0, k.length - 2));
    });
    return ListView(
      children: [
        if (found.isNotEmpty)
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: Text(
              '🎯 ${found.map((id) => s.playerById(id)?.name ?? '?').join(', ')} ha scritto la verità!',
              textAlign: TextAlign.center,
              style: const TextStyle(fontWeight: FontWeight.w700, color: Q.yellow),
            ),
          ),
        for (var i = 0; i < options.length; i++)
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: GlassCard(
              color: i == truth ? Q.green.withValues(alpha: 0.35) : Q.card,
              padding: const EdgeInsets.all(12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(child: Text(options[i], style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700))),
                      if (i == truth)
                        const Text('VERITÀ', style: TextStyle(fontWeight: FontWeight.w700, color: Q.green))
                      else
                        Text('di ${authors[i].map((id) => s.playerById(id)?.name ?? '?').join(', ')}',
                            style: const TextStyle(color: Q.textDim)),
                    ],
                  ),
                  if ((voters[i] ?? const []).isNotEmpty) ...[
                    const SizedBox(height: 6),
                    Wrap(
                      spacing: 4,
                      children: [
                        for (final id in voters[i]!)
                          if (s.playerById(id) != null) AvatarBubble(player: s.playerById(id)!, size: 26),
                      ],
                    ),
                  ],
                ],
              ),
            ),
          ),
      ],
    );
  }
}

// ================================================================== Scommessa

class WagerResults extends StatelessWidget {
  const WagerResults({super.key, required this.s, required this.c});

  final GameSession s;
  final Challenge c;

  @override
  Widget build(BuildContext context) {
    final rv = s.reveal!;
    final ex = rv.extra ?? const {};
    final options = [for (final o in (ex['options'] as List? ?? const [])) o.toString()];
    final best = {for (final b in (ex['best'] as List? ?? const [])) b as int};
    final counts = rv.counts ?? List.filled(options.length, 0);
    return Column(
      children: [
        const Text('Risposta esatta', style: TextStyle(color: Q.textDim)),
        BigTitle('${fmtNum(rv.answer as num)}${c.unit == null ? '' : ' ${c.unit}'}', size: 38, color: Q.yellow),
        const SizedBox(height: 10),
        Expanded(
          child: ListView(
            children: [
              for (var i = 0; i < options.length; i++)
                Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: GlassCard(
                    color: best.contains(i) ? Q.green.withValues(alpha: 0.35) : Q.card,
                    padding: const EdgeInsets.all(12),
                    child: Row(
                      children: [
                        if (best.contains(i)) const Text('🏆 ', style: TextStyle(fontSize: 20)),
                        Expanded(child: Text(options[i], style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w600))),
                        Text('${counts.length > i ? counts[i] : 0} 💰', style: const TextStyle(fontWeight: FontWeight.w700)),
                      ],
                    ),
                  ),
                ),
            ],
          ),
        ),
      ],
    );
  }
}

// ================================================================== Impostore

class SecretCard extends StatefulWidget {
  const SecretCard({super.key, required this.s});

  final GameSession s;

  @override
  State<SecretCard> createState() => _SecretCardState();
}

class _SecretCardState extends State<SecretCard> {
  bool _visible = false;

  @override
  Widget build(BuildContext context) {
    final word = widget.s.secretWord;
    final ready = widget.s.myAnswer == true;
    return Column(
      children: [
        const Text(
          'Tutti hanno la stessa parola tranne uno, che ne ha una simile. Anche tu potresti essere l\'impostore!',
          textAlign: TextAlign.center,
          style: TextStyle(color: Q.textDim),
        ),
        const SizedBox(height: 16),
        Expanded(
          child: GestureDetector(
            onTap: () => setState(() => _visible = !_visible),
            child: GlassCard(
              color: _visible ? Q.cardStrong : const Color(0xFF14002B),
              child: Center(
                child: _visible
                    ? BigTitle(word ?? '…', size: 44, color: Q.yellow)
                    : const Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text('🤫', style: TextStyle(fontSize: 56)),
                          Text('Tocca per vedere la tua parola', style: TextStyle(fontSize: 18)),
                          Text('(non farla vedere agli altri)', style: TextStyle(color: Q.textDim)),
                        ],
                      ),
              ),
            ),
          ),
        ),
        const SizedBox(height: 14),
        const Text('A turno, ognuno dice ad alta voce una parola legata alla propria.', textAlign: TextAlign.center),
        const SizedBox(height: 10),
        ChunkyButton(
          onTap: ready ? null : () => widget.s.submit(true),
          child: Text(ready ? 'Aspettiamo gli altri…' : 'Pronto a votare'),
        ),
      ],
    );
  }
}

class ImpostorResults extends StatelessWidget {
  const ImpostorResults({super.key, required this.s, required this.c});

  final GameSession s;
  final Challenge c;

  @override
  Widget build(BuildContext context) {
    final rv = s.reveal!;
    final ex = rv.extra ?? const {};
    final impostor = s.playerById(ex['impostor'] as String? ?? '');
    final caught = ex['caught'] == true;
    final options = [for (final o in (ex['options'] as List? ?? const [])) o.toString()];
    final counts = rv.counts ?? List.filled(options.length, 0);
    return Column(
      children: [
        const Text("L'impostore era", style: TextStyle(color: Q.textDim, fontSize: 18)),
        const SizedBox(height: 8),
        if (impostor != null) AvatarBubble(player: impostor, size: 80, ring: true),
        if (impostor != null) BigTitle(impostor.name, size: 36),
        const SizedBox(height: 6),
        Text(caught ? 'Scoperto! 🎉' : 'Non l\'avete scoperto! 😈',
            style: TextStyle(fontSize: 22, fontWeight: FontWeight.w700, color: caught ? Q.green : Q.red)),
        if (rv.note != null) ...[
          const SizedBox(height: 6),
          Text(rv.note!, textAlign: TextAlign.center, style: const TextStyle(color: Q.textDim)),
        ],
        const SizedBox(height: 10),
        Expanded(
          child: ListView(
            children: [
              for (var i = 0; i < options.length; i++)
                Padding(
                  padding: const EdgeInsets.only(bottom: 6),
                  child: GlassCard(
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                    child: Row(
                      children: [
                        Expanded(child: Text(options[i], style: const TextStyle(fontSize: 17))),
                        Text('${counts.length > i ? counts[i] : 0} voti', style: const TextStyle(fontWeight: FontWeight.w700)),
                      ],
                    ),
                  ),
                ),
            ],
          ),
        ),
      ],
    );
  }
}
