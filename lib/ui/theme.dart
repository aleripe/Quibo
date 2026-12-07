import 'dart:math';

import 'package:material_ui/material_ui.dart';

/// Palette e stile "da gioco": sfondo viola profondo, colori saturi, font arrotondato.
abstract final class Q {
  static const bgTop = Color(0xFF1A0536);
  static const bgBottom = Color(0xFF3C096C);
  static const card = Color(0x26FFFFFF);
  static const cardStrong = Color(0x40FFFFFF);
  static const yellow = Color(0xFFFFD60A);
  static const pink = Color(0xFFFF4D8D);
  static const cyan = Color(0xFF00E5FF);
  static const green = Color(0xFF06D6A0);
  static const red = Color(0xFFFF4D6D);
  static const textDim = Color(0xB3FFFFFF);

  /// Colori e forme delle risposte: si riconoscono anche senza leggere.
  static const answerColors = [
    Color(0xFFFF4D6D),
    Color(0xFF4CC9F0),
    Color(0xFFFFC300),
    Color(0xFF06D6A0),
    Color(0xFFB388FF),
    Color(0xFFFF9F1C),
  ];
  static const answerIcons = [
    Icons.star_rounded,
    Icons.circle,
    Icons.change_history_rounded,
    Icons.square_rounded,
    Icons.favorite_rounded,
    Icons.hexagon,
  ];

  static Color answerColor(int i) => answerColors[i % answerColors.length];
  static IconData answerIcon(int i) => answerIcons[i % answerIcons.length];

  /// Colore stabile per un giocatore, ricavato dal suo id.
  static Color playerColor(String id) {
    const palette = [
      Color(0xFFFF4D8D), Color(0xFF4CC9F0), Color(0xFFFFC300), Color(0xFF06D6A0),
      Color(0xFFB388FF), Color(0xFFFF9F1C), Color(0xFF00E5FF), Color(0xFFFF5252),
    ];
    return palette[id.hashCode.abs() % palette.length];
  }

  static Color darker(Color c, [double amount = 0.25]) {
    final h = HSLColor.fromColor(c);
    return h.withLightness(max(0, h.lightness - amount)).toColor();
  }
}

ThemeData buildTheme() {
  final scheme = ColorScheme.fromSeed(
    seedColor: const Color(0xFF7B2CBF),
    brightness: Brightness.dark,
    primary: Q.yellow,
    onPrimary: const Color(0xFF240046),
    secondary: Q.pink,
  );
  final base = ThemeData(useMaterial3: true, colorScheme: scheme, fontFamily: 'Fredoka');
  TextStyle? bold(TextStyle? s) => s?.copyWith(fontWeight: FontWeight.w700, color: Colors.white);
  return base.copyWith(
    scaffoldBackgroundColor: Colors.transparent,
    textTheme: base.textTheme.copyWith(
      displayLarge: bold(base.textTheme.displayLarge),
      displayMedium: bold(base.textTheme.displayMedium),
      displaySmall: bold(base.textTheme.displaySmall),
      headlineLarge: bold(base.textTheme.headlineLarge),
      headlineMedium: bold(base.textTheme.headlineMedium),
      headlineSmall: bold(base.textTheme.headlineSmall),
      titleLarge: bold(base.textTheme.titleLarge),
      titleMedium: base.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w600, color: Colors.white),
      bodyLarge: base.textTheme.bodyLarge?.copyWith(color: Colors.white),
      bodyMedium: base.textTheme.bodyMedium?.copyWith(color: Colors.white),
    ),
    appBarTheme: const AppBarTheme(
      backgroundColor: Colors.transparent,
      foregroundColor: Colors.white,
      elevation: 0,
      centerTitle: true,
      titleTextStyle: TextStyle(fontFamily: 'Fredoka', fontSize: 22, fontWeight: FontWeight.w700, color: Colors.white),
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: Q.card,
      border: OutlineInputBorder(borderRadius: BorderRadius.circular(18), borderSide: BorderSide.none),
      labelStyle: const TextStyle(color: Q.textDim),
      hintStyle: const TextStyle(color: Color(0x66FFFFFF)),
      counterStyle: const TextStyle(color: Q.textDim),
    ),
    snackBarTheme: const SnackBarThemeData(behavior: SnackBarBehavior.floating),
    bottomSheetTheme: const BottomSheetThemeData(backgroundColor: Color(0xFF240046)),
  );
}

/// Sfondo animato: sfumatura viola con bolle di colore che fluttuano piano.
class GameBackground extends StatefulWidget {
  const GameBackground({super.key, required this.child, this.tint});

  final Widget child;

  /// Colore della modalità in corso: tinge le bolle.
  final Color? tint;

  @override
  State<GameBackground> createState() => _GameBackgroundState();
}

class _GameBackgroundState extends State<GameBackground> with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(vsync: this, duration: const Duration(seconds: 24))..repeat();

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final tint = widget.tint ?? Q.pink;
    return DecoratedBox(
      decoration: const BoxDecoration(
        gradient: LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: [Q.bgTop, Q.bgBottom]),
      ),
      child: Stack(
        fit: StackFit.expand,
        children: [
          RepaintBoundary(
            child: AnimatedBuilder(
              animation: _c,
              builder: (context, _) => CustomPaint(painter: _BlobPainter(_c.value, tint)),
            ),
          ),
          widget.child,
        ],
      ),
    );
  }
}

class _BlobPainter extends CustomPainter {
  _BlobPainter(this.t, this.tint);

  final double t;
  final Color tint;

  @override
  void paint(Canvas canvas, Size s) {
    final blobs = [
      (tint, 0.2, 0.15, 0.55),
      (Q.cyan, 0.85, 0.35, 0.45),
      (Q.yellow, 0.3, 0.85, 0.4),
    ];
    for (var i = 0; i < blobs.length; i++) {
      final (color, bx, by, r) = blobs[i];
      final a = 2 * pi * (t + i / 3);
      final center = Offset(s.width * (bx + 0.08 * cos(a)), s.height * (by + 0.05 * sin(a * 1.3)));
      final radius = s.shortestSide * r;
      final paint = Paint()
        ..shader = RadialGradient(colors: [color.withValues(alpha: 0.28), color.withValues(alpha: 0)])
            .createShader(Rect.fromCircle(center: center, radius: radius));
      canvas.drawCircle(center, radius, paint);
    }
  }

  @override
  bool shouldRepaint(_BlobPainter old) => old.t != t || old.tint != tint;
}
