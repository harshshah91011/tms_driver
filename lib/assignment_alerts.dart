import 'dart:convert';

import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

class AssignmentAlerts {
  AssignmentAlerts(this.storage);
  final FlutterSecureStorage storage;
  final FlutterLocalNotificationsPlugin notifications = FlutterLocalNotificationsPlugin();
  static const _key = 'knownTripIds';

  Future<void> initialize({bool requestPermission = true}) async {
    await notifications.initialize(settings: const InitializationSettings(
      android: AndroidInitializationSettings('@mipmap/ic_launcher'),
    ));
    if (requestPermission) {
      await notifications.resolvePlatformSpecificImplementation<AndroidFlutterLocalNotificationsPlugin>()
          ?.requestNotificationsPermission();
    }
  }

  Future<List<Map<String, dynamic>>> checkTrips(List<dynamic> trips) async {
    final old = await storage.read(key: _key);
    final known = old == null ? <int>{} : (jsonDecode(old) as List).cast<int>().toSet();
    final rows = trips.map((item) => Map<String, dynamic>.from(item as Map)).toList();
    final fresh = old == null ? <Map<String, dynamic>>[] : rows.where((trip) => !known.contains(trip['id'])).toList();
    await storage.write(key: _key, value: jsonEncode(rows.map((trip) => trip['id']).toList()));
    for (final trip in fresh) {
      try {
        await notifications.show(
          id: trip['id'] as int,
          title: 'New trip assigned',
          body: '${trip['tripNumber']} · ${trip['route'] ?? 'Open TMS Driver'}',
          notificationDetails: const NotificationDetails(android: AndroidNotificationDetails(
            'driver_assignments', 'Trip assignments', importance: Importance.high,
          )),
        );
      } catch (_) { /* In-app alert still appears if notification permission is off. */ }
    }
    return fresh;
  }
}
