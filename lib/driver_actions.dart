import 'dart:async';

import 'package:flutter/material.dart';
import 'package:geolocator/geolocator.dart';

import 'driver_photo.dart';
import 'navigation.dart';
import 'offline_queue.dart';
import 'ui.dart';

class PretripScreen extends StatefulWidget {
  const PretripScreen({super.key, required this.tripId, required this.queue});
  final int tripId;
  final OfflineQueue queue;
  @override
  State<PretripScreen> createState() => _PretripScreenState();
}

class _PretripScreenState extends State<PretripScreen> {
  static const labels = {'tyres': 'Tyres', 'lights': 'Lights', 'documents': 'Vehicle documents', 'fuel': 'Fuel level', 'body': 'Body and load'};
  static const icons = {'tyres': Icons.tire_repair_outlined, 'lights': Icons.lightbulb_outline_rounded, 'documents': Icons.description_outlined, 'fuel': Icons.local_gas_station_outlined, 'body': Icons.local_shipping_outlined};
  final checks = <String, bool?>{for (final key in labels.keys) key: null};
  final note = TextEditingController();
  String? photoPath;
  bool busy = false;
  @override
  void dispose() { note.dispose(); super.dispose(); }

  Future<void> submit() async {
    if (checks.values.any((value) => value == null)) { showMessage(context, 'Review every check'); return; }
    if (checks.values.contains(false) && note.text.trim().isEmpty) { showMessage(context, 'Describe defect'); return; }
    setState(() => busy = true);
    try {
      final sent = await widget.queue.submit('/driver/trips/${widget.tripId}/pretrip-check', {
        for (final entry in checks.entries) entry.key: entry.value,
        'note': note.text.trim(), 'occurredAt': DateTime.now().toUtc().toIso8601String(),
      }, photoPath: photoPath);
      if (mounted) { showMessage(context, sent ? 'Vehicle check sent to office' : 'Vehicle check saved for sync'); Navigator.pop(context); }
    } catch (error) { if (mounted) showMessage(context, error.toString()); }
    if (mounted) setState(() => busy = false);
  }

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final reviewed = checks.values.where((v) => v != null).length;
    final defects = checks.values.contains(false);
    return Scaffold(
      appBar: AppBar(title: const Text('Vehicle check')),
      bottomNavigationBar: BottomActionBar(children: [
        PrimaryButton(label: 'Submit vehicle check', busyLabel: 'Sending…', busy: busy, onPressed: submit, icon: Icons.check_rounded),
      ]),
      body: ListView(padding: pagePadding, children: [
        const PageIntro(eyebrow: 'Before departure', title: 'Check your vehicle', message: 'Mark each item. Office sees defects and the photo.'),
        Row(children: [
          Expanded(child: ClipRRect(
            borderRadius: BorderRadius.circular(99),
            child: LinearProgressIndicator(value: reviewed / labels.length, minHeight: 8, color: defects ? p.warn : p.good, backgroundColor: p.panel),
          )),
          const SizedBox(width: 12),
          Text('$reviewed of ${labels.length}', style: context.text.bodySmall?.copyWith(fontWeight: FontWeight.w700)),
        ]),
        const SizedBox(height: 16),
        for (final entry in labels.entries) AppCard(
          padding: const EdgeInsets.all(14),
          color: checks[entry.key] == false ? p.dangerBg : null,
          child: Row(children: [
            IconBadge(icons[entry.key]!, tone: switch (checks[entry.key]) { true => Tone.good, false => Tone.danger, null => null }),
            const SizedBox(width: 12),
            Expanded(child: Text(entry.value, style: context.text.titleMedium)),
            _choice(context, 'Pass', Icons.check_rounded, checks[entry.key] == true, Tone.good, () => setState(() => checks[entry.key] = true)),
            const SizedBox(width: 6),
            _choice(context, 'Defect', Icons.close_rounded, checks[entry.key] == false, Tone.danger, () => setState(() => checks[entry.key] = false)),
          ]),
        ),
        const SizedBox(height: 4),
        FormSection(title: defects ? 'Describe defects' : 'Notes', caption: defects ? 'Required when any item has a defect.' : null, children: [
          TextField(controller: note, maxLength: 250, maxLines: 3, decoration: InputDecoration(labelText: defects ? 'What is wrong?' : 'Note (optional)', alignLabelWithHint: true)),
          PhotoTile(label: 'Add defect photo', attached: photoPath != null, onTap: () async {
            try { final path = await takeDriverPhoto('vehicle-check'); if (path != null && mounted) setState(() => photoPath = path); }
            catch (error) { if (context.mounted) showMessage(context, error.toString()); }
          }),
        ]),
      ]),
    );
  }

  Widget _choice(BuildContext context, String label, IconData icon, bool selected, Tone tone, VoidCallback onTap) {
    final p = context.palette;
    return Semantics(
      button: true, selected: selected, label: label,
      child: Material(
        color: selected ? tone.fg(p) : p.surface,
        borderRadius: BorderRadius.circular(12),
        child: InkWell(
          onTap: onTap, borderRadius: BorderRadius.circular(12),
          child: Container(
            height: 42, padding: const EdgeInsets.symmetric(horizontal: 12),
            decoration: BoxDecoration(borderRadius: BorderRadius.circular(12), border: Border.all(color: selected ? tone.fg(p) : p.line, width: 1.2)),
            child: Row(mainAxisSize: MainAxisSize.min, children: [
              Icon(icon, size: 16, color: selected ? (p == Palette.dark ? p.canvas : Colors.white) : p.muted),
              const SizedBox(width: 4),
              Text(label, style: TextStyle(fontWeight: FontWeight.w700, fontSize: 13.5, color: selected ? (p == Palette.dark ? p.canvas : Colors.white) : p.ink)),
            ]),
          ),
        ),
      ),
    );
  }
}

class SosScreen extends StatefulWidget {
  const SosScreen({super.key, required this.tripId, required this.queue, required this.officePhone});
  final int tripId;
  final OfflineQueue queue;
  final String? officePhone;
  @override
  State<SosScreen> createState() => _SosScreenState();
}

class _SosScreenState extends State<SosScreen> {
  static const reasons = ['breakdown', 'accident', 'medical', 'other'];
  static const icons = {'breakdown': Icons.car_crash_outlined, 'accident': Icons.warning_rounded, 'medical': Icons.medical_services_outlined, 'other': Icons.help_outline_rounded};
  final note = TextEditingController();
  String reason = reasons.first;
  bool busy = false;
  @override
  void dispose() { note.dispose(); super.dispose(); }

  Future<void> send() async {
    setState(() => busy = true);
    try {
      Position? position;
      try { position = await Geolocator.getCurrentPosition(locationSettings: const LocationSettings(accuracy: LocationAccuracy.high, timeLimit: Duration(seconds: 3))); } catch (_) {}
      await widget.queue.enqueue('/driver/trips/${widget.tripId}/sos', {
        'reason': reason, 'note': note.text.trim(), 'occurredAt': DateTime.now().toUtc().toIso8601String(),
        if (position != null) 'latitude': position.latitude,
        if (position != null) 'longitude': position.longitude,
      });
      unawaited(widget.queue.sync());
      if (mounted) showMessage(context, position == null ? 'SOS saved. GPS unavailable; tell office your location.' : 'SOS saved with location. Calling office…');
      if (widget.officePhone != null && widget.officePhone!.isNotEmpty) await callNumber(widget.officePhone!);
    } catch (error) { if (mounted) showMessage(context, error.toString()); }
    if (mounted) setState(() => busy = false);
  }

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return Scaffold(
      appBar: AppBar(title: const Text('Emergency help')),
      bottomNavigationBar: BottomActionBar(children: [
        PrimaryButton(danger: true, busy: busy, busyLabel: 'Sending…', onPressed: send, icon: Icons.sos_rounded,
          label: widget.officePhone == null ? 'Send SOS' : 'Send SOS and call office'),
        const SizedBox(height: 10),
        OutlinedButton.icon(
          onPressed: () async { try { await callNumber(widget.officePhone ?? '112'); } catch (e) { if (context.mounted) showMessage(context, e.toString()); } },
          icon: const Icon(Icons.call_rounded),
          label: Text(widget.officePhone == null ? 'Call emergency services (112)' : 'Call office without internet'),
        ),
      ]),
      body: ListView(padding: pagePadding, children: [
        Container(
          padding: const EdgeInsets.all(20),
          margin: const EdgeInsets.only(bottom: 16),
          decoration: BoxDecoration(color: p.dangerBg, borderRadius: BorderRadius.circular(radiusHero)),
          child: Row(children: [
            Container(width: 52, height: 52, decoration: BoxDecoration(color: p.danger, shape: BoxShape.circle), child: const Icon(Icons.sos_rounded, color: Colors.white, size: 28)),
            const SizedBox(width: 16),
            Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text('Need urgent help?', style: context.text.titleLarge?.copyWith(color: p.danger)),
              const SizedBox(height: 2),
              Text('Send a report with your location and call office. If life is at risk, call 112 first.', style: TextStyle(color: p.danger.withValues(alpha: 0.85), fontSize: 13.5, height: 1.4)),
            ])),
          ]),
        ),
        FormSection(title: 'What happened?', children: [
          GridView.count(
            crossAxisCount: 2, shrinkWrap: true, physics: const NeverScrollableScrollPhysics(),
            mainAxisSpacing: 10, crossAxisSpacing: 10, childAspectRatio: 2.4,
            children: [
              for (final r in reasons) Material(
                color: reason == r ? p.danger : p.surface,
                borderRadius: BorderRadius.circular(radiusControl),
                child: InkWell(
                  borderRadius: BorderRadius.circular(radiusControl),
                  onTap: () => setState(() => reason = r),
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 12),
                    decoration: BoxDecoration(borderRadius: BorderRadius.circular(radiusControl), border: Border.all(color: reason == r ? p.danger : p.line, width: 1.2)),
                    child: Row(children: [
                      Icon(icons[r], size: 20, color: reason == r ? Colors.white : p.ink),
                      const SizedBox(width: 8),
                      Expanded(child: Text(humanize(r), style: TextStyle(fontWeight: FontWeight.w700, color: reason == r ? Colors.white : p.ink))),
                    ]),
                  ),
                ),
              ),
            ],
          ),
          TextField(controller: note, maxLength: 250, maxLines: 3, decoration: const InputDecoration(labelText: 'Details (optional)', alignLabelWithHint: true)),
        ]),
      ]),
    );
  }
}
