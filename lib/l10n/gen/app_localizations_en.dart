// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for English (`en`).
class AppLocalizationsEn extends AppLocalizations {
  AppLocalizationsEn([String locale = 'en']) : super(locale);

  @override
  String get appTitle => 'Orma';

  @override
  String get start => 'START';

  @override
  String get history => 'HISTORY';

  @override
  String get settings => 'SETTINGS';

  @override
  String get time => 'TIME';

  @override
  String get distance => 'DISTANCE';

  @override
  String get pace => 'PACE';

  @override
  String get speed => 'SPEED';

  @override
  String get paceUnit => 'min/km';

  @override
  String get speedUnit => 'km/h';

  @override
  String get distanceUnit => 'km';

  @override
  String get notificationTitle => 'Orma · run in progress';

  @override
  String get notificationText => 'GPS keeps recording with the screen off.';

  @override
  String get notificationChannel => 'Run recording';

  @override
  String voiceKm(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count kilometers',
      one: '1 kilometer',
    );
    return '$_temp0';
  }

  @override
  String voiceHours(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count hours',
      one: '1 hour',
    );
    return '$_temp0';
  }

  @override
  String voiceMinutes(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count minutes',
      one: '1 minute',
    );
    return '$_temp0';
  }

  @override
  String voiceSeconds(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count seconds',
      one: '1 second',
    );
    return '$_temp0';
  }

  @override
  String get voiceAnd => ' ';

  @override
  String voicePace(String duration) {
    return '$duration per kilometer';
  }

  @override
  String voiceSplit(String distance, String time, String pace) {
    return '$distance. Time: $time. Last kilometer pace: $pace.';
  }

  @override
  String get statusRunning => 'RUNNING';

  @override
  String get statusPaused => 'PAUSED';

  @override
  String get statusAutoPaused => 'AUTO-PAUSED';

  @override
  String get holdToPause => 'HOLD TO PAUSE';

  @override
  String get holdToStop => 'HOLD TO STOP';

  @override
  String get pauseAction => 'PAUSE';

  @override
  String get resume => 'RESUME';

  @override
  String get stop => 'STOP';

  @override
  String get gpsSearching => 'SEARCHING GPS…';

  @override
  String gpsAccuracy(int meters) {
    return 'GPS ±$meters m';
  }

  @override
  String get gpsWeak => 'WEAK GPS';

  @override
  String get gpsOff => 'LOCATION OFF';

  @override
  String get permissionDenied => 'LOCATION PERMISSION DENIED';

  @override
  String get openSettings => 'OPEN SETTINGS';

  @override
  String get glance => 'GLANCE';

  @override
  String get map => 'MAP';

  @override
  String get recenter => 'CENTER';

  @override
  String kmLabel(int km) {
    return 'KM $km';
  }

  @override
  String get backBlocked => 'Hold STOP to end the run.';

  @override
  String get recoveryTitle => 'Interrupted run';

  @override
  String recoveryBody(String distance, String time) {
    return 'The app was closed during a run ($distance km, $time). What do you want to do?';
  }

  @override
  String get recoverySave => 'SAVE';

  @override
  String get recoveryDiscard => 'DELETE';

  @override
  String get batteryTitle => 'Screen off';

  @override
  String get batteryBody =>
      'To stop the system from killing GPS with the screen off, allow Orma to ignore battery optimization.';

  @override
  String get continueAction => 'CONTINUE';

  @override
  String get notNow => 'NOT NOW';

  @override
  String get lastRun => 'LAST RUN';

  @override
  String get noPointsSaved => 'No GPS points recorded: run not saved.';

  @override
  String get mapAttribution => '© OpenStreetMap contributors © CARTO';

  @override
  String get locationServiceOff =>
      'Location is turned off. Turn it on to record your run.';

  @override
  String get locationDeniedForever =>
      'Location permission is denied. Enable it in the app settings.';

  @override
  String get locationDenied =>
      'Without location permission Orma cannot record your run.';

  @override
  String get historyEmpty => 'No runs yet.\nPress START to begin.';

  @override
  String compareAction(int count) {
    return 'COMPARE ($count)';
  }

  @override
  String get selectHint => 'Select 2 to 4 runs';

  @override
  String get selectMax => 'You can compare up to 4 runs.';

  @override
  String get cancel => 'CANCEL';

  @override
  String get delete => 'DELETE';

  @override
  String get deleteTitle => 'Delete this run?';

  @override
  String deleteBody(String date) {
    return 'The run of $date will be permanently deleted.';
  }

  @override
  String get deleted => 'Run deleted.';

  @override
  String get avgPace => 'AVG PACE';

  @override
  String get avgSpeed => 'AVG SPEED';

  @override
  String get maxSpeed => 'MAX SPEED';

  @override
  String get movingTime => 'TIME';

  @override
  String get totalTime => 'TOTAL TIME';

  @override
  String get splits => 'SPLITS';

  @override
  String get splitKm => 'KM';

  @override
  String get speedChart => 'SPEED';

  @override
  String get startTime => 'START';

  @override
  String get exportGpx => 'EXPORT GPX';

  @override
  String get exportCsv => 'EXPORT CSV';

  @override
  String get runNotFound => 'Run not found.';

  @override
  String get noRoute => 'No route recorded.';

  @override
  String get compareTitle => 'COMPARE';

  @override
  String get summary => 'SUMMARY';

  @override
  String get language => 'LANGUAGE';

  @override
  String get languageSystem => 'SYSTEM';

  @override
  String get voiceAlerts => 'VOICE ALERTS';

  @override
  String get voiceAlertsHint =>
      'Distance, time and pace at regular intervals; goal, target pace and records.';

  @override
  String get voiceTest => 'TEST';

  @override
  String get autoPause => 'AUTO-PAUSE';

  @override
  String get autoPauseHint =>
      'Pauses after ~6 s standing still, resumes after ~2 s of movement.';

  @override
  String get defaultUnit => 'DEFAULT UNIT';

  @override
  String get unitPace => 'PACE';

  @override
  String get unitSpeed => 'KM/H';

  @override
  String get screenOff => 'SCREEN OFF';

  @override
  String get batteryOk => 'Orma ignores battery optimization.';

  @override
  String get batteryNotOk =>
      'Battery optimization may stop GPS with the screen off.';

  @override
  String get batteryFix => 'EXCLUDE';

  @override
  String get about => 'ABOUT';

  @override
  String get aboutText =>
      'Orma keeps your runs on this phone only: no account, no cloud.';

  @override
  String get gpsNeedsPermission => 'PRESS START TO ENABLE GPS';

  @override
  String get mapSection => 'MAP';

  @override
  String get cartoKeyLabel => 'CARTO API key';

  @override
  String get cartoKeyHint =>
      'Free for personal use: carto.com/basemaps/apikey. Without a key the map shows only the route on black.';

  @override
  String get cartoKeySaved => 'Key saved.';

  @override
  String get save => 'SAVE';

  @override
  String get dataSection => 'DATA';

  @override
  String get backupHint =>
      'Save a copy of all your runs to a file (Drive, Downloads…). Restoring only adds the runs that are missing: it never deletes anything.';

  @override
  String get backupSave => 'SAVE BACKUP';

  @override
  String get backupRestore => 'RESTORE';

  @override
  String get backupSaved => 'Backup saved.';

  @override
  String get backupFailed => 'Backup failed.';

  @override
  String get restoreInvalid => 'This file is not an Orma backup.';

  @override
  String restoreDone(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count runs added.',
      one: '1 run added.',
      zero: 'No new runs in the backup.',
    );
    return '$_temp0';
  }

  @override
  String get thisWeek => 'THIS WEEK';

  @override
  String get lastWeekShort => 'LAST WEEK';

  @override
  String runsCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count RUNS',
      one: '1 RUN',
      zero: 'NO RUNS',
    );
    return '$_temp0';
  }

  @override
  String lastWeeks(int count) {
    return 'LAST $count WEEKS';
  }

  @override
  String get records => 'RECORDS';

  @override
  String get recordsEmpty => 'No records yet.\nRun at least 1 km.';

  @override
  String get longestRun => 'LONGEST';

  @override
  String get halfMarathon => 'HALF';

  @override
  String get marathon => 'MARATHON';

  @override
  String get recordBadge => 'RECORD';

  @override
  String voiceRecord(String distance, String time) {
    return 'New record: $distance in $time.';
  }

  @override
  String voiceDistanceKm(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count kilometers',
      one: '1 kilometer',
    );
    return '$_temp0';
  }

  @override
  String get voiceHalfMarathon => 'half marathon';

  @override
  String get voiceMarathon => 'marathon';

  @override
  String get elevationGain => 'ASCENT';

  @override
  String get elevationLoss => 'DESCENT';

  @override
  String get elevationChart => 'ELEVATION';

  @override
  String get metersUnit => 'm';

  @override
  String voiceHeartRate(int bpm) {
    return 'Heart rate $bpm.';
  }

  @override
  String get heartRate => 'HEART RATE';

  @override
  String get bpmUnit => 'bpm';

  @override
  String get avgHeartRate => 'AVG HEART RATE';

  @override
  String get maxHeartRate => 'MAX HEART RATE';

  @override
  String get heartRateChart => 'HEART RATE';

  @override
  String get cadence => 'CADENCE';

  @override
  String get cadenceUnit => 'spm';

  @override
  String get avgCadence => 'AVG CADENCE';

  @override
  String get maxCadence => 'MAX CADENCE';

  @override
  String get hrZones => 'HEART RATE ZONES';

  @override
  String get hrSection => 'HEART RATE STRAP';

  @override
  String get hrHint =>
      'Bluetooth strap (Polar, Coospo, Garmin…): see your heart rate while running, hear it in the voice alerts and keep it in the saved run.';

  @override
  String get hrPair => 'PAIR';

  @override
  String get hrForget => 'FORGET';

  @override
  String get hrConnected => 'Connected';

  @override
  String get hrDisconnected =>
      'Not connected: put it on and wet the electrodes.';

  @override
  String get hrSearching => 'Looking for straps…';

  @override
  String get hrNoneFound =>
      'No strap found. Put it on (it wakes up on skin contact) and try again.';

  @override
  String get hrRetry => 'RETRY';

  @override
  String get hrPermissionDenied =>
      'Bluetooth permission (nearby devices) is required.';

  @override
  String get maxHrLabel => 'Max heart rate (bpm)';

  @override
  String get maxHrHint =>
      'Used for heart rate zones. If unsure keep 190 or use 220 minus your age.';

  @override
  String sameRouteTitle(int count) {
    return 'SAME ROUTE · $count TIMES';
  }

  @override
  String get compareShort => 'COMPARE';

  @override
  String get thisRun => 'THIS RUN';

  @override
  String get fastest => 'FASTEST';

  @override
  String slowerThanBest(String time) {
    return '$time slower than your best.';
  }

  @override
  String moreRuns(int count) {
    return '+ $count MORE';
  }

  @override
  String voiceDistanceAlert(String distance, String time, String pace) {
    return '$distance. Time: $time. Last stretch pace: $pace.';
  }

  @override
  String voiceTimeAlert(String time, String distance, String pace) {
    return '$time. Distance: $distance. Average pace: $pace.';
  }

  @override
  String voiceDistanceKmHalf(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count and a half kilometers',
      one: '1 and a half kilometers',
      zero: 'half a kilometer',
    );
    return '$_temp0';
  }

  @override
  String get voiceGoalHalfway => 'You\'re halfway to your goal.';

  @override
  String get voiceGoalReached => 'Goal reached!';

  @override
  String voiceTooSlow(String pace) {
    return 'Speed up: pace $pace.';
  }

  @override
  String voiceTooFast(String pace) {
    return 'Slow down: pace $pace.';
  }

  @override
  String get planAdd => '+ GOAL';

  @override
  String get goal => 'GOAL';

  @override
  String get goalNone => 'NONE';

  @override
  String get targetPace => 'TARGET PACE';

  @override
  String get targetPaceHint =>
      'Voice and vibration when you leave the range for more than 20 s.';

  @override
  String get paceFrom => 'FROM';

  @override
  String get paceTo => 'TO';

  @override
  String get done => 'DONE';

  @override
  String get voiceIntervalLabel => 'EVERY';

  @override
  String get goalReachedShort => 'GOAL REACHED';

  @override
  String voiceLapDone(String time, String pace) {
    return 'Time: $time. Pace: $pace.';
  }

  @override
  String voiceWarmup(String what) {
    return 'Warm-up: $what.';
  }

  @override
  String voiceWork(int index, int total, String what) {
    return 'Interval $index of $total: $what. Go!';
  }

  @override
  String voiceRecovery(String what) {
    return 'Recovery: $what.';
  }

  @override
  String voiceCooldown(String what) {
    return 'Cool-down: $what.';
  }

  @override
  String get voiceWorkoutDone => 'Intervals done. Great work!';

  @override
  String voiceMeters(int count) {
    return '$count meters';
  }

  @override
  String get phaseWarmup => 'WARM-UP';

  @override
  String get phaseWork => 'INTERVAL';

  @override
  String get phaseRecovery => 'RECOVERY';

  @override
  String get phaseCooldown => 'COOL-DOWN';

  @override
  String get phaseDone => 'INTERVALS DONE';

  @override
  String get intervals => 'INTERVALS';

  @override
  String get intervalsHint =>
      'Warm-up, intervals with recovery, cool-down. Voice and vibration at every change.';

  @override
  String get repeatsLabel => 'REPEATS';

  @override
  String get workLabel => 'WORK';

  @override
  String get recoveryLabel => 'RECOVERY';

  @override
  String get warmupLabel => 'WARM-UP';

  @override
  String get cooldownLabel => 'COOL-DOWN';

  @override
  String get lapsTitle => 'INTERVALS';

  @override
  String intervalsSummary(int count, String work, String recovery) {
    return '$count × $work / $recovery';
  }

  @override
  String get journal => 'JOURNAL';

  @override
  String get effort => 'EFFORT';

  @override
  String get noteHint => 'How did it go? (note)';

  @override
  String get shoes => 'SHOES';

  @override
  String get shoeNone => 'None';

  @override
  String get shoeWorn => 'REPLACE';

  @override
  String get shoeDefault => 'DEFAULT';

  @override
  String get shoeRetired => 'RETIRED';

  @override
  String get shoeAdd => 'ADD SHOES';

  @override
  String get shoeEdit => 'SHOES';

  @override
  String get shoeName => 'Name (e.g. Pegasus 41)';

  @override
  String get shoeLimit => 'Replace after (km)';

  @override
  String get shoeStartKm => 'Km already done';

  @override
  String get shoesEmpty =>
      'Add your shoes with +.\nOrma counts the km of each pair and tells you when to replace them.';

  @override
  String get shoesHint =>
      'Count the km of your shoes and know when to replace them.';

  @override
  String shoesCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count pairs',
      one: '1 pair',
    );
    return '$_temp0';
  }

  @override
  String shoesWornCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count pairs to replace',
      one: '1 pair to replace',
    );
    return '$_temp0';
  }

  @override
  String get rpeEasy => 'Easy';

  @override
  String get rpeModerate => 'Moderate';

  @override
  String get rpeHard => 'Hard';

  @override
  String get rpeVeryHard => 'Very hard';

  @override
  String get rpeMax => 'All out';

  @override
  String get share => 'SHARE';

  @override
  String get shareImage => 'IMAGE';

  @override
  String get importRuns => 'IMPORT RUNS';

  @override
  String get importHint =>
      'GPX, TCX or FIT from Strava, Garmin, Coros… You can pick several files.';

  @override
  String get importRunning => 'Importing…';

  @override
  String importDone(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count runs imported',
      one: '1 run imported',
      zero: 'No runs imported',
    );
    return '$_temp0';
  }

  @override
  String importDuplicates(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count already there',
      one: '1 already there',
    );
    return '$_temp0';
  }

  @override
  String importFailed(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count files not read',
      one: '1 file not read',
    );
    return '$_temp0';
  }

  @override
  String get widgetStart => 'RUN';

  @override
  String get nocoSection => 'SYNC';

  @override
  String get nocoHint => 'Copy your runs to your NocoDB.';

  @override
  String get nocoIntro =>
      'Orma sends all your data to your NocoDB, in four tables linked by the run\'s uuid: runs (summary, heart rate and zones, elevation, note, shoes), GPS points (position, altitude, speed and heart rate second by second), per-km splits and shoes. Runs stay on the phone too; editing a run updates its row. The first upload of your whole history may take a few minutes.';

  @override
  String get nocoUrl => 'NocoDB address';

  @override
  String get nocoToken => 'API token';

  @override
  String get nocoTokenHint =>
      'In NocoDB: Account settings → Tokens → Create token. It is stored securely on the phone.';

  @override
  String get nocoCheck => 'CHECK';

  @override
  String get nocoChecking => 'CHECKING…';

  @override
  String get nocoChooseBase => 'BASE';

  @override
  String get nocoNoBases => 'No bases visible with this token.';

  @override
  String get nocoTable => 'Table';

  @override
  String get nocoTableHint =>
      'Runs table. Orma also creates \"Orma punti\", \"Orma parziali\" and \"Orma scarpe\"; if they exist it only adds missing columns.';

  @override
  String get nocoSave => 'CONNECT AND SYNC';

  @override
  String get nocoServer => 'SERVER';

  @override
  String get nocoBaseTable => 'BASE / TABLE';

  @override
  String get nocoSyncing => 'Syncing…';

  @override
  String get nocoNeverSynced => 'Not synced yet.';

  @override
  String nocoLastSync(String time, String date) {
    return 'Last sync: $time, $date';
  }

  @override
  String nocoConnectedTo(String base) {
    return 'Connected to $base';
  }

  @override
  String get nocoSyncNow => 'SYNC NOW';

  @override
  String get nocoAuto => 'AUTOMATIC';

  @override
  String get nocoAutoHint => 'After every run or edit, when online.';

  @override
  String get nocoChange => 'CHANGE';

  @override
  String get nocoDisconnect => 'DISCONNECT';

  @override
  String get nocoDisconnectHint =>
      'Disconnecting deletes the token from the phone. Runs stay both here and on NocoDB.';

  @override
  String get nocoUnreachable =>
      'Can\'t reach NocoDB: check the address and network.';

  @override
  String get nocoUnauthorized => 'Invalid token or missing permissions.';

  @override
  String get nocoNotFound => 'Base or table not found on NocoDB.';

  @override
  String get nocoServerError => 'NocoDB returned an error.';

  @override
  String get nocoInsecure =>
      'http address: the token travels unencrypted. Only fine on your home network.';

  @override
  String get openBackup => 'OPEN BACKUP';

  @override
  String get desktopWelcome => 'No runs on this PC.';

  @override
  String get desktopWelcomeHint =>
      'Connect the NocoDB your phone sends runs to. Or open a backup: on the phone Settings → Data → Save backup, then copy the file here.';

  @override
  String updateAdded(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count new runs',
      one: '1 new run',
    );
    return '$_temp0';
  }

  @override
  String updateUpdated(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count updated',
      one: '1 updated',
    );
    return '$_temp0';
  }

  @override
  String get updateNothing => 'Everything was already up to date.';

  @override
  String get missingTitle => 'RUNS NOT IN THE BACKUP';

  @override
  String missingBody(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count runs on this PC are not in the backup',
      one: '1 run on this PC is not in the backup',
    );
    return '$_temp0. If you deleted them on the phone you can remove them here too; if the backup is old, keep them.';
  }

  @override
  String get missingKeep => 'KEEP';

  @override
  String get missingRemove => 'REMOVE FROM PC';

  @override
  String get altitude => 'ALTITUDE';

  @override
  String get clockTime => 'CLOCK';

  @override
  String get plainTrack => 'TRACK';

  @override
  String get section => 'SECTION';

  @override
  String get clearSection => 'Clear the selection (Esc)';

  @override
  String get fitMap => 'Fit to view';

  @override
  String get zoomIn => 'Zoom in';

  @override
  String get zoomOut => 'Zoom out';

  @override
  String get chartsHint =>
      'DRAG: SECTION · WHEEL: ZOOM · SHIFT + WHEEL: SCROLL';

  @override
  String get paletteGreys => 'GREYS';

  @override
  String get paletteColors => 'COLOURS';

  @override
  String get showAll => 'ALL';

  @override
  String get compareHint => 'CTRL + CLICK TO COMPARE';

  @override
  String get stepLength => 'STEP LENGTH';

  @override
  String get cmUnit => 'cm';

  @override
  String get halvesTitle => 'FIRST AND SECOND HALF';

  @override
  String get halvesFirst => 'FIRST';

  @override
  String get halvesSecond => 'SECOND';

  @override
  String get halvesHint => 'The first 2 minutes are left out.';

  @override
  String get halvesSteady => 'Steady pace';

  @override
  String halvesSlower(int percent) {
    return 'You slow down by about $percent% in the second half';
  }

  @override
  String halvesFaster(int percent) {
    return 'You speed up by about $percent% in the second half';
  }

  @override
  String get halvesUnsure =>
      'Unclear difference: GPS distance and speed disagree.';

  @override
  String get stepShorter => 'shorter steps';

  @override
  String get stepLonger => 'longer steps';

  @override
  String get cadenceLower => 'fewer steps per minute';

  @override
  String get cadenceHigher => 'more steps per minute';

  @override
  String get stepAndCadenceLower => 'shorter steps and fewer per minute';

  @override
  String get stepAndCadenceHigher => 'longer steps and more per minute';

  @override
  String get nocoPcHint => 'Download runs from your NocoDB.';

  @override
  String get nocoPcIntro =>
      'Connect the same NocoDB as your phone: Orma downloads runs, tracks and shoes. It only reads from here and changes nothing on NocoDB.';

  @override
  String get nocoPcTokenHint =>
      'In NocoDB: Account settings → Tokens → Create token. It is kept in a file only your user can read.';

  @override
  String get nocoPcTableHint =>
      'The runs table, the same one set on the phone.';

  @override
  String get nocoPcSave => 'CONNECT AND DOWNLOAD';

  @override
  String get nocoPcSyncNow => 'DOWNLOAD NOW';

  @override
  String get nocoPcAutoHint => 'Every time the app starts.';

  @override
  String get nocoPcDisconnectHint =>
      'Disconnecting deletes the token from this PC. Runs already downloaded stay.';

  @override
  String nocoPcProgress(int n, int total) {
    return 'Downloading run $n of $total…';
  }

  @override
  String get nocoPcConnect => 'CONNECT NOCODB';

  @override
  String get nocoPcRefresh => 'Refresh from NocoDB (F5)';

  @override
  String nocoPcIncomplete(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count runs still arriving from the phone',
      one: '1 run still arriving from the phone',
    );
    return '$_temp0';
  }

  @override
  String get nocoGoneTitle => 'RUNS NO LONGER ON NOCODB';

  @override
  String nocoGoneBody(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count runs on this PC are no longer on NocoDB',
      one: '1 run on this PC is no longer on NocoDB',
    );
    return '$_temp0, usually because deleted on the phone. Remove here too?';
  }

  @override
  String get lockPhone => 'PHONE LOCKED';
}
