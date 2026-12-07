import 'package:material_ui/material_ui.dart';

import '../net/host_session.dart';
import 'join_screen.dart';
import 'session_screen.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  final _name = TextEditingController();
  bool _busy = false;

  String get _trimmed => _name.text.trim();

  Future<void> _host() async {
    setState(() => _busy = true);
    final session = HostSession(_trimmed);
    try {
      await session.start();
    } on Object catch (e) {
      session.dispose();
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Impossibile avviare il server: $e')));
        setState(() => _busy = false);
      }
      return;
    }
    if (!mounted) return;
    setState(() => _busy = false);
    await Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => SessionScreen(session: session)));
  }

  void _join() {
    Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => JoinScreen(name: _trimmed)));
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
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text('Tavolo', textAlign: TextAlign.center, style: Theme.of(context).textTheme.displayMedium),
              const SizedBox(height: 8),
              const Text('Quiz tra amici, senza internet', textAlign: TextAlign.center),
              const SizedBox(height: 40),
              TextField(
                controller: _name,
                maxLength: 20,
                textCapitalization: TextCapitalization.words,
                decoration: const InputDecoration(labelText: 'Il tuo nome', border: OutlineInputBorder()),
                onChanged: (_) => setState(() {}),
              ),
              const SizedBox(height: 16),
              FilledButton.icon(
                onPressed: ready ? _host : null,
                icon: const Icon(Icons.wifi_tethering),
                label: const Text('Crea partita'),
              ),
              const SizedBox(height: 12),
              OutlinedButton.icon(
                onPressed: ready ? _join : null,
                icon: const Icon(Icons.qr_code_scanner),
                label: const Text('Entra in una partita'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
