import 'dart:convert';
import 'dart:math';
import 'dart:typed_data';

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../../game/challenge.dart';
import '../../game/game_session.dart';
import '../../ui/theme.dart';
import '../../ui/widgets.dart';
import '../common.dart';

/// Mappa caricata dagli asset (Natural Earth): riquadro e anelli lon/lat.
class GeoMap {
  GeoMap(this.west, this.south, this.east, this.north, this.rings);

  final double west, south, east, north;

  /// Ogni anello: lon0, lat0, lon1, lat1, ...
  final List<Float32List> rings;

  /// Correzione orizzontale: a latitudini alte i gradi di longitudine sono più corti.
  double get kx => cos((north + south) / 2 * pi / 180);
  double get aspect => (east - west) * kx / (north - south);

  Offset project(double lat, double lon, Size s) =>
      Offset((lon - west) / (east - west) * s.width, (north - lat) / (north - south) * s.height);

  (double, double) unproject(Offset p, Size s) =>
      (north - p.dy / s.height * (north - south), west + p.dx / s.width * (east - west));
}

/// Sagoma di un paese: anelli già proiettati in 0..1000.
class Shape {
  Shape(this.w, this.h, this.rings);

  final double w, h;
  final List<Float32List> rings;
}

/// Carica (una volta sola) mappe e sagome.
abstract final class GeoAssets {
  static final Map<String, Future<GeoMap>> _maps = {};
  static Future<Map<String, Shape>>? _shapes;

  static Future<GeoMap> map(String region) => _maps.putIfAbsent(region, () async {
        final raw = jsonDecode(await rootBundle.loadString('assets/geo/map_$region.json')) as Map<String, dynamic>;
        final b = (raw['bbox'] as List).cast<num>();
        return GeoMap(b[0].toDouble(), b[1].toDouble(), b[2].toDouble(), b[3].toDouble(), [
          for (final r in raw['rings'] as List) Float32List.fromList([for (final v in r as List) (v as num) / 100]),
        ]);
      });

  static Future<Map<String, Shape>> shapes() => _shapes ??= () async {
        final raw = jsonDecode(await rootBundle.loadString('assets/geo/shapes.json')) as Map<String, dynamic>;
        return raw.map((code, v) {
          final m = v as Map<String, dynamic>;
          return MapEntry(
            code,
            Shape((m['w'] as num).toDouble(), (m['h'] as num).toDouble(), [
              for (final r in m['r'] as List) Float32List.fromList([for (final x in r as List) (x as num).toDouble()]),
            ]),
          );
        });
      }();
}

class _MapPainter extends CustomPainter {
  _MapPainter(this.map, {this.pins = const [], this.target});

  final GeoMap map;

  /// Puntine: (lat, lon, colore).
  final List<(double, double, Color)> pins;
  final (double, double)? target;

  @override
  void paint(Canvas canvas, Size s) {
    canvas.drawRect(Offset.zero & s, Paint()..color = const Color(0xFF1B4F8A));
    final land = Paint()..color = const Color(0xFFF3E9D2);
    final border = Paint()
      ..color = const Color(0xFF8D7B5A)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 0.6;
    for (final r in map.rings) {
      final path = Path();
      for (var i = 0; i < r.length; i += 2) {
        final p = map.project(r[i + 1], r[i], s);
        if (i == 0) {
          path.moveTo(p.dx, p.dy);
        } else {
          path.lineTo(p.dx, p.dy);
        }
      }
      path.close();
      canvas.drawPath(path, land);
      canvas.drawPath(path, border);
    }
    final t = target;
    if (t != null) {
      final tp = map.project(t.$1, t.$2, s);
      for (final (lat, lon, color) in pins) {
        final p = map.project(lat, lon, s);
        canvas.drawLine(p, tp, Paint()
          ..color = color.withValues(alpha: 0.8)
          ..strokeWidth = 2);
      }
      _star(canvas, tp, 11);
    }
    for (final (lat, lon, color) in pins) {
      final p = map.project(lat, lon, s);
      canvas.drawCircle(p, 8, Paint()..color = Colors.white);
      canvas.drawCircle(p, 6, Paint()..color = color);
    }
  }

  void _star(Canvas canvas, Offset c, double r) {
    final path = Path();
    for (var i = 0; i < 10; i++) {
      final rad = i.isEven ? r : r * 0.45;
      final a = -pi / 2 + i * pi / 5;
      final p = c + Offset(cos(a) * rad, sin(a) * rad);
      if (i == 0) {
          path.moveTo(p.dx, p.dy);
        } else {
          path.lineTo(p.dx, p.dy);
        }
    }
    path.close();
    canvas.drawPath(path, Paint()..color = Q.yellow);
    canvas.drawPath(path, Paint()
      ..color = const Color(0xFF240046)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.5);
  }

  @override
  bool shouldRepaint(_MapPainter old) => old.pins != pins || old.target != target || old.map != map;
}

/// Mappa muta su cui toccare il punto. Due dita per zoomare.
class MapPicker extends StatefulWidget {
  const MapPicker({super.key, required this.s, required this.c});

  final GameSession s;
  final Challenge c;

  @override
  State<MapPicker> createState() => _MapPickerState();
}

class _MapPickerState extends State<MapPicker> with AutoSubmit {
  (double, double)? _pick;

  @override
  GameSession get session => widget.s;

  @override
  void initState() {
    super.initState();
    armAutoSubmit();
  }

  @override
  void onDeadline() {
    final p = _pick;
    if (p != null) widget.s.submit([p.$1, p.$2]);
  }

  @override
  Widget build(BuildContext context) {
    final region = widget.c.visual?['region'] as String? ?? 'world';
    final hint = widget.c.visual?['hint'] as String?;
    final sent = widget.s.myAnswer != null;
    return FutureBuilder<GeoMap>(
      future: GeoAssets.map(region),
      builder: (context, snap) {
        final map = snap.data;
        if (map == null) return const Center(child: CircularProgressIndicator(color: Q.yellow));
        final me = widget.s.me;
        final color = me == null ? Q.pink : Q.playerColor(me.id);
        return Column(
          children: [
            if (hint != null) Text('Si trova in: $hint', style: const TextStyle(color: Q.textDim)),
            const SizedBox(height: 6),
            Expanded(
              child: ClipRRect(
                borderRadius: BorderRadius.circular(18),
                child: InteractiveViewer(
                  maxScale: region == 'world' ? 8 : 4,
                  child: Center(
                    child: AspectRatio(
                      aspectRatio: map.aspect,
                      child: LayoutBuilder(
                        builder: (context, box) => GestureDetector(
                          onTapUp: sent
                              ? null
                              : (d) {
                                  HapticFeedback.selectionClick();
                                  setState(() => _pick = map.unproject(d.localPosition, box.biggest));
                                },
                          child: CustomPaint(
                            size: box.biggest,
                            painter: _MapPainter(map, pins: [if (_pick != null) (_pick!.$1, _pick!.$2, color)]),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
            const SizedBox(height: 10),
            if (sent)
              const Text('Puntina piazzata! Aspettiamo gli altri…', style: TextStyle(color: Q.textDim, fontSize: 16))
            else
              ChunkyButton(
                onTap: _pick == null ? null : () => widget.s.submit([_pick!.$1, _pick!.$2]),
                child: Text(_pick == null ? 'Tocca la mappa' : 'Conferma'),
              ),
          ],
        );
      },
    );
  }
}

/// Rivelazione: stella sul punto giusto e puntine di tutti, con i km di distanza.
class MapReveal extends StatelessWidget {
  const MapReveal({super.key, required this.s, required this.c});

  final GameSession s;
  final Challenge c;

  @override
  Widget build(BuildContext context) {
    final rv = s.reveal!;
    final region = c.visual?['region'] as String? ?? 'world';
    final t = (rv.answer as List).cast<num>();
    final km = (rv.extra?['km'] as Map?)?.cast<String, int>() ?? const {};
    final pins = <(double, double, Color)>[
      for (final e in rv.answers.entries)
        if (e.value is List)
          (((e.value as List)[0] as num).toDouble(), ((e.value as List)[1] as num).toDouble(), Q.playerColor(e.key)),
    ];
    final ranking = km.entries.toList()..sort((a, b) => a.value.compareTo(b.value));
    return Column(
      children: [
        if (rv.note != null) Text(rv.note!, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700, color: Q.yellow)),
        const SizedBox(height: 6),
        Expanded(
          flex: 3,
          child: FutureBuilder<GeoMap>(
            future: GeoAssets.map(region),
            builder: (context, snap) {
              final map = snap.data;
              if (map == null) return const SizedBox();
              return ClipRRect(
                borderRadius: BorderRadius.circular(18),
                child: InteractiveViewer(
                  maxScale: 6,
                  child: Center(
                    child: AspectRatio(
                      aspectRatio: map.aspect,
                      child: CustomPaint(
                        size: Size.infinite,
                        painter: _MapPainter(map, pins: pins, target: (t[0].toDouble(), t[1].toDouble())),
                      ),
                    ),
                  ),
                ),
              );
            },
          ),
        ),
        const SizedBox(height: 8),
        Expanded(
          flex: 2,
          child: ListView(
            children: [
              for (final (i, e) in ranking.indexed) resultRow(s, e.key, i + 1, '${fmtNum(e.value)} km', rv.points[e.key] ?? 0),
            ],
          ),
        ),
      ],
    );
  }
}

/// Sagoma di un paese, bianca su fondo scuro.
class ShapeView extends StatelessWidget {
  const ShapeView({super.key, required this.code});

  final String code;

  @override
  Widget build(BuildContext context) => FutureBuilder<Map<String, Shape>>(
        future: GeoAssets.shapes(),
        builder: (context, snap) {
          final shape = snap.data?[code];
          if (shape == null) return const Center(child: CircularProgressIndicator(color: Q.yellow));
          return Center(
            child: GlassCard(
              color: const Color(0xFF14002B),
              child: AspectRatio(
                aspectRatio: max(0.4, shape.w / max(1, shape.h)),
                child: CustomPaint(painter: _ShapePainter(shape)),
              ),
            ),
          );
        },
      );
}

class _ShapePainter extends CustomPainter {
  _ShapePainter(this.shape);

  final Shape shape;

  @override
  void paint(Canvas canvas, Size s) {
    final scale = min(s.width / max(1, shape.w), s.height / max(1, shape.h));
    final dx = (s.width - shape.w * scale) / 2, dy = (s.height - shape.h * scale) / 2;
    final paint = Paint()..color = Colors.white;
    for (final r in shape.rings) {
      final path = Path();
      for (var i = 0; i < r.length; i += 2) {
        final x = dx + r[i] * scale, y = dy + r[i + 1] * scale;
        if (i == 0) {
          path.moveTo(x, y);
        } else {
          path.lineTo(x, y);
        }
      }
      path.close();
      canvas.drawPath(path, paint);
    }
  }

  @override
  bool shouldRepaint(_ShapePainter old) => old.shape != shape;
}
