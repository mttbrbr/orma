import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:orma/shared/widgets/map_attribution.dart';

void main() {
  const credits = '© OpenStreetMap contributors © CARTO';

  Future<void> pump(WidgetTester tester, {required bool hold}) => tester.pumpWidget(
        MaterialApp(home: Scaffold(body: MapAttribution(credits, hold: hold))),
      );

  testWidgets('i due nomi sono link, il resto è testo', (tester) async {
    await pump(tester, hold: false);
    expect(find.byType(GestureDetector), findsNWidgets(2));
    expect(find.text('OpenStreetMap'), findsOneWidget);
    expect(find.text('CARTO'), findsOneWidget);
    final all = tester.widgetList<Text>(find.byType(Text)).map((t) => t.data).join();
    expect(all, credits);
    for (final g in tester.widgetList<GestureDetector>(find.byType(GestureDetector))) {
      expect(g.onTap, isNotNull);
    }
  });

  testWidgets('durante la corsa si aprono solo tenendo premuto', (tester) async {
    await pump(tester, hold: true);
    for (final g in tester.widgetList<GestureDetector>(find.byType(GestureDetector))) {
      expect(g.onTap, isNull);
      expect(g.onLongPress, isNotNull);
    }
  });
}
