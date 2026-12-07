import 'package:material_ui/material_ui.dart';
import 'package:mobile_scanner/mobile_scanner.dart';

import '../net/client_session.dart';
import '../net/host_session.dart';
import '../ui/theme.dart';
import '../ui/widgets.dart';
import 'session_screen.dart';

class JoinScreen extends StatefulWidget {
  const JoinScreen({super.key, required this.name, required this.avatar});

  final String name;
  final String avatar;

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
      final session = await ClientSession.connect(url, widget.name, widget.avatar);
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
      appBar: AppBar(title: const Text('Entra in partita')),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Text(
                "Inquadra il QR code sul telefono di chi ha creato la partita",
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 17, color: Q.textDim),
              ),
              const SizedBox(height: 16),
              Expanded(
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(28),
                  child: Stack(
                    fit: StackFit.expand,
                    children: [
                      MobileScanner(controller: _scanner, onDetect: _onDetect),
                      IgnorePointer(
                        child: Center(
                          child: Container(
                            width: 220,
                            height: 220,
                            decoration: BoxDecoration(
                              border: Border.all(color: Q.yellow, width: 4),
                              borderRadius: BorderRadius.circular(24),
                            ),
                          ),
                        ),
                      ),
                      if (_connecting)
                        const ColoredBox(
                          color: Colors.black54,
                          child: Center(child: CircularProgressIndicator(color: Q.yellow)),
                        ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 16),
              Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: _ip,
                      keyboardType: const TextInputType.numberWithOptions(decimal: true),
                      style: const TextStyle(color: Colors.white, fontSize: 18),
                      decoration: const InputDecoration(hintText: "Oppure l'IP: 192.168.43.1"),
                      onSubmitted: (_) => _manual(),
                    ),
                  ),
                  const SizedBox(width: 12),
                  SizedBox(
                    width: 100,
                    child: ChunkyButton(height: 56, onTap: _connecting ? null : _manual, child: const Text('Entra')),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
