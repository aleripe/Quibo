# Tavolo: prototipo di quiz offline

Un telefono fa da host (server WebSocket sulla porta 4040) e gli altri entrano scansionando il suo QR code. Internet non serve: basta che i telefoni siano sulla stessa rete locale, per esempio sull'hotspot dell'host.

## Setup

```sh
flutter create tavolo
cd tavolo
flutter pub add material_ui qr_flutter mobile_scanner
# poi sostituisci la cartella lib/ con quella di questo pacchetto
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

## Struttura

- `game/questions.dart`: le domande stanno nell'app, in rete passa solo l'id.
- `game/game_session.dart`: lo stato osservato dalla UI, uguale per host e client.
- `net/host_session.dart`: server, timer e punteggi. L'host è l'unico arbitro.
- `net/client_session.dart`: manda le risposte e riceve lo stato.
- `screens/`: home, ingresso (QR o IP a mano), schermata partita.

## Protocollo (JSON su WebSocket)

| Direzione | Messaggio |
|---|---|
| client → host | `join {name}`, `answer {i, c}` |
| host → client | `welcome {id}`, `players {players}`, `start {total}`, `question {i, qid, ms}`, `answered {id}`, `reveal {i, correct, answers, players}`, `end {players}` |

L'host manda la **durata** della domanda e non l'orario di scadenza, perché gli orologi dei telefoni non sono allineati. Punteggio: 500 punti per la risposta giusta più un bonus fino a 500 in base alla velocità, misurata all'arrivo sull'host.
