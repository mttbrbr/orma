import 'package:flutter_map/flutter_map.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:latlong2/latlong.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/theme/orma_colors.dart';
import '../../core/theme/orma_motion.dart';
import '../../core/theme/orma_text.dart';
import '../../data/providers.dart';
import '../../l10n/gen/app_localizations.dart';
import '../../services/map/map_tile_source.dart';
import '../route_geometry.dart';

/// Directory della cache delle tile (impostata in `main`).
final tileCacheDirProvider = Provider<String?>((ref) => null);

final mapTileSourceProvider = Provider<MapTileSource>(
  (ref) => CartoDarkTileSource(
    apiKey: ref.watch(settingsProvider.select((s) => s.cartoKey)),
    cacheDirectory: ref.watch(tileCacheDirProvider),
  ),
);

/// Mappa di Orma: sfondo nero (anche senza rete), tracce in bianco/grigio.
///
/// Con [position] e [follow] la mappa segue il corridore; se l'utente la
/// sposta, compare il pulsante per ricentrare.
class OrmaMap extends ConsumerStatefulWidget {
  const OrmaMap({
    required this.routes,
    this.position,
    this.follow = false,
    this.revision = 0,
    this.interactive = true,
    this.padding = const EdgeInsets.all(36),
    super.key,
  });

  final List<RouteLine> routes;
  final LatLng? position;
  final bool follow;

  /// Cambia quando cambiano i dati (per ridisegnare senza confrontare liste).
  final int revision;
  final bool interactive;
  final EdgeInsets padding;

  @override
  ConsumerState<OrmaMap> createState() => _OrmaMapState();
}

class _OrmaMapState extends ConsumerState<OrmaMap> {
  final _controller = MapController();
  bool _following = true;
  bool _ready = false;

  static const _followZoom = 16.5;

  @override
  void didUpdateWidget(OrmaMap old) {
    super.didUpdateWidget(old);
    final p = widget.position;
    if (_ready && widget.follow && _following && p != null && p != old.position) {
      _controller.move(p, _controller.camera.zoom);
    }
  }

  CameraFit? _initialFit() {
    final pts = widget.routes.expand((r) => r.allPoints).toList();
    if (widget.follow || pts.length < 2) return null;
    return CameraFit.coordinates(
      coordinates: pts,
      padding: widget.padding,
      maxZoom: 17,
    );
  }

  void _recenter() {
    final p = widget.position;
    if (p == null) return;
    setState(() => _following = true);
    _controller.move(p, _followZoom);
  }

  @override
  Widget build(BuildContext context) {
    final source = ref.watch(mapTileSourceProvider);
    final l = AppLocalizations.of(context);
    final fallbackCenter = widget.position ??
        widget.routes.expand((r) => r.allPoints).firstOrNull ??
        const LatLng(45.4642, 9.19);

    return Stack(
      children: [
        FlutterMap(
          mapController: _controller,
          options: MapOptions(
            backgroundColor: OrmaColors.black,
            // Niente griglia segnaposto: senza rete resta nero con la traccia.
            backgroundGridOptions: null,
            initialCenter: fallbackCenter,
            initialZoom: widget.follow ? _followZoom : 15,
            initialCameraFit: _initialFit(),
            maxZoom: source.maxZoom,
            minZoom: 3,
            interactionOptions: InteractionOptions(
              flags: widget.interactive
                  ? InteractiveFlag.all & ~InteractiveFlag.rotate
                  : InteractiveFlag.none,
            ),
            onMapReady: () => _ready = true,
            onPositionChanged: (camera, hasGesture) {
              if (hasGesture && widget.follow && _following) {
                setState(() => _following = false);
              }
            },
          ),
          children: [
            source.buildLayer(context),
            PolylineLayer(
              polylines: [
                for (final route in widget.routes)
                  for (final seg in route.segments)
                    if (seg.length > 1) _polyline(seg, route.style),
              ],
            ),
            if (widget.position case final p?)
              CircleLayer(
                circles: [
                  CircleMarker(
                    point: p,
                    radius: 7,
                    color: OrmaColors.white,
                    borderColor: OrmaColors.black,
                    borderStrokeWidth: 3,
                  ),
                ],
              ),
          ],
        ),
        Positioned(
          left: 6,
          bottom: 4,
          child: IgnorePointer(
            child: Text(
              source.attribution,
              style: OrmaText.label.copyWith(
                fontSize: 10,
                letterSpacing: 0.3,
                color: OrmaColors.grey,
              ),
            ),
          ),
        ),
        if (widget.follow)
          Positioned(
            right: 8,
            top: 8,
            child: AnimatedSwitcher(
              duration: OrmaMotion.fast,
              child: _following
                  ? const SizedBox.shrink()
                  : _MapChip(label: l.recenter, onTap: _recenter),
            ),
          ),
      ],
    );
  }

  static Polyline _polyline(List<LatLng> pts, RouteStyle style) {
    final (color, dashed) = switch (style) {
      RouteStyle.white => (OrmaColors.white, false),
      RouteStyle.grey => (OrmaColors.greyMid, false),
      RouteStyle.whiteDashed => (OrmaColors.white, true),
      RouteStyle.greyDashed => (OrmaColors.greyMid, true),
    };
    return Polyline(
      points: pts,
      color: color,
      strokeWidth: 4,
      strokeCap: StrokeCap.round,
      strokeJoin: StrokeJoin.round,
      pattern: dashed
          ? StrokePattern.dashed(segments: const [10, 8])
          : const StrokePattern.solid(),
    );
  }
}

class _MapChip extends StatelessWidget {
  const _MapChip({required this.label, required this.onTap});
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        color: OrmaColors.white,
        child: Text(label, style: OrmaText.label.copyWith(color: OrmaColors.black)),
      ),
    );
  }
}
