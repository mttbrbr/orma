import 'package:flutter_test/flutter_test.dart';
import 'package:orma/services/heart_rate/hr_measurement.dart';

void main() {
  test('battito a 8 bit senza altro', () {
    final m = HrMeasurement.parse([0x00, 72])!;
    expect(m.bpm, 72);
    expect(m.contact, isNull);
    expect(m.rrMs, isEmpty);
  });

  test('battito a 16 bit', () {
    expect(HrMeasurement.parse([0x01, 0x2C, 0x01])!.bpm, 300);
  });

  test('contatto e intervalli RR (come Polar H10)', () {
    // flags: contatto supportato e presente, RR presenti; 150 bpm; RR 410 e 400 (1/1024 s).
    final m = HrMeasurement.parse([0x16, 150, 0x9A, 0x01, 0x90, 0x01])!;
    expect(m.bpm, 150);
    expect(m.contact, isTrue);
    expect(m.rrMs, hasLength(2));
    expect(m.rrMs.first, closeTo(400.4, 0.1));
  });

  test('energia spesa da saltare prima degli RR', () {
    final m = HrMeasurement.parse([0x18, 140, 0x10, 0x00, 0x00, 0x02])!;
    expect(m.bpm, 140);
    expect(m.rrMs.single, 500);
  });

  test('senza contatto', () {
    expect(HrMeasurement.parse([0x04, 0])!.contact, isFalse);
  });

  test('dati incompleti', () {
    expect(HrMeasurement.parse([]), isNull);
    expect(HrMeasurement.parse([0x01, 0x10]), isNull);
  });
}
