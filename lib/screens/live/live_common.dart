import 'dart:ui' show ImageFilter;

import 'package:material_ui/material_ui.dart';

import '../../game/challenge.dart';
import '../../game/game_session.dart';
import '../../l10n/l10n.dart';
import '../../ui/theme.dart';
import '../../ui/widgets.dart';
import '../challenge_view.dart' show ChoiceAnswers;
import '../common.dart';
import '../visuals.dart';

// Lettura dello stato: sull'host arriva con i tipi originali, sui client da JSON.
Map<String, dynamic> mapOf(Object? v) => v is Map ? Map<String, dynamic>.from(v) : <String, dynamic>{};
List<dynamic> listOf(Object? v) => v is List ? v : const [];
List<String> strsOf(Object? v) => [for (final x in listOf(v)) x.toString()];
int intOf(Object? v, [int d = 0]) => v is num ? v.toInt() : d;
int? intOrNull(Object? v) => v is num ? v.toInt() : null;

extension LiveRead on GameSession {
  Map<String, dynamic> get st => liveState;
  Map<String, dynamic> get mine => livePrivate;
  String get step => liveState['step'] as String? ?? '';
  String nameOf(String? id) => id == null ? '?' : (playerById(id)?.name ?? '?');
}

/// Cornice comune: titolo, sottotitolo, conto alla rovescia, contenuto e pulsanti in basso.
class LiveFrame extends StatelessWidget {
  const LiveFrame({super.key, required this.s, required this.title, this.subtitle, required this.child, this.bottom});

  final GameSession s;
  final String title;
  final String? subtitle;
  final Widget child;
  final Widget? bottom;

  @override
  Widget build(BuildContext context) {
    final b = bottom;
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 4, 16, 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: Column(
                  children: [
                    Text(title, textAlign: TextAlign.center, style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w700)),
                    if (subtitle != null) Text(subtitle!, textAlign: TextAlign.center, style: const TextStyle(color: Q.textDim)),
                  ],
                ),
              ),
              if (s.liveDeadline != null) ...[
                const SizedBox(width: 8),
                CountdownRing(fraction: s.liveFraction, seconds: (s.liveMsLeft / 1000).ceil(), size: 48),
              ],
            ],
          ),
          const SizedBox(height: 12),
          Expanded(child: child),
          if (b != null) ...[const SizedBox(height: 12), b],
        ],
      ),
    );
  }
}

/// I giocatori in fila, con un'etichetta sotto ciascuno.
class LivePlayers extends StatelessWidget {
  const LivePlayers({super.key, required this.s, this.label, this.dimmed, this.ring, this.size = 40, this.onTap});

  final GameSession s;
  final String? Function(String id)? label;
  final bool Function(String id)? dimmed;
  final bool Function(String id)? ring;
  final double size;
  final void Function(String id)? onTap;

  @override
  Widget build(BuildContext context) => Wrap(
        alignment: WrapAlignment.center,
        spacing: 10,
        runSpacing: 8,
        children: [
          for (final p in s.players)
            GestureDetector(
              onTap: onTap == null ? null : () => onTap!(p.id),
              child: SizedBox(
                width: size + 26,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    AvatarBubble(player: p, size: size, dimmed: dimmed?.call(p.id) ?? !p.connected, ring: ring?.call(p.id) ?? false),
                    const SizedBox(height: 2),
                    Text(
                      label?.call(p.id) ?? p.name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      textAlign: TextAlign.center,
                      style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600),
                    ),
                  ],
                ),
              ),
            ),
        ],
      );
}

/// Una domanda a scelta multipla dentro un gioco lungo.
/// [order] permette di mostrare le risposte in un altro ordine (sabotaggio "mescola").
class LiveQuestionView extends StatelessWidget {
  const LiveQuestionView({
    super.key,
    required this.s,
    required this.q,
    required this.canAnswer,
    this.fog = false,
    this.tiny = false,
    this.order,
  });

  final GameSession s;
  final Map<String, dynamic> q;
  final bool canAnswer;
  final bool fog;
  final bool tiny;
  final List<int>? order;

  @override
  Widget build(BuildContext context) {
    final c = Challenge.fromPublicJson(q['c']);
    if (c == null) return const SizedBox.shrink();
    final myA = intOrNull(s.mine['myA']);
    final ans = intOrNull(q['ans']);
    final note = q['note'] as String?;
    final ord = order ?? List.generate(c.options.length, (i) => i);
    Widget content = Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(c.prompt, textAlign: TextAlign.center, style: TextStyle(fontSize: tiny ? 11 : 20, fontWeight: FontWeight.w700)),
        const SizedBox(height: 8),
        if (c.visual != null)
          Expanded(child: ChallengeVisual(challenge: c, hidden: false, progress: 1, revealed: true, elapsedMs: 0))
        else
          const Spacer(),
        const SizedBox(height: 10),
        MediaQuery(
          data: MediaQuery.of(context).copyWith(textScaler: TextScaler.linear(tiny ? 0.5 : 1)),
          child: ChoiceAnswers(
            options: [for (final i in ord) c.options[i]],
            selected: myA == null ? null : ord.indexOf(myA),
            correct: ans == null ? null : ord.indexOf(ans),
            neutral: false,
            onPick: (i) {
              if (canAnswer && myA == null && ans == null) s.act({'a': ord[i]});
            },
          ),
        ),
        if (ans != null && note != null) ...[
          const SizedBox(height: 8),
          Text(note, textAlign: TextAlign.center, style: const TextStyle(color: Q.textDim)),
        ],
      ],
    );
    if (fog) {
      content = ImageFiltered(imageFilter: ImageFilter.blur(sigmaX: 9, sigmaY: 9), child: content);
    }
    return content;
  }
}

/// Classifica finale di un gioco lungo: punti guadagnati e un dettaglio per ciascuno.
class LiveResults extends StatelessWidget {
  const LiveResults({super.key, required this.s, required this.detail, this.header});

  final GameSession s;
  final String Function(String id) detail;
  final Widget? header;

  @override
  Widget build(BuildContext context) {
    final points = mapOf(s.st['points']);
    final ids = [for (final p in s.players) p.id]..sort((a, b) => intOf(points[b]).compareTo(intOf(points[a])));
    final h = header;
    return ListView(
      children: [
        if (h != null) ...[h, const SizedBox(height: 12)],
        for (final (i, id) in ids.indexed) resultRow(s, id, i + 1, detail(id), intOf(points[id])),
      ],
    );
  }
}

/// Un pulsante con testo e emoji, per le scelte dei giochi.
class LiveButton extends StatelessWidget {
  const LiveButton({super.key, required this.label, required this.onTap, this.color = Q.yellow, this.foreground = const Color(0xFF240046)});

  final String label;
  final VoidCallback? onTap;
  final Color color;
  final Color foreground;

  @override
  Widget build(BuildContext context) => ChunkyButton(
        onTap: onTap,
        color: color,
        foreground: foreground,
        child: Text(label, textAlign: TextAlign.center, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700)),
      );
}

/// Riquadro con un'informazione importante (gruzzolo, offerta, monete…).
class LiveBanner extends StatelessWidget {
  const LiveBanner({super.key, required this.text, this.sub, this.color = Q.card});

  final String text;
  final String? sub;
  final Color color;

  @override
  Widget build(BuildContext context) => GlassCard(
        color: color,
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
        child: Column(
          children: [
            Text(text, textAlign: TextAlign.center, style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w700)),
            if (sub != null) Text(sub!, textAlign: TextAlign.center, style: const TextStyle(color: Q.textDim)),
          ],
        ),
      );
}

String coins(num v) => '🪙 ${fmtNum(v)}';

/// Testo per "in attesa degli altri" con quanti mancano.
String waitingText(int missing) => missing <= 0 ? tr.waitingOthers : tr.liveMissing('$missing');
