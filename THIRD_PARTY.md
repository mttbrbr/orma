# Third-party material

Orma's code is under the [MIT](LICENSE) license. What follows belongs to others and stays under its
own licences.

## Maps

OpenStreetMap and CARTO are two different things. **OpenStreetMap** is a free database of streets,
water and places collected by volunteers: it can be used and redistributed by citing the source and
keeping the ODbL licence. **CARTO** is a service that draws ready-made images of the whole world from
that data: the images are CARTO's and its [terms](https://carto.com/legal/basemap-terms/) apply,
including a personal key, visible credits, free use only within certain limits and at most 30 days of
storage on the device.

- **Data**: © [OpenStreetMap](https://www.openstreetmap.org/copyright) contributors,
  [ODbL](https://opendatacommons.org/licenses/odbl/) licence.
- **Background in the app**: *Dark Matter* basemap © [CARTO](https://carto.com/attribution/). The maps
  are **not** in this repository: the app downloads them only if the user enters their own CARTO key,
  under CARTO's terms of use. The MIT license gives no right over them.
- **Website screenshots** (`site/img`): they contain no CARTO maps. The background is drawn from
  OpenStreetMap data and the routes are invented.
- **Demo map** (`web/data/rome.json`): streets and water of Rome extracted from OpenStreetMap and
  simplified. This file is under ODbL, not MIT.

The credits "© OpenStreetMap contributors © CARTO" must stay visible on the map.

## Typeface

**Barlow Condensed**, © 2017 The Barlow Project Authors,
[SIL Open Font License 1.1](assets/fonts/OFL.txt). In `assets/fonts` and `site/fonts`.

## Libraries

They are not copied into the repository: `flutter pub get` downloads them, each with its own licence.
The full list, with versions, is in `pubspec.lock`. Those used directly:

| Licence | Libraries |
|---|---|
| BSD | Flutter, material_ui, flutter_map, flutter_blue_plus, flutter_secure_storage, sqflite, sqflite_common_ffi, path_provider, path, shared_preferences, wakelock_plus, vibration, share_plus, url_launcher, http, intl, meta |
| MIT | flutter_riverpod, geolocator, permission_handler, flutter_tts, fl_chart, file_picker, uuid, xml |
| Apache 2.0 | latlong2 |

Among indirect dependencies, `dbus` (Linux only) is under MPL 2.0.

The website demo contains the compiled code of Flutter and the libraries: their licences are in the
`demo/licenses.txt` file published with it.

## Trademarks

OpenStreetMap, CARTO, NocoDB, Android, Google Play, GitHub and the other names mentioned belong to
their respective owners. Orma is not affiliated with any of them.
