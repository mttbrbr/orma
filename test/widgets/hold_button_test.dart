import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:orma/shared/widgets/hold_button.dart';

void main() {
  Future<void> pumpButton(WidgetTester tester, List<int> counter) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Center(
          child: HoldButton(
            holdDuration: const Duration(milliseconds: 1000),
            onComplete: () => counter[0]++,
            foreground: Colors.white,
            background: Colors.black,
            semanticLabel: 'pausa',
            child: const Icon(Icons.pause),
          ),
        ),
      ),
    );
  }

  testWidgets('scatta solo tenendo premuto per tutta la durata', (tester) async {
    final counter = [0];
    await pumpButton(tester, counter);

    var g = await tester.startGesture(tester.getCenter(find.byType(HoldButton)));
    await tester.pump(const Duration(milliseconds: 500));
    await g.up();
    await tester.pumpAndSettle();
    expect(counter[0], 0);

    g = await tester.startGesture(tester.getCenter(find.byType(HoldButton)));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 600));
    await tester.pump(const Duration(milliseconds: 500));
    expect(counter[0], 1);
    await g.up();
    await tester.pumpAndSettle();
    expect(counter[0], 1);
  });

  testWidgets('dopo un rilascio anticipato, una pressione completa scatta', (tester) async {
    final counter = [0];
    await tester.pumpWidget(
      MaterialApp(
        home: Center(
          child: HoldButton(
            holdDuration: const Duration(milliseconds: 1600),
            onComplete: () => counter[0]++,
            foreground: Colors.white,
            background: Colors.black,
            semanticLabel: 'stop',
            child: const Icon(Icons.stop),
          ),
        ),
      ),
    );
    var g = await tester.startGesture(tester.getCenter(find.byType(HoldButton)));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 1100));
    await g.up();
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    expect(counter[0], 0);
    // ignore: avoid_dynamic_calls
    expect((tester.state(find.byType(HoldButton)) as dynamic).progress, 0.0,
        reason: "rilasciando, l'anello torna a zero");

    g = await tester.startGesture(tester.getCenter(find.byType(HoldButton)));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 1500));
    expect(counter[0], 0, reason: 'non deve scattare prima di 1,6 s');
    await tester.pump(const Duration(milliseconds: 200));
    expect(counter[0], 1);
    await g.up();
    await tester.pumpAndSettle();
  });

  testWidgets('se l\'azione rimuove il pulsante, il rilascio non dà errori', (tester) async {
    final visible = ValueNotifier(true);
    await tester.pumpWidget(
      MaterialApp(
        home: Center(
          child: ValueListenableBuilder<bool>(
            valueListenable: visible,
            builder: (context, show, _) => show
                ? HoldButton(
                    holdDuration: const Duration(milliseconds: 1000),
                    onComplete: () => visible.value = false,
                    foreground: Colors.white,
                    background: Colors.black,
                    semanticLabel: 'pausa',
                    child: const Icon(Icons.pause),
                  )
                : const Text('in pausa'),
          ),
        ),
      ),
    );
    final g = await tester.startGesture(tester.getCenter(find.byType(HoldButton)));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 1100));
    await tester.pump();
    expect(find.text('in pausa'), findsOneWidget);
    await g.up();
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
  });
}
