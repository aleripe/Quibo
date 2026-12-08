import '../game/modes.dart';
import 'app_localizations.dart';

export 'app_localizations.dart';

/// Testi dell'interfaccia nella lingua del telefono. Lo imposta QuiboApp a ogni build,
/// così si possono usare anche fuori dai widget (helper, righe di classifica…).
late AppLocalizations tr;

extension GameModeText on GameMode {
  String get title => switch (this) {
        GameMode.quiz => tr.mode_quiz,
        GameMode.trueFalse => tr.mode_trueFalse,
        GameMode.estimate => tr.mode_estimate,
        GameMode.higherLower => tr.mode_higherLower,
        GameMode.order => tr.mode_order,
        GameMode.intruder => tr.mode_intruder,
        GameMode.flags => tr.mode_flags,
        GameMode.capitals => tr.mode_capitals,
        GameMode.whereItaly => tr.mode_whereItaly,
        GameMode.whereEurope => tr.mode_whereEurope,
        GameMode.whereWorld => tr.mode_whereWorld,
        GameMode.shapes => tr.mode_shapes,
        GameMode.distance => tr.mode_distance,
        GameMode.anagram => tr.mode_anagram,
        GameMode.whoAmI => tr.mode_whoAmI,
        GameMode.connections => tr.mode_connections,
        GameMode.categories => tr.mode_categories,
        GameMode.wordle => tr.mode_wordle,
        GameMode.memory => tr.mode_memory,
        GameMode.jigsaw => tr.mode_jigsaw,
        GameMode.slide => tr.mode_slide,
        GameMode.simon => tr.mode_simon,
        GameMode.bluff => tr.mode_bluff,
        GameMode.impostor => tr.mode_impostor,
        GameMode.wager => tr.mode_wager,
      };

  String get desc => switch (this) {
        GameMode.quiz => tr.modeDesc_quiz,
        GameMode.trueFalse => tr.modeDesc_trueFalse,
        GameMode.estimate => tr.modeDesc_estimate,
        GameMode.higherLower => tr.modeDesc_higherLower,
        GameMode.order => tr.modeDesc_order,
        GameMode.intruder => tr.modeDesc_intruder,
        GameMode.flags => tr.modeDesc_flags,
        GameMode.capitals => tr.modeDesc_capitals,
        GameMode.whereItaly => tr.modeDesc_whereItaly,
        GameMode.whereEurope => tr.modeDesc_whereEurope,
        GameMode.whereWorld => tr.modeDesc_whereWorld,
        GameMode.shapes => tr.modeDesc_shapes,
        GameMode.distance => tr.modeDesc_distance,
        GameMode.anagram => tr.modeDesc_anagram,
        GameMode.whoAmI => tr.modeDesc_whoAmI,
        GameMode.connections => tr.modeDesc_connections,
        GameMode.categories => tr.modeDesc_categories,
        GameMode.wordle => tr.modeDesc_wordle,
        GameMode.memory => tr.modeDesc_memory,
        GameMode.jigsaw => tr.modeDesc_jigsaw,
        GameMode.slide => tr.modeDesc_slide,
        GameMode.simon => tr.modeDesc_simon,
        GameMode.bluff => tr.modeDesc_bluff,
        GameMode.impostor => tr.modeDesc_impostor,
        GameMode.wager => tr.modeDesc_wager,
      };
}

String familyText(ModeFamily f) => switch (f) {
      ModeFamily.knowledge => tr.family_knowledge,
      ModeFamily.geography => tr.family_geography,
      ModeFamily.words => tr.family_words,
      ModeFamily.puzzles => tr.family_puzzles,
      ModeFamily.social => tr.family_social,
    };

String presetText(String id) => switch (id) {
      'classic' => tr.preset_classic,
      'world' => tr.preset_world,
      'italy' => tr.preset_italy,
      'brains' => tr.preset_brains,
      'puzzles' => tr.preset_puzzles,
      'evening' => tr.preset_evening,
      _ => id,
    };
