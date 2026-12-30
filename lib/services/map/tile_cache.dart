import 'dart:io';
import 'dart:isolate';

import 'package:path/path.dart' as p;

/// Regole di CARTO sulle mappe salvate nel dispositivo (Basemap Terms, § 9):
/// al massimo 30 giorni, e niente quando non si usa più il servizio.
abstract final class TileCache {
  static const maxAge = Duration(days: 30);

  /// Da chiamare all'avvio, prima di mostrare una mappa: cancella le tile
  /// scaricate (o riconfermate dal server) da più di [maxAge], oppure tutte
  /// se non c'è una chiave. Tocca solo [directory], mai le corse.
  static Future<void> clean(String directory, {required bool hasKey}) async {
    try {
      await Isolate.run(() => _clean(directory, hasKey, DateTime.now()));
    } on Exception {
      // Una tile non cancellabile non deve impedire l'avvio.
    }
  }

  static void _clean(String directory, bool hasKey, DateTime now) {
    final root = Directory(directory);
    if (!root.existsSync()) return;
    if (!hasKey) return root.deleteSync(recursive: true);

    // La sottocartella e il contatore sono di flutter_map.
    final tiles = Directory(p.join(directory, 'fm_cache'));
    if (!tiles.existsSync()) return;
    final counter = File(p.join(tiles.path, 'sizeMonitor.bin'));
    var removed = false;
    for (final f in tiles.listSync().whereType<File>()) {
      if (p.equals(f.path, counter.path)) continue;
      if (now.difference(f.lastModifiedSync()) < maxAge) continue;
      try {
        f.deleteSync();
        removed = true;
      } on FileSystemException {
        // Si riprova al prossimo avvio.
      }
    }
    // Senza contatore flutter_map ricalcola lo spazio occupato.
    if (removed && counter.existsSync()) counter.deleteSync();
  }
}
