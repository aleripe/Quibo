import 'package:material_ui/material_ui.dart';

import '../game/challenge.dart';
import '../game/flags.dart';
import '../ui/theme.dart';
import '../ui/tile_reveal.dart';
import '../ui/widgets.dart';

/// Disegna la parte grafica di una sfida ([Challenge.visual]).
/// [hidden]: la fase "guarda" è finita e il contenuto va nascosto (memoria, conta).
/// [progress]: quanto tempo è passato, da 0 a 1 (per le tessere delle bandiere).
class ChallengeVisual extends StatelessWidget {
  const ChallengeVisual({super.key, required this.challenge, required this.hidden, required this.progress, required this.revealed});

  final Challenge challenge;
  final bool hidden;
  final double progress;
  final bool revealed;

  @override
  Widget build(BuildContext context) {
    final v = challenge.visual;
    if (v == null) return const SizedBox.shrink();
    return switch (v['type']) {
      'flag' => _flag(v),
      'stroop' => _stroop(v),
      'emoji' => _bigText(v['text'] as String? ?? '', 64),
      'big' => _bigText(v['text'] as String? ?? '', 56),
      'letters' => _letters(v['text'] as String? ?? ''),
      'grid' => hidden && !revealed ? _hiddenCard('Quante ne hai viste?') : _grid(v),
      'sequence' => _sequence(v, hidden && !revealed),
      _ => const SizedBox.shrink(),
    };
  }

  Widget _flag(Map<String, Object?> v) {
    final flag = flagById(v['id'] as String? ?? '');
    if (flag == null) return const SizedBox.shrink();
    // Si parte con poche tessere e ci si ferma all'80%: chi aspetta vede di più ma prende meno bonus.
    return Center(
      child: TileReveal(
        seed: _stableHash(v['id'] as String),
        progress: revealed ? 1 : 0.08 + 0.72 * progress,
        child: CustomPaint(painter: FlagPainter(flag)),
      ),
    );
  }

  Widget _stroop(Map<String, Object?> v) => Center(
        child: GlassCard(
          color: const Color(0xFF14002B),
          padding: const EdgeInsets.symmetric(horizontal: 28, vertical: 24),
          child: FittedBox(
            child: Text(
              v['word'] as String? ?? '',
              style: TextStyle(
                fontSize: 64,
                fontWeight: FontWeight.w700,
                color: Color(v['color'] as int? ?? 0xFFFFFFFF),
                letterSpacing: 2,
              ),
            ),
          ),
        ),
      );

  Widget _bigText(String text, double size) => Center(
        child: FittedBox(
          fit: BoxFit.scaleDown,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 8),
            child: Text(text, style: TextStyle(fontSize: size, fontWeight: FontWeight.w700, color: Colors.white)),
          ),
        ),
      );

  Widget _letters(String word) => Center(
        child: Wrap(
          alignment: WrapAlignment.center,
          spacing: 6,
          runSpacing: 6,
          children: [
            for (final (i, ch) in word.split('').indexed)
              Transform.rotate(
                angle: (i.isEven ? 1 : -1) * 0.06,
                child: Container(
                  width: 40,
                  height: 46,
                  decoration: BoxDecoration(
                    color: const Color(0xFFFFE8B0),
                    borderRadius: BorderRadius.circular(8),
                    boxShadow: const [BoxShadow(color: Color(0xFFB08A3C), offset: Offset(0, 4))],
                  ),
                  alignment: Alignment.center,
                  child: Text(ch, style: const TextStyle(fontSize: 26, fontWeight: FontWeight.w700, color: Color(0xFF3B2A06))),
                ),
              ),
          ],
        ),
      );

  Widget _grid(Map<String, Object?> v) {
    final cells = [for (final c in (v['cells'] as List? ?? const [])) c.toString()];
    final cols = v['cols'] as int? ?? 6;
    return Center(
      child: AspectRatio(
        aspectRatio: cols / (cells.length / cols).ceil(),
        child: GlassCard(
          padding: const EdgeInsets.all(8),
          child: GridView.count(
            crossAxisCount: cols,
            physics: const NeverScrollableScrollPhysics(),
            children: [for (final c in cells) Center(child: FittedBox(child: Text(c, style: const TextStyle(fontSize: 34))))],
          ),
        ),
      ),
    );
  }

  Widget _sequence(Map<String, Object?> v, bool masked) {
    final items = [for (final c in (v['items'] as List? ?? const [])) c.toString()];
    return Center(
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          for (final (i, e) in items.indexed)
            Expanded(
              child: Padding(
                padding: const EdgeInsets.all(3),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    AspectRatio(
                      aspectRatio: 1,
                      child: Container(
                        decoration: BoxDecoration(
                          color: masked ? Q.cardStrong : Colors.white,
                          borderRadius: BorderRadius.circular(14),
                        ),
                        alignment: Alignment.center,
                        child: FittedBox(
                          child: Padding(
                            padding: const EdgeInsets.all(6),
                            child: Text(masked ? '?' : e, style: const TextStyle(fontSize: 40, fontWeight: FontWeight.w700, color: Colors.white)),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text('${i + 1}', style: const TextStyle(color: Q.textDim, fontWeight: FontWeight.w700)),
                  ],
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _hiddenCard(String text) => Center(
        child: GlassCard(
          padding: const EdgeInsets.all(28),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text('🙈', style: TextStyle(fontSize: 56)),
              Text(text, style: const TextStyle(fontSize: 18, color: Q.textDim)),
            ],
          ),
        ),
      );
}

/// Hash uguale su tutti i telefoni (String.hashCode non lo garantisce).
int _stableHash(String s) => s.codeUnits.fold(17, (h, c) => (h * 31 + c) & 0x3fffffff);
