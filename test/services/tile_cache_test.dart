import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:orma/services/map/tile_cache.dart';
import 'package:path/path.dart' as p;

void main() {
  late Directory dir;
  File file(String name, int days) => File(p.join(dir.path, 'fm_cache', name))
    ..createSync(recursive: true)
    ..setLastModifiedSync(DateTime.now().subtract(Duration(days: days)));

  setUp(() => dir = Directory.systemTemp.createTempSync('orma_cache'));
  tearDown(() {
    if (dir.existsSync()) dir.deleteSync(recursive: true);
  });

  test('via le mappe di oltre 30 giorni, il contatore si rifà', () async {
    final (old, recent, counter) = (file('a', 31), file('b', 29), file('sizeMonitor.bin', 40));
    await TileCache.clean(dir.path, hasKey: true);
    expect(old.existsSync(), isFalse);
    expect(recent.existsSync(), isTrue);
    expect(counter.existsSync(), isFalse);
  });

  test('se non c’è niente di vecchio non tocca nulla', () async {
    final (recent, counter) = (file('b', 1), file('sizeMonitor.bin', 40));
    await TileCache.clean(dir.path, hasKey: true);
    expect(recent.existsSync(), isTrue);
    expect(counter.existsSync(), isTrue);
  });

  test('senza chiave CARTO non resta nessuna mappa', () async {
    file('b', 1);
    await TileCache.clean(dir.path, hasKey: false);
    expect(dir.existsSync(), isFalse);
    // Anche se la cartella non c'è.
    await TileCache.clean(dir.path, hasKey: false);
  });
}
