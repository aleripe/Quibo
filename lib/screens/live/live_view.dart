import 'package:material_ui/material_ui.dart';

import '../../game/game_session.dart';
import 'conquest_view.dart';
import 'deal_view.dart';
import 'diamant_view.dart';
import 'double_view.dart';
import 'last_view.dart';
import 'merchant_view.dart';
import 'potato_view.dart';
import 'ships_view.dart';

/// Vista dei giochi lunghi: sceglie la schermata in base al gioco.
class LiveView extends StatelessWidget {
  const LiveView(this.s, {super.key});

  final GameSession s;

  @override
  Widget build(BuildContext context) => switch (s.liveState['g']) {
        'diamant' => DiamantView(s),
        'double' => DoubleView(s),
        'deal' => DealView(s),
        'potato' => PotatoView(s),
        'last' => LastStandingView(s),
        'ships' => ShipsView(s),
        'merchant' => MerchantView(s),
        'conquest' => ConquestView(s),
        _ => const Center(child: CircularProgressIndicator()),
      };
}
