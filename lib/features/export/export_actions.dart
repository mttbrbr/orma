import 'dart:io';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';

import '../../core/format/formatters.dart';
import '../../core/geo/elevation.dart';
import '../../core/stats/heart_rate_stats.dart';
import '../../data/models/run.dart';
import '../../data/providers.dart';
import '../../l10n/gen/app_localizations.dart';
import '../../services/export/csv_exporter.dart';
import '../../services/export/gpx_exporter.dart';
import '../../services/export/share_card.dart';

/// Esportazione e condivisione col menu di sistema.
abstract final class ExportActions {
  static Future<void> shareGpx(BuildContext context, Run run) async {
    final origin = _origin(context);
    final file = await _write(GpxExporter.fileName(run), GpxExporter.build(run));
    await SharePlus.instance.share(
      ShareParams(
        files: [XFile(file.path, mimeType: 'application/gpx+xml')],
        subject: GpxExporter.fileName(run),
        sharePositionOrigin: origin,
      ),
    );
  }

  static Future<void> shareCsv(BuildContext context, WidgetRef ref) async {
    final origin = _origin(context);
    final runs = await ref.read(runRepositoryProvider).listRuns();
    final name = CsvExporter.fileName(DateTime.now());
    final file = await _write(name, CsvExporter.build(runs));
    await SharePlus.instance.share(
      ShareParams(
        files: [XFile(file.path, mimeType: 'text/csv')],
        subject: name,
        sharePositionOrigin: origin,
      ),
    );
  }

  /// Testi dell'immagine: tempo, ritmo e, se ci sono, dislivello o battito.
  static ShareCardTexts cardTexts(AppLocalizations l, String locale, Run run, {required int maxHr}) {
    final points = run.points ?? const [];
    final elevation = Elevation.compute(points);
    final hr = HeartRateStats.compute(points, maxHr: maxHr);
    return ShareCardTexts(
      date: '${Fmt.date(run.startedAt, locale)} · ${Fmt.timeOfDay(run.startedAt, locale)}'.toUpperCase(),
      distance: Fmt.km(run.distanceM, locale),
      distanceUnit: l.distanceUnit.toUpperCase(),
      stats: [
        (l.time, Fmt.duration(run.movingMs)),
        (l.avgPace, Fmt.pace(run.avgPaceSecPerKm)),
        if (elevation != null && elevation.gainM >= 10)
          (l.elevationGain, '+${elevation.gainM.round()} m')
        else if (hr != null)
          (l.avgHeartRate, '${hr.avg}'),
      ],
    );
  }

  static Future<void> shareImage(BuildContext context, WidgetRef ref, Run run) async {
    final origin = _origin(context);
    final l = AppLocalizations.of(context);
    final locale = Localizations.localeOf(context).toLanguageTag();
    final texts = cardTexts(l, locale, run, maxHr: ref.read(settingsProvider).maxHr);
    final png = await ShareCard.render(run.points ?? const [], texts);
    final name = GpxExporter.fileName(run).replaceAll('.gpx', '.png');
    final dir = Directory(p.join((await getTemporaryDirectory()).path, 'export'));
    await dir.create(recursive: true);
    final file = await File(p.join(dir.path, name)).writeAsBytes(png, flush: true);
    await SharePlus.instance.share(
      ShareParams(files: [XFile(file.path, mimeType: 'image/png')], sharePositionOrigin: origin),
    );
  }

  static Future<File> _write(String name, String content) async {
    final dir = Directory(p.join((await getTemporaryDirectory()).path, 'export'));
    await dir.create(recursive: true);
    return File(p.join(dir.path, name)).writeAsString(content, flush: true);
  }

  /// Necessario su iPad per posizionare il menu di condivisione.
  static Rect? _origin(BuildContext context) {
    final box = context.findRenderObject() as RenderBox?;
    return box == null ? null : box.localToGlobal(Offset.zero) & box.size;
  }
}
