import 'package:material_ui/material_ui.dart';

import '../game/game_session.dart';
import '../net/host_session.dart';
import '../ui/theme.dart';
import '../ui/widgets.dart';

/// Classifica tra un round e l'altro, con i punti fatti nel round.
class LeaderboardView extends StatelessWidget {
  const LeaderboardView(this.s, {super.key});

  final GameSession s;

  @override
  Widget build(BuildContext context) {
    final ranking = s.ranking;
    return Padding(
      padding: const EdgeInsets.all(16),
      child: Column(
        children: [
          Text('DOPO ${s.roundIndex} ROUND SU ${s.rounds.length}',
              style: const TextStyle(letterSpacing: 2, fontWeight: FontWeight.w700, color: Q.textDim)),
          const SizedBox(height: 12),
          Expanded(
            child: ListView(
              children: [
                for (final (i, p) in ranking.indexed)
                  TweenAnimationBuilder<double>(
                    tween: Tween(begin: 0, end: 1),
                    duration: Duration(milliseconds: 400 + 120 * i),
                    curve: Curves.easeOutBack,
                    builder: (context, v, child) => Opacity(
                      opacity: v.clamp(0.0, 1.0),
                      child: Transform.translate(offset: Offset(0, 40 * (1 - v)), child: child),
                    ),
                    child: _StandingRow(s: s, p: p, pos: i + 1, gain: s.roundGain(p)),
                  ),
              ],
            ),
          ),
          if (s.roundIndex < s.rounds.length)
            Text('Prossimo: ${s.rounds[s.roundIndex].mode.emoji} ${s.rounds[s.roundIndex].mode.label}',
                style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700, color: Q.yellow)),
        ],
      ),
    );
  }
}

class _StandingRow extends StatelessWidget {
  const _StandingRow({required this.s, required this.p, required this.pos, this.gain});

  final GameSession s;
  final Player p;
  final int pos;
  final int? gain;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(bottom: 8),
        child: GlassCard(
          color: p.id == s.myId ? Q.cardStrong : Q.card,
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
          child: Row(
            children: [
              SizedBox(
                width: 34,
                child: Text(pos <= 3 ? ['🥇', '🥈', '🥉'][pos - 1] : '$pos',
                    style: TextStyle(fontSize: pos <= 3 ? 24 : 18, fontWeight: FontWeight.w700)),
              ),
              AvatarBubble(player: p, size: 40, dimmed: !p.connected),
              const SizedBox(width: 12),
              Expanded(child: Text(p.name, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w600))),
              if (gain != null && gain! > 0)
                Padding(
                  padding: const EdgeInsets.only(right: 10),
                  child: Text('+$gain', style: const TextStyle(color: Q.green, fontWeight: FontWeight.w700)),
                ),
              Text('${p.score}', style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w700, color: Q.yellow)),
            ],
          ),
        ),
      );
}

/// Podio finale con coriandoli.
class PodiumView extends StatelessWidget {
  const PodiumView(this.s, {super.key, required this.onExit});

  final GameSession s;
  final VoidCallback onExit;

  @override
  Widget build(BuildContext context) {
    final ranking = s.ranking;
    final host = s is HostSession ? s as HostSession : null;
    // Ordine visivo del podio: 2° a sinistra, 1° al centro, 3° a destra.
    final podium = <(Player, int, double)>[
      if (ranking.length > 1) (ranking[1], 2, 110),
      if (ranking.isNotEmpty) (ranking[0], 1, 150),
      if (ranking.length > 2) (ranking[2], 3, 80),
    ];
    return Stack(
      children: [
        const Positioned.fill(child: Confetti()),
        Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            children: [
              if (ranking.isNotEmpty) BigTitle('${ranking.first.name} vince!', size: 36, color: Q.yellow),
              const SizedBox(height: 16),
              Row(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  for (final (p, pos, h) in podium)
                    Expanded(
                      child: TweenAnimationBuilder<double>(
                        tween: Tween(begin: 0, end: 1),
                        duration: Duration(milliseconds: 600 + (3 - pos) * 300),
                        curve: Curves.easeOutBack,
                        builder: (context, v, _) => Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Opacity(opacity: v.clamp(0.0, 1.0), child: AvatarBubble(player: p, size: pos == 1 ? 68 : 54, ring: p.id == s.myId)),
                            const SizedBox(height: 4),
                            Text(p.name, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontWeight: FontWeight.w700)),
                            Text('${p.score}', style: const TextStyle(color: Q.yellow, fontWeight: FontWeight.w700)),
                            const SizedBox(height: 6),
                            Container(
                              height: h * v.clamp(0.0, 1.2),
                              margin: const EdgeInsets.symmetric(horizontal: 6),
                              decoration: BoxDecoration(
                                color: [Q.yellow, const Color(0xFFCFD8DC), const Color(0xFFFFAB76)][pos - 1],
                                borderRadius: const BorderRadius.vertical(top: Radius.circular(16)),
                              ),
                              alignment: Alignment.topCenter,
                              padding: const EdgeInsets.only(top: 8),
                              child: Text('$pos', style: const TextStyle(fontSize: 30, fontWeight: FontWeight.w700, color: Color(0xFF240046))),
                            ),
                          ],
                        ),
                      ),
                    ),
                ],
              ),
              const SizedBox(height: 16),
              Expanded(
                child: ListView(
                  children: [
                    for (final (i, p) in ranking.indexed.skip(3)) _StandingRow(s: s, p: p, pos: i + 1),
                  ],
                ),
              ),
              if (host != null) ...[
                ChunkyButton(onTap: host.backToLobby, child: const Text('Nuova partita')),
                const SizedBox(height: 12),
              ],
              ChunkyButton(
                color: Q.cardStrong,
                foreground: Colors.white,
                depth: 4,
                height: 54,
                onTap: onExit,
                child: const Text('Esci'),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class DisconnectedView extends StatelessWidget {
  const DisconnectedView({super.key, required this.onExit});

  final VoidCallback onExit;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const Text('🔌', textAlign: TextAlign.center, style: TextStyle(fontSize: 72)),
            const BigTitle('Connessione persa', size: 32),
            const SizedBox(height: 8),
            const Text("L'host si è disconnesso o è uscito dalla rete.", textAlign: TextAlign.center, style: TextStyle(color: Q.textDim)),
            const SizedBox(height: 24),
            ChunkyButton(onTap: onExit, child: const Text('Torna alla home')),
          ],
        ),
      );
}
