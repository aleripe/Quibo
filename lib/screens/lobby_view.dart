import 'package:material_ui/material_ui.dart';
import 'package:qr_flutter/qr_flutter.dart';

import '../game/game_session.dart';
import '../game/content/pack.dart';
import '../game/modes.dart';
import '../net/host_session.dart';
import '../ui/theme.dart';
import '../ui/widgets.dart';
import '../l10n/l10n.dart';

/// Sala d'attesa: chi è dentro, invito con QR (host) e scaletta della partita.
class LobbyView extends StatefulWidget {
  const LobbyView(this.s, {super.key});

  final GameSession s;

  @override
  State<LobbyView> createState() => _LobbyViewState();
}

class _LobbyViewState extends State<LobbyView> {
  int _addr = 0;

  @override
  Widget build(BuildContext context) {
    final s = widget.s;
    final host = s is HostSession ? s : null;
    final totalChallenges = s.rounds.fold<int>(0, (a, r) => a + (r.mode.isLive ? 0 : r.count));
    final minutes = (s.rounds.fold<int>(0, (a, r) => a + r.count * r.mode.secondsPerUnit) / 60).ceil();

    return Column(
      children: [
        Expanded(
          child: ListView(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
            children: [
              if (host != null) _invite(host) else _waiting(),
              const SizedBox(height: 20),
              _sectionTitle(tr.players, '${s.players.length}'),
              const SizedBox(height: 8),
              Wrap(
                spacing: 12,
                runSpacing: 12,
                children: [
                  for (final p in s.players)
                    SizedBox(
                      width: 72,
                      child: Column(
                        children: [
                          AvatarBubble(player: p, size: 54, ring: p.id == s.myId),
                          const SizedBox(height: 4),
                          Text(p.name, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 13)),
                        ],
                      ),
                    ),
                ],
              ),
              const SizedBox(height: 24),
              _sectionTitle(tr.theGame, tr.gameSummary('${s.rounds.length}', '$totalChallenges', '$minutes')),
              const SizedBox(height: 10),
              if (host != null) ..._composer(host) else ..._readOnlyRounds(s),
            ],
          ),
        ),
        if (host != null)
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 16),
            child: ChunkyButton(
              height: 64,
              onTap: s.rounds.isEmpty ? null : host.startGame,
              child: Text(s.players.length < 2 ? tr.startSolo : tr.startGame),
            ),
          ),
      ],
    );
  }

  Widget _sectionTitle(String title, String trailing) => Row(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          Text(title, style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w700)),
          const SizedBox(width: 10),
          Expanded(
            child: Text(trailing, style: const TextStyle(color: Q.textDim, fontSize: 14), overflow: TextOverflow.ellipsis),
          ),
        ],
      );

  Widget _waiting() => GlassCard(
        child: Column(
          children: [
            const Text('🎉', style: TextStyle(fontSize: 48)),
            const SizedBox(height: 4),
            Text(tr.youreIn, style: const TextStyle(fontSize: 26, fontWeight: FontWeight.w700)),
            const SizedBox(height: 4),
            Text(tr.waitHost, textAlign: TextAlign.center, style: const TextStyle(color: Q.textDim)),
            const SizedBox(height: 8),
            Text(tr.contentIn(contentLanguages[widget.s.contentLang] ?? widget.s.contentLang), style: const TextStyle(color: Q.textDim, fontSize: 13)),
          ],
        ),
      );

  Widget _invite(HostSession host) {
    if (host.addresses.isEmpty) {
      return GlassCard(
        child: Column(
          children: [
            const Text('📡', style: TextStyle(fontSize: 40)),
            Text(
              tr.noNetwork,
              textAlign: TextAlign.center,
            ),
            TextButton(onPressed: host.refreshAddresses, child: Text(tr.refresh)),
          ],
        ),
      );
    }
    final ip = host.addresses[_addr.clamp(0, host.addresses.length - 1)];
    return GlassCard(
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(16)),
            child: QrImageView(data: 'ws://$ip:${HostSession.port}', size: 130, padding: EdgeInsets.zero),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(tr.inviteTitle, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700)),
                const SizedBox(height: 4),
                Text(tr.inviteHint, style: const TextStyle(color: Q.textDim, fontSize: 13)),
                const SizedBox(height: 8),
                Text(ip, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700, color: Q.yellow)),
                if (host.addresses.length > 1)
                  Wrap(
                    spacing: 6,
                    children: [
                      for (var i = 0; i < host.addresses.length; i++)
                        if (i != _addr)
                          ActionChip(
                            visualDensity: VisualDensity.compact,
                            label: Text(host.addresses[i], style: const TextStyle(fontSize: 12)),
                            onPressed: () => setState(() => _addr = i),
                          ),
                    ],
                  ),
                TextButton.icon(
                  onPressed: host.refreshAddresses,
                  icon: const Icon(Icons.refresh_rounded, size: 18),
                  label: Text(tr.refresh),
                  style: TextButton.styleFrom(foregroundColor: Q.textDim, padding: EdgeInsets.zero),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  List<Widget> _readOnlyRounds(GameSession s) => [
        for (final (i, r) in s.rounds.indexed)
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: _RoundTile(index: i, round: r),
          ),
      ];

  List<Widget> _composer(HostSession host) => [
        Row(
          children: [
            Text(tr.contentLanguage, style: const TextStyle(color: Q.textDim)),
            const SizedBox(width: 10),
            for (final e in contentLanguages.entries)
              Padding(
                padding: const EdgeInsets.only(right: 6),
                child: ChoiceChip(
                  label: Text(e.value),
                  selected: host.contentLang == e.key,
                  onSelected: (_) => host.setLanguage(e.key),
                ),
              ),
          ],
        ),
        const SizedBox(height: 8),
        SizedBox(
          height: 40,
          child: ListView(
            scrollDirection: Axis.horizontal,
            children: [
              for (final name in presets.keys)
                Padding(
                  padding: const EdgeInsets.only(right: 8),
                  child: ActionChip(label: Text(presetText(name)), onPressed: () => host.applyPreset(name)),
                ),
              ActionChip(avatar: const Text('🎲'), label: Text(tr.randomRounds), onPressed: host.randomRounds),
            ],
          ),
        ),
        const SizedBox(height: 10),
        ReorderableListView(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          buildDefaultDragHandles: false,
          onReorderItem: host.moveRound,
          proxyDecorator: (child, _, _) => Material(color: Colors.transparent, child: child),
          children: [
            for (final (i, r) in host.rounds.indexed)
              Padding(
                key: ObjectKey(r),
                padding: const EdgeInsets.only(bottom: 8),
                child: _RoundTile(
                  index: i,
                  round: r,
                  onMinus: () => host.setCount(i, r.count - 1),
                  onPlus: () => host.setCount(i, r.count + 1),
                  onDelete: () => host.removeRound(i),
                ),
              ),
          ],
        ),
        const SizedBox(height: 4),
        ChunkyButton(
          color: Q.cardStrong,
          foreground: Colors.white,
          height: 54,
          depth: 4,
          onTap: () => _pickMode(host),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [const Icon(Icons.add_rounded), const SizedBox(width: 8), Text(tr.addRound)],
          ),
        ),
      ];

  Future<void> _pickMode(HostSession host) async {
    final mode = await showModalBottomSheet<GameMode>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (context) => _ModePicker(available: host.pack.availableModes),
    );
    if (mode != null) host.addRound(mode);
  }
}

class _RoundTile extends StatelessWidget {
  const _RoundTile({required this.index, required this.round, this.onMinus, this.onPlus, this.onDelete});

  final int index;
  final RoundSpec round;
  final VoidCallback? onMinus;
  final VoidCallback? onPlus;
  final VoidCallback? onDelete;

  @override
  Widget build(BuildContext context) {
    final editable = onPlus != null;
    final m = round.mode;
    return GlassCard(
      padding: const EdgeInsets.fromLTRB(8, 8, 4, 8),
      child: Row(
        children: [
          if (editable)
            ReorderableDragStartListener(
              index: index,
              child: const Padding(
                padding: EdgeInsets.symmetric(horizontal: 4),
                child: Icon(Icons.drag_indicator_rounded, color: Q.textDim),
              ),
            ),
          Container(
            width: 46,
            height: 46,
            decoration: BoxDecoration(color: m.color, borderRadius: BorderRadius.circular(14)),
            alignment: Alignment.center,
            child: Text(m.emoji, style: const TextStyle(fontSize: 24)),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(m.title, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700)),
                Text(
                  editable ? familyText(m.family) + (m.minPlayers > 1 ? ' · ${tr.fromPlayers('${m.minPlayers}')}' : '') : roundLength(round),
                  style: const TextStyle(color: Q.textDim, fontSize: 13),
                ),
              ],
            ),
          ),
          if (editable && !m.fixedLength) ...[
            _circleBtn(Icons.remove_rounded, round.count > m.countRange.$1 ? onMinus : null),
            SizedBox(
              width: 30,
              child: Text('${round.count}', textAlign: TextAlign.center, style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w700)),
            ),
            _circleBtn(Icons.add_rounded, round.count < m.countRange.$3 ? onPlus : null),
            IconButton(onPressed: onDelete, icon: const Icon(Icons.close_rounded, color: Q.textDim)),
          ],
        ],
      ),
    );
  }

  Widget _circleBtn(IconData icon, VoidCallback? onTap) => IconButton.filledTonal(
        visualDensity: VisualDensity.compact,
        onPressed: onTap,
        icon: Icon(icon, size: 20),
      );
}

class _ModePicker extends StatelessWidget {
  const _ModePicker({required this.available});

  final Set<GameMode> available;

  @override
  Widget build(BuildContext context) {
    return DraggableScrollableSheet(
      expand: false,
      initialChildSize: 0.75,
      maxChildSize: 0.95,
      builder: (context, scroll) => ListView(
        controller: scroll,
        padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
        children: [
          Text(tr.chooseMode, textAlign: TextAlign.center, style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w700)),
          for (final f in ModeFamily.values) ...[
            Padding(
              padding: const EdgeInsets.only(top: 16, bottom: 8),
              child: Text(familyText(f).toUpperCase(), style: const TextStyle(color: Q.textDim, letterSpacing: 1.5, fontWeight: FontWeight.w700)),
            ),
            for (final m in GameMode.values.where((m) => m.family == f && available.contains(m)))
              Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: InkWell(
                  borderRadius: BorderRadius.circular(24),
                  onTap: () => Navigator.of(context).pop(m),
                  child: GlassCard(
                    padding: const EdgeInsets.all(12),
                    child: Row(
                      children: [
                        Container(
                          width: 52,
                          height: 52,
                          decoration: BoxDecoration(color: m.color, borderRadius: BorderRadius.circular(16)),
                          alignment: Alignment.center,
                          child: Text(m.emoji, style: const TextStyle(fontSize: 28)),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(m.title, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700)),
                              Text(m.desc, style: const TextStyle(color: Q.textDim, fontSize: 13)),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
          ],
        ],
      ),
    );
  }
}
