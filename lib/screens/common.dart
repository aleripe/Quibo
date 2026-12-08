import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../game/game_session.dart';
import '../ui/theme.dart';
import '../ui/widgets.dart';
import '../l10n/l10n.dart';

/// Numero con i punti delle migliaia, all'italiana.
String fmtNum(num v) {
  if (v != v.roundToDouble()) return v.toString().replaceAll('.', ',');
  final s = v.round().abs().toString();
  final b = StringBuffer(v < 0 ? '-' : '');
  for (var i = 0; i < s.length; i++) {
    if (i > 0 && (s.length - i) % 3 == 0) b.write('.');
    b.write(s[i]);
  }
  return b.toString();
}

/// Riga di classifica di una sfida: posizione, avatar, nome, valore, punti.
Widget resultRow(GameSession s, String id, int pos, String value, int points, {bool? ok}) {
  final p = s.playerById(id);
  if (p == null) return const SizedBox.shrink();
  return Padding(
    padding: const EdgeInsets.only(bottom: 6),
    child: GlassCard(
      color: id == s.myId ? Q.cardStrong : Q.card,
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      child: Row(
        children: [
          SizedBox(width: 28, child: Text('$pos', style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 18))),
          AvatarBubble(player: p, size: 34),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(p.name, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 15, color: Q.textDim)),
                Text(value,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontWeight: FontWeight.w700,
                      fontSize: 17,
                      color: ok == null ? Colors.white : (ok ? Q.green : Q.red),
                    )),
              ],
            ),
          ),
          const SizedBox(width: 8),
          Text('+$points', style: TextStyle(fontWeight: FontWeight.w700, fontSize: 17, color: points > 0 ? Q.green : Q.textDim)),
        ],
      ),
    ),
  );
}

/// Esegue [onDeadline] poco prima della fine della fase, se il giocatore non ha ancora risposto:
/// serve a non perdere quanto scritto o risolto finora.
mixin AutoSubmit<T extends StatefulWidget> on State<T> {
  Timer? _auto;

  GameSession get session;
  void onDeadline();

  void armAutoSubmit() {
    _auto?.cancel();
    final left = session.stageTimeMs - session.elapsedMs - 600;
    _auto = Timer(Duration(milliseconds: left < 0 ? 0 : left), () {
      if (mounted && session.myAnswer == null && session.phase == Phase.question) onDeadline();
    });
  }

  @override
  void dispose() {
    _auto?.cancel();
    super.dispose();
  }
}

/// Messaggio di attesa dopo aver risposto.
class WaitingOthers extends StatelessWidget {
  const WaitingOthers({super.key, this.title, this.value});

  final String? title;
  final String? value;

  @override
  Widget build(BuildContext context) => Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text('✅', style: TextStyle(fontSize: 48)),
            Text(title ?? tr.answerSent, style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w700)),
            if (value != null) ...[
              const SizedBox(height: 8),
              BigTitle(value!, size: 34, color: Q.yellow),
            ],
            const SizedBox(height: 8),
            Text(tr.waitingOthers, style: const TextStyle(color: Q.textDim)),
          ],
        ),
      );
}
