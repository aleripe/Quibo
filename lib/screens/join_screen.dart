import 'package:material_ui/material_ui.dart';
import 'package:mobile_scanner/mobile_scanner.dart';

import '../net/client_session.dart';
import '../net/host_session.dart';
import 'session_screen.dart';

class JoinScreen extends StatefulWidget {
  const JoinScreen({super.key, required this.name});

  final String name;

  @override
  State<JoinScreen> createState() => _JoinScreenState();
}

class _JoinScreenState extends State<JoinScreen> {
  final _scanner = MobileScannerController(formats: const [BarcodeFormat.qrCode]);
  final _ip = TextEditingController();
  bool _connecting = false;

  Future<void> _connect(String url) async {
    if (_connecting) return;
    setState(() => _connecting = true);
    try {
      final session = await ClientSession.connect(url, widget.name);
      if (!mounted) {
        await session.close();
        return;
      }
      await Navigator.of(context).pushReplacement(
        MaterialPageRoute<void>(builder: (_) => SessionScreen(session: session)),
      );
    } on Object catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Connessione fallita: $e')));
      setState(() => _connecting = false);
    }
  }

  void _onDetect(BarcodeCapture capture) {
    for (final b in capture.barcodes) {
      final v = b.rawValue;
      if (v != null && v.startsWith('ws://')) {
        _connect(v);
        return;
      }
    }
  }

  void _manual() {
    var v = _ip.text.trim();
    if (v.isEmpty) return;
    if (!v.startsWith('ws://')) v = 'ws://$v';
    if (!RegExp(r':\d+$').hasMatch(v)) v = '$v:${HostSession.port}';
    _connect(v);
  }

  @override
  void dispose() {
    _scanner.dispose();
    _ip.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Entra in una partita')),
      body: Column(
        children: [
          Expanded(
            child: Stack(
              fit: StackFit.expand,
              children: [
                MobileScanner(controller: _scanner, onDetect: _onDetect),
                if (_connecting)
                  const ColoredBox(color: Colors.black54, child: Center(child: CircularProgressIndicator())),
              ],
            ),
          ),
          SafeArea(
            top: false,
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: _ip,
                      keyboardType: const TextInputType.numberWithOptions(decimal: true),
                      decoration: const InputDecoration(
                        labelText: "Oppure scrivi l'IP dell'host",
                        hintText: '192.168.43.1',
                        border: OutlineInputBorder(),
                      ),
                      onSubmitted: (_) => _manual(),
                    ),
                  ),
                  const SizedBox(width: 12),
                  FilledButton(onPressed: _connecting ? null : _manual, child: const Text('Entra')),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
