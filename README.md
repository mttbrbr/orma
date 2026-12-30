<p align="center"><img src="site/icon.svg" width="88" alt="Orma icon"></p>
<h1 align="center">Orma</h1>
<p align="center">A minimal running app for personal use (Android and iOS, no store).<br>Records route, speed and time with GPS. No account, no social features, no data collection.</p>

<p align="center">
  <img src="site/img/en-live.webp" width="200" alt="A run in progress">
  <img src="site/img/en-history.webp" width="200" alt="Run history">
  <img src="site/img/en-paris.webp" width="200" alt="Details of one run">
</p>
<p align="center"><img src="site/img/en-berlin.webp" width="640" alt="Comparing three runs on the desktop"></p>
<p align="center"><sub>Screenshots use invented runs on streets drawn from OpenStreetMap data (© OpenStreetMap contributors).</sub></p>

Only the source code is distributed: to try the app, build it yourself.
[How it computes the numbers](site/en/how-it-works.html) · [Privacy](site/en/privacy.html) ·
[MIT license](LICENSE) · [Third-party material](THIRD_PARTY.md)

The interface is available in English and Italian. Code comments are mostly in Italian.

## Commands

With Flutter on your `PATH`:

```sh
flutter pub get
flutter gen-l10n            # regenerate translations after editing lib/l10n/*.arb
flutter analyze
flutter test
flutter run --release       # install and start on the connected phone
```

## Orma on a PC (Linux)

Same project, separate entry point (`lib/main_desktop.dart`): it browses a **read-only** copy of your
runs. It does not record, edit or send anything to NocoDB.

```sh
flutter build linux --release -t lib/main_desktop.dart
build/linux/x64/release/bundle/orma [backup.db]
```

List on the left, run on the right, with linked map, charts and splits:

- **Mouse** over the map or charts: data at that point (pace, heart rate, cadence, altitude, clock).
- **Drag** on a chart, or click a split: numbers for that section. Esc clears it.
- **Wheel** on the charts: zoom around the mouse; **Shift + wheel**, or two fingers sideways on the
  touchpad, scrolls. *All* or Esc goes back to the whole run.
- **Greys or colours**: in colour, from light blue (low, slow) to purple (high, fast), with the same
  scale on map and charts.
- **Shaded track** by pace, heart rate, cadence or altitude (in greys: lighter = higher).
- **Step length** (one foot to the other): distance divided by steps, so only for runs with cadence.
- **First and second half**, excluding the first 2 minutes: tells whether you slow down and whether
  that comes from step length or cadence, but only when distance and GPS speed agree.
- **Up/down arrows** change run; **Ctrl+click** (or right click) compares up to 4.

In a **comparison**, map, overlaid charts and numbers sit together: the mouse on a chart or near a
track shows where each run was at that distance (or time), and dragging gives the averages of each
run in that section. In colour each run has its own; in greys they differ by tone and dashes.

Runs arrive in two ways:

- **NocoDB**: Settings → sync section, with the same address, base and table as on the phone.
  Downloads at start and with F5, using reads only. The token is in
  `~/.local/share/it.mttbrbr.orma/nocodb_token`, readable only by the user.
- **Backup**, without a network: see below.

If a run is no longer on NocoDB (deleted on the phone) the app asks whether to remove it from the PC.

Save the file on the phone (Settings → Data → *Save backup*) and open it on the PC. Opening a newer
one brings in new runs and edits (notes, effort, shoes). If the PC has runs missing from the backup,
the app asks whether to remove them: it never deletes on its own. The PC copy is
`~/.local/share/it.mttbrbr.orma/orma.db`. It uses the system SQLite library (`hooks` in
`pubspec.yaml`), so the APK does not carry an extra one.

## Structure

```
lib/
  main.dart, app.dart        start-up, theme, language
  main_desktop.dart          PC start-up (read-only)
  main_demo.dart             browser demo with invented runs
  core/                      black/white theme, animations, formatting, geometry (haversine,
                             moving average of speed, splits), vibration
  data/                      models, SQLite (sqflite) with migrations, settings, sync
  services/
    location/                geolocator (foreground service / iOS background), permissions,
                             GpsHub (sole owner of the GPS stream)
    recording/               RunSession (pure logic: GPS filter, auto-pause, splits)
                             and RunRecorder (timer, periodic saving, voice)
    voice/                   voice prompts (flutter_tts)
    map/                     tile source (CARTO dark_nolabels + disk cache)
    export/                  GPX and CSV
  features/                  run (run and glance view), history, compare, settings, export
  shared/                    map, track on black, charts, hold-to-press button
design/icon_preview.html     icon proposals
```

## Not losing data

- **Signing**: Android installs an update only if it is signed with the same key as the installed
  app; otherwise you must uninstall and the runs are lost. Create your own keystore, **keep a copy
  outside your PC** and never replace it. Point to it in `android/key.properties`, which Git ignores:
  ```properties
  storeFile=/path/to/your.keystore
  storePassword=<store password>
  keyAlias=<key alias>
  keyPassword=<key password>
  ```
- **Migrations**: the schema is updated by `OrmaDatabase._migrate` without touching the data. Before
  each migration the app saves `orma-pre-vN.db` next to the database.
- **Backup**: Settings → Data → *Save backup* writes a `.db` file wherever you want (Drive,
  Downloads…). *Restore* only adds missing runs and never deletes anything.

## Technical choices

- **Current pace**: GPS Doppler speed, moving average over the last ~12 s; fixes with accuracy
  > 20 m are ignored. Average pace and splits come from the filtered distance and moving time.
- **GPS filter**: drops fixes with accuracy > 20 m, out-of-order ones and jumps above ~12 m/s (net of
  uncertainty). Jitter while standing still does not add distance.
- **Auto-pause**: pauses below 1.0 m/s for ~6 s, resumes above 1.5 m/s after ~2 s. Seconds spent
  still before the pause are removed from the time, those at restart are added back.
- **Screen off**: Android uses geolocator's foreground service (notification + CPU wakelock), iOS
  uses background location updates. The "While using the app" permission is enough.
- **Locked phone**: if Orma was open during the run, pace, distance, time, cadence and zone-coloured
  heart rate stay above the lock screen, without buttons (`lock_view.dart`, `LockScreen.kt`). With
  another app in front, the notification shows the main numbers (`run_notification.dart`,
  `RunNotification.kt`).
- **Recovery**: the run is saved every 10 s. If the system closes the app, at restart you can resume,
  save or delete it.
- **Map**: from 1 December 2026 CARTO requires an API key (free for personal use up to 5 million
  tiles a month: <https://carto.com/basemaps/apikey>). Enter it in Settings → Map, or at build time
  with `--dart-define=CARTO_KEY=...`. Without a key the map only shows the track on black. Viewed
  tiles stay cached (up to 600 MB) for 30 days, the maximum CARTO allows; at start the app deletes
  older ones, and all of them if the key is removed.
- **Icon**: sources in `assets/icon/` (from `design/icons/12-piede-salto.svg`), regenerated with
  `dart run flutter_launcher_icons`. The Android foreground is enlarged because the generator adds a
  16% margin.

## Statistics

- **Summary**: current week (from Monday) and month, km over the last 12 weeks.
- **Records**: best time over 1, 5, 10 km, half and full marathon, also inside a longer run (sliding
  window over moving time, `efforts` table computed lazily). Runs without a track use the km splits.
  Voice prompt during the run.
- **Elevation**: GPS altitude (MSL on Android 14+) smoothed over ±40 m, counted with 3 m hysteresis.
- **Heart rate strap**: standard Bluetooth Heart Rate profile (0x180D/0x2A37), so Polar, Coospo,
  Garmin, Wahoo… (`flutter_blue_plus` 1.34, BSD: 2.x conflicts with `wakelock_plus` over `dbus`).
  Connected with the app in the foreground or during a run, it reconnects by itself. Heart rate is
  saved in the points (`points.hr`), zones are % of max HR, and it is exported to GPX with the Garmin
  extension.
- **Cadence**: steps per minute over the last ~10 s from the phone's step sensor
  (`TYPE_STEP_DETECTOR`, `StepStream.kt`; "Physical activity" permission). Active only during a run,
  saved in the points (`points.cad`). Without the permission the run is still recorded. Android only
  for now.

## Ready for future additions

- **Offline PMTiles map**: implement `MapTileSource` (`services/map/map_tile_source.dart`) and
  replace it in `mapTileSourceProvider`.
- **Similar routes**: every run stores start, finish and bounding box (indexed to filter candidates
  before comparing tracks).

## Notes

- `compileSdk = 37` (required by permission_handler 13); the target stays Flutter's own.
- `geolocator` is held at 14.0.1: 14.2.0 conflicts with `wakelock_plus` (dbus, Linux only).
- iOS is configured (Info.plist, IT/EN permission texts, `location` and `audio` background modes) but
  must be built on a Mac with Xcode.
- Map: © OpenStreetMap contributors © CARTO.

## Syncing with NocoDB

In Settings, sync section: the address of your own NocoDB, an API token (Account → Tokens), the base
and the name of the runs table (default "Orma corse"). Orma creates missing tables, or adds only the
missing columns. Table names are in Italian:

| Table | One row per | Link |
|---|---|---|
| Orma corse | run (summary, pace, heart rate and zones, cadence, elevation, effort, note, shoes, polyline) | `uuid` |
| Orma punti | GPS point (time, position, altitude, speed, heart rate, cadence, accuracy, segment) | `run_uuid` |
| Orma parziali | km split (time, pace, average heart rate, elevation) | `run_uuid` |
| Orma scarpe | pair of shoes (total km, threshold, retired) | `shoe_id` |

Runs are recognised by `uuid`: editing a run updates its row, and reinstalling the app creates no
duplicates. Points and splits are sent once (in blocks of 100, NocoDB's maximum) and redone from
scratch only if incomplete on NocoDB. On the first connection, and when the app starts sending new
data, the whole history is checked again. The phone only sends, the PC only downloads. Deleting a run
on the phone also deletes it from NocoDB, with its points and splits. The phone keeps the token in
the system keychain (flutter_secure_storage).

To test against a real NocoDB (for example `docker run -p 18080:8080 nocodb/nocodb`):

```sh
ORMA_NOCODB_URL=http://localhost:18080 ORMA_NOCODB_TOKEN=… flutter test test/services/sync
```

## Website

Plain HTML and CSS in `site/` (Italian, with English in `site/en/`), no external resources. Every push
to `main` that touches the site or the app makes `.github/workflows/site.yml` build the demo and
publish everything on GitHub Pages. To view it locally: `python3 -m http.server -d site`.

The **demo** (`/demo`) is the PC version compiled for the browser (`lib/main_demo.dart`, page in
`web/`), with runs and streets in `web/data/`. It uses no network, files or browser storage.

```sh
flutter build web --release -t lib/main_demo.dart --no-web-resources-cdn -o site/demo
```

Screenshots use invented routes and data on streets drawn from OpenStreetMap data: never put real
runs or CARTO maps there. If what the app stores or sends changes, update the privacy page in both
languages.

## License

Code under the [MIT](LICENSE) license. Maps, typeface and libraries have their own licences: see
[THIRD_PARTY.md](THIRD_PARTY.md).
