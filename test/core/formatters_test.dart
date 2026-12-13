import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:orma/core/format/formatters.dart';
import 'package:orma/core/geo/geo_math.dart';

void main() {
  setUpAll(() async {
    await initializeDateFormatting('it');
    await initializeDateFormatting('en');
  });

  test('durata', () {
    expect(Fmt.duration(0), '0:00');
    expect(Fmt.duration(59999), '0:59');
    expect(Fmt.duration(65000), '1:05');
    expect(Fmt.duration(3600000), '1:00:00');
    expect(Fmt.duration(3725000), '1:02:05');
  });

  test('ritmo', () {
    expect(Fmt.pace(307), "5'07\"");
    expect(Fmt.pace(359.6), "6'00\"");
    expect(Fmt.pace(null), Fmt.noPace);
    expect(Fmt.pace(double.infinity), Fmt.noPace);
    expect(Fmt.pace(2000), Fmt.noPace);
    expect(Fmt.paceParts(307), (5, 7));
  });

  test('distanza troncata e separatore decimale per lingua', () {
    expect(Fmt.km(4999, 'it'), '4,99');
    expect(Fmt.km(4999, 'en'), '4.99');
    expect(Fmt.km(0, 'it'), '0,00');
    expect(Fmt.km(12345.6, 'en'), '12.34');
  });

  test('velocità km/h', () {
    expect(Fmt.kmh(10 / 3.6, 'it'), '10,0');
    expect(Fmt.kmh(3, 'en'), '10.8');
    expect(Fmt.kmh(null, 'en'), '-');
  });

  test('ritmo da velocità', () {
    expect(paceFromSpeed(1000 / 300), closeTo(300, 1e-9));
    expect(paceFromSpeed(0.1), isNull);
    expect(paceFromSpeed(null), isNull);
  });

  test('haversine', () {
    // 1° di latitudine ≈ 111,2 km
    expect(haversineM(45, 9, 46, 9), closeTo(111195, 50));
    expect(haversineM(45, 9, 45, 9), 0);
  });

  test('date localizzate', () {
    final d = DateTime.utc(2026, 12, 11, 7, 42);
    expect(Fmt.date(d, 'it'), contains('dic'));
    expect(Fmt.date(d, 'en'), contains('Dec'));
  });
}
