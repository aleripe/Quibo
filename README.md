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

L'host compone la partita nella lobby: sceglie i round (modalità + numero di sfide), li riordina trascinandoli oppure usa una partita pronta (Classica, Giramondo, Italia, Cervelli, Rompicapo, Serata, A caso). Tutte le modalità si giocano in contemporanea, quindi non c'è un limite di giocatori (l'Impostore richiede almeno 3 persone, Bluff e Scommessa almeno 2).

| Famiglia | Modalità | Come si risponde |
|---|---|---|
| Cultura | Quiz (280), Vero o falso (163), L'intruso (94) | Scelta, con bonus velocità |
| Cultura | Il più vicino (106) | Numero, classifica per distanza |
| Cultura | Più o meno, In ordine | Scelta tra due / ordinamento, da 11 tabelle di dati |
| Geografia | Bandiere (236) | Scelta, la bandiera si scopre a tessere |
| Geografia | Capitali | Testo libero, tollerante agli errori di battitura |
| Geografia | Dov'è? Italia / Europa / Mondo (455 città) | Tocco sulla mappa muta, punti per distanza |
| Geografia | Sagome, Quanti km? | Testo libero / numero |
| Parole | Anagramma (~190) | Si ricompone toccando le lettere |
| Parole | Chi sono? (53) | Testo; 5 indizi progressivi, meno indizi = più punti |
| Parole | Connessioni (29), Parola segreta (~320) | Rompicapo risolto sul proprio telefono |
| Parole | Nomi, cose, città (50 categorie) | Testo per categoria, verifica dell'host |
| Rompicapo | Memory (7 temi, 8 o 10 coppie), Puzzle (immagini generate, 3×3 o 4×4), Gioco del 15 (3×3 o 4×4), Simon | Sul proprio telefono: vince chi usa meno mosse, poi chi è più veloce |
| Sociali | Bluff (46) | Si scrive una bugia, poi si vota la verità |
| Sociali | Impostore (108 coppie) | Parola segreta, discussione a voce, voto |
| Sociali | Scommessa | Numero, poi scommessa sulla risposta migliore |

Le sfide le **genera l'host** e le manda intere (senza soluzione, tranne i rompicapo); le modalità sociali hanno una seconda fase (voto o scommessa) e l'Impostore riceve la parola in un messaggio privato.

## Giochi lunghi

Un round di un gioco lungo è una partita intera con il suo stato, non una serie di sfide (`lib/game/live/`).
L'host esegue il gioco (`LiveGame`), i telefoni mandano azioni (`act`) e ricevono lo stato pubblico più la propria parte segreta (`live`).

- **Rischia o scappa** (da *Diamant*): a ogni carta si sceglie in segreto se restare nella grotta o tornare al campo.
- **Lascia o raddoppia**: ogni risposta giusta raddoppia il gruzzolo; si incassa o si rischia.
- **Affari tuoi**: 12 pacchi per giocatore, offerte del dottore a ogni giro, cambio finale.
- **Patata bollente**: bomba a miccia nascosta; si lancia solo rispondendo giusto.
- **Ultimo in piedi**: quiz a eliminazione; gli eliminati sabotano (nebbia, mescola, minuscolo).
- **Battaglia navale**: un mare condiviso, colpi simultanei, navi pirata.
- **Mercante in fiera**: asta a buste chiuse, estrazione, vendita al banco, premi.
- **Conquista**: 27 regioni del mondo (`assets/geo/map_regions.json`, generata da `tool/regions.js`).

`test/live_games_test.dart` simula ogni gioco con giocatori che fanno mosse a caso e controlla che arrivi sempre alla fine; gira in CI prima della build.

## Lingue

- **Interfaccia**: segue la lingua del telefono. I testi stanno in `lib/l10n/app_<lingua>.arb` (template: `app_it.arb`); per una nuova lingua basta aggiungere il file ARB.
- **Contenuti**: li sceglie l'host in lobby, per partita. Stanno in `assets/content/<lingua>/` (`strings.json`, `pack.json`, `geo.json`, `words5.txt`) e vanno registrati in `contentLanguages` (`lib/game/content/pack.dart`). Le modalità senza contenuti in quella lingua vengono nascoste.
- Quiz, Vero o falso, L'intruso e Il più vicino mescolano alle domande scritte a mano (25%) quelle generate da paesi e città (`lib/game/generated_questions.dart`); in una lingua senza domande scritte usano solo quelle generate.
- Oggi: italiano completo; in inglese mancano solo Chi sono?, Connessioni, Anagramma, Bluff e Parola segreta.

## Dati

I dati geografici si rigenerano con gli script in `tool/` (`geo.js`, `gen_geo.py`, `curate.py`) a partire da pacchetti npm con licenza aperta: GeoNames (CC BY 4.0) per le città, Natural Earth (pubblico dominio) per confini e sagome, flag-icons (MIT) per le bandiere, i18n-iso-countries (MIT) per i nomi. Popolazione e superficie dei paesi sono curati a mano in `tool/curate.py`.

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
