import 'package:flutter/material.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

import 'ui.dart';

/// Display preferences kept on this phone: light/dark mode and large text.
class AppSettings extends ChangeNotifier {
  AppSettings(this.storage);
  final FlutterSecureStorage storage;

  ThemeMode themeMode = ThemeMode.system;
  bool largeText = false;

  static const largeTextScale = 1.25;

  Future<void> restore() async {
    try {
      themeMode = ThemeMode.values.asNameMap()[await storage.read(key: 'themeMode')] ?? ThemeMode.system;
      largeText = await storage.read(key: 'largeText') == 'true';
    } catch (_) { /* Defaults are fine when storage is unreadable. */ }
  }

  Future<void> setThemeMode(ThemeMode mode) async {
    themeMode = mode;
    notifyListeners();
    await storage.write(key: 'themeMode', value: mode.name);
  }

  Future<void> setLargeText(bool value) async {
    largeText = value;
    notifyListeners();
    await storage.write(key: 'largeText', value: '$value');
  }
}

class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key, required this.settings});
  final AppSettings settings;

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Display')),
    body: ListenableBuilder(listenable: settings, builder: (context, _) => ListView(padding: pagePadding, children: [
      const PageIntro(eyebrow: 'Settings', title: 'Display', message: 'Make the app easy to read in the cab, day or night.'),
      FormSection(title: 'Screen mode', caption: 'Dark mode is easier on the eyes when driving at night.', children: [
        SegmentToggle<ThemeMode>(
          options: const {ThemeMode.system: 'Phone', ThemeMode.light: 'Light', ThemeMode.dark: 'Dark'},
          value: settings.themeMode, onChanged: settings.setThemeMode,
        ),
      ]),
      Card(child: SwitchListTile(
        contentPadding: const EdgeInsets.fromLTRB(18, 8, 12, 8),
        secondary: const IconBadge(Icons.text_increase_rounded),
        title: Text('Large text', style: context.text.titleMedium),
        subtitle: Text('Bigger text across the app.', style: context.text.bodySmall),
        value: settings.largeText,
        onChanged: settings.setLargeText,
      )),
    ])),
  );
}
