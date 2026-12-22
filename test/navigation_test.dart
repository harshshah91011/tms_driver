import 'package:flutter_test/flutter_test.dart';
import 'package:tms_driver/navigation.dart';

void main() {
  test('Maps starts at device location and uses saved station coordinates', () {
    final uri = directionsUri({'name': 'Pune Terminal', 'latitude': 18.52, 'longitude': 73.85});
    expect(uri.queryParameters['destination'], '18.52,73.85');
    expect(uri.queryParameters.containsKey('origin'), false);
    expect(uri.queryParameters['dir_action'], 'navigate');
  });

  test('Maps searches station name when coordinates are absent', () {
    final uri = directionsUri({'name': 'Pune Terminal', 'city': 'Pune'});
    expect(uri.queryParameters['destination'], 'Pune Terminal, Pune');
  });
}
