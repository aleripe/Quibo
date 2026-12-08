import 'package:material_ui/material_ui.dart';

import '../../game/game_session.dart';

/// Vista dei giochi lunghi (provvisoria).
class LiveView extends StatelessWidget {
  const LiveView(this.s, {super.key});

  final GameSession s;

  @override
  Widget build(BuildContext context) => Center(child: Text('${s.liveState['step']}'));
}
