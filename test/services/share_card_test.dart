import 'dart:io';
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter_test/flutter_test.dart';
import 'package:orma/data/models/track_point.dart';
import 'package:orma/services/export/share_card.dart';

void main() {
  testWidgets('immagine 1080×1350 con traccia e numeri', (tester) async {
    // Un giro ad anello con una pausa a metà (due tratti).
    final pts = [
      for (var i = 0; i <= 360; i++)
        TrackPoint(
          time: DateTime.utc(2026).add(Duration(seconds: i)),
          lat: 45.46 + 0.006 * math.sin(i * math.pi / 180) * (1 + 0.3 * math.sin(i * math.pi / 45)),
          lng: 9.19 + 0.009 * math.cos(i * math.pi / 180),
          accuracy: 4,
          segment: i < 200 ? 0 : 1,
          movingMs: i * 1000,
          distanceM: i * 15.0,
        ),
    ];
    const texts = ShareCardTexts(
      date: 'SAB 13 DIC 2026 · 07:42',
      distance: '5,42',
      distanceUnit: 'KM',
      stats: [('TEMPO', '27:31'), ('RITMO MEDIO', '5\'04"'), ('SALITA', '+48 m')],
    );
    final png = await tester.runAsync(() => ShareCard.render(pts, texts));
    expect(png, isNotNull);
    final codec = await tester.runAsync(() => ui.instantiateImageCodec(png!));
    final frame = await tester.runAsync(() => codec!.getNextFrame());
    expect(frame!.image.width, 1080);
    expect(frame.image.height, 1350);
    final out = Platform.environment['ORMA_CARD_OUT'];
    if (out != null) File(out).writeAsBytesSync(png!);
  });
}
