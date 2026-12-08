import 'package:material_ui/material_ui.dart';

import '../game/game_session.dart';
import '../net/host_session.dart';
import '../ui/theme.dart';
import '../ui/widgets.dart';
import 'join_screen.dart';
import 'session_screen.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  final _name = TextEditingController();
  String _avatar = avatars.first;
  bool _busy = false;

  String get _trimmed => _name.text.trim();

  Future<void> _host() async {
    setState(() => _busy = true);
    final session = HostSession(_trimmed, _avatar);
    try {
      await session.start();
    } on Object catch (e) {
      session.dispose();
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Impossibile avviare la partita: $e')));
        setState(() => _busy = false);
      }
      return;
    }
    if (!mounted) return;
    setState(() => _busy = false);
    await Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => SessionScreen(session: session)));
  }

  void _join() {
    Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => JoinScreen(name: _trimmed, avatar: _avatar)));
  }

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final ready = _trimmed.isNotEmpty && !_busy;
    return Scaffold(
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(24, 32, 24, 24),
          children: [
            TweenAnimationBuilder<double>(
              tween: Tween(begin: 0.6, end: 1),
              duration: const Duration(milliseconds: 900),
              curve: Curves.elasticOut,
              builder: (context, v, child) => Transform.scale(scale: v, child: child),
              child: const BigTitle('Quibo', size: 72, color: Q.yellow),
            ),
            const SizedBox(height: 6),
            const Text(
              'Sfide tra amici allo stesso tavolo.\nSenza internet.',
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 17, color: Q.textDim),
            ),
            const SizedBox(height: 32),
            const Text('Scegli il tuo avatar', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w600)),
            const SizedBox(height: 10),
            GlassCard(
              padding: const EdgeInsets.all(12),
              child: Wrap(
                alignment: WrapAlignment.center,
                spacing: 8,
                runSpacing: 8,
                children: [
                  for (final a in avatars)
                    GestureDetector(
                      onTap: () => setState(() => _avatar = a),
                      child: AnimatedContainer(
                        duration: const Duration(milliseconds: 150),
                        width: 50,
                        height: 50,
                        decoration: BoxDecoration(
                          color: a == _avatar ? Q.yellow : const Color(0x22FFFFFF),
                          shape: BoxShape.circle,
                        ),
                        alignment: Alignment.center,
                        child: AnimatedScale(
                          scale: a == _avatar ? 1.15 : 1,
                          duration: const Duration(milliseconds: 150),
                          child: Text(a, style: const TextStyle(fontSize: 28)),
                        ),
                      ),
                    ),
                ],
              ),
            ),
            const SizedBox(height: 20),
            TextField(
              controller: _name,
              maxLength: 16,
              textCapitalization: TextCapitalization.words,
              style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w600, color: Colors.white),
              decoration: InputDecoration(
                hintText: 'Il tuo nome',
                prefixIcon: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 12),
                  child: Text(_avatar, style: const TextStyle(fontSize: 26)),
                ),
                prefixIconConstraints: const BoxConstraints(minWidth: 0, minHeight: 0),
              ),
              onChanged: (_) => setState(() {}),
            ),
            const SizedBox(height: 12),
            ChunkyButton(
              onTap: ready ? _host : null,
              child: const Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [Icon(Icons.wifi_tethering_rounded), SizedBox(width: 10), Text('Crea partita')],
              ),
            ),
            const SizedBox(height: 14),
            ChunkyButton(
              onTap: ready ? _join : null,
              color: Q.pink,
              foreground: Colors.white,
              child: const Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [Icon(Icons.qr_code_scanner_rounded), SizedBox(width: 10), Text('Entra in una partita')],
              ),
            ),
            const SizedBox(height: 20),
            TextButton(
              onPressed: () => showDialog<void>(
                context: context,
                builder: (context) => AlertDialog(
                  title: const Text('Crediti'),
                  content: const SingleChildScrollView(
                    child: Text(
                      'Città e coordinate: GeoNames (geonames.org), licenza CC BY 4.0.\n\n'
                      'Confini e sagome dei paesi: Natural Earth, pubblico dominio.\n\n'
                      'Bandiere: flag-icons, licenza MIT.\n\n'
                      'Nomi dei paesi: i18n-iso-countries, licenza MIT.\n\n'
                      'Dizionario di Parola segreta: an-array-of-italian-words, licenza MIT.\n\n'
                      'Font Fredoka: SIL Open Font License.',
                    ),
                  ),
                  actions: [TextButton(onPressed: () => Navigator.pop(context), child: const Text('Chiudi'))],
                ),
              ),
              child: const Text('Crediti', style: TextStyle(color: Q.textDim)),
            ),
          ],
        ),
      ),
    );
  }
}
