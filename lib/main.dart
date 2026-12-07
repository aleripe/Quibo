import 'package:material_ui/material_ui.dart';

import 'screens/home_screen.dart';

void main() => runApp(const TavoloApp());

class TavoloApp extends StatelessWidget {
  const TavoloApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Tavolo',
      theme: ThemeData(colorSchemeSeed: Colors.deepOrange),
      darkTheme: ThemeData(colorSchemeSeed: Colors.deepOrange, brightness: Brightness.dark),
      home: const HomeScreen(),
    );
  }
}
