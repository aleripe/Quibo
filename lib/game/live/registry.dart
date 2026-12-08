import '../modes.dart';
import 'battleship.dart';
import 'conquest.dart';
import 'deal.dart';
import 'diamant.dart';
import 'double_or_nothing.dart';
import 'hot_potato.dart';
import 'last_standing.dart';
import 'live_game.dart';
import 'merchant.dart';

LiveGame? createLiveGame(GameMode mode, LiveContext ctx) => switch (mode) {
      GameMode.diamant => DiamantGame(ctx),
      GameMode.doubleOrNothing => DoubleOrNothingGame(ctx),
      GameMode.deal => DealGame(ctx),
      GameMode.hotPotato => HotPotatoGame(ctx),
      GameMode.lastStanding => LastStandingGame(ctx),
      GameMode.battleship => BattleshipGame(ctx),
      GameMode.merchant => MerchantGame(ctx),
      GameMode.conquest => ConquestGame(ctx),
      _ => null,
    };

/// Modalità da cui i giochi lunghi pescano le domande (tutte a scelta multipla).
const liveQuestionModes = [GameMode.quiz, GameMode.trueFalse, GameMode.flags, GameMode.higherLower, GameMode.intruder];
