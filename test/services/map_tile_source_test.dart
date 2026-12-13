import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:orma/services/map/map_tile_source.dart';

void main() {
  final dir = Directory.systemTemp.createTempSync('orma_tiles').path;

  test('senza chiave non si caricano tile; con chiave va nella query', () {
    final none = CartoDarkTileSource(apiKey: '  ', cacheDirectory: dir);
    expect(none.hasKey, isFalse);

    final keyed = CartoDarkTileSource(apiKey: ' abc123 ', cacheDirectory: dir);
    expect(keyed.hasKey, isTrue);
    expect(keyed.urlTemplate, endsWith('/rastertiles/dark_nolabels/{z}/{x}/{y}{r}.png?key=abc123'));
  });
}
