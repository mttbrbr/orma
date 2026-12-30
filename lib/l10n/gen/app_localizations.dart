import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:intl/intl.dart' as intl;

import 'app_localizations_en.dart';
import 'app_localizations_it.dart';

// ignore_for_file: type=lint

/// Callers can lookup localized strings with an instance of AppLocalizations
/// returned by `AppLocalizations.of(context)`.
///
/// Applications need to include `AppLocalizations.delegate()` in their app's
/// `localizationDelegates` list, and the locales they support in the app's
/// `supportedLocales` list. For example:
///
/// ```dart
/// import 'gen/app_localizations.dart';
///
/// return MaterialApp(
///   localizationsDelegates: AppLocalizations.localizationsDelegates,
///   supportedLocales: AppLocalizations.supportedLocales,
///   home: MyApplicationHome(),
/// );
/// ```
///
/// ## Update pubspec.yaml
///
/// Please make sure to update your pubspec.yaml to include the following
/// packages:
///
/// ```yaml
/// dependencies:
///   # Internationalization support.
///   flutter_localizations:
///     sdk: flutter
///   intl: any # Use the pinned version from flutter_localizations
///
///   # Rest of dependencies
/// ```
///
/// ## iOS Applications
///
/// iOS applications define key application metadata, including supported
/// locales, in an Info.plist file that is built into the application bundle.
/// To configure the locales supported by your app, you’ll need to edit this
/// file.
///
/// First, open your project’s ios/Runner.xcworkspace Xcode workspace file.
/// Then, in the Project Navigator, open the Info.plist file under the Runner
/// project’s Runner folder.
///
/// Next, select the Information Property List item, select Add Item from the
/// Editor menu, then select Localizations from the pop-up menu.
///
/// Select and expand the newly-created Localizations item then, for each
/// locale your application supports, add a new item and select the locale
/// you wish to add from the pop-up menu in the Value field. This list should
/// be consistent with the languages listed in the AppLocalizations.supportedLocales
/// property.
abstract class AppLocalizations {
  AppLocalizations(String locale)
    : localeName = intl.Intl.canonicalizedLocale(locale.toString());

  final String localeName;

  static AppLocalizations of(BuildContext context) {
    return Localizations.of<AppLocalizations>(context, AppLocalizations)!;
  }

  static const LocalizationsDelegate<AppLocalizations> delegate =
      _AppLocalizationsDelegate();

  /// A list of this localizations delegate along with the default localizations
  /// delegates.
  ///
  /// Returns a list of localizations delegates containing this delegate along with
  /// GlobalMaterialLocalizations.delegate, GlobalCupertinoLocalizations.delegate,
  /// and GlobalWidgetsLocalizations.delegate.
  ///
  /// Additional delegates can be added by appending to this list in
  /// MaterialApp. This list does not have to be used at all if a custom list
  /// of delegates is preferred or required.
  static const List<LocalizationsDelegate<dynamic>> localizationsDelegates =
      <LocalizationsDelegate<dynamic>>[
        delegate,
        GlobalMaterialLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
      ];

  /// A list of this localizations delegate's supported locales.
  static const List<Locale> supportedLocales = <Locale>[
    Locale('en'),
    Locale('it'),
  ];

  /// No description provided for @appTitle.
  ///
  /// In it, this message translates to:
  /// **'Orma'**
  String get appTitle;

  /// No description provided for @start.
  ///
  /// In it, this message translates to:
  /// **'START'**
  String get start;

  /// No description provided for @history.
  ///
  /// In it, this message translates to:
  /// **'STORICO'**
  String get history;

  /// No description provided for @settings.
  ///
  /// In it, this message translates to:
  /// **'IMPOSTAZIONI'**
  String get settings;

  /// No description provided for @time.
  ///
  /// In it, this message translates to:
  /// **'TEMPO'**
  String get time;

  /// No description provided for @distance.
  ///
  /// In it, this message translates to:
  /// **'DISTANZA'**
  String get distance;

  /// No description provided for @pace.
  ///
  /// In it, this message translates to:
  /// **'RITMO'**
  String get pace;

  /// No description provided for @speed.
  ///
  /// In it, this message translates to:
  /// **'VELOCITÀ'**
  String get speed;

  /// No description provided for @paceUnit.
  ///
  /// In it, this message translates to:
  /// **'min/km'**
  String get paceUnit;

  /// No description provided for @speedUnit.
  ///
  /// In it, this message translates to:
  /// **'km/h'**
  String get speedUnit;

  /// No description provided for @distanceUnit.
  ///
  /// In it, this message translates to:
  /// **'km'**
  String get distanceUnit;

  /// No description provided for @notificationTitle.
  ///
  /// In it, this message translates to:
  /// **'Orma · corsa in registrazione'**
  String get notificationTitle;

  /// No description provided for @notificationText.
  ///
  /// In it, this message translates to:
  /// **'Il GPS registra il percorso anche a schermo spento.'**
  String get notificationText;

  /// No description provided for @notificationChannel.
  ///
  /// In it, this message translates to:
  /// **'Registrazione corsa'**
  String get notificationChannel;

  /// No description provided for @voiceKm.
  ///
  /// In it, this message translates to:
  /// **'{count, plural, =1{1 chilometro} other{{count} chilometri}}'**
  String voiceKm(int count);

  /// No description provided for @voiceHours.
  ///
  /// In it, this message translates to:
  /// **'{count, plural, =1{1 ora} other{{count} ore}}'**
  String voiceHours(int count);

  /// No description provided for @voiceMinutes.
  ///
  /// In it, this message translates to:
  /// **'{count, plural, =1{1 minuto} other{{count} minuti}}'**
  String voiceMinutes(int count);

  /// No description provided for @voiceSeconds.
  ///
  /// In it, this message translates to:
  /// **'{count, plural, =1{1 secondo} other{{count} secondi}}'**
  String voiceSeconds(int count);

  /// No description provided for @voiceAnd.
  ///
  /// In it, this message translates to:
  /// **' e '**
  String get voiceAnd;

  /// No description provided for @voicePace.
  ///
  /// In it, this message translates to:
  /// **'{duration} al chilometro'**
  String voicePace(String duration);

  /// Annuncio vocale a ogni km.
  ///
  /// In it, this message translates to:
  /// **'{distance}. Tempo: {time}. Ritmo dell\'ultimo chilometro: {pace}.'**
  String voiceSplit(String distance, String time, String pace);

  /// No description provided for @statusRunning.
  ///
  /// In it, this message translates to:
  /// **'IN CORSA'**
  String get statusRunning;

  /// No description provided for @statusPaused.
  ///
  /// In it, this message translates to:
  /// **'IN PAUSA'**
  String get statusPaused;

  /// No description provided for @statusAutoPaused.
  ///
  /// In it, this message translates to:
  /// **'PAUSA AUTO'**
  String get statusAutoPaused;

  /// No description provided for @holdToPause.
  ///
  /// In it, this message translates to:
  /// **'TIENI PREMUTO PER LA PAUSA'**
  String get holdToPause;

  /// No description provided for @holdToStop.
  ///
  /// In it, this message translates to:
  /// **'TIENI PREMUTO PER FERMARE'**
  String get holdToStop;

  /// No description provided for @pauseAction.
  ///
  /// In it, this message translates to:
  /// **'PAUSA'**
  String get pauseAction;

  /// No description provided for @resume.
  ///
  /// In it, this message translates to:
  /// **'RIPRENDI'**
  String get resume;

  /// No description provided for @stop.
  ///
  /// In it, this message translates to:
  /// **'STOP'**
  String get stop;

  /// No description provided for @gpsSearching.
  ///
  /// In it, this message translates to:
  /// **'RICERCA GPS…'**
  String get gpsSearching;

  /// No description provided for @gpsAccuracy.
  ///
  /// In it, this message translates to:
  /// **'GPS ±{meters} m'**
  String gpsAccuracy(int meters);

  /// No description provided for @gpsWeak.
  ///
  /// In it, this message translates to:
  /// **'GPS DEBOLE'**
  String get gpsWeak;

  /// No description provided for @gpsOff.
  ///
  /// In it, this message translates to:
  /// **'POSIZIONE DISATTIVATA'**
  String get gpsOff;

  /// No description provided for @permissionDenied.
  ///
  /// In it, this message translates to:
  /// **'PERMESSO POSIZIONE NEGATO'**
  String get permissionDenied;

  /// No description provided for @openSettings.
  ///
  /// In it, this message translates to:
  /// **'APRI IMPOSTAZIONI'**
  String get openSettings;

  /// No description provided for @glance.
  ///
  /// In it, this message translates to:
  /// **'COLPO D\'OCCHIO'**
  String get glance;

  /// No description provided for @map.
  ///
  /// In it, this message translates to:
  /// **'MAPPA'**
  String get map;

  /// No description provided for @recenter.
  ///
  /// In it, this message translates to:
  /// **'CENTRA'**
  String get recenter;

  /// No description provided for @kmLabel.
  ///
  /// In it, this message translates to:
  /// **'KM {km}'**
  String kmLabel(int km);

  /// No description provided for @backBlocked.
  ///
  /// In it, this message translates to:
  /// **'Per terminare la corsa tieni premuto STOP.'**
  String get backBlocked;

  /// No description provided for @recoveryTitle.
  ///
  /// In it, this message translates to:
  /// **'Corsa interrotta'**
  String get recoveryTitle;

  /// No description provided for @recoveryBody.
  ///
  /// In it, this message translates to:
  /// **'L\'app è stata chiusa durante una corsa ({distance} km, {time}). Cosa vuoi fare?'**
  String recoveryBody(String distance, String time);

  /// No description provided for @recoverySave.
  ///
  /// In it, this message translates to:
  /// **'SALVA'**
  String get recoverySave;

  /// No description provided for @recoveryDiscard.
  ///
  /// In it, this message translates to:
  /// **'ELIMINA'**
  String get recoveryDiscard;

  /// No description provided for @batteryTitle.
  ///
  /// In it, this message translates to:
  /// **'Schermo spento'**
  String get batteryTitle;

  /// No description provided for @batteryBody.
  ///
  /// In it, this message translates to:
  /// **'Per evitare che il sistema fermi il GPS a schermo spento, consenti a Orma di ignorare l\'ottimizzazione della batteria.'**
  String get batteryBody;

  /// No description provided for @continueAction.
  ///
  /// In it, this message translates to:
  /// **'CONTINUA'**
  String get continueAction;

  /// No description provided for @notNow.
  ///
  /// In it, this message translates to:
  /// **'NON ORA'**
  String get notNow;

  /// No description provided for @lastRun.
  ///
  /// In it, this message translates to:
  /// **'ULTIMA CORSA'**
  String get lastRun;

  /// No description provided for @noPointsSaved.
  ///
  /// In it, this message translates to:
  /// **'Nessun punto GPS registrato: corsa non salvata.'**
  String get noPointsSaved;

  /// No description provided for @mapAttribution.
  ///
  /// In it, this message translates to:
  /// **'© OpenStreetMap contributors © CARTO'**
  String get mapAttribution;

  /// No description provided for @locationServiceOff.
  ///
  /// In it, this message translates to:
  /// **'La posizione è disattivata. Attivala per registrare la corsa.'**
  String get locationServiceOff;

  /// No description provided for @locationDeniedForever.
  ///
  /// In it, this message translates to:
  /// **'Il permesso di posizione è negato. Abilitalo nelle impostazioni dell\'app.'**
  String get locationDeniedForever;

  /// No description provided for @locationDenied.
  ///
  /// In it, this message translates to:
  /// **'Senza il permesso di posizione Orma non può registrare la corsa.'**
  String get locationDenied;

  /// No description provided for @historyEmpty.
  ///
  /// In it, this message translates to:
  /// **'Nessuna corsa salvata.\nPremi START per iniziare.'**
  String get historyEmpty;

  /// No description provided for @compareAction.
  ///
  /// In it, this message translates to:
  /// **'CONFRONTA ({count})'**
  String compareAction(int count);

  /// No description provided for @selectHint.
  ///
  /// In it, this message translates to:
  /// **'Seleziona da 2 a 4 corse'**
  String get selectHint;

  /// No description provided for @selectMax.
  ///
  /// In it, this message translates to:
  /// **'Puoi confrontare al massimo 4 corse.'**
  String get selectMax;

  /// No description provided for @cancel.
  ///
  /// In it, this message translates to:
  /// **'ANNULLA'**
  String get cancel;

  /// No description provided for @delete.
  ///
  /// In it, this message translates to:
  /// **'ELIMINA'**
  String get delete;

  /// No description provided for @deleteTitle.
  ///
  /// In it, this message translates to:
  /// **'Eliminare la corsa?'**
  String get deleteTitle;

  /// No description provided for @deleteBody.
  ///
  /// In it, this message translates to:
  /// **'La corsa del {date} verrà eliminata definitivamente.'**
  String deleteBody(String date);

  /// No description provided for @deleted.
  ///
  /// In it, this message translates to:
  /// **'Corsa eliminata.'**
  String get deleted;

  /// No description provided for @avgPace.
  ///
  /// In it, this message translates to:
  /// **'RITMO MEDIO'**
  String get avgPace;

  /// No description provided for @avgSpeed.
  ///
  /// In it, this message translates to:
  /// **'VEL. MEDIA'**
  String get avgSpeed;

  /// No description provided for @maxSpeed.
  ///
  /// In it, this message translates to:
  /// **'VEL. MAX'**
  String get maxSpeed;

  /// No description provided for @movingTime.
  ///
  /// In it, this message translates to:
  /// **'TEMPO'**
  String get movingTime;

  /// No description provided for @totalTime.
  ///
  /// In it, this message translates to:
  /// **'TEMPO TOTALE'**
  String get totalTime;

  /// No description provided for @splits.
  ///
  /// In it, this message translates to:
  /// **'PARZIALI'**
  String get splits;

  /// No description provided for @splitKm.
  ///
  /// In it, this message translates to:
  /// **'KM'**
  String get splitKm;

  /// No description provided for @speedChart.
  ///
  /// In it, this message translates to:
  /// **'VELOCITÀ'**
  String get speedChart;

  /// No description provided for @startTime.
  ///
  /// In it, this message translates to:
  /// **'PARTENZA'**
  String get startTime;

  /// No description provided for @exportGpx.
  ///
  /// In it, this message translates to:
  /// **'ESPORTA GPX'**
  String get exportGpx;

  /// No description provided for @exportCsv.
  ///
  /// In it, this message translates to:
  /// **'ESPORTA CSV'**
  String get exportCsv;

  /// No description provided for @runNotFound.
  ///
  /// In it, this message translates to:
  /// **'Corsa non trovata.'**
  String get runNotFound;

  /// No description provided for @noRoute.
  ///
  /// In it, this message translates to:
  /// **'Nessun percorso registrato.'**
  String get noRoute;

  /// No description provided for @compareTitle.
  ///
  /// In it, this message translates to:
  /// **'CONFRONTO'**
  String get compareTitle;

  /// No description provided for @summary.
  ///
  /// In it, this message translates to:
  /// **'RIEPILOGO'**
  String get summary;

  /// No description provided for @language.
  ///
  /// In it, this message translates to:
  /// **'LINGUA'**
  String get language;

  /// No description provided for @languageSystem.
  ///
  /// In it, this message translates to:
  /// **'SISTEMA'**
  String get languageSystem;

  /// No description provided for @voiceAlerts.
  ///
  /// In it, this message translates to:
  /// **'AVVISI VOCALI'**
  String get voiceAlerts;

  /// No description provided for @voiceAlertsHint.
  ///
  /// In it, this message translates to:
  /// **'Distanza, tempo e ritmo a intervalli regolari; obiettivo, ritmo bersaglio e record.'**
  String get voiceAlertsHint;

  /// No description provided for @voiceTest.
  ///
  /// In it, this message translates to:
  /// **'PROVA'**
  String get voiceTest;

  /// No description provided for @autoPause.
  ///
  /// In it, this message translates to:
  /// **'PAUSA AUTOMATICA'**
  String get autoPause;

  /// No description provided for @autoPauseHint.
  ///
  /// In it, this message translates to:
  /// **'In pausa dopo ~6 s da fermo, riparte dopo ~2 s di movimento.'**
  String get autoPauseHint;

  /// No description provided for @defaultUnit.
  ///
  /// In it, this message translates to:
  /// **'UNITÀ PREDEFINITA'**
  String get defaultUnit;

  /// No description provided for @unitPace.
  ///
  /// In it, this message translates to:
  /// **'RITMO'**
  String get unitPace;

  /// No description provided for @unitSpeed.
  ///
  /// In it, this message translates to:
  /// **'KM/H'**
  String get unitSpeed;

  /// No description provided for @screenOff.
  ///
  /// In it, this message translates to:
  /// **'SCHERMO SPENTO'**
  String get screenOff;

  /// No description provided for @batteryOk.
  ///
  /// In it, this message translates to:
  /// **'Orma è esclusa dall\'ottimizzazione batteria.'**
  String get batteryOk;

  /// No description provided for @batteryNotOk.
  ///
  /// In it, this message translates to:
  /// **'L\'ottimizzazione batteria può fermare il GPS a schermo spento.'**
  String get batteryNotOk;

  /// No description provided for @batteryFix.
  ///
  /// In it, this message translates to:
  /// **'ESCLUDI'**
  String get batteryFix;

  /// No description provided for @about.
  ///
  /// In it, this message translates to:
  /// **'INFORMAZIONI'**
  String get about;

  /// No description provided for @aboutText.
  ///
  /// In it, this message translates to:
  /// **'Orma registra le corse solo su questo telefono: niente account, niente cloud.'**
  String get aboutText;

  /// No description provided for @gpsNeedsPermission.
  ///
  /// In it, this message translates to:
  /// **'PREMI START PER ATTIVARE IL GPS'**
  String get gpsNeedsPermission;

  /// No description provided for @mapSection.
  ///
  /// In it, this message translates to:
  /// **'MAPPA'**
  String get mapSection;

  /// No description provided for @cartoKeyLabel.
  ///
  /// In it, this message translates to:
  /// **'Chiave API CARTO'**
  String get cartoKeyLabel;

  /// No description provided for @cartoKeyHint.
  ///
  /// In it, this message translates to:
  /// **'Gratuita per uso personale: carto.com/basemaps/apikey. Senza chiave la mappa mostra solo la traccia su nero.'**
  String get cartoKeyHint;

  /// No description provided for @cartoKeySaved.
  ///
  /// In it, this message translates to:
  /// **'Chiave salvata.'**
  String get cartoKeySaved;

  /// No description provided for @save.
  ///
  /// In it, this message translates to:
  /// **'SALVA'**
  String get save;

  /// No description provided for @dataSection.
  ///
  /// In it, this message translates to:
  /// **'DATI'**
  String get dataSection;

  /// No description provided for @backupHint.
  ///
  /// In it, this message translates to:
  /// **'Salva una copia di tutte le corse in un file (Drive, Download…). Il ripristino aggiunge solo le corse che mancano: non cancella mai niente.'**
  String get backupHint;

  /// No description provided for @backupSave.
  ///
  /// In it, this message translates to:
  /// **'SALVA BACKUP'**
  String get backupSave;

  /// No description provided for @backupRestore.
  ///
  /// In it, this message translates to:
  /// **'RIPRISTINA'**
  String get backupRestore;

  /// No description provided for @backupSaved.
  ///
  /// In it, this message translates to:
  /// **'Backup salvato.'**
  String get backupSaved;

  /// No description provided for @backupFailed.
  ///
  /// In it, this message translates to:
  /// **'Backup non riuscito.'**
  String get backupFailed;

  /// No description provided for @restoreInvalid.
  ///
  /// In it, this message translates to:
  /// **'Il file non è un backup di Orma.'**
  String get restoreInvalid;

  /// No description provided for @restoreDone.
  ///
  /// In it, this message translates to:
  /// **'{count, plural, =0{Nessuna corsa nuova nel backup.} =1{Aggiunta 1 corsa.} other{Aggiunte {count} corse.}}'**
  String restoreDone(int count);

  /// No description provided for @thisWeek.
  ///
  /// In it, this message translates to:
  /// **'QUESTA SETTIMANA'**
  String get thisWeek;

  /// No description provided for @lastWeekShort.
  ///
  /// In it, this message translates to:
  /// **'SETT. SCORSA'**
  String get lastWeekShort;

  /// No description provided for @runsCount.
  ///
  /// In it, this message translates to:
  /// **'{count, plural, =0{NESSUNA CORSA} =1{1 CORSA} other{{count} CORSE}}'**
  String runsCount(int count);

  /// No description provided for @lastWeeks.
  ///
  /// In it, this message translates to:
  /// **'ULTIME {count} SETTIMANE'**
  String lastWeeks(int count);

  /// No description provided for @records.
  ///
  /// In it, this message translates to:
  /// **'RECORD'**
  String get records;

  /// No description provided for @recordsEmpty.
  ///
  /// In it, this message translates to:
  /// **'Ancora nessun record.\nCorri almeno 1 km.'**
  String get recordsEmpty;

  /// No description provided for @longestRun.
  ///
  /// In it, this message translates to:
  /// **'PIÙ LUNGA'**
  String get longestRun;

  /// No description provided for @halfMarathon.
  ///
  /// In it, this message translates to:
  /// **'MEZZA'**
  String get halfMarathon;

  /// No description provided for @marathon.
  ///
  /// In it, this message translates to:
  /// **'MARATONA'**
  String get marathon;

  /// No description provided for @recordBadge.
  ///
  /// In it, this message translates to:
  /// **'RECORD'**
  String get recordBadge;

  /// No description provided for @voiceRecord.
  ///
  /// In it, this message translates to:
  /// **'Nuovo record: {distance} in {time}.'**
  String voiceRecord(String distance, String time);

  /// No description provided for @voiceDistanceKm.
  ///
  /// In it, this message translates to:
  /// **'{count, plural, =1{1 chilometro} other{{count} chilometri}}'**
  String voiceDistanceKm(int count);

  /// No description provided for @voiceHalfMarathon.
  ///
  /// In it, this message translates to:
  /// **'mezza maratona'**
  String get voiceHalfMarathon;

  /// No description provided for @voiceMarathon.
  ///
  /// In it, this message translates to:
  /// **'maratona'**
  String get voiceMarathon;

  /// No description provided for @elevationGain.
  ///
  /// In it, this message translates to:
  /// **'SALITA'**
  String get elevationGain;

  /// No description provided for @elevationLoss.
  ///
  /// In it, this message translates to:
  /// **'DISCESA'**
  String get elevationLoss;

  /// No description provided for @elevationChart.
  ///
  /// In it, this message translates to:
  /// **'ALTIMETRIA'**
  String get elevationChart;

  /// No description provided for @metersUnit.
  ///
  /// In it, this message translates to:
  /// **'m'**
  String get metersUnit;

  /// No description provided for @voiceHeartRate.
  ///
  /// In it, this message translates to:
  /// **'Battito {bpm}.'**
  String voiceHeartRate(int bpm);

  /// No description provided for @heartRate.
  ///
  /// In it, this message translates to:
  /// **'BATTITO'**
  String get heartRate;

  /// No description provided for @bpmUnit.
  ///
  /// In it, this message translates to:
  /// **'bpm'**
  String get bpmUnit;

  /// No description provided for @avgHeartRate.
  ///
  /// In it, this message translates to:
  /// **'BATTITO MEDIO'**
  String get avgHeartRate;

  /// No description provided for @maxHeartRate.
  ///
  /// In it, this message translates to:
  /// **'BATTITO MAX'**
  String get maxHeartRate;

  /// No description provided for @heartRateChart.
  ///
  /// In it, this message translates to:
  /// **'BATTITO'**
  String get heartRateChart;

  /// No description provided for @cadence.
  ///
  /// In it, this message translates to:
  /// **'CADENZA'**
  String get cadence;

  /// No description provided for @cadenceUnit.
  ///
  /// In it, this message translates to:
  /// **'passi/min'**
  String get cadenceUnit;

  /// No description provided for @avgCadence.
  ///
  /// In it, this message translates to:
  /// **'CADENZA MEDIA'**
  String get avgCadence;

  /// No description provided for @maxCadence.
  ///
  /// In it, this message translates to:
  /// **'CADENZA MAX'**
  String get maxCadence;

  /// No description provided for @hrZones.
  ///
  /// In it, this message translates to:
  /// **'ZONE CARDIO'**
  String get hrZones;

  /// No description provided for @hrSection.
  ///
  /// In it, this message translates to:
  /// **'FASCIA CARDIO'**
  String get hrSection;

  /// No description provided for @hrHint.
  ///
  /// In it, this message translates to:
  /// **'Fascia Bluetooth (Polar, Coospo, Garmin…): il battito si vede in corsa, si sente negli avvisi e resta nella corsa salvata.'**
  String get hrHint;

  /// No description provided for @hrPair.
  ///
  /// In it, this message translates to:
  /// **'ASSOCIA'**
  String get hrPair;

  /// No description provided for @hrForget.
  ///
  /// In it, this message translates to:
  /// **'DIMENTICA'**
  String get hrForget;

  /// No description provided for @hrConnected.
  ///
  /// In it, this message translates to:
  /// **'Collegata'**
  String get hrConnected;

  /// No description provided for @hrDisconnected.
  ///
  /// In it, this message translates to:
  /// **'Non collegata: indossala e inumidisci gli elettrodi.'**
  String get hrDisconnected;

  /// No description provided for @hrSearching.
  ///
  /// In it, this message translates to:
  /// **'Ricerca delle fasce…'**
  String get hrSearching;

  /// No description provided for @hrNoneFound.
  ///
  /// In it, this message translates to:
  /// **'Nessuna fascia trovata. Indossala (si accende col contatto) e riprova.'**
  String get hrNoneFound;

  /// No description provided for @hrRetry.
  ///
  /// In it, this message translates to:
  /// **'RIPROVA'**
  String get hrRetry;

  /// No description provided for @hrPermissionDenied.
  ///
  /// In it, this message translates to:
  /// **'Serve il permesso Bluetooth (dispositivi nelle vicinanze).'**
  String get hrPermissionDenied;

  /// No description provided for @maxHrLabel.
  ///
  /// In it, this message translates to:
  /// **'FC massima (bpm)'**
  String get maxHrLabel;

  /// No description provided for @maxHrHint.
  ///
  /// In it, this message translates to:
  /// **'Per le zone cardio. Se non la conosci lascia 190 o usa 220 meno l\'età.'**
  String get maxHrHint;

  /// No description provided for @sameRouteTitle.
  ///
  /// In it, this message translates to:
  /// **'STESSO PERCORSO · {count} VOLTE'**
  String sameRouteTitle(int count);

  /// No description provided for @compareShort.
  ///
  /// In it, this message translates to:
  /// **'CONFRONTA'**
  String get compareShort;

  /// No description provided for @thisRun.
  ///
  /// In it, this message translates to:
  /// **'QUESTA'**
  String get thisRun;

  /// No description provided for @fastest.
  ///
  /// In it, this message translates to:
  /// **'LA PIÙ VELOCE'**
  String get fastest;

  /// No description provided for @slowerThanBest.
  ///
  /// In it, this message translates to:
  /// **'{time} più lenta della volta migliore.'**
  String slowerThanBest(String time);

  /// No description provided for @moreRuns.
  ///
  /// In it, this message translates to:
  /// **'+ ALTRE {count}'**
  String moreRuns(int count);

  /// No description provided for @voiceDistanceAlert.
  ///
  /// In it, this message translates to:
  /// **'{distance}. Tempo: {time}. Ritmo dell\'ultimo tratto: {pace}.'**
  String voiceDistanceAlert(String distance, String time, String pace);

  /// No description provided for @voiceTimeAlert.
  ///
  /// In it, this message translates to:
  /// **'{time}. Distanza: {distance}. Ritmo medio: {pace}.'**
  String voiceTimeAlert(String time, String distance, String pace);

  /// No description provided for @voiceDistanceKmHalf.
  ///
  /// In it, this message translates to:
  /// **'{count, plural, =0{mezzo chilometro} =1{1 chilometro e mezzo} other{{count} chilometri e mezzo}}'**
  String voiceDistanceKmHalf(int count);

  /// No description provided for @voiceGoalHalfway.
  ///
  /// In it, this message translates to:
  /// **'Sei a metà dell\'obiettivo.'**
  String get voiceGoalHalfway;

  /// No description provided for @voiceGoalReached.
  ///
  /// In it, this message translates to:
  /// **'Obiettivo raggiunto!'**
  String get voiceGoalReached;

  /// No description provided for @voiceTooSlow.
  ///
  /// In it, this message translates to:
  /// **'Accelera: ritmo {pace}.'**
  String voiceTooSlow(String pace);

  /// No description provided for @voiceTooFast.
  ///
  /// In it, this message translates to:
  /// **'Rallenta: ritmo {pace}.'**
  String voiceTooFast(String pace);

  /// No description provided for @planAdd.
  ///
  /// In it, this message translates to:
  /// **'+ OBIETTIVO'**
  String get planAdd;

  /// No description provided for @goal.
  ///
  /// In it, this message translates to:
  /// **'OBIETTIVO'**
  String get goal;

  /// No description provided for @goalNone.
  ///
  /// In it, this message translates to:
  /// **'NESSUNO'**
  String get goalNone;

  /// No description provided for @targetPace.
  ///
  /// In it, this message translates to:
  /// **'RITMO BERSAGLIO'**
  String get targetPace;

  /// No description provided for @targetPaceHint.
  ///
  /// In it, this message translates to:
  /// **'Voce e vibrazione se esci dalla fascia per più di 20 s.'**
  String get targetPaceHint;

  /// No description provided for @paceFrom.
  ///
  /// In it, this message translates to:
  /// **'DA'**
  String get paceFrom;

  /// No description provided for @paceTo.
  ///
  /// In it, this message translates to:
  /// **'A'**
  String get paceTo;

  /// No description provided for @done.
  ///
  /// In it, this message translates to:
  /// **'FATTO'**
  String get done;

  /// No description provided for @voiceIntervalLabel.
  ///
  /// In it, this message translates to:
  /// **'OGNI'**
  String get voiceIntervalLabel;

  /// No description provided for @goalReachedShort.
  ///
  /// In it, this message translates to:
  /// **'OBIETTIVO RAGGIUNTO'**
  String get goalReachedShort;

  /// No description provided for @voiceLapDone.
  ///
  /// In it, this message translates to:
  /// **'Tempo: {time}. Ritmo: {pace}.'**
  String voiceLapDone(String time, String pace);

  /// No description provided for @voiceWarmup.
  ///
  /// In it, this message translates to:
  /// **'Riscaldamento: {what}.'**
  String voiceWarmup(String what);

  /// No description provided for @voiceWork.
  ///
  /// In it, this message translates to:
  /// **'Ripetuta {index} di {total}: {what}. Via!'**
  String voiceWork(int index, int total, String what);

  /// No description provided for @voiceRecovery.
  ///
  /// In it, this message translates to:
  /// **'Recupero: {what}.'**
  String voiceRecovery(String what);

  /// No description provided for @voiceCooldown.
  ///
  /// In it, this message translates to:
  /// **'Defaticamento: {what}.'**
  String voiceCooldown(String what);

  /// No description provided for @voiceWorkoutDone.
  ///
  /// In it, this message translates to:
  /// **'Ripetute finite. Ottimo lavoro!'**
  String get voiceWorkoutDone;

  /// No description provided for @voiceMeters.
  ///
  /// In it, this message translates to:
  /// **'{count} metri'**
  String voiceMeters(int count);

  /// No description provided for @phaseWarmup.
  ///
  /// In it, this message translates to:
  /// **'RISCALDAMENTO'**
  String get phaseWarmup;

  /// No description provided for @phaseWork.
  ///
  /// In it, this message translates to:
  /// **'RIPETUTA'**
  String get phaseWork;

  /// No description provided for @phaseRecovery.
  ///
  /// In it, this message translates to:
  /// **'RECUPERO'**
  String get phaseRecovery;

  /// No description provided for @phaseCooldown.
  ///
  /// In it, this message translates to:
  /// **'DEFATICAMENTO'**
  String get phaseCooldown;

  /// No description provided for @phaseDone.
  ///
  /// In it, this message translates to:
  /// **'RIPETUTE FINITE'**
  String get phaseDone;

  /// No description provided for @intervals.
  ///
  /// In it, this message translates to:
  /// **'RIPETUTE'**
  String get intervals;

  /// No description provided for @intervalsHint.
  ///
  /// In it, this message translates to:
  /// **'Riscaldamento, ripetute con recupero, defaticamento. Voce e vibrazione a ogni cambio.'**
  String get intervalsHint;

  /// No description provided for @repeatsLabel.
  ///
  /// In it, this message translates to:
  /// **'QUANTE'**
  String get repeatsLabel;

  /// No description provided for @workLabel.
  ///
  /// In it, this message translates to:
  /// **'LAVORO'**
  String get workLabel;

  /// No description provided for @recoveryLabel.
  ///
  /// In it, this message translates to:
  /// **'RECUPERO'**
  String get recoveryLabel;

  /// No description provided for @warmupLabel.
  ///
  /// In it, this message translates to:
  /// **'RISCALDAMENTO'**
  String get warmupLabel;

  /// No description provided for @cooldownLabel.
  ///
  /// In it, this message translates to:
  /// **'DEFATICAMENTO'**
  String get cooldownLabel;

  /// No description provided for @lapsTitle.
  ///
  /// In it, this message translates to:
  /// **'RIPETUTE'**
  String get lapsTitle;

  /// No description provided for @intervalsSummary.
  ///
  /// In it, this message translates to:
  /// **'{count} × {work} / {recovery}'**
  String intervalsSummary(int count, String work, String recovery);

  /// No description provided for @journal.
  ///
  /// In it, this message translates to:
  /// **'DIARIO'**
  String get journal;

  /// No description provided for @effort.
  ///
  /// In it, this message translates to:
  /// **'SFORZO'**
  String get effort;

  /// No description provided for @noteHint.
  ///
  /// In it, this message translates to:
  /// **'Come è andata? (nota)'**
  String get noteHint;

  /// No description provided for @shoes.
  ///
  /// In it, this message translates to:
  /// **'SCARPE'**
  String get shoes;

  /// No description provided for @shoeNone.
  ///
  /// In it, this message translates to:
  /// **'Nessuna'**
  String get shoeNone;

  /// No description provided for @shoeWorn.
  ///
  /// In it, this message translates to:
  /// **'DA CAMBIARE'**
  String get shoeWorn;

  /// No description provided for @shoeDefault.
  ///
  /// In it, this message translates to:
  /// **'PREDEFINITE'**
  String get shoeDefault;

  /// No description provided for @shoeRetired.
  ///
  /// In it, this message translates to:
  /// **'RITIRATE'**
  String get shoeRetired;

  /// No description provided for @shoeAdd.
  ///
  /// In it, this message translates to:
  /// **'AGGIUNGI SCARPE'**
  String get shoeAdd;

  /// No description provided for @shoeEdit.
  ///
  /// In it, this message translates to:
  /// **'SCARPE'**
  String get shoeEdit;

  /// No description provided for @shoeName.
  ///
  /// In it, this message translates to:
  /// **'Nome (es. Pegasus 41)'**
  String get shoeName;

  /// No description provided for @shoeLimit.
  ///
  /// In it, this message translates to:
  /// **'Da cambiare dopo (km)'**
  String get shoeLimit;

  /// No description provided for @shoeStartKm.
  ///
  /// In it, this message translates to:
  /// **'Km già fatti'**
  String get shoeStartKm;

  /// No description provided for @shoesEmpty.
  ///
  /// In it, this message translates to:
  /// **'Aggiungi le tue scarpe con +.\nOrma conta i km di ogni paio e ti avvisa quando è ora di cambiarle.'**
  String get shoesEmpty;

  /// No description provided for @shoesHint.
  ///
  /// In it, this message translates to:
  /// **'Conta i km delle scarpe e avvisa quando cambiarle.'**
  String get shoesHint;

  /// No description provided for @shoesCount.
  ///
  /// In it, this message translates to:
  /// **'{count, plural, =1{1 paio} other{{count} paia}}'**
  String shoesCount(int count);

  /// No description provided for @shoesWornCount.
  ///
  /// In it, this message translates to:
  /// **'{count, plural, =1{1 paio da cambiare} other{{count} paia da cambiare}}'**
  String shoesWornCount(int count);

  /// No description provided for @rpeEasy.
  ///
  /// In it, this message translates to:
  /// **'Facile'**
  String get rpeEasy;

  /// No description provided for @rpeModerate.
  ///
  /// In it, this message translates to:
  /// **'Moderato'**
  String get rpeModerate;

  /// No description provided for @rpeHard.
  ///
  /// In it, this message translates to:
  /// **'Impegnativo'**
  String get rpeHard;

  /// No description provided for @rpeVeryHard.
  ///
  /// In it, this message translates to:
  /// **'Molto duro'**
  String get rpeVeryHard;

  /// No description provided for @rpeMax.
  ///
  /// In it, this message translates to:
  /// **'Al limite'**
  String get rpeMax;

  /// No description provided for @share.
  ///
  /// In it, this message translates to:
  /// **'CONDIVIDI'**
  String get share;

  /// No description provided for @shareImage.
  ///
  /// In it, this message translates to:
  /// **'IMMAGINE'**
  String get shareImage;

  /// No description provided for @importRuns.
  ///
  /// In it, this message translates to:
  /// **'IMPORTA CORSE'**
  String get importRuns;

  /// No description provided for @importHint.
  ///
  /// In it, this message translates to:
  /// **'GPX, TCX o FIT da Strava, Garmin, Coros… Si possono scegliere più file.'**
  String get importHint;

  /// No description provided for @importRunning.
  ///
  /// In it, this message translates to:
  /// **'Importazione…'**
  String get importRunning;

  /// No description provided for @importDone.
  ///
  /// In it, this message translates to:
  /// **'{count, plural, =0{Nessuna corsa importata} =1{1 corsa importata} other{{count} corse importate}}'**
  String importDone(int count);

  /// No description provided for @importDuplicates.
  ///
  /// In it, this message translates to:
  /// **'{count, plural, =1{1 già presente} other{{count} già presenti}}'**
  String importDuplicates(int count);

  /// No description provided for @importFailed.
  ///
  /// In it, this message translates to:
  /// **'{count, plural, =1{1 file non letto} other{{count} file non letti}}'**
  String importFailed(int count);

  /// No description provided for @widgetStart.
  ///
  /// In it, this message translates to:
  /// **'CORRI'**
  String get widgetStart;

  /// No description provided for @nocoSection.
  ///
  /// In it, this message translates to:
  /// **'SINCRONIZZAZIONE'**
  String get nocoSection;

  /// No description provided for @nocoHint.
  ///
  /// In it, this message translates to:
  /// **'Copia le corse sul tuo NocoDB.'**
  String get nocoHint;

  /// No description provided for @nocoIntro.
  ///
  /// In it, this message translates to:
  /// **'Orma invia tutti i dati al tuo NocoDB, in quattro tabelle collegate dall\'uuid della corsa: corse (riepilogo, battito e zone, dislivello, nota, scarpe), punti GPS (posizione, quota, velocità e battito secondo per secondo), parziali per km e scarpe. Le corse restano anche sul telefono; se modifichi una corsa la riga si aggiorna. Il primo invio di tutto lo storico può richiedere qualche minuto.'**
  String get nocoIntro;

  /// No description provided for @nocoUrl.
  ///
  /// In it, this message translates to:
  /// **'Indirizzo di NocoDB'**
  String get nocoUrl;

  /// No description provided for @nocoToken.
  ///
  /// In it, this message translates to:
  /// **'Token API'**
  String get nocoToken;

  /// No description provided for @nocoTokenHint.
  ///
  /// In it, this message translates to:
  /// **'Da NocoDB: Impostazioni account → Token → Crea token. Resta salvato in modo protetto sul telefono.'**
  String get nocoTokenHint;

  /// No description provided for @nocoCheck.
  ///
  /// In it, this message translates to:
  /// **'VERIFICA'**
  String get nocoCheck;

  /// No description provided for @nocoChecking.
  ///
  /// In it, this message translates to:
  /// **'VERIFICA…'**
  String get nocoChecking;

  /// No description provided for @nocoChooseBase.
  ///
  /// In it, this message translates to:
  /// **'BASE'**
  String get nocoChooseBase;

  /// No description provided for @nocoNoBases.
  ///
  /// In it, this message translates to:
  /// **'Nessuna base visibile con questo token.'**
  String get nocoNoBases;

  /// No description provided for @nocoTable.
  ///
  /// In it, this message translates to:
  /// **'Tabella'**
  String get nocoTable;

  /// No description provided for @nocoTableHint.
  ///
  /// In it, this message translates to:
  /// **'Tabella delle corse. Orma crea anche \"Orma punti\", \"Orma parziali\" e \"Orma scarpe\"; se esistono già aggiunge solo le colonne mancanti.'**
  String get nocoTableHint;

  /// No description provided for @nocoSave.
  ///
  /// In it, this message translates to:
  /// **'COLLEGA E SINCRONIZZA'**
  String get nocoSave;

  /// No description provided for @nocoServer.
  ///
  /// In it, this message translates to:
  /// **'SERVER'**
  String get nocoServer;

  /// No description provided for @nocoBaseTable.
  ///
  /// In it, this message translates to:
  /// **'BASE / TABELLA'**
  String get nocoBaseTable;

  /// No description provided for @nocoSyncing.
  ///
  /// In it, this message translates to:
  /// **'Sincronizzazione…'**
  String get nocoSyncing;

  /// No description provided for @nocoNeverSynced.
  ///
  /// In it, this message translates to:
  /// **'Non ancora sincronizzato.'**
  String get nocoNeverSynced;

  /// No description provided for @nocoLastSync.
  ///
  /// In it, this message translates to:
  /// **'Ultima sincronizzazione: {time}, {date}'**
  String nocoLastSync(String time, String date);

  /// No description provided for @nocoConnectedTo.
  ///
  /// In it, this message translates to:
  /// **'Collegato a {base}'**
  String nocoConnectedTo(String base);

  /// No description provided for @nocoSyncNow.
  ///
  /// In it, this message translates to:
  /// **'SINCRONIZZA ORA'**
  String get nocoSyncNow;

  /// No description provided for @nocoAuto.
  ///
  /// In it, this message translates to:
  /// **'AUTOMATICA'**
  String get nocoAuto;

  /// No description provided for @nocoAutoHint.
  ///
  /// In it, this message translates to:
  /// **'Dopo ogni corsa o modifica, quando c\'è rete.'**
  String get nocoAutoHint;

  /// No description provided for @nocoChange.
  ///
  /// In it, this message translates to:
  /// **'MODIFICA'**
  String get nocoChange;

  /// No description provided for @nocoDisconnect.
  ///
  /// In it, this message translates to:
  /// **'SCOLLEGA'**
  String get nocoDisconnect;

  /// No description provided for @nocoDisconnectHint.
  ///
  /// In it, this message translates to:
  /// **'Scollegando, il token viene cancellato dal telefono. Le corse restano sia qui sia su NocoDB.'**
  String get nocoDisconnectHint;

  /// No description provided for @nocoUnreachable.
  ///
  /// In it, this message translates to:
  /// **'NocoDB non raggiungibile: controlla indirizzo e rete.'**
  String get nocoUnreachable;

  /// No description provided for @nocoUnauthorized.
  ///
  /// In it, this message translates to:
  /// **'Token non valido o senza permessi.'**
  String get nocoUnauthorized;

  /// No description provided for @nocoNotFound.
  ///
  /// In it, this message translates to:
  /// **'Base o tabella non trovata su NocoDB.'**
  String get nocoNotFound;

  /// No description provided for @nocoServerError.
  ///
  /// In it, this message translates to:
  /// **'NocoDB ha risposto con un errore.'**
  String get nocoServerError;

  /// No description provided for @nocoInsecure.
  ///
  /// In it, this message translates to:
  /// **'Indirizzo http: il token viaggia in chiaro. Va bene solo sulla rete di casa.'**
  String get nocoInsecure;

  /// No description provided for @openBackup.
  ///
  /// In it, this message translates to:
  /// **'APRI BACKUP'**
  String get openBackup;

  /// No description provided for @desktopWelcome.
  ///
  /// In it, this message translates to:
  /// **'Nessuna corsa su questo PC.'**
  String get desktopWelcome;

  /// No description provided for @desktopWelcomeHint.
  ///
  /// In it, this message translates to:
  /// **'Collega il NocoDB su cui il telefono invia le corse. In alternativa apri un backup: sul telefono Impostazioni → Dati → Salva backup, poi copia il file qui.'**
  String get desktopWelcomeHint;

  /// No description provided for @updateAdded.
  ///
  /// In it, this message translates to:
  /// **'{count, plural, =1{1 corsa nuova} other{{count} corse nuove}}'**
  String updateAdded(int count);

  /// No description provided for @updateUpdated.
  ///
  /// In it, this message translates to:
  /// **'{count, plural, =1{1 aggiornata} other{{count} aggiornate}}'**
  String updateUpdated(int count);

  /// No description provided for @updateNothing.
  ///
  /// In it, this message translates to:
  /// **'Era già tutto aggiornato.'**
  String get updateNothing;

  /// No description provided for @missingTitle.
  ///
  /// In it, this message translates to:
  /// **'CORSE NON NEL BACKUP'**
  String get missingTitle;

  /// No description provided for @missingBody.
  ///
  /// In it, this message translates to:
  /// **'{count, plural, =1{1 corsa di questo PC non è nel backup} other{{count} corse di questo PC non sono nel backup}}. Se le hai cancellate sul telefono puoi toglierle anche da qui; se il backup è vecchio, tienile.'**
  String missingBody(int count);

  /// No description provided for @missingKeep.
  ///
  /// In it, this message translates to:
  /// **'TIENI'**
  String get missingKeep;

  /// No description provided for @missingRemove.
  ///
  /// In it, this message translates to:
  /// **'TOGLI DAL PC'**
  String get missingRemove;

  /// No description provided for @altitude.
  ///
  /// In it, this message translates to:
  /// **'QUOTA'**
  String get altitude;

  /// No description provided for @clockTime.
  ///
  /// In it, this message translates to:
  /// **'ORA'**
  String get clockTime;

  /// No description provided for @plainTrack.
  ///
  /// In it, this message translates to:
  /// **'TRACCIA'**
  String get plainTrack;

  /// No description provided for @section.
  ///
  /// In it, this message translates to:
  /// **'TRATTO'**
  String get section;

  /// No description provided for @clearSection.
  ///
  /// In it, this message translates to:
  /// **'Togli la selezione (Esc)'**
  String get clearSection;

  /// No description provided for @fitMap.
  ///
  /// In it, this message translates to:
  /// **'Inquadra'**
  String get fitMap;

  /// No description provided for @zoomIn.
  ///
  /// In it, this message translates to:
  /// **'Ingrandisci'**
  String get zoomIn;

  /// No description provided for @zoomOut.
  ///
  /// In it, this message translates to:
  /// **'Riduci'**
  String get zoomOut;

  /// No description provided for @chartsHint.
  ///
  /// In it, this message translates to:
  /// **'TRASCINA: TRATTO · ROTELLINA: ZOOM · MAIUSC + ROTELLINA: SCORRI'**
  String get chartsHint;

  /// No description provided for @paletteGreys.
  ///
  /// In it, this message translates to:
  /// **'GRIGI'**
  String get paletteGreys;

  /// No description provided for @paletteColors.
  ///
  /// In it, this message translates to:
  /// **'COLORI'**
  String get paletteColors;

  /// No description provided for @showAll.
  ///
  /// In it, this message translates to:
  /// **'TUTTO'**
  String get showAll;

  /// No description provided for @compareHint.
  ///
  /// In it, this message translates to:
  /// **'CTRL + CLIC PER CONFRONTARE'**
  String get compareHint;

  /// No description provided for @stepLength.
  ///
  /// In it, this message translates to:
  /// **'LUNGH. PASSO'**
  String get stepLength;

  /// No description provided for @cmUnit.
  ///
  /// In it, this message translates to:
  /// **'cm'**
  String get cmUnit;

  /// No description provided for @halvesTitle.
  ///
  /// In it, this message translates to:
  /// **'PRIMA E SECONDA METÀ'**
  String get halvesTitle;

  /// No description provided for @halvesFirst.
  ///
  /// In it, this message translates to:
  /// **'PRIMA'**
  String get halvesFirst;

  /// No description provided for @halvesSecond.
  ///
  /// In it, this message translates to:
  /// **'SECONDA'**
  String get halvesSecond;

  /// No description provided for @halvesHint.
  ///
  /// In it, this message translates to:
  /// **'Esclusi i primi 2 minuti.'**
  String get halvesHint;

  /// No description provided for @halvesSteady.
  ///
  /// In it, this message translates to:
  /// **'Andatura costante'**
  String get halvesSteady;

  /// No description provided for @halvesSlower.
  ///
  /// In it, this message translates to:
  /// **'Nella seconda metà rallenti di circa il {percent}%'**
  String halvesSlower(int percent);

  /// No description provided for @halvesFaster.
  ///
  /// In it, this message translates to:
  /// **'Nella seconda metà acceleri di circa il {percent}%'**
  String halvesFaster(int percent);

  /// No description provided for @halvesUnsure.
  ///
  /// In it, this message translates to:
  /// **'Differenza incerta: distanza e velocità GPS non concordano.'**
  String get halvesUnsure;

  /// No description provided for @stepShorter.
  ///
  /// In it, this message translates to:
  /// **'passo più corto'**
  String get stepShorter;

  /// No description provided for @stepLonger.
  ///
  /// In it, this message translates to:
  /// **'passo più lungo'**
  String get stepLonger;

  /// No description provided for @cadenceLower.
  ///
  /// In it, this message translates to:
  /// **'meno passi al minuto'**
  String get cadenceLower;

  /// No description provided for @cadenceHigher.
  ///
  /// In it, this message translates to:
  /// **'più passi al minuto'**
  String get cadenceHigher;

  /// No description provided for @stepAndCadenceLower.
  ///
  /// In it, this message translates to:
  /// **'passo più corto e meno passi al minuto'**
  String get stepAndCadenceLower;

  /// No description provided for @stepAndCadenceHigher.
  ///
  /// In it, this message translates to:
  /// **'passo più lungo e più passi al minuto'**
  String get stepAndCadenceHigher;

  /// No description provided for @nocoPcHint.
  ///
  /// In it, this message translates to:
  /// **'Scarica le corse dal tuo NocoDB.'**
  String get nocoPcHint;

  /// No description provided for @nocoPcIntro.
  ///
  /// In it, this message translates to:
  /// **'Collega lo stesso NocoDB del telefono: Orma scarica corse, tracce e scarpe. Da qui legge soltanto, su NocoDB non cambia niente.'**
  String get nocoPcIntro;

  /// No description provided for @nocoPcTokenHint.
  ///
  /// In it, this message translates to:
  /// **'Da NocoDB: Impostazioni account → Token → Crea token. Resta in un file che solo il tuo utente può leggere.'**
  String get nocoPcTokenHint;

  /// No description provided for @nocoPcTableHint.
  ///
  /// In it, this message translates to:
  /// **'Tabella delle corse, la stessa impostata sul telefono.'**
  String get nocoPcTableHint;

  /// No description provided for @nocoPcSave.
  ///
  /// In it, this message translates to:
  /// **'COLLEGA E SCARICA'**
  String get nocoPcSave;

  /// No description provided for @nocoPcSyncNow.
  ///
  /// In it, this message translates to:
  /// **'SCARICA ORA'**
  String get nocoPcSyncNow;

  /// No description provided for @nocoPcAutoHint.
  ///
  /// In it, this message translates to:
  /// **'A ogni avvio dell\'app.'**
  String get nocoPcAutoHint;

  /// No description provided for @nocoPcDisconnectHint.
  ///
  /// In it, this message translates to:
  /// **'Scollegando, il token viene cancellato da questo PC. Le corse già scaricate restano.'**
  String get nocoPcDisconnectHint;

  /// No description provided for @nocoPcProgress.
  ///
  /// In it, this message translates to:
  /// **'Scarico la corsa {n} di {total}…'**
  String nocoPcProgress(int n, int total);

  /// No description provided for @nocoPcConnect.
  ///
  /// In it, this message translates to:
  /// **'COLLEGA NOCODB'**
  String get nocoPcConnect;

  /// No description provided for @nocoPcRefresh.
  ///
  /// In it, this message translates to:
  /// **'Aggiorna da NocoDB (F5)'**
  String get nocoPcRefresh;

  /// No description provided for @nocoPcIncomplete.
  ///
  /// In it, this message translates to:
  /// **'{count, plural, =1{1 corsa ancora in arrivo dal telefono} other{{count} corse ancora in arrivo dal telefono}}'**
  String nocoPcIncomplete(int count);

  /// No description provided for @nocoGoneTitle.
  ///
  /// In it, this message translates to:
  /// **'CORSE NON PIÙ SU NOCODB'**
  String get nocoGoneTitle;

  /// No description provided for @nocoGoneBody.
  ///
  /// In it, this message translates to:
  /// **'{count, plural, =1{1 corsa di questo PC non è più su NocoDB} other{{count} corse di questo PC non sono più su NocoDB}}: di solito perché eliminate sul telefono. Le togli anche da qui?'**
  String nocoGoneBody(int count);

  /// No description provided for @lockPhone.
  ///
  /// In it, this message translates to:
  /// **'TELEFONO BLOCCATO'**
  String get lockPhone;
}

class _AppLocalizationsDelegate
    extends LocalizationsDelegate<AppLocalizations> {
  const _AppLocalizationsDelegate();

  @override
  Future<AppLocalizations> load(Locale locale) {
    return SynchronousFuture<AppLocalizations>(lookupAppLocalizations(locale));
  }

  @override
  bool isSupported(Locale locale) =>
      <String>['en', 'it'].contains(locale.languageCode);

  @override
  bool shouldReload(_AppLocalizationsDelegate old) => false;
}

AppLocalizations lookupAppLocalizations(Locale locale) {
  // Lookup logic when only language code is specified.
  switch (locale.languageCode) {
    case 'en':
      return AppLocalizationsEn();
    case 'it':
      return AppLocalizationsIt();
  }

  throw FlutterError(
    'AppLocalizations.delegate failed to load unsupported locale "$locale". This is likely '
    'an issue with the localizations generation tool. Please file an issue '
    'on GitHub with a reproducible sample app and the gen-l10n configuration '
    'that was used.',
  );
}
