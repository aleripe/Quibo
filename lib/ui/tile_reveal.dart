import 'dart:math';

import 'package:material_ui/material_ui.dart';

/// Copre [child] con una griglia di tessere che spariscono in ordine casuale.
/// Il [seed] arriva dall'host, quindi tutti i telefoni scoprono le stesse tessere.
class TileReveal extends StatelessWidget {
  const TileReveal({
    super.key,
    required this.child,
    required this.progress,
    required this.seed,
    this.cols = 6,
    this.rows = 4,
    this.aspectRatio = 3 / 2,
  });

  final Widget child;

  /// Da 0 (tutto coperto) a 1 (tutto scoperto).
  final double progress;
  final int seed;
  final int cols;
  final int rows;
  final double aspectRatio;

  @override
  Widget build(BuildContext context) {
    const cover = Color(0xFF5A189A);
    const line = Color(0xFF7B2CBF);
    return AspectRatio(
      aspectRatio: aspectRatio,
      child: ClipRRect(
        borderRadius: BorderRadius.circular(12),
        child: Stack(
          fit: StackFit.expand,
          children: [
            child,
            CustomPaint(painter: _CoverPainter(cols, rows, seed, progress.clamp(0.0, 1.0), cover, line)),
          ],
        ),
      ),
    );
  }
}

class _CoverPainter extends CustomPainter {
  _CoverPainter(this.cols, this.rows, this.seed, this.progress, this.cover, this.line);

  final int cols;
  final int rows;
  final int seed;
  final double progress;
  final Color cover;
  final Color line;

  @override
  void paint(Canvas canvas, Size size) {
    final n = cols * rows;
    final order = List.generate(n, (i) => i)..shuffle(Random(seed));
    final visible = (progress * n).floor();
    final tw = size.width / cols;
    final th = size.height / rows;
    final fill = Paint()..color = cover;
    final stroke = Paint()
      ..color = line
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1;
    for (final i in order.skip(visible)) {
      final r = Rect.fromLTWH((i % cols) * tw, (i ~/ cols) * th, tw + 0.5, th + 0.5);
      canvas.drawRect(r, fill);
      canvas.drawRect(r.deflate(0.5), stroke);
    }
  }

  @override
  bool shouldRepaint(_CoverPainter old) => old.progress != progress || old.seed != seed;
}
