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

L'host compone la partita nella lobby: sceglie i round (modalità + numero di sfide), li riordina trascinandoli oppure usa una partita pronta (Veloce, Classica, Party, Sprint, A caso). Tutte le modalità si giocano in contemporanea, quindi non c'è un limite di giocatori.

| Famiglia | Modalità | Come si risponde | Ispirazione |
|---|---|---|---|
| Cultura | Quiz, Bandiere (tessere), Vero o falso, L'intruso, Emoji rebus, Anagramma | Scelta multipla, bonus velocità | Kahoot, Trivial |
| Cultura | Il più vicino | Numero: classifica per distanza | Wits & Wagers |
| Cultura | Più o meno | Scelta tra due, con i valori alla rivelazione | Higher or Lower |
| Cultura | In ordine | Si toccano 4 elementi in sequenza | Timeline |
| Velocità | Riflessi | Tocco al verde, tempo misurato sul telefono | Reaction time |
| Velocità | Colore traditore | Scelta del colore dell'inchiostro | Effetto Stroop |
| Velocità | Calcolo lampo, Conta veloce, Memoria | Scelta multipla dopo una fase "guarda" | Brain training |
| Party | Gregge, Pecora nera | Voto: vince la maggioranza / la minoranza | Herd Mentality |
| Party | Chi è più probabile | Voto su un giocatore | Most likely to |

Le sfide le **genera l'host** e le manda intere (senza soluzione), quindi i contenuti possono essere dinamici: calcoli, griglie, sequenze, colori. Contenuti in `game/content/`, generatori in `game/generators.dart`, punteggi in `game/scoring.dart`.

Per aggiungere una modalità: un valore in `GameMode`, un generatore e, se serve un nuovo tipo di risposta, un `AnswerKind` con il suo widget in `screens/challenge_view.dart`.

## Struttura

- `game/`: modalità, sfide, generatori, punteggi, stato condiviso della partita.
- `net/`: server (host) e client WebSocket.
- `screens/`: home, ingresso, lobby con composizione, sfida, classifiche e podio.
- `ui/`: tema, sfondo animato, bottoni, timer, coriandoli, tessere.
- `assets/fonts/`: Fredoka (licenza SIL OFL, vedi `OFL-Fredoka.txt`).

## Protocollo (JSON su WebSocket)

| Direzione | Messaggio |
|---|---|
| client → host | `join {name, avatar}`, `answer {seq, a}` |
| host → client | `welcome {id}`, `lobby {players, rounds}`, `start {rounds}`, `round {r, players}`, `q {seq, r, i, c}`, `answered {id}`, `reveal {seq, rv, players}`, `board {r, players}`, `end {players}` |

I timer partono quando la sfida arriva su ciascun telefono, e i tempi di reazione si misurano in locale: la latenza della rete non penalizza nessuno.
