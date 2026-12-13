import 'dart:async';
import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

/// Carica il vero font dell'app nei test dei widget, così le misure del
/// testo sono realistiche (di default i test usano glifi quadrati).
Future<void> testExecutable(FutureOr<void> Function() testMain) async {
  TestWidgetsFlutterBinding.ensureInitialized();
  final loader = FontLoader('BarlowCondensed');
  for (final w in ['Medium', 'SemiBold', 'ExtraBold', 'Black']) {
    final bytes = File('assets/fonts/BarlowCondensed-$w.ttf').readAsBytesSync();
    loader.addFont(Future.value(ByteData.sublistView(bytes)));
  }
  await loader.load();
  await testMain();
}
