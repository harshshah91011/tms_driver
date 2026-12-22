import 'package:flutter_test/flutter_test.dart';
import 'package:tms_driver/trip_safety.dart';

void main() {
  final start = DateTime(2026, 11, 17, 6);

  group('DrivingClock', () {
    test('reminds after four hours of continuous driving, then hourly', () {
      final clock = DrivingClock();
      final reminders = <int>[];
      for (var minute = 0; minute <= 330; minute += 5) {
        if (clock.record(start.add(Duration(minutes: minute)))) reminders.add(minute);
      }
      expect(reminders, [240, 300]);
    });

    test('a 30 minute stop restarts the clock', () {
      final clock = DrivingClock();
      for (var minute = 0; minute <= 200; minute += 5) { clock.record(start.add(Duration(minutes: minute))); }
      final afterBreak = start.add(const Duration(minutes: 235));
      expect(clock.record(afterBreak), isFalse);
      expect(clock.drivingFor(afterBreak), Duration.zero);
    });
  });

  group('arrivalEvent', () {
    const pickup = {'latitude': '23.0225', 'longitude': '72.5714'}; // Ahmedabad
    const drop = {'latitude': '18.5204', 'longitude': '73.8567'}; // Pune

    String? at(double lat, double lon, Set<String> done) =>
        arrivalEvent(lat: lat, lon: lon, origin: pickup, destination: drop, done: done);

    test('near pickup records arrival once', () {
      expect(at(23.0240, 72.5714, {}), 'arrived_pickup');
      expect(at(23.0240, 72.5714, {'arrived_pickup'}), isNull);
    });

    test('leaving pickup after arrival records departure', () {
      expect(at(23.0500, 72.5714, {'arrived_pickup'}), 'departed_pickup');
      expect(at(23.0500, 72.5714, {}), isNull);
    });

    test('near delivery records arrival even if earlier steps were missed', () {
      expect(at(18.5210, 73.8570, {}), 'arrived_delivery');
      expect(at(18.5210, 73.8570, {'arrived_delivery'}), isNull);
    });

    test('stops without coordinates are ignored', () {
      expect(arrivalEvent(lat: 23.0225, lon: 72.5714, origin: {'name': 'Yard'}, destination: null, done: {}), isNull);
    });
  });
}
