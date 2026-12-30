# Materiale di terzi

Il codice di Orma è sotto licenza [MIT](LICENSE). Quello che segue appartiene ad altri e resta
sotto le rispettive licenze.

## Mappe

OpenStreetMap e CARTO sono due cose diverse. **OpenStreetMap** è un database libero di strade, acqua
e luoghi, raccolto da volontari: si può usare e ridistribuire citando la fonte e mantenendo la
licenza ODbL. **CARTO** è un servizio che da quei dati disegna immagini pronte per tutto il mondo:
le immagini sono sue e valgono le sue [condizioni](https://carto.com/legal/basemap-terms/), tra cui
chiave personale, crediti visibili, uso gratuito solo entro certi limiti e al massimo 30 giorni di
conservazione sul dispositivo.

- **Dati**: © [OpenStreetMap](https://www.openstreetmap.org/copyright) contributors, licenza
  [ODbL](https://opendatacommons.org/licenses/odbl/).
- **Sfondo nell'app**: basemap *Dark Matter* © [CARTO](https://carto.com/attribution/). Le mappe
  **non** sono in questo repository: l'app le scarica solo se chi la usa inserisce la propria
  chiave CARTO, alle condizioni d'uso di CARTO. La licenza MIT non dà alcun diritto su di esse.
- **Schermate del sito** (`site/img`): non contengono mappe CARTO. Lo sfondo è disegnato dai dati
  di OpenStreetMap e i percorsi sono inventati.
- **Mappa della demo** (`web/data/rome.json`): strade e acqua di Roma estratte da OpenStreetMap e
  semplificate. Questo file è sotto ODbL, non MIT.

I crediti "© OpenStreetMap contributors © CARTO" vanno lasciati visibili sulla mappa.

## Carattere

**Barlow Condensed**, © 2017 The Barlow Project Authors,
[SIL Open Font License 1.1](assets/fonts/OFL.txt). In `assets/fonts` e `site/fonts`.

## Librerie

Non sono copiate nel repository: le scarica `flutter pub get`, ciascuna con la propria licenza.
L'elenco completo, con le versioni, è in `pubspec.lock`. Quelle usate direttamente:

| Licenza | Librerie |
|---|---|
| BSD | Flutter, material_ui, flutter_map, flutter_blue_plus, flutter_secure_storage, sqflite, sqflite_common_ffi, path_provider, path, shared_preferences, wakelock_plus, vibration, share_plus, url_launcher, http, intl, meta |
| MIT | flutter_riverpod, geolocator, permission_handler, flutter_tts, fl_chart, file_picker, uuid, xml |
| Apache 2.0 | latlong2 |

Tra le dipendenze indirette, `dbus` (solo Linux) è sotto MPL 2.0.

La demo sul sito contiene il codice compilato di Flutter e delle librerie: le loro licenze sono nel
file `demo/licenses.txt` pubblicato insieme.

## Marchi

OpenStreetMap, CARTO, NocoDB, Android, Google Play, GitHub e gli altri nomi citati appartengono ai
rispettivi proprietari. Orma non è affiliata a nessuno di loro.
