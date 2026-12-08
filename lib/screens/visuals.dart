import 'package:flutter_svg/flutter_svg.dart';
import 'package:material_ui/material_ui.dart';

import '../game/challenge.dart';
import '../ui/theme.dart';
import '../ui/tile_reveal.dart';
import '../ui/widgets.dart';
import 'modes/map_answer.dart';
import '../l10n/l10n.dart';

/// Disegna la parte grafica di una sfida ([Challenge.visual]).
/// [progress]: quanto tempo è passato, da 0 a 1 (tessere delle bandiere).
/// [elapsedMs]: tempo dall'inizio (indizi di "Chi sono?").
class ChallengeVisual extends StatelessWidget {
  const ChallengeVisual({
    super.key,
    required this.challenge,
    required this.hidden,
    required this.progress,
    required this.revealed,
    required this.elapsedMs,
  });

  final Challenge challenge;
  final bool hidden;
  final double progress;
  final bool revealed;
  final int elapsedMs;

  @override
  Widget build(BuildContext context) {
    final v = challenge.visual;
    if (v == null) return const SizedBox.shrink();
    return switch (v['type']) {
      'flag' => _flag(v),
      'place' => _place(v),
      'shape' => ShapeView(code: v['code'] as String? ?? ''),
      'clues' => _clues(v),
      'letters' => _letters(v['text'] as String? ?? ''),
      _ => const SizedBox.shrink(),
    };
  }

  Widget _flag(Map<String, Object?> v) {
    final code = (v['code'] as String? ?? '').toLowerCase();
    // Si parte con poche tessere e ci si ferma all'80%: chi aspetta vede di più ma prende meno bonus.
    return Center(
      child: TileReveal(
        aspectRatio: 4 / 3,
        seed: _stableHash(code),
        progress: revealed ? 1 : 0.08 + 0.72 * progress,
        child: SvgPicture.asset('assets/flags/$code.svg', fit: BoxFit.cover),
      ),
    );
  }

  Widget _place(Map<String, Object?> v) {
    final flag = v['flag'] as String?;
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (flag != null)
            ClipRRect(
              borderRadius: BorderRadius.circular(8),
              child: SvgPicture.asset('assets/flags/${flag.toLowerCase()}.svg', width: 96, height: 72, fit: BoxFit.cover),
            ),
          const SizedBox(height: 12),
          BigTitle(v['text'] as String? ?? '', size: 40, color: Q.yellow),
        ],
      ),
    );
  }

  Widget _clues(Map<String, Object?> v) {
    final clues = [for (final c in (v['clues'] as List? ?? const [])) c.toString()];
    final clueMs = v['clueMs'] as int? ?? 7000;
    final shown = revealed ? clues.length : (elapsedMs ~/ clueMs + 1).clamp(1, clues.length);
    return ListView(
      children: [
        for (var i = 0; i < shown; i++)
          TweenAnimationBuilder<double>(
            key: ValueKey(i),
            tween: Tween(begin: 0, end: 1),
            duration: const Duration(milliseconds: 400),
            builder: (context, t, child) =>
                Opacity(opacity: t, child: Transform.translate(offset: Offset(0, 16 * (1 - t)), child: child)),
            child: Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: GlassCard(
                padding: const EdgeInsets.all(12),
                color: i == shown - 1 && !revealed ? Q.cardStrong : Q.card,
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Container(
                      width: 28,
                      height: 28,
                      decoration: const BoxDecoration(color: Q.yellow, shape: BoxShape.circle),
                      alignment: Alignment.center,
                      child: Text('${i + 1}', style: const TextStyle(fontWeight: FontWeight.w700, color: Color(0xFF240046))),
                    ),
                    const SizedBox(width: 10),
                    Expanded(child: Text(clues[i], style: const TextStyle(fontSize: 17))),
                  ],
                ),
              ),
            ),
          ),
        if (!revealed && shown < clues.length)
          Text(
            tr.nextClue('${((clueMs - elapsedMs % clueMs) / 1000).ceil()}', '${1000 - 180 * (shown - 1)}'),
            textAlign: TextAlign.center,
            style: const TextStyle(color: Q.textDim),
          ),
      ],
    );
  }

  Widget _letters(String word) => Center(
        child: Wrap(
          alignment: WrapAlignment.center,
          spacing: 6,
          runSpacing: 6,
          children: [
            for (final ch in word.split(''))
              Container(
                width: 40,
                height: 46,
                decoration: BoxDecoration(color: const Color(0xFFFFE8B0), borderRadius: BorderRadius.circular(8)),
                alignment: Alignment.center,
                child: Text(ch, style: const TextStyle(fontSize: 26, fontWeight: FontWeight.w700, color: Color(0xFF3B2A06))),
              ),
          ],
        ),
      );
}

/// Hash uguale su tutti i telefoni (String.hashCode non lo garantisce).
int _stableHash(String s) => s.codeUnits.fold(17, (h, c) => (h * 31 + c) & 0x3fffffff);
