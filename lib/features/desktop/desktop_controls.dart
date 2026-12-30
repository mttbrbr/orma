import 'dart:math' as math;

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/theme/orma_colors.dart';
import '../../core/theme/orma_text.dart';
import '../../l10n/gen/app_localizations.dart';
import 'explorer_state.dart';
import 'palette.dart';
import 'track_charts.dart';
import 'track_data.dart';

/// Comandi e disposizione comuni alla corsa singola e al confronto.

/// Chiama [escape] quando si preme Esc.
mixin EscapeKey<T extends StatefulWidget> on State<T> {
  /// Vero se c'era qualcosa da togliere.
  bool escape();

  bool _onKey(KeyEvent e) =>
      e is KeyDownEvent && e.logicalKey == LogicalKeyboardKey.escape && escape();

  @override
  void initState() {
    super.initState();
    HardwareKeyboard.instance.addHandler(_onKey);
  }

  @override
  void dispose() {
    HardwareKeyboard.instance.removeHandler(_onKey);
    super.dispose();
  }
}

/// Asse dei grafici: distanza o tempo.
class AxisToggle extends ConsumerWidget {
  const AxisToggle({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    final axis = ref.watch(explorerViewProvider.select((v) => v.axis));
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        for (final (a, label) in [(TrackAxis.distance, l.distance), (TrackAxis.time, l.time)])
          TextButton(
            onPressed: () => ref.read(explorerViewProvider.notifier).setAxis(a),
            style: TextButton.styleFrom(
              foregroundColor: a == axis ? OrmaColors.white : OrmaColors.grey,
              textStyle: OrmaText.label.copyWith(fontSize: 13),
            ),
            child: Text(label),
          ),
      ],
    );
  }
}

/// Grigi o colori.
class PaletteToggle extends ConsumerWidget {
  const PaletteToggle({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    final palette = ref.watch(paletteProvider);
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        for (final (p, label) in [(DesktopPalette.greys, l.paletteGreys), (DesktopPalette.rainbow, l.paletteColors)])
          SquareChip(label: label, active: p == palette, onTap: () => ref.read(paletteProvider.notifier).set(p)),
      ],
    );
  }
}

/// Scelta a riquadro: piena se attiva.
class SquareChip extends StatelessWidget {
  const SquareChip({required this.label, required this.active, required this.onTap, super.key});

  final String label;
  final bool active;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => MouseRegion(
        cursor: SystemMouseCursors.click,
        child: GestureDetector(
          onTap: onTap,
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
            decoration: BoxDecoration(
              color: active ? OrmaColors.white : OrmaColors.black,
              border: Border.all(color: OrmaColors.white),
            ),
            child: Text(
              label,
              style: OrmaText.label.copyWith(fontSize: 12, color: active ? OrmaColors.black : OrmaColors.white),
            ),
          ),
        ),
      );
}

/// Pulsanti di zoom della mappa, in alto a destra.
class MapButtons extends StatelessWidget {
  const MapButtons({required this.onZoom, required this.onFit, super.key});

  final ValueChanged<double> onZoom;
  final VoidCallback onFit;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    Widget button(IconData icon, String tooltip, VoidCallback onTap) => Tooltip(
          message: tooltip,
          child: MouseRegion(
            cursor: SystemMouseCursors.click,
            child: GestureDetector(
              onTap: onTap,
              child: Container(
                width: 34,
                height: 34,
                decoration: BoxDecoration(color: OrmaColors.black, border: Border.all(color: OrmaColors.white)),
                child: Icon(icon, size: 20, color: OrmaColors.white),
              ),
            ),
          ),
        );
    return Column(
      children: [
        button(Icons.add_rounded, l.zoomIn, () => onZoom(0.7)),
        button(Icons.remove_rounded, l.zoomOut, () => onZoom(-0.7)),
        button(Icons.fit_screen_outlined, l.fitMap, onFit),
      ],
    );
  }
}

/// Fonte delle mappe, in basso a sinistra.
class MapAttribution extends StatelessWidget {
  const MapAttribution(this.text, {super.key});

  final String text;

  @override
  Widget build(BuildContext context) => IgnorePointer(
        child: Text(text, style: OrmaText.label.copyWith(fontSize: 10, letterSpacing: 0.3, color: OrmaColors.grey)),
      );
}

/// Mappa sopra, grafici sotto, numeri a destra; in una finestra piccola
/// tutto in colonna, a scorrimento.
class ExplorerLayout extends StatelessWidget {
  const ExplorerLayout({
    required this.map,
    required this.plots,
    required this.charts,
    required this.panel,
    super.key,
  });

  final Widget map;
  final Widget plots;

  /// Quanti grafici ci sono.
  final int charts;
  final Widget panel;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
        builder: (context, box) {
          final wanted = charts * 104.0 + TrackCharts.axisHeight;
          if (box.maxWidth < 760 || box.maxHeight < 520) {
            return ListView(
              children: [
                SizedBox(height: 340, child: map),
                if (charts > 0) SizedBox(height: wanted, child: plots),
                panel,
              ],
            );
          }
          return Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Expanded(
                child: Column(
                  children: [
                    Expanded(child: map),
                    if (charts > 0) ...[
                      const Divider(),
                      SizedBox(height: math.min(wanted, box.maxHeight * 0.55), child: plots),
                      const _Hint(),
                    ],
                  ],
                ),
              ),
              const VerticalDivider(width: 1, color: OrmaColors.greyDark),
              SizedBox(width: 320, child: SingleChildScrollView(child: panel)),
            ],
          );
        },
      );
}

class _Hint extends StatelessWidget {
  const _Hint();

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.fromLTRB(TrackCharts.gutter, 2, 12, 8),
        child: Align(
          alignment: Alignment.centerLeft,
          child: Text(
            AppLocalizations.of(context).chartsHint,
            style: OrmaText.label.copyWith(fontSize: 11, color: const Color(0xFF6A6A6A)),
          ),
        ),
      );
}
