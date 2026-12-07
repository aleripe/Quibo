import 'flags.dart';
import 'questions.dart';

/// Le modalità di gioco. Per aggiungerne una: un valore qui e le sue domande.
enum GameMode {
  quiz('Quiz', 'Capitali e geografia'),
  flags('Bandiere', 'La bandiera si scopre poco alla volta');

  const GameMode(this.label, this.description);

  final String label;
  final String description;

  List<Question> get questions => switch (this) {
        GameMode.quiz => questionBank,
        GameMode.flags => flagQuestions,
      };

  static GameMode byName(Object? name) =>
      GameMode.values.firstWhere((m) => m.name == name, orElse: () => GameMode.quiz);
}
