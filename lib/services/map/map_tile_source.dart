import 'package:flutter_map/flutter_map.dart';
import 'package:material_ui/material_ui.dart';

import 'tile_cache.dart';

/// Sorgente dello sfondo della mappa.
///
/// Oggi: tile raster CARTO con cache su disco. In futuro si può
/// aggiungere una sorgente completamente offline da un file PMTiles della
/// propria zona (es. con `vector_map_tiles_pmtiles`) implementando questa
/// interfaccia, senza toccare le schermate.
abstract interface class MapTileSource {
  /// Layer da mettere sotto le tracce.
  Widget buildLayer(BuildContext context);

  /// Testo di attribuzione obbligatorio.
  String get attribution;

  double get maxZoom;
}

/// CARTO "dark_nolabels": nero, strade grigie, niente scritte.
///
/// Dal 1° dicembre 2026 CARTO richiede una chiave API (gratuita per uso
/// non commerciale, fino a 5M tile/mese). Senza chiave risponde con tile
/// "API KEY REQUIRED": in quel caso non carichiamo nulla e resta il nero
/// con la traccia.
///
/// Le tile già viste restano su disco per 30 giorni, il massimo ammesso da
/// CARTO, e in quel tempo si usano anche senza rete. [TileCache] cancella
/// all'avvio quelle più vecchie.
class CartoDarkTileSource implements MapTileSource {
  CartoDarkTileSource({required this.apiKey, String? cacheDirectory})
      : _caching = BuiltInMapCachingProvider.getOrCreateInstance(
          cacheDirectory: cacheDirectory,
          maxCacheSize: 600 * 1024 * 1024,
          overrideFreshAge: TileCache.maxAge,
        );

  final String apiKey;
  final MapCachingProvider _caching;

  bool get hasKey => apiKey.trim().isNotEmpty;

  @visibleForTesting
  String get urlTemplate =>
      'https://basemaps.cartocdn.com/rastertiles/dark_nolabels/{z}/{x}/{y}{r}.png'
      '?key=${Uri.encodeQueryComponent(apiKey.trim())}';

  @override
  String get attribution => '© OpenStreetMap contributors © CARTO';

  @override
  double get maxZoom => 19;

  @override
  Widget buildLayer(BuildContext context) {
    if (!hasKey) return const SizedBox.shrink();
    return TileLayer(
      urlTemplate: urlTemplate,
      userAgentPackageName: 'it.mttbrbr.orma',
      retinaMode: RetinaMode.isHighDensity(context),
      maxNativeZoom: 19,
      maxZoom: maxZoom,
      tileProvider: NetworkTileProvider(
        cachingProvider: _caching,
        silenceExceptions: true,
      ),
      // Offline: le tile mancanti restano trasparenti (si vede il nero
      // con la traccia sopra).
      evictErrorTileStrategy: EvictErrorTileStrategy.notVisibleRespectMargin,
      tileDisplay: const TileDisplay.fadeIn(duration: Duration(milliseconds: 150)),
    );
  }
}
