import 'package:flutter_test/flutter_test.dart';
import 'package:tms_driver/driver_models.dart';

void main() {
  test('assigned trip and POD status parse from backend response', () {
    final trip = DriverTrip({'id': 7, 'tripNumber': 'TR-7', 'status': 'Dispatched', 'totalLrs': 1});
    final lr = DriverLr({'id': 9, 'lrNumber': 'LR-9', 'totalPackages': 3, 'pod': {'status': 'received'}});
    expect(trip.active, isTrue);
    expect(lr.podStatus, 'received');
    expect(lr.packages, 3);
  });

  test('licence warning only within 30 days or after expiry', () {
    final today = DateTime(2026, 11, 17, 18);
    expect(licenceWarning(null, today), isNull);
    expect(licenceWarning('2027-01-30', today), isNull);
    expect(licenceWarning('2026-12-17', today), 'Driving licence expires in 30 days');
    expect(licenceWarning('2026-11-18', today), 'Driving licence expires in 1 day');
    expect(licenceWarning('2026-11-17', today), 'Driving licence expires today');
    expect(licenceWarning('2026-11-01', today), 'Driving licence expired on 2026-11-01');
  });
}
