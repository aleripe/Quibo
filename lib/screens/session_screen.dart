import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:qr_flutter/qr_flutter.dart';

import '../game/flags.dart';
import '../game/game_session.dart';
import '../game/modes.dart';
import '../net/host_session.dart';
import 'tile_reveal.dart';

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
    // Ridisegna il conto alla rovescia.
    _ticker = Timer.periodic(const Duration(milliseconds: 200), (_) {
      if (s.phase == Phase.question) setState(() {});
    });
  }

  @override
  void dispose() {
    _ticker?.cancel();
    s.close();
    s.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: s,
      builder: (context, _) {
        final title = switch (s.phase) {
          Phase.lobby => s.isHost ? 'La tua partita' : 'In attesa',
          Phase.question || Phase.reveal => 'Domanda ${(s.questionIndex ?? 0) + 1} di ${s.totalQuestions}',
          Phase.finished => 'Classifica finale',
          Phase.disconnected => 'Disconnesso',
        };
        return Scaffold(
          appBar: AppBar(title: Text(title)),
          body: SafeArea(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: switch (s.phase) {
                Phase.lobby => _LobbyView(s),
                Phase.question => _QuestionView(s),
                Phase.reveal => _QuestionView(s),
                Phase.finished => _FinishedView(s),
                Phase.disconnected => const _DisconnectedView(),
              },
            ),
          ),
        );
      },
    );
  }
}

class _LobbyView extends StatefulWidget {
  const _LobbyView(this.s);

  final GameSession s;

  @override
  State<_LobbyView> createState() => _LobbyViewState();
}

class _LobbyViewState extends State<_LobbyView> {
  int _addr = 0;

  @override
  Widget build(BuildContext context) {
    final s = widget.s;
    final host = s is HostSession ? s : null;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (host != null) ..._hostHeader(host),
        if (host == null)
          const Padding(
            padding: EdgeInsets.symmetric(vertical: 24),
            child: Text("Sei dentro! Aspetta che l'host faccia partire il gioco.", textAlign: TextAlign.center),
          ),
        if (host != null)
          SegmentedButton<GameMode>(
            segments: [
              for (final m in GameMode.values) ButtonSegment(value: m, label: Text(m.label)),
            ],
            selected: {s.mode},
            onSelectionChanged: (sel) => host.setMode(sel.first),
          ),
        if (host == null) Text('Modalità: ${s.mode.label}', textAlign: TextAlign.center),
        Padding(
          padding: const EdgeInsets.only(top: 4, bottom: 12),
          child: Text(s.mode.description, textAlign: TextAlign.center, style: Theme.of(context).textTheme.bodySmall),
        ),
        Text('Giocatori (${s.players.length})', style: Theme.of(context).textTheme.titleMedium),
        Expanded(
          child: ListView(
            children: [
              for (final p in s.players)
                ListTile(
                  leading: CircleAvatar(child: Text(p.name.characters.first.toUpperCase())),
                  title: Text(p.name),
                  trailing: p.id == 'host' ? const Text('host') : (p.id == s.myId ? const Text('tu') : null),
                ),
            ],
          ),
        ),
        if (host != null)
          FilledButton(
            onPressed: host.startGame,
            child: Text(s.players.length < 2 ? 'Inizia da solo (test)' : 'Inizia'),
          ),
      ],
    );
  }

  List<Widget> _hostHeader(HostSession host) {
    if (host.addresses.isEmpty) {
      return [
        const Text(
          "Nessuna rete trovata. Attiva l'hotspot (o collegati a un Wi-Fi) e poi aggiorna.",
          textAlign: TextAlign.center,
        ),
        TextButton(onPressed: host.refreshAddresses, child: const Text('Aggiorna')),
        const SizedBox(height: 16),
      ];
    }
    final ip = host.addresses[_addr.clamp(0, host.addresses.length - 1)];
    final url = 'ws://$ip:${HostSession.port}';
    return [
      Center(
        child: Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(16)),
          child: QrImageView(data: url, size: 200),
        ),
      ),
      const SizedBox(height: 8),
      Text(ip, textAlign: TextAlign.center, style: Theme.of(context).textTheme.titleLarge),
      if (host.addresses.length > 1)
        Wrap(
          alignment: WrapAlignment.center,
          spacing: 8,
          children: [
            for (var i = 0; i < host.addresses.length; i++)
              ChoiceChip(
                label: Text(host.addresses[i]),
                selected: i == _addr,
                onSelected: (_) => setState(() => _addr = i),
              ),
          ],
        ),
      TextButton(onPressed: host.refreshAddresses, child: const Text('Aggiorna indirizzi')),
      const SizedBox(height: 8),
    ];
  }
}

class _QuestionView extends StatelessWidget {
  const _QuestionView(this.s);

  final GameSession s;

  @override
  Widget build(BuildContext context) {
    final q = s.question;
    if (q == null) return Center(child: Text(s.error ?? 'Domanda non disponibile'));

    final reveal = s.phase == Phase.reveal;
    final totalMs = s.questionDuration.inMilliseconds;
    final progress = totalMs == 0 ? 0.0 : s.remaining.inMilliseconds / totalMs;
    final scheme = Theme.of(context).colorScheme;
    final connected = s.players.where((p) => p.connected).length;

    Color? colorFor(int i) {
      if (reveal) {
        if (i == s.correctAnswer) return Colors.green;
        if (i == s.myAnswer) return Colors.red;
        return null;
      }
      return i == s.myAnswer ? scheme.primary : null;
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        LinearProgressIndicator(value: reveal ? 0 : progress, minHeight: 8),
        const SizedBox(height: 8),
        Text(
          reveal ? _revealMessage() : 'Hanno risposto ${s.answered.length} su $connected',
          textAlign: TextAlign.center,
        ),
        const Spacer(),
        if (flagById(q.flagId ?? '') case final flag?) ...[
          // Flexible: sui telefoni piccoli la bandiera si rimpicciolisce invece di sforare.
          Flexible(
            flex: 8,
            child: Center(
              child: TileReveal(
                seed: s.seed,
                // Si parte con poche tessere e ci si ferma all'80%: chi aspetta troppo
                // vede di più ma prende meno bonus.
                progress: reveal ? 1 : 0.08 + 0.72 * (1 - progress),
                child: CustomPaint(painter: FlagPainter(flag)),
              ),
            ),
          ),
          const SizedBox(height: 16),
          Text(q.text, textAlign: TextAlign.center, style: Theme.of(context).textTheme.titleMedium),
        ] else
          Text(q.text, textAlign: TextAlign.center, style: Theme.of(context).textTheme.headlineSmall),
        const Spacer(),
        for (var i = 0; i < q.options.length; i++)
          Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: SizedBox(
              height: 56,
              child: FilledButton.tonal(
                style: FilledButton.styleFrom(
                  backgroundColor: colorFor(i),
                  foregroundColor: colorFor(i) == null ? null : Colors.white,
                  disabledBackgroundColor: colorFor(i),
                  disabledForegroundColor: colorFor(i) == null ? null : Colors.white,
                ),
                onPressed: reveal || s.myAnswer != null ? null : () => s.answer(i),
                child: Text(q.options[i], style: const TextStyle(fontSize: 18)),
              ),
            ),
          ),
        if (reveal) _MiniScores(s),
      ],
    );
  }

  String _revealMessage() {
    if (s.myAnswer == null) return 'Tempo scaduto!';
    return s.myAnswer == s.correctAnswer ? 'Giusto! 🎉' : 'Sbagliato…';
  }
}

class _MiniScores extends StatelessWidget {
  const _MiniScores(this.s);

  final GameSession s;

  @override
  Widget build(BuildContext context) {
    final top = s.ranking.take(3).toList();
    return Wrap(
      alignment: WrapAlignment.center,
      spacing: 16,
      children: [for (final p in top) Text('${p.name}: ${p.score}')],
    );
  }
}

class _FinishedView extends StatelessWidget {
  const _FinishedView(this.s);

  final GameSession s;

  @override
  Widget build(BuildContext context) {
    final ranking = s.ranking;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Expanded(
          child: ListView(
            children: [
              for (var i = 0; i < ranking.length; i++)
                ListTile(
                  leading: Text(
                    i < 3 ? ['🥇', '🥈', '🥉'][i] : '${i + 1}.',
                    style: const TextStyle(fontSize: 24),
                  ),
                  title: Text(ranking[i].name + (ranking[i].id == s.myId ? ' (tu)' : '')),
                  trailing: Text('${ranking[i].score}', style: Theme.of(context).textTheme.titleLarge),
                ),
            ],
          ),
        ),
        FilledButton(onPressed: () => Navigator.of(context).pop(), child: const Text('Esci')),
      ],
    );
  }
}

class _DisconnectedView extends StatelessWidget {
  const _DisconnectedView();

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisAlignment: MainAxisAlignment.center,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const Text("Connessione con l'host persa.", textAlign: TextAlign.center),
        const SizedBox(height: 16),
        FilledButton(onPressed: () => Navigator.of(context).pop(), child: const Text('Torna indietro')),
      ],
    );
  }
}
