# Chiave di firma di debug

`debug.keystore` è una chiave **solo per i prototipi** (alias `androiddebugkey`, password `android`).
Serve perché tutte le build di GitHub Actions abbiano la stessa firma e gli aggiornamenti si installino sopra la versione precedente.

Il repository è pubblico, quindi questa chiave non va usata per pubblicare sugli Store:
per il Play Store va creata una chiave di rilascio privata, tenuta fuori dal repository.
