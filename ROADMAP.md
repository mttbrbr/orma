# Orma — Roadmap

A personal, minimal, black and white running app. Android + iOS, no account and no mandatory cloud:
the data stays on the phone.

Fixed rule: **an update must never lose runs** (same signing key, database migrations with a safety
copy before every schema change, file backup).

## Done

| # | Feature | Notes |
|---|---------|-------|
| 0 | Data safety | Fixed signing key, `orma-pre-vN.db` copy before each migration, backup/restore (merge) from Settings → Data. Fixed a bug that deleted GPS points at the end of a run. |
| 1 | Week/month summary | On top of the history: this week, last week, the month, chart of the last 12 weeks. |
| 2 | Personal records | Best 1k, 5k, 10k, half, marathon and longest run; computed for old runs too; voice announcement of a new record during the run. |
| 3 | Elevation | MSL altitude, ascent/descent with hysteresis, elevation profile. |
| 3b | Bluetooth heart rate strap | Any standard strap (Polar, Coospo, Garmin…): live and spoken heart rate, average/max, zones, chart. *To be tried with a real strap.* |
| 4 | Same route | Recognises runs on the same loop, the fastest one, the comparison. |
| 5 | Goal and pace | Distance or time goal with a progress bar, target pace with alerts, configurable frequency of voice prompts. |
| 6 | Intervals | Warm-up, N × work/recovery (by distance or time), cool-down; voice, vibration, lap table. |
| 7 | Diary and shoes | Perceived effort 1–10, note, shoes with km covered and a replacement warning. |
| 8 | Image to share | Black and white 1080×1350 PNG with track and numbers. |
| 9 | Import | GPX, TCX and FIT (Strava, Garmin, Coros…), several files at once, duplicates skipped. |
| 10 | Android home screen | "This week" widget with a RUN button and a "Start run" icon shortcut. |
| 11 | NocoDB sync | Everyone connects their own NocoDB (address, token, base, table); one row per run, updated without duplicates; phone → NocoDB only. |

## Next ideas

In proposed order of priority.

### During the run
- [ ] **Challenge yourself** — on the same route the voice says "you are 12 s ahead" of your best time; a "ghost" on the map.
- [ ] **Follow a route** — load a GPX to follow, with voice and vibration if you leave it.
- [ ] **"Turn back now"** — for out-and-back runs: a prompt at half the chosen distance.
- [x] **Cadence** — steps per minute from the phone's sensor (Android only).
- [ ] **Metronome** — spoken, at the chosen cadence.

### Training and analysis
- [ ] **Race time prediction** — 5k, 10k, half, marathon estimated from records, and their trend.
- [ ] **Training load** — recent km compared with the previous weeks, with a warning if you increase too fast.
- [ ] **Weather of the run** — temperature, wind and rain saved for each run (Open-Meteo, free, no account).
- [ ] **Calendar and map of all runs** — a grid of the year and overlaid routes.
- [ ] **Year in review** — a black and white image in December.

### Connections
- [ ] **Health Connect** (Android) — runs in Google Fit and health apps too.
- [ ] **Upload to Strava**.

### Postponed
- [ ] **iPhone widget** — needs a Mac to build.
- [ ] **Two-way NocoDB sync** — today, edits made on NocoDB do not come back to the app.
