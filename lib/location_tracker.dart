import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:geolocator/geolocator.dart';
import 'package:http/http.dart' as http;

import 'package:flutter_local_notifications/flutter_local_notifications.dart';

import 'api.dart';
import 'offline_queue.dart';
import 'trip_safety.dart';

class LocationTracker extends ChangeNotifier {
  LocationTracker(this.api, this.queue);
  final DriverApi api;
  final OfflineQueue queue;
  StreamSubscription<Position>? _subscription;
  int? tripId;
  String? message;
  bool get running => _subscription != null;

  final DrivingClock clock = DrivingClock();
  Map<String, dynamic>? _origin, _destination;
  final Set<String> _doneEvents = {};
  final FlutterLocalNotificationsPlugin _notifications = FlutterLocalNotificationsPlugin();

  /// Stops and finished progress events used for automatic arrival.
  /// Call again whenever the trip reloads so the done list stays current.
  void updateTrip(int id, {Map<String, dynamic>? origin, Map<String, dynamic>? destination, Iterable<String> doneEvents = const []}) {
    if (tripId != id) return;
    _origin = origin;
    _destination = destination;
    _doneEvents..clear()..addAll(doneEvents);
  }

  Future<void> start(int id, {Map<String, dynamic>? origin, Map<String, dynamic>? destination, Iterable<String> doneEvents = const []}) async {
    if (!await Geolocator.isLocationServiceEnabled()) {
      throw const ApiFailure('Enable phone location first', 0);
    }
    var permission = await Geolocator.checkPermission();
    if (permission == LocationPermission.denied) permission = await Geolocator.requestPermission();
    if (permission == LocationPermission.denied || permission == LocationPermission.deniedForever) {
      throw const ApiFailure('Location permission required', 0);
    }
    await stop();
    tripId = id;
    updateTrip(id, origin: origin, destination: destination, doneEvents: doneEvents);
    message = 'Tracking active';
    notifyListeners();
    _subscription = Geolocator.getPositionStream(
      locationSettings: AndroidSettings(
        accuracy: LocationAccuracy.high,
        distanceFilter: 100,
        intervalDuration: const Duration(seconds: 60),
        foregroundNotificationConfig: const ForegroundNotificationConfig(
          notificationTitle: 'TMS Driver trip tracking',
          notificationText: 'Sharing location while trip is active',
          enableWakeLock: true,
        ),
      ),
    ).listen((position) {
      _send(id, position);
      _checkRest();
      _checkArrival(id, position);
    }, onError: (Object error) {
      message = 'Tracking error: $error'; notifyListeners();
    });
  }

  Future<void> _send(int id, Position position) async {
    final payload = {
      'latitude': position.latitude,
      'longitude': position.longitude,
      'accuracyMeters': position.accuracy,
      'observedAt': position.timestamp.toUtc().toIso8601String(),
    };
    try {
      await api.post('/driver/trips/$id/location', payload);
      await api.storage.delete(key: 'pendingLocation');
      message = 'Location updated ${DateTime.now().hour}:${DateTime.now().minute.toString().padLeft(2, '0')}';
      notifyListeners();
    } on ApiFailure catch (error) {
      message = error.message; notifyListeners();
      if (error.status == 403 || error.status == 404 || error.status == 409) await stop();
    } on SocketException {
      await api.storage.write(key: 'pendingLocation', value: jsonEncode({'tripId': id, 'body': payload}));
      message = 'Offline; latest location saved'; notifyListeners();
    } on http.ClientException {
      await api.storage.write(key: 'pendingLocation', value: jsonEncode({'tripId': id, 'body': payload}));
      message = 'Offline; latest location saved'; notifyListeners();
    }
  }

  void _checkRest() {
    if (!clock.record(DateTime.now())) return;
    final hours = clock.drivingFor(DateTime.now()).inMinutes / 60;
    _notify(9001, 'Time for a break', 'You have been driving ${hours.toStringAsFixed(1)} hours. Stop safely and rest for 30 minutes.');
  }

  Future<void> _checkArrival(int id, Position position) async {
    final event = arrivalEvent(lat: position.latitude, lon: position.longitude, origin: _origin, destination: _destination, done: _doneEvents);
    if (event == null) return;
    _doneEvents.add(event); // Guard against duplicates before the request finishes.
    try {
      final sent = await queue.submit('/driver/trips/$id/events', {
        'eventType': event,
        'note': 'Recorded automatically from phone location',
        'occurredAt': position.timestamp.toUtc().toIso8601String(),
      });
      final label = switch (event) { 'arrived_pickup' => 'Arrived at pickup', 'departed_pickup' => 'Departed pickup', _ => 'Arrived at delivery' };
      _notify(9000 + id % 1000, label, sent ? 'Recorded automatically and sent to office.' : 'Recorded automatically; sends when online.');
      notifyListeners();
    } catch (_) {
      _doneEvents.remove(event); // Try again on the next location update.
    }
  }

  Future<void> _notify(int id, String title, String body) async {
    try {
      await _notifications.show(id: id, title: title, body: body, notificationDetails: const NotificationDetails(
        android: AndroidNotificationDetails('driver_safety', 'Trip safety and arrival', importance: Importance.high),
      ));
    } catch (_) { /* Notifications may be off; trip screen still shows state. */ }
  }

  Future<void> syncLatest() async {
    final raw = await api.storage.read(key: 'pendingLocation');
    if (raw == null) return;
    final saved = jsonDecode(raw) as Map<String, dynamic>;
    try {
      await api.post('/driver/trips/${saved['tripId']}/location', Map<String, dynamic>.from(saved['body'] as Map));
      await api.storage.delete(key: 'pendingLocation');
    } on ApiFailure catch (error) {
      if (error.status == 403 || error.status == 404 || error.status == 409) await api.storage.delete(key: 'pendingLocation');
    } on SocketException { /* retry on next resume */ }
    on http.ClientException { /* retry on next resume */ }
  }

  Future<void> stop() async {
    await _subscription?.cancel();
    _subscription = null;
    tripId = null;
    message = null;
    clock.reset();
    _doneEvents.clear();
    notifyListeners();
  }
}
