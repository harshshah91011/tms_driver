import 'dart:ui';

import 'package:flutter/widgets.dart';
import 'package:workmanager/workmanager.dart';

import 'api.dart';
import 'assignment_alerts.dart';
import 'offline_queue.dart';

const uploadTask = 'driver-upload-sync';

@pragma('vm:entry-point')
void driverSyncDispatcher() {
  Workmanager().executeTask((task, inputData) async {
    WidgetsFlutterBinding.ensureInitialized();
    DartPluginRegistrant.ensureInitialized();
    final api = DriverApi();
    final queue = OfflineQueue(api);
    try {
      if (!await api.restore()) return true;
      await queue.restore();
      await queue.sync();
      final alerts = AssignmentAlerts(api.storage);
      await alerts.initialize(requestPermission: false);
      await alerts.checkTrips(await api.get('/driver/trips') as List<dynamic>);
      return !queue.pending.any((command) => command.error == null);
    } catch (_) { return false; }
  });
}

Future<void> initializeDriverSync() => Workmanager().initialize(driverSyncDispatcher);

// shortcut: closed-app alerts wait for Android periodic work; add FCM when Firebase config exists.
Future<void> registerDriverSync() => Workmanager().registerPeriodicTask(
  uploadTask, uploadTask,
  frequency: const Duration(minutes: 15),
  constraints: Constraints(networkType: NetworkType.connected),
);

Future<void> stopDriverSync() => Workmanager().cancelByUniqueName(uploadTask);
