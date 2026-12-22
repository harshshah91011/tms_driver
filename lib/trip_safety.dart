import 'dart:math' as math;

/// Continuous driving before the first rest reminder, and between reminders after that.
const restReminderAfter = Duration(hours: 4);
const restReminderRepeat = Duration(hours: 1);

/// A gap this long with no movement counts as a rest and restarts the clock.
const restResetsAfter = Duration(minutes: 30);

/// Within this distance of a stop counts as "arrived".
const arrivalRadiusMeters = 500.0;

/// Further than this from pickup, after arriving there, counts as "departed".
const departureRadiusMeters = 1000.0;

/// Tracks continuous driving from location updates.
/// Location updates only arrive while the truck moves, so a long gap between
/// updates means the driver stopped and rested.
class DrivingClock {
  DateTime? since;
  DateTime? _last;
  DateTime? _lastReminder;

  Duration drivingFor(DateTime now) => since == null ? Duration.zero : now.difference(since!);

  /// Records a movement update. Returns true when a rest reminder is due.
  bool record(DateTime at) {
    if (_last == null || at.difference(_last!) >= restResetsAfter) {
      since = at;
      _lastReminder = null;
    }
    _last = at;
    final driving = at.difference(since!);
    if (driving < restReminderAfter) return false;
    if (_lastReminder != null && at.difference(_lastReminder!) < restReminderRepeat) return false;
    _lastReminder = at;
    return true;
  }

  void reset() { since = null; _last = null; _lastReminder = null; }
}

/// Great-circle distance in metres.
double distanceMeters(double lat1, double lon1, double lat2, double lon2) {
  const earth = 6371000.0;
  double rad(double degrees) => degrees * math.pi / 180;
  final dLat = rad(lat2 - lat1), dLon = rad(lon2 - lon1);
  final a = math.pow(math.sin(dLat / 2), 2) + math.cos(rad(lat1)) * math.cos(rad(lat2)) * math.pow(math.sin(dLon / 2), 2);
  return 2 * earth * math.asin(math.sqrt(a));
}

({double lat, double lon})? stopPoint(Map<String, dynamic>? stop) {
  final lat = double.tryParse('${stop?['latitude']}');
  final lon = double.tryParse('${stop?['longitude']}');
  return lat == null || lon == null ? null : (lat: lat, lon: lon);
}

/// Which trip progress event the current position completes, if any.
/// [done] holds events already recorded or waiting to sync.
String? arrivalEvent({
  required double lat, required double lon,
  required Map<String, dynamic>? origin, required Map<String, dynamic>? destination,
  required Set<String> done,
}) {
  final pickup = stopPoint(origin);
  final drop = stopPoint(destination);
  if (drop != null && !done.contains('arrived_delivery') && distanceMeters(lat, lon, drop.lat, drop.lon) <= arrivalRadiusMeters) {
    return 'arrived_delivery';
  }
  if (pickup == null) return null;
  final fromPickup = distanceMeters(lat, lon, pickup.lat, pickup.lon);
  if (!done.contains('arrived_pickup') && !done.contains('departed_pickup') && !done.contains('arrived_delivery') && fromPickup <= arrivalRadiusMeters) {
    return 'arrived_pickup';
  }
  if (done.contains('arrived_pickup') && !done.contains('departed_pickup') && !done.contains('arrived_delivery') && fromPickup > departureRadiusMeters) {
    return 'departed_pickup';
  }
  return null;
}
