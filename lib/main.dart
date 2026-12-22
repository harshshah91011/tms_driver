import 'package:flutter/material.dart';

import 'api.dart';
import 'app_settings.dart';
import 'background_sync.dart';
import 'demo_data.dart';
import 'location_tracker.dart';
import 'offline_queue.dart';
import 'screens.dart';
import 'trip_documents.dart';
import 'ui.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await initializeDriverSync();
  runApp(const DriverApp());
}

class DriverApp extends StatefulWidget {
  const DriverApp({super.key});
  @override
  State<DriverApp> createState() => _DriverAppState();
}

class _DriverAppState extends State<DriverApp> with WidgetsBindingObserver {
  final api = DriverApi(client: demoMode ? demoClient() : null);
  late final queue = OfflineQueue(api);
  late final tracker = LocationTracker(api, queue);
  late final settings = AppSettings(api.storage);
  bool loading = true;
  bool signedIn = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _restore();
  }

  Future<void> _restore() async {
    await settings.restore();
    try {
      await queue.restore();
      if (await api.restore()) {
        await api.get('/driver/me');
        signedIn = true;
        await registerDriverSync().catchError((Object _) {});
        await queue.sync();
        await tracker.syncLatest();
      }
    } catch (_) { signedIn = false; }
    if (mounted) setState(() => loading = false);
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed && signedIn) {
      queue.sync(); tracker.syncLatest();
    }
  }

  Future<void> _logout() async {
    await tracker.stop();
    await queue.clear();
    await DocumentCache(api).clear();
    await stopDriverSync();
    await api.logout();
    if (mounted) setState(() => signedIn = false);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    tracker.stop();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(listenable: settings, builder: (context, _) => MaterialApp(
    title: 'TMS Driver',
    debugShowCheckedModeBanner: false,
    theme: driverTheme(),
    darkTheme: driverTheme(brightness: Brightness.dark),
    themeMode: settings.themeMode,
    builder: (context, child) {
      if (!settings.largeText) return child!;
      final media = MediaQuery.of(context);
      final scaler = TextScaler.linear(media.textScaler.scale(1) * AppSettings.largeTextScale);
      return MediaQuery(data: media.copyWith(textScaler: scaler), child: child!);
    },
    home: loading
        ? const Scaffold(body: Center(child: Column(mainAxisSize: MainAxisSize.min, children: [LogoMark(size: 64), SizedBox(height: 24), SizedBox(width: 120, child: LinearProgressIndicator(minHeight: 3))])))
        : signedIn
          ? HomeScreen(api: api, queue: queue, tracker: tracker, settings: settings, onLogout: _logout)
          : LoginScreen(api: api, onSignedIn: () async {
              await queue.restore();
              await registerDriverSync().catchError((Object _) {});
              if (mounted) setState(() => signedIn = true);
            }),
  ));
}
