import 'package:flutter/material.dart';

import 'driver_photo.dart';
import 'navigation.dart';
import 'offline_queue.dart';
import 'ui.dart';

String tripEventLabel(String value) => switch (value) {
  'accepted' => 'Assignment accepted',
  'arrived_pickup' => 'Arrived at pickup',
  'departed_pickup' => 'Departed pickup',
  'arrived_delivery' => 'Arrived at delivery',
  _ => value.replaceAll('_', ' '),
};

/// Button text for the next progress step, phrased as an action.
String tripEventAction(String value) => switch (value) {
  'accepted' => 'Accept assignment',
  'arrived_pickup' => 'I have arrived at pickup',
  'departed_pickup' => 'I have left pickup',
  'arrived_delivery' => 'I have arrived at delivery',
  _ => humanize(value),
};

const tripStages = ['accepted', 'arrived_pickup', 'departed_pickup', 'arrived_delivery'];

/// The next progress event the driver may send, or null when none is allowed now.
String? nextTripStage({required int tripId, required String status, required List<Map<String, dynamic>> events, required OfflineQueue queue}) {
  final completed = events.map((event) => event['eventType']).toSet();
  final queued = queue.pending.where((item) => item.path == '/driver/trips/$tripId/events').map((item) => item.body['eventType']).toSet();
  final next = tripStages.where((stage) => !completed.contains(stage) && !queued.contains(stage)).firstOrNull;
  if (next == null) return null;
  return status == 'Dispatched' || (next == 'accepted' && status == 'Planned') ? next : null;
}

Future<void> submitTripEvent(BuildContext context, {required OfflineQueue queue, required int tripId, required String stage, required VoidCallback onSubmitted}) async {
  try {
    final sent = await queue.submit('/driver/trips/$tripId/events', {
      'eventType': stage, 'occurredAt': DateTime.now().toUtc().toIso8601String(),
    });
    if (context.mounted) showMessage(context, sent ? '${tripEventLabel(stage)} sent' : '${tripEventLabel(stage)} saved for sync');
    onSubmitted();
  } catch (error) {
    if (context.mounted) showMessage(context, error.toString());
  }
}

/// Timeline of progress events. The next step's button lives in the trip screen's bottom bar.
class TripProgressCard extends StatelessWidget {
  const TripProgressCard({super.key, required this.tripId, required this.events, required this.queue});
  final int tripId;
  final List<Map<String, dynamic>> events;
  final OfflineQueue queue;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final completed = events.map((event) => event['eventType']).toSet();
    final queued = queue.pending.where((item) => item.path == '/driver/trips/$tripId/events').map((item) => item.body['eventType']).toSet();
    final nextIndex = tripStages.indexWhere((stage) => !completed.contains(stage) && !queued.contains(stage));
    return AppCard(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Row(children: [
        Expanded(child: Text('Trip progress', style: context.text.titleMedium)),
        Text('${tripStages.where((s) => completed.contains(s) || queued.contains(s)).length}/${tripStages.length}', style: context.text.bodySmall?.copyWith(fontWeight: FontWeight.w700)),
      ]),
      const SizedBox(height: 2),
      Text('Updates tell office where you are. Office controls trip status.', style: context.text.bodySmall),
      const SizedBox(height: 16),
      for (var i = 0; i < tripStages.length; i++) IntrinsicHeight(child: Row(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        SizedBox(width: 28, child: Column(children: [
          _dot(p, done: completed.contains(tripStages[i]), queued: queued.contains(tripStages[i]), current: i == nextIndex),
          if (i < tripStages.length - 1) Expanded(child: Container(
            width: 2, margin: const EdgeInsets.symmetric(vertical: 3),
            color: completed.contains(tripStages[i]) ? p.good : p.line,
          )),
        ])),
        const SizedBox(width: 10),
        Expanded(child: Padding(
          padding: EdgeInsets.only(top: 2, bottom: i < tripStages.length - 1 ? 18 : 0),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(tripEventLabel(tripStages[i]), style: TextStyle(
              fontSize: 15,
              fontWeight: completed.contains(tripStages[i]) || i == nextIndex ? FontWeight.w700 : FontWeight.w500,
              color: completed.contains(tripStages[i]) || i == nextIndex ? p.ink : p.muted,
            )),
            if (queued.contains(tripStages[i])) Text('Saved · sends when online', style: context.text.bodySmall?.copyWith(color: p.warn)),
            if (i == nextIndex) Text('Next step', style: context.text.bodySmall?.copyWith(color: p.accentInk, fontWeight: FontWeight.w600)),
          ]),
        )),
      ])),
    ]));
  }

  Widget _dot(Palette p, {required bool done, required bool queued, required bool current}) {
    if (done) return Container(width: 24, height: 24, decoration: BoxDecoration(color: p.good, shape: BoxShape.circle), child: const Icon(Icons.check_rounded, size: 16, color: Colors.white));
    if (queued) return Container(width: 24, height: 24, decoration: BoxDecoration(color: p.warnBg, shape: BoxShape.circle), child: Icon(Icons.cloud_upload_outlined, size: 14, color: p.warn));
    return Container(
      width: 24, height: 24,
      decoration: BoxDecoration(shape: BoxShape.circle, color: current ? p.accentSoft : Colors.transparent, border: Border.all(color: current ? p.accent : p.line, width: 2.5)),
    );
  }
}

class TripContactsCard extends StatelessWidget {
  const TripContactsCard({super.key, required this.origin, required this.destination, required this.office, required this.consigneeName, required this.consigneePhone});
  final Map<String, dynamic>? origin, destination, office;
  final String? consigneeName, consigneePhone;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final hasReceiver = consigneePhone != null && consigneePhone!.isNotEmpty;
    final hasOffice = office?['phone'] is String && (office!['phone'] as String).isNotEmpty;
    return AppCard(child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      Text('Stops & contacts', style: context.text.titleMedium),
      const SizedBox(height: 16),
      _stop(context, p, 'Pickup', origin, end: false),
      Padding(
        padding: const EdgeInsets.only(left: 11),
        child: Align(alignment: Alignment.centerLeft, child: Container(width: 2, height: 18, color: p.line)),
      ),
      _stop(context, p, 'Delivery', destination, end: true),
      const SizedBox(height: 16),
      OutlinedButton.icon(
        onPressed: destination == null ? null : () async {
          try { await openDirections(destination!); } catch (error) { if (context.mounted) showMessage(context, error.toString()); }
        },
        icon: const Icon(Icons.navigation_rounded), label: const Text('Open directions'),
      ),
      if (hasReceiver || hasOffice) ...[
        if (hasReceiver) ...[const SizedBox(height: 10), _call(context, Icons.person_outline_rounded, 'Receiver', consigneeName == null || consigneeName!.isEmpty ? 'Call receiver' : consigneeName!, consigneePhone!)],
        if (hasOffice) ...[const SizedBox(height: 10), _call(context, Icons.support_agent_rounded, 'Office', '${office!['name'] ?? 'Call office'}', office!['phone'] as String)],
      ],
    ]));
  }

  Widget _call(BuildContext context, IconData icon, String role, String name, String phone) {
    final p = context.palette;
    return Material(
      color: p.panel.withValues(alpha: 0.6), borderRadius: BorderRadius.circular(radiusControl),
      child: InkWell(
        borderRadius: BorderRadius.circular(radiusControl),
        onTap: () async { try { await callNumber(phone); } catch (error) { if (context.mounted) showMessage(context, error.toString()); } },
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Row(children: [
            Container(width: 34, height: 34, decoration: BoxDecoration(color: p.good, shape: BoxShape.circle), child: const Icon(Icons.call_rounded, size: 18, color: Colors.white)),
            const SizedBox(width: 10),
            Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text('Call $role'.toUpperCase(), style: context.text.labelMedium?.copyWith(fontSize: 10.5)),
              Text(name, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 15)),
            ])),
            Icon(icon, color: p.muted, size: 20),
          ]),
        ),
      ),
    );
  }

  Widget _stop(BuildContext context, Palette p, String label, Map<String, dynamic>? place, {required bool end}) {
    final address = place?['address'];
    return Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Container(
        width: 24, height: 24, alignment: Alignment.center,
        decoration: BoxDecoration(shape: BoxShape.circle, color: end ? p.accentSoft : p.neutralBg),
        child: Icon(end ? Icons.flag_rounded : Icons.trip_origin_rounded, size: 14, color: end ? p.accentInk : p.ink),
      ),
      const SizedBox(width: 12),
      Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Eyebrow(label),
        const SizedBox(height: 2),
        Text('${place?['name'] ?? 'Not set'}', style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 15.5)),
        if (address is String && address.isNotEmpty) Text(address, style: context.text.bodySmall),
      ])),
    ]);
  }
}

class IssueScreen extends StatefulWidget {
  const IssueScreen({super.key, required this.tripId, required this.queue});
  final int tripId;
  final OfflineQueue queue;
  @override
  State<IssueScreen> createState() => _IssueScreenState();
}

class _IssueScreenState extends State<IssueScreen> {
  static const types = ['breakdown', 'accident', 'delay', 'refused_delivery', 'shortage', 'damage', 'other'];
  final note = TextEditingController();
  String issueType = types.first;
  String? photoPath;
  bool busy = false;
  @override
  void dispose() { note.dispose(); super.dispose(); }

  Future<void> submit() async {
    if (note.text.trim().isEmpty) { showMessage(context, 'Add issue details'); return; }
    setState(() => busy = true);
    try {
      final sent = await widget.queue.submit('/driver/trips/${widget.tripId}/events', {
        'eventType': 'issue', 'issueType': issueType, 'note': note.text.trim(),
        'occurredAt': DateTime.now().toUtc().toIso8601String(),
      }, photoPath: photoPath);
      if (mounted) { showMessage(context, sent ? 'Issue sent to office' : 'Issue saved for sync'); Navigator.pop(context); }
    } catch (error) { if (mounted) showMessage(context, error.toString()); }
    if (mounted) setState(() => busy = false);
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Report issue')),
    bottomNavigationBar: BottomActionBar(children: [
      PrimaryButton(label: 'Send issue', busyLabel: 'Sending…', busy: busy, onPressed: submit, icon: Icons.send_rounded),
    ]),
    body: ListView(padding: pagePadding, children: [
      const PageIntro(eyebrow: 'Trip record', title: 'Report a delay or issue', message: 'Office sees this on the trip right away.'),
      const NoticeCard(icon: Icons.support_agent_rounded, tone: Tone.info, title: 'Need immediate help?', message: 'Call office or emergency services directly. Report here for the trip record.'),
      FormSection(title: 'What kind of issue?', children: [
        ChoiceWrap<String>(options: {for (final t in types) t: humanize(t)}, value: issueType, onChanged: (value) => setState(() => issueType = value)),
      ]),
      FormSection(title: 'Details', children: [
        TextField(controller: note, maxLength: 500, maxLines: 4, decoration: const InputDecoration(labelText: 'What happened?', alignLabelWithHint: true)),
        PhotoTile(label: 'Add photo', attached: photoPath != null, onTap: () async {
          try { final path = await takeDriverPhoto('issue'); if (path != null && mounted) setState(() => photoPath = path); }
          catch (error) { if (context.mounted) showMessage(context, error.toString()); }
        }),
      ]),
    ]),
  );
}
