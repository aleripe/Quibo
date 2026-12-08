import 'dart:convert';
import 'dart:math';
import 'dart:typed_data';

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../../game/game_session.dart';
import '../../game/live/conquest.dart';
import '../../l10n/l10n.dart';
import '../../ui/theme.dart';
import 'live_common.dart';

/// Mappa a regioni (assets/geo/map_regions.json): anelli in lon/lat per ogni regione.
class RegionMap {
  RegionMap(this.west, this.south, this.east, this.north, this.regions, this.centers);

  final double west, south, east, north;
  final Map<String, List<Float32List>> regions;
  final Map<String, Offset> centers;

  double get aspect => (east - west) * cos((north + south) / 2 * pi / 180) / (north - south);

  Offset project(double lon, double lat, Size s) => Offset((lon - west) / (east - west) * s.width, (north - lat) / (north - south) * s.height);

  static Future<RegionMap>? _cache;
  static Future<RegionMap> load() => _cache ??= () async {
        final raw = jsonDecode(await rootBundle.loadString('assets/geo/map_regions.json')) as Map<String, dynamic>;
        final b = (raw['bbox'] as List).cast<num>();
        return RegionMap(
          b[0].toDouble(),
          b[1].toDouble(),
          b[2].toDouble(),
          b[3].toDouble(),
          (raw['regions'] as Map).map((k, v) => MapEntry(k as String, [
                for (final r in v as List) Float32List.fromList([for (final x in r as List) (x as num) / 100]),
              ])),
          (raw['centers'] as Map).map((k, v) => MapEntry(k as String, Offset(((v as List)[0] as num).toDouble(), (v[1] as num).toDouble()))),
        );
      }();

  /// Regione nel punto (lon, lat): dentro un poligono, altrimenti il centro più vicino entro 8°.
  String? regionAt(double lon, double lat) {
    for (final e in regions.entries) {
      for (final r in e.value) {
        if (_inside(r, lon, lat)) return e.key;
      }
    }
    String? best;
    var bestD = 8.0;
    centers.forEach((id, c) {
      final d = sqrt(pow(c.dx - lon, 2) + pow(c.dy - lat, 2));
      if (d < bestD) {
        bestD = d;
        best = id;
      }
    });
    return best;
  }

  static bool _inside(Float32List r, double x, double y) {
    var inside = false;
    for (var i = 0, j = r.length - 2; i < r.length; j = i, i += 2) {
      final xi = r[i], yi = r[i + 1], xj = r[j], yj = r[j + 1];
      if ((yi > y) != (yj > y) && x < (xj - xi) * (y - yi) / (yj - yi) + xi) inside = !inside;
    }
    return inside;
  }
}

String regionName(String id) => switch (id) {
      'na_can' => tr.reg_na_can,
      'na_usa' => tr.reg_na_usa,
      'na_mex' => tr.reg_na_mex,
      'sa_north' => tr.reg_sa_north,
      'sa_bra' => tr.reg_sa_bra,
      'sa_south' => tr.reg_sa_south,
      'eu_brit' => tr.reg_eu_brit,
      'eu_iber' => tr.reg_eu_iber,
      'eu_west' => tr.reg_eu_west,
      'eu_central' => tr.reg_eu_central,
      'eu_nord' => tr.reg_eu_nord,
      'eu_south' => tr.reg_eu_south,
      'eu_east' => tr.reg_eu_east,
      'ru' => tr.reg_ru,
      'af_north' => tr.reg_af_north,
      'af_west' => tr.reg_af_west,
      'af_central' => tr.reg_af_central,
      'af_east' => tr.reg_af_east,
      'af_south' => tr.reg_af_south,
      'me' => tr.reg_me,
      'as_central' => tr.reg_as_central,
      'as_south' => tr.reg_as_south,
      'as_china' => tr.reg_as_china,
      'as_east' => tr.reg_as_east,
      'as_se' => tr.reg_as_se,
      'oc_ind' => tr.reg_oc_ind,
      'oc_aus' => tr.reg_oc_aus,
      _ => id,
    };

class ConquestView extends StatelessWidget {
  const ConquestView(this.s, {super.key});

  final GameSession s;

  @override
  Widget build(BuildContext context) {
    final st = s.st;
    final me = s.myId ?? '';
    final owner = mapOf(st['owner']);
    final claimers = strsOf(st['claimers']);
    final changes = [for (final c in listOf(st['changes'])) mapOf(c)];
    final myClaim = s.mine['claim'] as String?;
    final counts = <String, int>{};
    for (final o in owner.values) {
      counts[o as String] = (counts[o] ?? 0) + 1;
    }
    final strip = LivePlayers(s: s, label: (id) => '🏳️ ${counts[id] ?? 0}', ring: (id) => claimers.contains(id) && s.step == 'claim');
    final sub = tr.conquestQuestion('${st['qn']}', '${st['max']}');

    bool canClaim(String r) {
      final o = owner[r] as String?;
      if (o == null) return true;
      if (o == me) return false;
      final theirs = claimers.indexOf(o);
      return theirs < 0 || theirs > claimers.indexOf(me);
    }

    final claiming = s.step == 'claim' && claimers.contains(me) && myClaim == null;
    final highlight = <String>{
      if (claiming) ...ConquestGame.regions.where(canClaim),
      for (final c in changes) c['r'] as String,
      ?myClaim,
    };
    final map = _MapBox(
      owner: {for (final e in owner.entries) e.key: e.value as String},
      highlight: highlight,
      onTap: claiming
          ? (r) {
              if (canClaim(r)) s.act({'claim': r});
            }
          : null,
    );

    if (s.step == 'end') {
      final continents = mapOf(st['continents']);
      return LiveFrame(
        s: s,
        title: tr.conquestEnd,
        child: Column(
          children: [
            Expanded(flex: 2, child: map),
            const SizedBox(height: 8),
            Expanded(
              flex: 3,
              child: LiveResults(
                s: s,
                detail: (id) => tr.conquestRegions('${counts[id] ?? 0}', '${listOf(continents[id]).length}'),
              ),
            ),
          ],
        ),
      );
    }

    if (s.step == 'q' || s.step == 'qr') {
      return LiveFrame(
        s: s,
        title: s.step == 'qr' ? tr.conquestNobody : sub,
        subtitle: s.step == 'q' ? tr.conquestAnswerFast : null,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Expanded(child: LiveQuestionView(s: s, q: mapOf(st['q']), canAnswer: s.step == 'q')),
            const SizedBox(height: 10),
            strip,
          ],
        ),
      );
    }

    final title = switch (s.step) {
      'claim' when claiming => tr.conquestClaim,
      'claim' when myClaim != null => tr.conquestClaimed(regionName(myClaim)),
      'claim' => tr.conquestClaiming(claimers.map(s.nameOf).join(', ')),
      _ => changes.isEmpty ? tr.conquestNoChange : '',
    };
    return LiveFrame(
      s: s,
      title: title,
      subtitle: sub,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Expanded(child: map),
          if (s.step == 'claimed')
            for (final c in changes)
              Text(
                c['from'] == null
                    ? tr.conquestTook(s.nameOf(c['by'] as String?), regionName(c['r'] as String))
                    : tr.conquestStole(s.nameOf(c['by'] as String?), regionName(c['r'] as String), s.nameOf(c['from'] as String?)),
                textAlign: TextAlign.center,
                style: const TextStyle(fontWeight: FontWeight.w600),
              ),
          const SizedBox(height: 10),
          strip,
        ],
      ),
    );
  }
}

class _MapBox extends StatelessWidget {
  const _MapBox({required this.owner, required this.highlight, this.onTap});

  final Map<String, String> owner;
  final Set<String> highlight;
  final void Function(String region)? onTap;

  @override
  Widget build(BuildContext context) => FutureBuilder<RegionMap>(
        future: RegionMap.load(),
        builder: (context, snap) {
          final map = snap.data;
          if (map == null) return const Center(child: CircularProgressIndicator(color: Q.yellow));
          return ClipRRect(
            borderRadius: BorderRadius.circular(16),
            child: InteractiveViewer(
              maxScale: 6,
              child: Center(
                child: AspectRatio(
                  aspectRatio: map.aspect,
                  child: LayoutBuilder(
                    builder: (context, box) => GestureDetector(
                      onTapUp: onTap == null
                          ? null
                          : (d) {
                              final sz = box.biggest;
                              final lon = map.west + d.localPosition.dx / sz.width * (map.east - map.west);
                              final lat = map.north - d.localPosition.dy / sz.height * (map.north - map.south);
                              final r = map.regionAt(lon, lat);
                              if (r != null) {
                                HapticFeedback.selectionClick();
                                onTap!(r);
                              }
                            },
                      child: CustomPaint(size: box.biggest, painter: _RegionPainter(map, owner, highlight)),
                    ),
                  ),
                ),
              ),
            ),
          );
        },
      );
}

class _RegionPainter extends CustomPainter {
  _RegionPainter(this.map, this.owner, this.highlight);

  final RegionMap map;
  final Map<String, String> owner;
  final Set<String> highlight;

  @override
  void paint(Canvas canvas, Size s) {
    canvas.drawRect(Offset.zero & s, Paint()..color = const Color(0xFF1B4F8A));
    final border = Paint()
      ..color = const Color(0xFF3E2723)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 0.8;
    final glow = Paint()
      ..color = Q.yellow
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.2;
    map.regions.forEach((id, rings) {
      final o = owner[id];
      final fill = Paint()..color = o == null ? const Color(0xFFF3E9D2) : Q.playerColor(o);
      for (final r in rings) {
        final path = Path();
        for (var i = 0; i < r.length; i += 2) {
          final p = map.project(r[i], r[i + 1], s);
          if (i == 0) {
            path.moveTo(p.dx, p.dy);
          } else {
            path.lineTo(p.dx, p.dy);
          }
        }
        path.close();
        canvas.drawPath(path, fill);
        canvas.drawPath(path, highlight.contains(id) ? glow : border);
      }
    });
  }

  @override
  bool shouldRepaint(_RegionPainter old) => true;
}
