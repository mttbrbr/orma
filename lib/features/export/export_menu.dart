import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/theme/orma_colors.dart';
import '../../core/theme/orma_text.dart';
import '../../data/models/run.dart';
import '../../data/providers.dart';
import '../../l10n/gen/app_localizations.dart';
import 'export_actions.dart';

/// Pulsante per esportare una corsa: immagine o GPX.
class ExportMenu extends ConsumerWidget {
  const ExportMenu({required this.run, super.key});

  final Run run;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (ref.watch(demoModeProvider)) return const SizedBox.shrink();
    final l = AppLocalizations.of(context);
    return PopupMenuButton<String>(
      tooltip: l.share,
      icon: const Icon(Icons.ios_share_rounded),
      color: OrmaColors.black,
      shape: const RoundedRectangleBorder(side: BorderSide(color: OrmaColors.white)),
      onSelected: (v) => v == 'image'
          ? ExportActions.shareImage(context, ref, run)
          : ExportActions.shareGpx(context, ref, run),
      itemBuilder: (_) => [
        PopupMenuItem(value: 'image', child: Text(l.shareImage, style: OrmaText.label)),
        PopupMenuItem(value: 'gpx', child: Text(l.exportGpx, style: OrmaText.label)),
      ],
    );
  }
}
