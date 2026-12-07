import 'dart:math';

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../game/game_session.dart';
import 'theme.dart';

/// Bottone "a cuscinetto": ha uno spessore sotto e si abbassa quando lo premi.
class ChunkyButton extends StatefulWidget {
  const ChunkyButton({
    super.key,
    required this.child,
    required this.onTap,
    this.color = Q.yellow,
    this.foreground = const Color(0xFF240046),
    this.height = 60,
    this.radius = 20,
    this.depth = 6,
  });

  final Widget child;
  final VoidCallback? onTap;
  final Color color;
  final Color foreground;
  final double? height;
  final double radius;
  final double depth;

  @override
  State<ChunkyButton> createState() => _ChunkyButtonState();
}

class _ChunkyButtonState extends State<ChunkyButton> {
  bool _down = false;

  @override
  Widget build(BuildContext context) {
    final enabled = widget.onTap != null;
    final offset = _down ? widget.depth : 0.0;
    return Opacity(
      opacity: enabled ? 1 : 0.45,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTapDown: enabled ? (_) => setState(() => _down = true) : null,
        onTapCancel: () => setState(() => _down = false),
        onTapUp: enabled
            ? (_) {
                setState(() => _down = false);
                HapticFeedback.lightImpact();
                widget.onTap!();
              }
            : null,
        child: Padding(
          padding: EdgeInsets.only(bottom: widget.depth - offset, top: offset),
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 60),
            height: widget.height,
            decoration: BoxDecoration(
              color: widget.color,
              borderRadius: BorderRadius.circular(widget.radius),
              boxShadow: [
                BoxShadow(color: Q.darker(widget.color), offset: Offset(0, widget.depth - offset), blurRadius: 0),
              ],
            ),
            alignment: Alignment.center,
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: DefaultTextStyle.merge(
              style: TextStyle(
                fontFamily: 'Fredoka',
                fontSize: 20,
                fontWeight: FontWeight.w700,
                color: widget.foreground,
              ),
              child: IconTheme.merge(data: IconThemeData(color: widget.foreground), child: widget.child),
            ),
          ),
        ),
      ),
    );
  }
}

/// Riquadro semitrasparente arrotondato.
class GlassCard extends StatelessWidget {
  const GlassCard({super.key, required this.child, this.padding = const EdgeInsets.all(16), this.color = Q.card});

  final Widget child;
  final EdgeInsetsGeometry padding;
  final Color color;

  @override
  Widget build(BuildContext context) => Container(
        padding: padding,
        decoration: BoxDecoration(
          color: color,
          borderRadius: BorderRadius.circular(24),
          border: Border.all(color: const Color(0x22FFFFFF)),
        ),
        child: child,
      );
}

/// Anello del conto alla rovescia con i secondi al centro.
class CountdownRing extends StatelessWidget {
  const CountdownRing({super.key, required this.fraction, required this.seconds, this.size = 56});

  final double fraction;
  final int seconds;
  final double size;

  @override
  Widget build(BuildContext context) {
    final color = fraction > 0.5 ? Q.green : (fraction > 0.2 ? Q.yellow : Q.red);
    return SizedBox(
      width: size,
      height: size,
      child: CustomPaint(
        painter: _RingPainter(fraction, color),
        child: Center(
          child: Text('$seconds', style: TextStyle(fontSize: size * 0.38, fontWeight: FontWeight.w700, color: Colors.white)),
        ),
      ),
    );
  }
}

class _RingPainter extends CustomPainter {
  _RingPainter(this.fraction, this.color);

  final double fraction;
  final Color color;

  @override
  void paint(Canvas canvas, Size s) {
    final rect = Offset.zero & s;
    final stroke = s.width * 0.12;
    final bg = Paint()
      ..color = const Color(0x33FFFFFF)
      ..style = PaintingStyle.stroke
      ..strokeWidth = stroke;
    final fg = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..strokeWidth = stroke;
    final r = rect.deflate(stroke / 2);
    canvas.drawArc(r, 0, 2 * pi, false, bg);
    canvas.drawArc(r, -pi / 2, 2 * pi * fraction, false, fg);
  }

  @override
  bool shouldRepaint(_RingPainter old) => old.fraction != fraction || old.color != color;
}

/// Avatar del giocatore: emoji su cerchio colorato.
class AvatarBubble extends StatelessWidget {
  const AvatarBubble({super.key, required this.player, this.size = 44, this.dimmed = false, this.ring = false});

  final Player player;
  final double size;
  final bool dimmed;
  final bool ring;

  @override
  Widget build(BuildContext context) => Opacity(
        opacity: dimmed ? 0.4 : 1,
        child: Container(
          width: size,
          height: size,
          decoration: BoxDecoration(
            color: Q.playerColor(player.id),
            shape: BoxShape.circle,
            border: Border.all(color: ring ? Colors.white : const Color(0x55000000), width: ring ? 3 : 2),
          ),
          alignment: Alignment.center,
          child: Text(player.avatar, style: TextStyle(fontSize: size * 0.55)),
        ),
      );
}

/// Pillola "+850" che compare con un piccolo rimbalzo.
class PointsPop extends StatelessWidget {
  const PointsPop({super.key, required this.points});

  final int points;

  @override
  Widget build(BuildContext context) {
    final good = points > 0;
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0.4, end: 1),
      duration: const Duration(milliseconds: 500),
      curve: Curves.elasticOut,
      builder: (context, v, child) => Transform.scale(scale: v, child: child),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 8),
        decoration: BoxDecoration(
          color: good ? Q.green : const Color(0x55FFFFFF),
          borderRadius: BorderRadius.circular(40),
        ),
        child: Text(
          good ? '+$points' : '+0',
          style: const TextStyle(fontSize: 26, fontWeight: FontWeight.w700, color: Colors.white),
        ),
      ),
    );
  }
}

/// Coriandoli che cadono, per la classifica finale.
class Confetti extends StatefulWidget {
  const Confetti({super.key});

  @override
  State<Confetti> createState() => _ConfettiState();
}

class _ConfettiState extends State<Confetti> with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(vsync: this, duration: const Duration(seconds: 4))..repeat();
  final _pieces = List.generate(70, (i) {
    final r = Random(i * 31 + 7);
    return (r.nextDouble(), r.nextDouble(), 0.5 + r.nextDouble(), Q.answerColor(r.nextInt(6)), r.nextDouble() * pi);
  });

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => IgnorePointer(
        child: AnimatedBuilder(
          animation: _c,
          builder: (context, _) => CustomPaint(size: Size.infinite, painter: _ConfettiPainter(_c.value, _pieces)),
        ),
      );
}

class _ConfettiPainter extends CustomPainter {
  _ConfettiPainter(this.t, this.pieces);

  final double t;
  final List<(double, double, double, Color, double)> pieces;

  @override
  void paint(Canvas canvas, Size s) {
    final p = Paint();
    for (final (x, phase, speed, color, rot) in pieces) {
      final y = ((t * speed + phase) % 1.0) * (s.height + 40) - 20;
      final dx = sin((t * 2 * pi * speed) + phase * 6) * 18;
      canvas.save();
      canvas.translate(x * s.width + dx, y);
      canvas.rotate(rot + t * 8 * speed);
      p.color = color;
      canvas.drawRect(const Rect.fromLTWH(-5, -3, 10, 6), p);
      canvas.restore();
    }
  }

  @override
  bool shouldRepaint(_ConfettiPainter old) => old.t != t;
}

/// Titolo grande con un'ombra colorata, per gli annunci.
class BigTitle extends StatelessWidget {
  const BigTitle(this.text, {super.key, this.size = 44, this.color = Colors.white, this.shadow = Q.pink});

  final String text;
  final double size;
  final Color color;
  final Color shadow;

  @override
  Widget build(BuildContext context) => Text(
        text,
        textAlign: TextAlign.center,
        style: TextStyle(
          fontFamily: 'Fredoka',
          fontSize: size,
          fontWeight: FontWeight.w700,
          color: color,
          height: 1.05,
          shadows: [Shadow(color: shadow, offset: const Offset(0, 4))],
        ),
      );
}
