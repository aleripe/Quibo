# Quibo: party game offline

Un telefono fa da host (server WebSocket sulla porta 4040) e gli altri entrano scansionando il suo QR code. Internet non serve: basta che i telefoni siano sulla stessa rete locale, per esempio sull'hotspot dell'host.

## Setup

Ad ogni push su `main`, GitHub Actions compila l'APK Android e lo pubblica tra le **Releases** del repository. Da lì lo scarichi direttamente dal telefono.

In locale, dalla cartella del repository:

```sh
flutter create --org com.aleripe --project-name quibo --platforms android,ios .
flutter pub add material_ui qr_flutter mobile_scanner
```

### Android: `android/app/src/main/AndroidManifest.xml`

```xml
<uses-permission android:name="android.permission.INTERNET"/>
```

Il permesso INTERNET serve anche per la rete locale. In debug c'è già, in release no. Il permesso per la fotocamera lo aggiunge `mobile_scanner`.

### iOS: `ios/Runner/Info.plist`

```xml
<key>NSCameraUsageDescription</key>
<string>Serve per scansionare il QR code della partita.</string>
<key>NSLocalNetworkUsageDescription</key>
<string>Serve per giocare con i telefoni vicini.</string>
```

Alla prima partita iOS chiede il permesso "Rete locale": va accettato su tutti gli iPhone.

## Come testarlo

1. **Prima su un Wi-Fi di casa**, così escludi i problemi dell'hotspot. Host: "Crea partita". Gli altri: "Entra" e scansionano il QR.
2. **Poi con l'hotspot**: l'host attiva l'hotspot, gli altri si collegano a quella rete e il QR code mostra l'IP dell'hotspot (di solito `192.168.x.x` su Android e `172.20.10.1` su iPhone). Se compaiono più indirizzi, scegli quello giusto con i chip sotto il QR.
3. Con "Inizia da solo (test)" provi il flusso anche con un solo telefono.

## Modalità

L'host sceglie la modalità nella lobby e gli altri la vedono aggiornata in tempo reale.

- **Quiz**: 38 domande su capitali e geografia.
- **Bandiere**: 36 bandiere disegnate in codice, coperte da una griglia 6×4 di tessere che si scoprono col passare del tempo (fino all'80%). Tutti i telefoni scoprono le stesse tessere grazie al `seed` mandato dall'host. Le alternative di risposta sono scelte tra bandiere dello stesso tipo, così la domanda non è banale.

Per aggiungere una modalità servono un valore in `game/modes.dart` e una lista di domande.

## Struttura

- `game/modes.dart`: l'elenco delle modalità.
- `game/flags.dart`: le bandiere, il loro disegno (`FlagPainter`) e le domande generate.
- `screens/tile_reveal.dart`: la copertura a tessere, riusabile per qualsiasi immagine.
- `game/questions.dart`: le domande stanno nell'app, in rete passa solo l'id.
- `game/game_session.dart`: lo stato osservato dalla UI, uguale per host e client.
- `net/host_session.dart`: server, timer e punteggi. L'host è l'unico arbitro.
- `net/client_session.dart`: manda le risposte e riceve lo stato.
- `screens/`: home, ingresso (QR o IP a mano), schermata partita.

## Protocollo (JSON su WebSocket)

| Direzione | Messaggio |
|---|---|
| client → host | `join {name}`, `answer {i, c}` |
| host → client | `welcome {id}`, `players {mode, players}`, `start {total, mode}`, `question {i, qid, ms, seed}`, `answered {id}`, `reveal {i, correct, answers, players}`, `end {players}` |

L'host manda la **durata** della domanda e non l'orario di scadenza, perché gli orologi dei telefoni non sono allineati. Punteggio: 500 punti per la risposta giusta più un bonus fino a 500 in base alla velocità, misurata all'arrivo sull'host.
