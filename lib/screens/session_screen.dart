import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../game/game_session.dart';
import '../net/host_session.dart';
import '../ui/theme.dart';
import '../ui/widgets.dart';
import 'challenge_view.dart';
import 'live/live_view.dart';
import 'lobby_view.dart';
import 'standings_views.dart';
import '../l10n/l10n.dart';

/// Schermata unica della partita: mostra la vista giusta in base alla fase.
/// È proprietaria della sessione e la chiude quando si esce.
class SessionScreen extends StatefulWidget {
  const SessionScreen({super.key, required this.session});

  final GameSession session;

  @override
  State<SessionScreen> createState() => _SessionScreenState();
}

class _SessionScreenState extends State<SessionScreen> {
  Timer? _ticker;

  GameSession get s => widget.session;

  @override
  void initState() {
    super.initState();
    // Ridisegna timer, tessere che si scoprono e fasi "guarda e ricorda".
    _ticker = Timer.periodic(const Duration(milliseconds: 100), (_) {
      if ((s.phase == Phase.question || s.phase == Phase.live) && mounted) setState(() {});
    });
  }

  @override
  void dispose() {
    _ticker?.cancel();
    s.close();
    s.dispose();
    super.dispose();
  }

  bool get _canLeaveFreely => switch (s.phase) {
        Phase.lobby || Phase.finished || Phase.disconnected => true,
        _ => false,
      };

  Future<void> _confirmLeave() async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(tr.leaveTitle),
        content: Text(s.isHost ? tr.leaveHost : tr.leaveClient),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: Text(tr.stay)),
          TextButton(onPressed: () => Navigator.pop(context, true), child: Text(tr.exit)),
        ],
      ),
    );
    if (ok == true && mounted) Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: s,
      builder: (context, _) {
        final mode = s.currentRound?.mode;
        final inGame = s.phase == Phase.question || s.phase == Phase.reveal || s.phase == Phase.review || s.phase == Phase.roundIntro || s.phase == Phase.live;
        return PopScope(
          canPop: _canLeaveFreely,
          onPopInvokedWithResult: (didPop, _) {
            if (!didPop) _confirmLeave();
          },
          child: GameBackground(
            tint: inGame ? mode?.color : null,
            child: Scaffold(
              body: SafeArea(
                child: Column(
                  children: [
                    _TopBar(s: s, onClose: () => Navigator.of(context).maybePop()),
                    Expanded(
                      child: AnimatedSwitcher(
                        duration: const Duration(milliseconds: 350),
                        transitionBuilder: (child, anim) => FadeTransition(
                          opacity: anim,
                          child: ScaleTransition(scale: Tween(begin: 0.96, end: 1.0).animate(anim), child: child),
                        ),
                        child: KeyedSubtree(key: ValueKey(_viewKey), child: _view()),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        );
      },
    );
  }

  /// La vista cambia (con animazione) a ogni nuova fase o nuova sfida, non alla rivelazione.
  String get _viewKey => switch (s.phase) {
        Phase.question || Phase.reveal || Phase.review => 'c${s.seq}',
        Phase.roundIntro => 'r${s.roundIndex}',
        Phase.live => 'live${s.seq}',
        _ => s.phase.name,
      };

  Widget _view() => switch (s.phase) {
        Phase.lobby => LobbyView(s),
        Phase.roundIntro => RoundIntroView(s),
        Phase.question || Phase.reveal || Phase.review => ChallengeView(s),
        Phase.live => LiveView(s),
        Phase.leaderboard => LeaderboardView(s),
        Phase.finished => PodiumView(s, onExit: () => Navigator.of(context).pop()),
        Phase.disconnected => DisconnectedView(onExit: () => Navigator.of(context).pop()),
      };
}

class _TopBar extends StatelessWidget {
  const _TopBar({required this.s, required this.onClose});

  final GameSession s;
  final VoidCallback onClose;

  @override
  Widget build(BuildContext context) {
    final round = s.currentRound;
    final me = s.me;
    final title = switch (s.phase) {
      Phase.lobby => s is HostSession ? tr.titleHostLobby : tr.titleLobby,
      Phase.leaderboard => tr.titleLeaderboard,
      Phase.finished => tr.titleFinished,
      Phase.disconnected => tr.titleDisconnected,
      _ => round == null ? '' : '${round.mode.emoji} ${round.mode.title}',
    };
    final subtitle = switch (s.phase) {
      Phase.question || Phase.reveal || Phase.review when round != null =>
        tr.roundProgress('${s.roundIndex + 1}', '${s.rounds.length}', '${s.indexInRound + 1}', '${round.count}'),
      _ => null,
    };
    return Padding(
      padding: const EdgeInsets.fromLTRB(4, 4, 12, 4),
      child: Row(
        children: [
          IconButton(onPressed: onClose, icon: const Icon(Icons.close_rounded, color: Colors.white)),
          Expanded(
            child: Column(
              children: [
                Text(title, style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w700), overflow: TextOverflow.ellipsis),
                if (subtitle != null) Text(subtitle, style: const TextStyle(fontSize: 12, color: Q.textDim)),
              ],
            ),
          ),
          if (me != null && s.phase != Phase.lobby)
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
              decoration: BoxDecoration(color: Q.card, borderRadius: BorderRadius.circular(30)),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(me.avatar, style: const TextStyle(fontSize: 18)),
                  const SizedBox(width: 6),
                  Text('${me.score}', style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 16, color: Q.yellow)),
                ],
              ),
            )
          else
            const SizedBox(width: 48),
        ],
      ),
    );
  }
}

/// Annuncio del round: modalità, regole in breve, quante sfide.
class RoundIntroView extends StatelessWidget {
  const RoundIntroView(this.s, {super.key});

  final GameSession s;

  @override
  Widget build(BuildContext context) {
    final round = s.currentRound;
    if (round == null) return const SizedBox();
    final m = round.mode;
    return Padding(
      padding: const EdgeInsets.all(24),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Text(tr.roundOf('${s.roundIndex + 1}', '${s.rounds.length}'),
              style: const TextStyle(letterSpacing: 3, fontWeight: FontWeight.w700, color: Q.textDim)),
          const SizedBox(height: 20),
          TweenAnimationBuilder<double>(
            tween: Tween(begin: 0, end: 1),
            duration: const Duration(milliseconds: 900),
            curve: Curves.elasticOut,
            builder: (context, v, child) => Transform.rotate(angle: (1 - v) * 0.4, child: Transform.scale(scale: v, child: child)),
            child: Container(
              width: 150,
              height: 150,
              decoration: BoxDecoration(
                color: m.color,
                borderRadius: BorderRadius.circular(40),
                boxShadow: [BoxShadow(color: Q.darker(m.color), offset: const Offset(0, 10))],
              ),
              alignment: Alignment.center,
              child: Text(m.emoji, style: const TextStyle(fontSize: 80)),
            ),
          ),
          const SizedBox(height: 28),
          BigTitle(m.title, size: 42, shadow: Q.darker(m.color, 0.1)),
          const SizedBox(height: 12),
          Text(m.desc, textAlign: TextAlign.center, style: const TextStyle(fontSize: 18, color: Q.textDim)),
          const SizedBox(height: 20),
          Text(roundLength(round), style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w700, color: Q.yellow)),
        ],
      ),
    );
  }
}
