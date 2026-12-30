// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Italian (`it`).
class AppLocalizationsIt extends AppLocalizations {
  AppLocalizationsIt([String locale = 'it']) : super(locale);

  @override
  String get appTitle => 'Orma';

  @override
  String get start => 'START';

  @override
  String get history => 'STORICO';

  @override
  String get settings => 'IMPOSTAZIONI';

  @override
  String get time => 'TEMPO';

  @override
  String get distance => 'DISTANZA';

  @override
  String get pace => 'RITMO';

  @override
  String get speed => 'VELOCITÀ';

  @override
  String get paceUnit => 'min/km';

  @override
  String get speedUnit => 'km/h';

  @override
  String get distanceUnit => 'km';

  @override
  String get notificationTitle => 'Orma · corsa in registrazione';

  @override
  String get notificationText =>
      'Il GPS registra il percorso anche a schermo spento.';

  @override
  String get notificationChannel => 'Registrazione corsa';

  @override
  String voiceKm(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count chilometri',
      one: '1 chilometro',
    );
    return '$_temp0';
  }

  @override
  String voiceHours(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count ore',
      one: '1 ora',
    );
    return '$_temp0';
  }

  @override
  String voiceMinutes(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count minuti',
      one: '1 minuto',
    );
    return '$_temp0';
  }

  @override
  String voiceSeconds(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count secondi',
      one: '1 secondo',
    );
    return '$_temp0';
  }

  @override
  String get voiceAnd => ' e ';

  @override
  String voicePace(String duration) {
    return '$duration al chilometro';
  }

  @override
  String voiceSplit(String distance, String time, String pace) {
    return '$distance. Tempo: $time. Ritmo dell\'ultimo chilometro: $pace.';
  }

  @override
  String get statusRunning => 'IN CORSA';

  @override
  String get statusPaused => 'IN PAUSA';

  @override
  String get statusAutoPaused => 'PAUSA AUTO';

  @override
  String get holdToPause => 'TIENI PREMUTO PER LA PAUSA';

  @override
  String get holdToStop => 'TIENI PREMUTO PER FERMARE';

  @override
  String get pauseAction => 'PAUSA';

  @override
  String get resume => 'RIPRENDI';

  @override
  String get stop => 'STOP';

  @override
  String get gpsSearching => 'RICERCA GPS…';

  @override
  String gpsAccuracy(int meters) {
    return 'GPS ±$meters m';
  }

  @override
  String get gpsWeak => 'GPS DEBOLE';

  @override
  String get gpsOff => 'POSIZIONE DISATTIVATA';

  @override
  String get permissionDenied => 'PERMESSO POSIZIONE NEGATO';

  @override
  String get openSettings => 'APRI IMPOSTAZIONI';

  @override
  String get glance => 'COLPO D\'OCCHIO';

  @override
  String get map => 'MAPPA';

  @override
  String get recenter => 'CENTRA';

  @override
  String kmLabel(int km) {
    return 'KM $km';
  }

  @override
  String get backBlocked => 'Per terminare la corsa tieni premuto STOP.';

  @override
  String get recoveryTitle => 'Corsa interrotta';

  @override
  String recoveryBody(String distance, String time) {
    return 'L\'app è stata chiusa durante una corsa ($distance km, $time). Cosa vuoi fare?';
  }

  @override
  String get recoverySave => 'SALVA';

  @override
  String get recoveryDiscard => 'ELIMINA';

  @override
  String get batteryTitle => 'Schermo spento';

  @override
  String get batteryBody =>
      'Per evitare che il sistema fermi il GPS a schermo spento, consenti a Orma di ignorare l\'ottimizzazione della batteria.';

  @override
  String get continueAction => 'CONTINUA';

  @override
  String get notNow => 'NON ORA';

  @override
  String get lastRun => 'ULTIMA CORSA';

  @override
  String get noPointsSaved => 'Nessun punto GPS registrato: corsa non salvata.';

  @override
  String get mapAttribution => '© OpenStreetMap contributors © CARTO';

  @override
  String get locationServiceOff =>
      'La posizione è disattivata. Attivala per registrare la corsa.';

  @override
  String get locationDeniedForever =>
      'Il permesso di posizione è negato. Abilitalo nelle impostazioni dell\'app.';

  @override
  String get locationDenied =>
      'Senza il permesso di posizione Orma non può registrare la corsa.';

  @override
  String get historyEmpty =>
      'Nessuna corsa salvata.\nPremi START per iniziare.';

  @override
  String compareAction(int count) {
    return 'CONFRONTA ($count)';
  }

  @override
  String get selectHint => 'Seleziona da 2 a 4 corse';

  @override
  String get selectMax => 'Puoi confrontare al massimo 4 corse.';

  @override
  String get cancel => 'ANNULLA';

  @override
  String get delete => 'ELIMINA';

  @override
  String get deleteTitle => 'Eliminare la corsa?';

  @override
  String deleteBody(String date) {
    return 'La corsa del $date verrà eliminata definitivamente.';
  }

  @override
  String get deleted => 'Corsa eliminata.';

  @override
  String get avgPace => 'RITMO MEDIO';

  @override
  String get avgSpeed => 'VEL. MEDIA';

  @override
  String get maxSpeed => 'VEL. MAX';

  @override
  String get movingTime => 'TEMPO';

  @override
  String get totalTime => 'TEMPO TOTALE';

  @override
  String get splits => 'PARZIALI';

  @override
  String get splitKm => 'KM';

  @override
  String get speedChart => 'VELOCITÀ';

  @override
  String get startTime => 'PARTENZA';

  @override
  String get exportGpx => 'ESPORTA GPX';

  @override
  String get exportCsv => 'ESPORTA CSV';

  @override
  String get runNotFound => 'Corsa non trovata.';

  @override
  String get noRoute => 'Nessun percorso registrato.';

  @override
  String get compareTitle => 'CONFRONTO';

  @override
  String get summary => 'RIEPILOGO';

  @override
  String get language => 'LINGUA';

  @override
  String get languageSystem => 'SISTEMA';

  @override
  String get voiceAlerts => 'AVVISI VOCALI';

  @override
  String get voiceAlertsHint =>
      'Distanza, tempo e ritmo a intervalli regolari; obiettivo, ritmo bersaglio e record.';

  @override
  String get voiceTest => 'PROVA';

  @override
  String get autoPause => 'PAUSA AUTOMATICA';

  @override
  String get autoPauseHint =>
      'In pausa dopo ~6 s da fermo, riparte dopo ~2 s di movimento.';

  @override
  String get defaultUnit => 'UNITÀ PREDEFINITA';

  @override
  String get unitPace => 'RITMO';

  @override
  String get unitSpeed => 'KM/H';

  @override
  String get screenOff => 'SCHERMO SPENTO';

  @override
  String get batteryOk => 'Orma è esclusa dall\'ottimizzazione batteria.';

  @override
  String get batteryNotOk =>
      'L\'ottimizzazione batteria può fermare il GPS a schermo spento.';

  @override
  String get batteryFix => 'ESCLUDI';

  @override
  String get about => 'INFORMAZIONI';

  @override
  String get aboutText =>
      'Orma registra le corse solo su questo telefono: niente account, niente cloud.';

  @override
  String get gpsNeedsPermission => 'PREMI START PER ATTIVARE IL GPS';

  @override
  String get mapSection => 'MAPPA';

  @override
  String get cartoKeyLabel => 'Chiave API CARTO';

  @override
  String get cartoKeyHint =>
      'Gratuita per uso personale: carto.com/basemaps/apikey. Senza chiave la mappa mostra solo la traccia su nero.';

  @override
  String get cartoKeySaved => 'Chiave salvata.';

  @override
  String get save => 'SALVA';

  @override
  String get dataSection => 'DATI';

  @override
  String get backupHint =>
      'Salva una copia di tutte le corse in un file (Drive, Download…). Il ripristino aggiunge solo le corse che mancano: non cancella mai niente.';

  @override
  String get backupSave => 'SALVA BACKUP';

  @override
  String get backupRestore => 'RIPRISTINA';

  @override
  String get backupSaved => 'Backup salvato.';

  @override
  String get backupFailed => 'Backup non riuscito.';

  @override
  String get restoreInvalid => 'Il file non è un backup di Orma.';

  @override
  String restoreDone(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Aggiunte $count corse.',
      one: 'Aggiunta 1 corsa.',
      zero: 'Nessuna corsa nuova nel backup.',
    );
    return '$_temp0';
  }

  @override
  String get thisWeek => 'QUESTA SETTIMANA';

  @override
  String get lastWeekShort => 'SETT. SCORSA';

  @override
  String runsCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count CORSE',
      one: '1 CORSA',
      zero: 'NESSUNA CORSA',
    );
    return '$_temp0';
  }

  @override
  String lastWeeks(int count) {
    return 'ULTIME $count SETTIMANE';
  }

  @override
  String get records => 'RECORD';

  @override
  String get recordsEmpty => 'Ancora nessun record.\nCorri almeno 1 km.';

  @override
  String get longestRun => 'PIÙ LUNGA';

  @override
  String get halfMarathon => 'MEZZA';

  @override
  String get marathon => 'MARATONA';

  @override
  String get recordBadge => 'RECORD';

  @override
  String voiceRecord(String distance, String time) {
    return 'Nuovo record: $distance in $time.';
  }

  @override
  String voiceDistanceKm(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count chilometri',
      one: '1 chilometro',
    );
    return '$_temp0';
  }

  @override
  String get voiceHalfMarathon => 'mezza maratona';

  @override
  String get voiceMarathon => 'maratona';

  @override
  String get elevationGain => 'SALITA';

  @override
  String get elevationLoss => 'DISCESA';

  @override
  String get elevationChart => 'ALTIMETRIA';

  @override
  String get metersUnit => 'm';

  @override
  String voiceHeartRate(int bpm) {
    return 'Battito $bpm.';
  }

  @override
  String get heartRate => 'BATTITO';

  @override
  String get bpmUnit => 'bpm';

  @override
  String get avgHeartRate => 'BATTITO MEDIO';

  @override
  String get maxHeartRate => 'BATTITO MAX';

  @override
  String get heartRateChart => 'BATTITO';

  @override
  String get cadence => 'CADENZA';

  @override
  String get cadenceUnit => 'passi/min';

  @override
  String get avgCadence => 'CADENZA MEDIA';

  @override
  String get maxCadence => 'CADENZA MAX';

  @override
  String get hrZones => 'ZONE CARDIO';

  @override
  String get hrSection => 'FASCIA CARDIO';

  @override
  String get hrHint =>
      'Fascia Bluetooth (Polar, Coospo, Garmin…): il battito si vede in corsa, si sente negli avvisi e resta nella corsa salvata.';

  @override
  String get hrPair => 'ASSOCIA';

  @override
  String get hrForget => 'DIMENTICA';

  @override
  String get hrConnected => 'Collegata';

  @override
  String get hrDisconnected =>
      'Non collegata: indossala e inumidisci gli elettrodi.';

  @override
  String get hrSearching => 'Ricerca delle fasce…';

  @override
  String get hrNoneFound =>
      'Nessuna fascia trovata. Indossala (si accende col contatto) e riprova.';

  @override
  String get hrRetry => 'RIPROVA';

  @override
  String get hrPermissionDenied =>
      'Serve il permesso Bluetooth (dispositivi nelle vicinanze).';

  @override
  String get maxHrLabel => 'FC massima (bpm)';

  @override
  String get maxHrHint =>
      'Per le zone cardio. Se non la conosci lascia 190 o usa 220 meno l\'età.';

  @override
  String sameRouteTitle(int count) {
    return 'STESSO PERCORSO · $count VOLTE';
  }

  @override
  String get compareShort => 'CONFRONTA';

  @override
  String get thisRun => 'QUESTA';

  @override
  String get fastest => 'LA PIÙ VELOCE';

  @override
  String slowerThanBest(String time) {
    return '$time più lenta della volta migliore.';
  }

  @override
  String moreRuns(int count) {
    return '+ ALTRE $count';
  }

  @override
  String voiceDistanceAlert(String distance, String time, String pace) {
    return '$distance. Tempo: $time. Ritmo dell\'ultimo tratto: $pace.';
  }

  @override
  String voiceTimeAlert(String time, String distance, String pace) {
    return '$time. Distanza: $distance. Ritmo medio: $pace.';
  }

  @override
  String voiceDistanceKmHalf(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count chilometri e mezzo',
      one: '1 chilometro e mezzo',
      zero: 'mezzo chilometro',
    );
    return '$_temp0';
  }

  @override
  String get voiceGoalHalfway => 'Sei a metà dell\'obiettivo.';

  @override
  String get voiceGoalReached => 'Obiettivo raggiunto!';

  @override
  String voiceTooSlow(String pace) {
    return 'Accelera: ritmo $pace.';
  }

  @override
  String voiceTooFast(String pace) {
    return 'Rallenta: ritmo $pace.';
  }

  @override
  String get planAdd => '+ OBIETTIVO';

  @override
  String get goal => 'OBIETTIVO';

  @override
  String get goalNone => 'NESSUNO';

  @override
  String get targetPace => 'RITMO BERSAGLIO';

  @override
  String get targetPaceHint =>
      'Voce e vibrazione se esci dalla fascia per più di 20 s.';

  @override
  String get paceFrom => 'DA';

  @override
  String get paceTo => 'A';

  @override
  String get done => 'FATTO';

  @override
  String get voiceIntervalLabel => 'OGNI';

  @override
  String get goalReachedShort => 'OBIETTIVO RAGGIUNTO';

  @override
  String voiceLapDone(String time, String pace) {
    return 'Tempo: $time. Ritmo: $pace.';
  }

  @override
  String voiceWarmup(String what) {
    return 'Riscaldamento: $what.';
  }

  @override
  String voiceWork(int index, int total, String what) {
    return 'Ripetuta $index di $total: $what. Via!';
  }

  @override
  String voiceRecovery(String what) {
    return 'Recupero: $what.';
  }

  @override
  String voiceCooldown(String what) {
    return 'Defaticamento: $what.';
  }

  @override
  String get voiceWorkoutDone => 'Ripetute finite. Ottimo lavoro!';

  @override
  String voiceMeters(int count) {
    return '$count metri';
  }

  @override
  String get phaseWarmup => 'RISCALDAMENTO';

  @override
  String get phaseWork => 'RIPETUTA';

  @override
  String get phaseRecovery => 'RECUPERO';

  @override
  String get phaseCooldown => 'DEFATICAMENTO';

  @override
  String get phaseDone => 'RIPETUTE FINITE';

  @override
  String get intervals => 'RIPETUTE';

  @override
  String get intervalsHint =>
      'Riscaldamento, ripetute con recupero, defaticamento. Voce e vibrazione a ogni cambio.';

  @override
  String get repeatsLabel => 'QUANTE';

  @override
  String get workLabel => 'LAVORO';

  @override
  String get recoveryLabel => 'RECUPERO';

  @override
  String get warmupLabel => 'RISCALDAMENTO';

  @override
  String get cooldownLabel => 'DEFATICAMENTO';

  @override
  String get lapsTitle => 'RIPETUTE';

  @override
  String intervalsSummary(int count, String work, String recovery) {
    return '$count × $work / $recovery';
  }

  @override
  String get journal => 'DIARIO';

  @override
  String get effort => 'SFORZO';

  @override
  String get noteHint => 'Come è andata? (nota)';

  @override
  String get shoes => 'SCARPE';

  @override
  String get shoeNone => 'Nessuna';

  @override
  String get shoeWorn => 'DA CAMBIARE';

  @override
  String get shoeDefault => 'PREDEFINITE';

  @override
  String get shoeRetired => 'RITIRATE';

  @override
  String get shoeAdd => 'AGGIUNGI SCARPE';

  @override
  String get shoeEdit => 'SCARPE';

  @override
  String get shoeName => 'Nome (es. Pegasus 41)';

  @override
  String get shoeLimit => 'Da cambiare dopo (km)';

  @override
  String get shoeStartKm => 'Km già fatti';

  @override
  String get shoesEmpty =>
      'Aggiungi le tue scarpe con +.\nOrma conta i km di ogni paio e ti avvisa quando è ora di cambiarle.';

  @override
  String get shoesHint => 'Conta i km delle scarpe e avvisa quando cambiarle.';

  @override
  String shoesCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count paia',
      one: '1 paio',
    );
    return '$_temp0';
  }

  @override
  String shoesWornCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count paia da cambiare',
      one: '1 paio da cambiare',
    );
    return '$_temp0';
  }

  @override
  String get rpeEasy => 'Facile';

  @override
  String get rpeModerate => 'Moderato';

  @override
  String get rpeHard => 'Impegnativo';

  @override
  String get rpeVeryHard => 'Molto duro';

  @override
  String get rpeMax => 'Al limite';

  @override
  String get share => 'CONDIVIDI';

  @override
  String get shareImage => 'IMMAGINE';

  @override
  String get importRuns => 'IMPORTA CORSE';

  @override
  String get importHint =>
      'GPX, TCX o FIT da Strava, Garmin, Coros… Si possono scegliere più file.';

  @override
  String get importRunning => 'Importazione…';

  @override
  String importDone(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count corse importate',
      one: '1 corsa importata',
      zero: 'Nessuna corsa importata',
    );
    return '$_temp0';
  }

  @override
  String importDuplicates(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count già presenti',
      one: '1 già presente',
    );
    return '$_temp0';
  }

  @override
  String importFailed(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count file non letti',
      one: '1 file non letto',
    );
    return '$_temp0';
  }

  @override
  String get widgetStart => 'CORRI';

  @override
  String get nocoSection => 'SINCRONIZZAZIONE';

  @override
  String get nocoHint => 'Copia le corse sul tuo NocoDB.';

  @override
  String get nocoIntro =>
      'Orma invia tutti i dati al tuo NocoDB, in quattro tabelle collegate dall\'uuid della corsa: corse (riepilogo, battito e zone, dislivello, nota, scarpe), punti GPS (posizione, quota, velocità e battito secondo per secondo), parziali per km e scarpe. Le corse restano anche sul telefono; se modifichi una corsa la riga si aggiorna. Il primo invio di tutto lo storico può richiedere qualche minuto.';

  @override
  String get nocoUrl => 'Indirizzo di NocoDB';

  @override
  String get nocoToken => 'Token API';

  @override
  String get nocoTokenHint =>
      'Da NocoDB: Impostazioni account → Token → Crea token. Resta salvato in modo protetto sul telefono.';

  @override
  String get nocoCheck => 'VERIFICA';

  @override
  String get nocoChecking => 'VERIFICA…';

  @override
  String get nocoChooseBase => 'BASE';

  @override
  String get nocoNoBases => 'Nessuna base visibile con questo token.';

  @override
  String get nocoTable => 'Tabella';

  @override
  String get nocoTableHint =>
      'Tabella delle corse. Orma crea anche \"Orma punti\", \"Orma parziali\" e \"Orma scarpe\"; se esistono già aggiunge solo le colonne mancanti.';

  @override
  String get nocoSave => 'COLLEGA E SINCRONIZZA';

  @override
  String get nocoServer => 'SERVER';

  @override
  String get nocoBaseTable => 'BASE / TABELLA';

  @override
  String get nocoSyncing => 'Sincronizzazione…';

  @override
  String get nocoNeverSynced => 'Non ancora sincronizzato.';

  @override
  String nocoLastSync(String time, String date) {
    return 'Ultima sincronizzazione: $time, $date';
  }

  @override
  String nocoConnectedTo(String base) {
    return 'Collegato a $base';
  }

  @override
  String get nocoSyncNow => 'SINCRONIZZA ORA';

  @override
  String get nocoAuto => 'AUTOMATICA';

  @override
  String get nocoAutoHint => 'Dopo ogni corsa o modifica, quando c\'è rete.';

  @override
  String get nocoChange => 'MODIFICA';

  @override
  String get nocoDisconnect => 'SCOLLEGA';

  @override
  String get nocoDisconnectHint =>
      'Scollegando, il token viene cancellato dal telefono. Le corse restano sia qui sia su NocoDB.';

  @override
  String get nocoUnreachable =>
      'NocoDB non raggiungibile: controlla indirizzo e rete.';

  @override
  String get nocoUnauthorized => 'Token non valido o senza permessi.';

  @override
  String get nocoNotFound => 'Base o tabella non trovata su NocoDB.';

  @override
  String get nocoServerError => 'NocoDB ha risposto con un errore.';

  @override
  String get nocoInsecure =>
      'Indirizzo http: il token viaggia in chiaro. Va bene solo sulla rete di casa.';

  @override
  String get openBackup => 'APRI BACKUP';

  @override
  String get desktopWelcome => 'Nessuna corsa su questo PC.';

  @override
  String get desktopWelcomeHint =>
      'Collega il NocoDB su cui il telefono invia le corse. In alternativa apri un backup: sul telefono Impostazioni → Dati → Salva backup, poi copia il file qui.';

  @override
  String updateAdded(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count corse nuove',
      one: '1 corsa nuova',
    );
    return '$_temp0';
  }

  @override
  String updateUpdated(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count aggiornate',
      one: '1 aggiornata',
    );
    return '$_temp0';
  }

  @override
  String get updateNothing => 'Era già tutto aggiornato.';

  @override
  String get missingTitle => 'CORSE NON NEL BACKUP';

  @override
  String missingBody(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count corse di questo PC non sono nel backup',
      one: '1 corsa di questo PC non è nel backup',
    );
    return '$_temp0. Se le hai cancellate sul telefono puoi toglierle anche da qui; se il backup è vecchio, tienile.';
  }

  @override
  String get missingKeep => 'TIENI';

  @override
  String get missingRemove => 'TOGLI DAL PC';

  @override
  String get altitude => 'QUOTA';

  @override
  String get clockTime => 'ORA';

  @override
  String get plainTrack => 'TRACCIA';

  @override
  String get section => 'TRATTO';

  @override
  String get clearSection => 'Togli la selezione (Esc)';

  @override
  String get fitMap => 'Inquadra';

  @override
  String get zoomIn => 'Ingrandisci';

  @override
  String get zoomOut => 'Riduci';

  @override
  String get chartsHint =>
      'TRASCINA: TRATTO · ROTELLINA: ZOOM · MAIUSC + ROTELLINA: SCORRI';

  @override
  String get paletteGreys => 'GRIGI';

  @override
  String get paletteColors => 'COLORI';

  @override
  String get showAll => 'TUTTO';

  @override
  String get compareHint => 'CTRL + CLIC PER CONFRONTARE';

  @override
  String get stepLength => 'LUNGH. PASSO';

  @override
  String get cmUnit => 'cm';

  @override
  String get halvesTitle => 'PRIMA E SECONDA METÀ';

  @override
  String get halvesFirst => 'PRIMA';

  @override
  String get halvesSecond => 'SECONDA';

  @override
  String get halvesHint => 'Esclusi i primi 2 minuti.';

  @override
  String get halvesSteady => 'Andatura costante';

  @override
  String halvesSlower(int percent) {
    return 'Nella seconda metà rallenti di circa il $percent%';
  }

  @override
  String halvesFaster(int percent) {
    return 'Nella seconda metà acceleri di circa il $percent%';
  }

  @override
  String get halvesUnsure =>
      'Differenza incerta: distanza e velocità GPS non concordano.';

  @override
  String get stepShorter => 'passo più corto';

  @override
  String get stepLonger => 'passo più lungo';

  @override
  String get cadenceLower => 'meno passi al minuto';

  @override
  String get cadenceHigher => 'più passi al minuto';

  @override
  String get stepAndCadenceLower => 'passo più corto e meno passi al minuto';

  @override
  String get stepAndCadenceHigher => 'passo più lungo e più passi al minuto';

  @override
  String get nocoPcHint => 'Scarica le corse dal tuo NocoDB.';

  @override
  String get nocoPcIntro =>
      'Collega lo stesso NocoDB del telefono: Orma scarica corse, tracce e scarpe. Da qui legge soltanto, su NocoDB non cambia niente.';

  @override
  String get nocoPcTokenHint =>
      'Da NocoDB: Impostazioni account → Token → Crea token. Resta in un file che solo il tuo utente può leggere.';

  @override
  String get nocoPcTableHint =>
      'Tabella delle corse, la stessa impostata sul telefono.';

  @override
  String get nocoPcSave => 'COLLEGA E SCARICA';

  @override
  String get nocoPcSyncNow => 'SCARICA ORA';

  @override
  String get nocoPcAutoHint => 'A ogni avvio dell\'app.';

  @override
  String get nocoPcDisconnectHint =>
      'Scollegando, il token viene cancellato da questo PC. Le corse già scaricate restano.';

  @override
  String nocoPcProgress(int n, int total) {
    return 'Scarico la corsa $n di $total…';
  }

  @override
  String get nocoPcConnect => 'COLLEGA NOCODB';

  @override
  String get nocoPcRefresh => 'Aggiorna da NocoDB (F5)';

  @override
  String nocoPcIncomplete(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count corse ancora in arrivo dal telefono',
      one: '1 corsa ancora in arrivo dal telefono',
    );
    return '$_temp0';
  }

  @override
  String get nocoGoneTitle => 'CORSE NON PIÙ SU NOCODB';

  @override
  String nocoGoneBody(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count corse di questo PC non sono più su NocoDB',
      one: '1 corsa di questo PC non è più su NocoDB',
    );
    return '$_temp0: di solito perché eliminate sul telefono. Le togli anche da qui?';
  }

  @override
  String get lockPhone => 'TELEFONO BLOCCATO';
}
