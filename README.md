# Orma

App di corsa minimal, per uso personale (Android e iOS, niente store).
Registra percorso, velocità e tempo col GPS. Niente account, niente social, nessuna raccolta di dati.

Non si distribuiscono eseguibili: chi vuole provarla la compila dal codice.
[Come calcola i numeri](site/calcoli.html) · [Privacy](site/privacy.html) ·
[Licenza MIT](LICENSE) · [Materiale di terzi](THIRD_PARTY.md)

## Comandi

Flutter non è nel `PATH`: usa il percorso completo oppure aggiungi
`export PATH=$HOME/development/flutter/bin:$PATH` a `~/.zshrc`.

```sh
flutter pub get
flutter gen-l10n            # rigenera le traduzioni dopo aver modificato lib/l10n/*.arb
flutter analyze
flutter test
flutter run --release       # installa e avvia sul telefono collegato
```

## Orma su PC (Linux)

Stesso progetto, avvio separato (`lib/main_desktop.dart`): consulta una copia delle corse in
**sola lettura**. Non registra, non modifica e non invia niente a NocoDB.

```sh
flutter build linux --release -t lib/main_desktop.dart
build/linux/x64/release/bundle/orma [backup.db]
```

Elenco a sinistra, corsa a destra, con mappa, grafici e parziali collegati tra loro:

- **Mouse** su mappa o grafici: dati del punto (ritmo, battito, cadenza, quota, ora).
- **Trascinare** su un grafico, o clic su un parziale: numeri di quel tratto. Esc lo toglie.
- **Rotellina** sui grafici: ingrandisce attorno al mouse; **Maiusc + rotellina**, o due dita in
  orizzontale sul touchpad, scorre. *Tutto* o Esc tornano alla corsa intera.
- **Grigi o colori**: a colori, dall'azzurro (basso, lento) al viola (alto, forte), con la stessa
  scala su mappa e grafici.
- **Traccia sfumata** per ritmo, battito, cadenza o quota (in grigi: più chiaro = più alto).
- **Lunghezza del passo** (da un piede all'altro): distanza diviso passi, quindi solo per le corse
  con la cadenza.
- **Prima e seconda metà**, esclusi i primi 2 minuti: dice se rallenti e se dipende dal passo o
  dalla cadenza, ma solo quando distanza e velocità GPS concordano.
- **Frecce** su/giù per cambiare corsa; **Ctrl+clic** (o tasto destro) per confrontarne fino a 4.

Nel **confronto** mappa, grafici sovrapposti e numeri stanno insieme: il mouse su un grafico o
vicino a una traccia mostra dov'era ogni corsa a quella distanza (o a quel tempo), e trascinando
si hanno le medie di ciascuna nel tratto. A colori ogni corsa ha il suo; in grigi si distinguono
per tono e tratteggio.

Le corse arrivano in due modi:

- **NocoDB**: Impostazioni → SINCRONIZZAZIONE, con lo stesso indirizzo, base e tabella del telefono.
  Scarica all'avvio e con F5, facendo solo letture. Il token sta in
  `~/.local/share/it.mttbrbr.orma/nocodb_token`, leggibile solo dall'utente.
- **Backup**, senza rete: vedi sotto.

Se una corsa non è più su NocoDB (eliminata sul telefono) l'app chiede se toglierla anche dal PC.

Il file si salva dal telefono (Impostazioni → Dati → *Salva backup*) e si apre sul PC. Aprendone
uno più recente arrivano le corse nuove e le modifiche (note, sforzo, scarpe). Se sul PC ci sono
corse assenti dal backup, l'app chiede se toglierle: non cancella mai da sola. La copia del PC è in
`~/.local/share/it.mttbrbr.orma/orma.db`. Usa la libreria SQLite del sistema (`hooks` in
`pubspec.yaml`), così l'APK non ne contiene una in più.

## Struttura

```
lib/
  main.dart, app.dart        avvio, tema, lingua
  main_desktop.dart          avvio su PC (sola lettura)
  core/                      tema B/N, animazioni, formattazione, geometria (haversine,
                             media mobile della velocità, parziali), vibrazioni
  data/                      modelli, SQLite (sqflite) con migrazioni, impostazioni,
                             interfaccia di sync (vuota)
  services/
    location/                geolocator (foreground service / background iOS), permessi,
                             GpsHub (unico proprietario dello stream GPS)
    recording/               RunSession (logica pura: filtro GPS, auto-pausa, parziali)
                             e RunRecorder (timer, salvataggio periodico, voce)
    voice/                   avvisi vocali (flutter_tts)
    map/                     sorgente delle tile (CARTO dark_nolabels + cache su disco)
    export/                  GPX e CSV
  features/                  run (corsa e "colpo d'occhio"), history, compare, settings, export
  shared/                    mappa, traccia su nero, grafici, pulsante "tieni premuto"
design/icon_preview.html     proposte di icona
```

## Non perdere i dati

- **Firma**: Android installa un aggiornamento solo se è firmato con la stessa chiave
  dell'app già installata; altrimenti bisogna disinstallare e le corse si perdono.
  La chiave è `~/.config/orma/orma-signing.keystore` (copia della chiave di debug con cui
  è stata installata la prima versione), indicata in `android/key.properties` (fuori da git).
  **Tienine una copia fuori da questo PC** e non sostituirla mai.
  Su un altro PC: copia il keystore e ricrea `android/key.properties`:
  ```properties
  storeFile=/percorso/orma-signing.keystore
  storePassword=android
  keyAlias=androiddebugkey
  keyPassword=android
  ```
- **Migrazioni**: lo schema si aggiorna con `OrmaDatabase._migrate` senza toccare i dati.
  Prima di ogni migrazione l'app salva `orma-pre-vN.db` accanto al database.
- **Backup**: Impostazioni → Dati → *Salva backup* scrive un file `.db` dove vuoi (Drive,
  Download…). *Ripristina* aggiunge solo le corse mancanti e non cancella mai niente.

## Scelte tecniche

- **Ritmo attuale**: velocità Doppler del GPS, media mobile sugli ultimi ~12 s; i fix con
  accuratezza > 20 m vengono ignorati. Ritmo medio e parziali vengono dalla distanza filtrata
  e dal tempo in movimento.
- **Filtro GPS**: scarta i fix con accuratezza > 20 m, quelli fuori ordine e i salti oltre
  ~12 m/s (al netto dell'incertezza). Da fermi il "tremolio" non accumula distanza.
- **Pausa automatica**: in pausa sotto 1,0 m/s per ~6 s, riparte sopra 1,5 m/s dopo ~2 s.
  I secondi da fermo prima della pausa vengono tolti dal tempo, quelli di ripartenza riaggiunti.
- **Schermo spento**: Android usa il foreground service di geolocator (notifica + wakelock
  della CPU), iOS i background location updates. Basta il permesso "Mentre usi l'app".
- **Telefono bloccato**: se durante la corsa c'era Orma aperta, sopra il blocco restano ritmo,
  distanza, tempo, cadenza e battito colorato secondo la zona, senza pulsanti (`lock_view.dart`,
  `LockScreen.kt`). Con un'altra app davanti ci sono gli stessi tre numeri nella notifica
  (`run_notification.dart`, `RunNotification.kt`).
- **Recupero**: la corsa viene salvata ogni 10 s. Se il sistema chiude l'app, al riavvio si
  può riprendere, salvare o eliminare.
- **Mappa**: dal 1° dicembre 2026 CARTO richiede una chiave API (gratuita per uso personale,
  fino a 5 milioni di tile al mese: <https://carto.com/basemaps/apikey>). Si inserisce in
  Impostazioni → Mappa, oppure in build con `--dart-define=CARTO_KEY=...`. Senza chiave la mappa
  mostra solo la traccia su nero. Le tile viste restano in cache (fino a 600 MB) per 30 giorni, il massimo
  ammesso da CARTO; all'avvio l'app cancella le più vecchie, e tutte se si toglie la chiave.
- **Icona**: sorgenti in `assets/icon/` (dal disegno `design/icons/12-piede-salto.svg`),
  rigenerate con `dart run flutter_launcher_icons`. Il primo piano Android è ingrandito perché
  il generatore aggiunge un margine del 16%.

## Statistiche

- **Riepilogo**: settimana (da lunedì) e mese in corso, km delle ultime 12 settimane.
- **Record**: miglior tempo su 1, 5, 10 km, mezza e maratona, anche dentro una corsa più
  lunga (finestra scorrevole sul tempo in movimento, tabella `efforts` calcolata in modo
  pigro). Per le corse senza traccia si usano i parziali per km. Avviso vocale in corsa.
- **Dislivello**: quota GPS (MSL su Android 14+) smussata su ±40 m, conteggio con isteresi
  di 3 m.
- **Fascia cardio**: profilo Bluetooth standard Heart Rate (0x180D/0x2A37), quindi Polar,
  Coospo, Garmin, Wahoo… (`flutter_blue_plus` 1.34, BSD: la 2.x va in conflitto con
  `wakelock_plus` per `dbus`). Collegata con l'app in primo piano o durante la corsa, si
  ricollega da sola. Battito salvato nei punti (`points.hr`), zone da % della FC massima,
  esportato nel GPX con l'estensione Garmin.
- **Cadenza**: passi al minuto sugli ultimi ~10 s dal sensore di passi del telefono
  (`TYPE_STEP_DETECTOR`, `StepStream.kt`; permesso "Attività fisica"). Attivo solo durante la
  corsa, salvata nei punti (`points.cad`). Senza permesso la corsa si registra comunque.
  Solo Android per ora.

## Pronto per le aggiunte future

- **Sync NocoDB**: `data/sync/sync_service.dart` (interfaccia). Lo schema ha già `uuid`,
  `updated_at`, `synced_at`, `remote_id`; il repository ha `listUnsynced()` / `markSynced()`.
  Basta aggiungere `flutter_secure_storage` per URL e token, più un'implementazione REST.
- **Mappa PMTiles offline**: implementare `MapTileSource` (`services/map/map_tile_source.dart`)
  e sostituirla in `mapTileSourceProvider`.
- **Percorsi simili**: ogni corsa salva partenza, arrivo e riquadro geografico (indici per
  filtrare i candidati prima di confrontare le tracce).

## Note

- `compileSdk = 37` (richiesto da permission_handler 13); il target resta quello di Flutter.
- `geolocator` è fermo alla 14.0.1: la 14.2.0 va in conflitto con `wakelock_plus` (dbus, solo Linux).
- iOS è configurato (Info.plist, testi dei permessi IT/EN, background `location` e `audio`),
  ma va compilato su un Mac con Xcode.
- Mappa: © OpenStreetMap contributors © CARTO.

## Sincronizzazione con NocoDB

Impostazioni → SINCRONIZZAZIONE: indirizzo del proprio NocoDB, token API
(Account → Tokens), base e nome della tabella delle corse (predefinito
"Orma corse"). Orma crea le tabelle se mancano, o aggiunge solo le colonne
mancanti:

| Tabella | Una riga per | Collegamento |
|---|---|---|
| Orma corse | corsa (riepilogo, ritmo, battito e zone, cadenza, dislivello, sforzo, nota, scarpe, polilinea) | `uuid` |
| Orma punti | punto GPS (tempo, posizione, quota, velocità, battito, cadenza, precisione, tratto) | `run_uuid` |
| Orma parziali | km (tempo, ritmo, battito medio, dislivello) | `run_uuid` |
| Orma scarpe | paio (km totali, soglia, ritirate) | `shoe_id` |

Le corse sono riconosciute dall'`uuid`: modificare una corsa aggiorna la
riga, reinstallare l'app non crea doppioni. Punti e parziali si inviano una
volta (a blocchi di 100, il massimo di NocoDB) e si rifanno da capo solo se
su NocoDB sono incompleti. Al primo collegamento, e quando l'app inizia a
inviare dati nuovi, si ricontrolla tutto lo storico. Il telefono invia soltanto,
il PC scarica soltanto. Eliminare una corsa sul telefono la elimina anche da
NocoDB, con punti e parziali.
Il token è salvato nel portachiavi del sistema (flutter_secure_storage).

Prova contro un NocoDB vero (es. `docker run -p 18080:8080 nocodb/nocodb`):

```sh
ORMA_NOCODB_URL=http://localhost:18080 ORMA_NOCODB_TOKEN=… flutter test test/services/sync
```

## Sito

HTML e CSS semplici in `site/` (italiano, e inglese in `site/en/`), senza risorse esterne. A ogni
push su `main` che tocca il sito o l'app, `.github/workflows/site.yml` compila la demo e pubblica
tutto su GitHub Pages. Per vederlo in locale: `python3 -m http.server -d site`.

La **demo** (`/demo`) è la versione per PC compilata per il browser (`lib/main_demo.dart`, pagina in
`web/`), con corse e strade in `web/data/`. Non usa rete, file o memoria del browser.

```sh
flutter build web --release -t lib/main_demo.dart --no-web-resources-cdn -o site/demo
```

Le schermate usano percorsi e dati inventati, su strade disegnate dai dati di OpenStreetMap:
non metterci corse vere né mappe CARTO. Se cambia ciò che l'app salva o invia, aggiorna la
pagina sulla privacy in entrambe le lingue.

## Licenza

Codice sotto licenza [MIT](LICENSE). Mappe, carattere e librerie hanno le proprie licenze:
vedi [THIRD_PARTY.md](THIRD_PARTY.md).
