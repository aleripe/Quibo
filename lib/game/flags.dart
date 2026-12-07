import 'package:flutter/widgets.dart';

import 'questions.dart';

/// Bandiere disegnate in codice: nessun asset, nessun problema di licenze.
enum FlagKind { vertical, horizontal, nordic, disc, swissCross }

class FlagSpec {
  const FlagSpec(this.id, this.country, this.kind, this.colors, {this.weights, this.discX = 0.5});

  final String id;
  final String country;
  final FlagKind kind;

  /// vertical/horizontal: le strisce in ordine. nordic: [sfondo, croce, croce interna?].
  /// disc: [sfondo, disco]. swissCross: [sfondo, croce].
  final List<Color> colors;
  final List<int>? weights;
  final double discX;
}

const _w = Color(0xFFFFFFFF);
const _k = Color(0xFF000000);
const _red = Color(0xFFD52B1E);
const _green = Color(0xFF009246);
const _blue = Color(0xFF0039A6);
const _yellow = Color(0xFFFCD116);
const _gold = Color(0xFFFFCE00);
const _orange = Color(0xFFFF883E);
const _sky = Color(0xFF00A1DE);

const flags = <FlagSpec>[
  // Strisce verticali, da sinistra a destra
  FlagSpec('it', 'Italia', FlagKind.vertical, [_green, _w, Color(0xFFCE2B37)]),
  FlagSpec('fr', 'Francia', FlagKind.vertical, [Color(0xFF0055A4), _w, Color(0xFFEF4135)]),
  FlagSpec('ie', 'Irlanda', FlagKind.vertical, [Color(0xFF169B62), _w, _orange]),
  FlagSpec('be', 'Belgio', FlagKind.vertical, [_k, Color(0xFFFDDA24), Color(0xFFEF3340)]),
  FlagSpec('ro', 'Romania', FlagKind.vertical, [Color(0xFF002B7F), _yellow, Color(0xFFCE1126)]),
  FlagSpec('ml', 'Mali', FlagKind.vertical, [Color(0xFF14B53A), _yellow, Color(0xFFCE1126)]),
  FlagSpec('gn', 'Guinea', FlagKind.vertical, [Color(0xFFCE1126), _yellow, Color(0xFF009460)]),
  FlagSpec('ng', 'Nigeria', FlagKind.vertical, [Color(0xFF008751), _w, Color(0xFF008751)]),
  FlagSpec('pe', 'Perù', FlagKind.vertical, [Color(0xFFD91023), _w, Color(0xFFD91023)]),

  // Strisce orizzontali, dall'alto in basso
  FlagSpec('de', 'Germania', FlagKind.horizontal, [_k, Color(0xFFDD0000), _gold]),
  FlagSpec('nl', 'Paesi Bassi', FlagKind.horizontal, [Color(0xFFAE1C28), _w, Color(0xFF21468B)]),
  FlagSpec('ru', 'Russia', FlagKind.horizontal, [_w, Color(0xFF0039A6), _red]),
  FlagSpec('at', 'Austria', FlagKind.horizontal, [Color(0xFFED2939), _w, Color(0xFFED2939)]),
  FlagSpec('hu', 'Ungheria', FlagKind.horizontal, [Color(0xFFCD2A3E), _w, Color(0xFF436F4D)]),
  FlagSpec('bg', 'Bulgaria', FlagKind.horizontal, [_w, Color(0xFF00966E), Color(0xFFD62612)]),
  FlagSpec('lt', 'Lituania', FlagKind.horizontal, [Color(0xFFFDB913), Color(0xFF006A44), Color(0xFFC1272D)]),
  FlagSpec('ee', 'Estonia', FlagKind.horizontal, [Color(0xFF0072CE), _k, _w]),
  FlagSpec('lu', 'Lussemburgo', FlagKind.horizontal, [Color(0xFFEF3340), _w, _sky]),
  FlagSpec('ua', 'Ucraina', FlagKind.horizontal, [Color(0xFF0057B7), Color(0xFFFFD700)]),
  FlagSpec('pl', 'Polonia', FlagKind.horizontal, [_w, Color(0xFFDC143C)]),
  FlagSpec('id', 'Indonesia', FlagKind.horizontal, [Color(0xFFCE1126), _w]),
  FlagSpec('co', 'Colombia', FlagKind.horizontal, [_yellow, Color(0xFF003893), Color(0xFFCE1126)], weights: [2, 1, 1]),
  FlagSpec('lv', 'Lettonia', FlagKind.horizontal, [Color(0xFF9E3039), _w, Color(0xFF9E3039)], weights: [2, 1, 2]),
  FlagSpec('sl', 'Sierra Leone', FlagKind.horizontal, [Color(0xFF1EB53A), _w, Color(0xFF0072C6)]),
  FlagSpec('ga', 'Gabon', FlagKind.horizontal, [Color(0xFF009E60), _yellow, Color(0xFF3A75C4)]),
  FlagSpec('ye', 'Yemen', FlagKind.horizontal, [Color(0xFFCE1126), _w, _k]),
  FlagSpec('am', 'Armenia', FlagKind.horizontal, [Color(0xFFD90012), Color(0xFF0033A0), Color(0xFFF2A800)]),

  // Croce nordica
  FlagSpec('dk', 'Danimarca', FlagKind.nordic, [Color(0xFFC8102E), _w]),
  FlagSpec('se', 'Svezia', FlagKind.nordic, [Color(0xFF006AA7), Color(0xFFFECC00)]),
  FlagSpec('fi', 'Finlandia', FlagKind.nordic, [_w, Color(0xFF002F6C)]),
  FlagSpec('no', 'Norvegia', FlagKind.nordic, [Color(0xFFBA0C2F), _w, Color(0xFF00205B)]),
  FlagSpec('is', 'Islanda', FlagKind.nordic, [Color(0xFF02529C), _w, Color(0xFFDC1E35)]),

  // Disco
  FlagSpec('jp', 'Giappone', FlagKind.disc, [_w, Color(0xFFBC002D)]),
  FlagSpec('bd', 'Bangladesh', FlagKind.disc, [Color(0xFF006A4E), Color(0xFFF42A41)], discX: 0.45),
  FlagSpec('pw', 'Palau', FlagKind.disc, [Color(0xFF4AADD6), Color(0xFFFFDE00)], discX: 0.45),

  // Croce svizzera
  FlagSpec('ch', 'Svizzera', FlagKind.swissCross, [Color(0xFFDA291C), _w]),
];

FlagSpec? flagById(String id) {
  for (final f in flags) {
    if (f.id == id) return f;
  }
  return null;
}

/// Una domanda per bandiera. Le alternative sono deterministiche (niente Random),
/// così ogni telefono costruisce esattamente le stesse domande.
final List<Question> flagQuestions = [
  for (var i = 0; i < flags.length; i++) _flagQuestion(i),
];

Question _flagQuestion(int i) {
  final f = flags[i];
  List<FlagSpec> rotate(List<FlagSpec> l) =>
      l.isEmpty ? l : [...l.skip(i % l.length), ...l.take(i % l.length)];
  // Prima le bandiere simili (stesso tipo), così è meno banale.
  final pool = [
    ...rotate([for (final o in flags) if (o.kind == f.kind && o.id != f.id) o]),
    ...rotate([for (final o in flags) if (o.kind != f.kind) o]),
  ];
  final options = [for (final o in pool.take(3)) o.country];
  final correct = i % 4;
  options.insert(correct, f.country);
  return Question(
    id: 'flag_${f.id}',
    text: 'Di quale paese è questa bandiera?',
    options: options,
    correct: correct,
    flagId: f.id,
  );
}

class FlagPainter extends CustomPainter {
  const FlagPainter(this.flag);

  final FlagSpec flag;

  @override
  void paint(Canvas canvas, Size s) {
    final p = Paint()..isAntiAlias = true;
    final c = flag.colors;

    void background() {
      p.color = c[0];
      canvas.drawRect(Offset.zero & s, p);
    }

    switch (flag.kind) {
      case FlagKind.vertical || FlagKind.horizontal:
        final horizontal = flag.kind == FlagKind.horizontal;
        final w = flag.weights ?? List.filled(c.length, 1);
        final total = w.fold<int>(0, (a, b) => a + b);
        final len = horizontal ? s.height : s.width;
        var pos = 0.0;
        for (var i = 0; i < c.length; i++) {
          final size = len * w[i] / total;
          p.color = c[i];
          // +0.5 evita le sottili linee di giunzione tra strisce.
          canvas.drawRect(
            horizontal ? Rect.fromLTWH(0, pos, s.width, size + 0.5) : Rect.fromLTWH(pos, 0, size + 0.5, s.height),
            p,
          );
          pos += size;
        }
      case FlagKind.nordic:
        background();
        final cx = s.width * 0.36;
        final cy = s.height / 2;
        void cross(double t, Color color) {
          p.color = color;
          canvas.drawRect(Rect.fromLTWH(0, cy - t / 2, s.width, t), p);
          canvas.drawRect(Rect.fromLTWH(cx - t / 2, 0, t, s.height), p);
        }
        cross(s.height * 0.22, c[1]);
        if (c.length > 2) cross(s.height * 0.11, c[2]);
      case FlagKind.disc:
        background();
        p.color = c[1];
        canvas.drawCircle(Offset(s.width * flag.discX, s.height / 2), s.height * 0.3, p);
      case FlagKind.swissCross:
        background();
        final arm = s.height * 0.6;
        final t = s.height * 0.19;
        final center = s.center(Offset.zero);
        p.color = c[1];
        canvas.drawRect(Rect.fromCenter(center: center, width: arm, height: t), p);
        canvas.drawRect(Rect.fromCenter(center: center, width: t, height: arm), p);
    }
  }

  @override
  bool shouldRepaint(FlagPainter old) => old.flag != flag;
}
