import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import 'l10n/l10n.dart';
import 'screens/home_screen.dart';
import 'ui/theme.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  SystemChrome.setPreferredOrientations([DeviceOrientation.portraitUp]);
  runApp(const QuiboApp());
}

class QuiboApp extends StatelessWidget {
  const QuiboApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Quibo',
      debugShowCheckedModeBanner: false,
      theme: buildTheme(),
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      // Lo sfondo animato sta sotto a tutte le schermate; qui si aggiorna anche la lingua dei testi.
      builder: (context, child) {
        tr = AppLocalizations.of(context);
        return GameBackground(child: child ?? const SizedBox());
      },
      home: const HomeScreen(),
    );
  }
}
