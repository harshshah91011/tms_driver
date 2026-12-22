import 'package:flutter/material.dart';

import 'api.dart';
import 'driver_models.dart';
import 'offline_queue.dart';
import 'ui.dart';

/// What the office owes the driver from approved entries not yet settled:
/// bhatta and expenses minus advances, matching the driver settlement rule.
double unsettledDue(List<Map<String, dynamic>> entries) {
  var due = 0.0;
  for (final entry in entries.where((e) => e['status'] == 'Approved')) {
    final amount = double.tryParse('${entry['amount']}') ?? 0;
    if (entry['entryType'] == 'advance') { due -= amount; }
    else if (entry['entryType'] == 'expense') { due += amount; }
  }
  return due;
}

String rupees(Object? value) {
  final amount = double.tryParse('$value') ?? 0;
  return '₹${amount.abs().toStringAsFixed(amount.truncateToDouble() == amount ? 0 : 2)}';
}

class EarningsScreen extends StatefulWidget {
  const EarningsScreen({super.key, required this.api, required this.queue, required this.trips});
  final DriverApi api;
  final OfflineQueue queue;
  final List<DriverTrip> trips;
  @override
  State<EarningsScreen> createState() => _EarningsScreenState();
}

class _EarningsScreenState extends State<EarningsScreen> {
  List<Map<String, dynamic>> entries = [];
  List<Map<String, dynamic>> settlements = [];
  String? error;
  bool loading = true;

  @override
  void initState() { super.initState(); load(); }

  Future<void> load() async {
    setState(() => loading = true);
    try {
      final data = Map<String, dynamic>.from(await widget.api.get('/driver/earnings') as Map);
      entries = (data['entries'] as List).map((e) => Map<String, dynamic>.from(e as Map)).toList();
      settlements = (data['settlements'] as List).map((e) => Map<String, dynamic>.from(e as Map)).toList();
      error = null;
    } catch (e) { error = e is ApiFailure ? e.message : 'Could not load earnings. Check connection.'; }
    if (mounted) setState(() => loading = false);
  }

  Future<void> requestAdvance() async {
    final sent = await showModalBottomSheet<bool>(
      context: context, isScrollControlled: true,
      builder: (_) => AdvanceSheet(queue: widget.queue, trips: widget.trips.where((trip) => !trip.past).toList()),
    );
    if (sent == null || !mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(sent ? 'Advance request sent to office' : 'Advance request saved; sends when online')));
    load();
  }

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final due = unsettledDue(entries);
    final pendingCount = entries.where((e) => e['status'] == 'Pending').length;
    return Scaffold(
      appBar: AppBar(title: const Text('Earnings & advances')),
      floatingActionButton: FloatingActionButton.extended(onPressed: requestAdvance, icon: const Icon(Icons.add_rounded), label: const Text('Request advance')),
      body: RefreshIndicator(onRefresh: load, child: ListView(padding: const EdgeInsets.fromLTRB(20, 8, 20, 110), children: [
        if (loading && entries.isEmpty) const LoadingBlock(),
        if (error != null) NoticeCard(icon: Icons.error_outline_rounded, title: error!, message: 'Tap to try again.', action: load, error: true),
        if (!loading || entries.isNotEmpty) Container(
          padding: const EdgeInsets.fromLTRB(22, 20, 22, 22),
          margin: const EdgeInsets.only(bottom: 12),
          decoration: BoxDecoration(color: p.hero, borderRadius: BorderRadius.circular(radiusHero)),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Eyebrow(due >= 0 ? 'Office owes you' : 'You owe office', color: p.accent),
            const SizedBox(height: 8),
            Text(rupees(due), style: TextStyle(fontFamily: fontDisplay, color: p.heroInk, fontSize: 36, fontWeight: FontWeight.w600, letterSpacing: -1.0, height: 1.05)),
            const SizedBox(height: 10),
            Text('Approved allowance and expenses minus advances, not yet settled. Final amount is set by office at settlement.', style: TextStyle(color: p.heroMuted, fontSize: 13.5, height: 1.45)),
            if (pendingCount > 0) ...[
              const SizedBox(height: 14),
              StatusPill('$pendingCount waiting for office approval', tone: Tone.warn),
            ],
          ]),
        ),
        if (settlements.isNotEmpty) ...[
          SectionTitle('Trip settlements', caption: '${settlements.length} settled'),
          GroupCard(children: [
            for (final s in settlements) ListRow(
              icon: Icons.handshake_outlined, tone: toneFor('${s['status']}'),
              title: '${s['tripNumber'] ?? s['number']}',
              subtitle: '${s['date']} · ${s['number']}',
              trailing: Column(crossAxisAlignment: CrossAxisAlignment.end, children: [
                Text(rupees(s['netAmount']), style: context.text.titleMedium?.copyWith(fontWeight: FontWeight.w700)),
                Text(humanize('${s['status']}'), style: context.text.bodySmall),
              ]),
            ),
          ]),
        ],
        SectionTitle('Advances & expenses', caption: '${entries.length} entries'),
        if (!loading && entries.isEmpty && error == null) const EmptyState(icon: Icons.account_balance_wallet_outlined, title: 'No advances or expenses yet', message: 'Requests and claims you send appear here.'),
        if (entries.isNotEmpty) GroupCard(children: [
          for (final e in entries) ListRow(
            icon: e['entryType'] == 'advance' ? Icons.south_west_rounded : Icons.north_east_rounded,
            tone: e['entryType'] == 'advance' ? Tone.warn : Tone.good,
            title: e['entryType'] == 'advance' ? 'Advance' : humanize('${e['category']}'),
            subtitle: [e['entryDate'], if (e['tripNumber'] != null) e['tripNumber'], if ('${e['remarks'] ?? ''}'.isNotEmpty) e['remarks']].join(' · '),
            trailing: Column(crossAxisAlignment: CrossAxisAlignment.end, children: [
              Text('${e['entryType'] == 'advance' ? '−' : '+'}${rupees(e['amount'])}', style: context.text.titleMedium?.copyWith(fontWeight: FontWeight.w700, color: e['entryType'] == 'advance' ? p.ink : p.good)),
              const SizedBox(height: 2),
              Text('${e['status']}', style: context.text.bodySmall?.copyWith(color: toneFor('${e['status']}').fg(p), fontWeight: FontWeight.w600)),
            ]),
          ),
        ]),
      ])),
    );
  }
}

class AdvanceSheet extends StatefulWidget {
  const AdvanceSheet({super.key, required this.queue, required this.trips});
  final OfflineQueue queue;
  final List<DriverTrip> trips;
  @override
  State<AdvanceSheet> createState() => _AdvanceSheetState();
}

class _AdvanceSheetState extends State<AdvanceSheet> {
  static const paymentModes = ['cash', 'upi', 'bank_transfer'];
  final form = GlobalKey<FormState>();
  final amount = TextEditingController();
  final reason = TextEditingController();
  late int? tripId = widget.trips.where((trip) => trip.active).firstOrNull?.id;
  String paymentMode = 'cash';
  bool busy = false;

  @override
  void dispose() { amount.dispose(); reason.dispose(); super.dispose(); }

  Future<void> submit() async {
    if (!form.currentState!.validate()) return;
    setState(() => busy = true);
    try {
      final sent = await widget.queue.submit('/driver/advances', {
        'amount': double.parse(amount.text), 'paymentMode': paymentMode, 'remarks': reason.text.trim(),
        if (tripId != null) 'tripId': tripId,
        'occurredAt': DateTime.now().toUtc().toIso8601String(),
      });
      if (mounted) Navigator.pop(context, sent);
    } catch (e) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(e is ApiFailure ? e.message : '$e')));
    }
    if (mounted) setState(() => busy = false);
  }

  @override
  Widget build(BuildContext context) => Padding(
    padding: EdgeInsets.fromLTRB(20, 0, 20, MediaQuery.viewInsetsOf(context).bottom + 20),
    child: Form(key: form, child: SingleChildScrollView(child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      Text('Request advance', style: context.text.headlineSmall),
      const SizedBox(height: 4),
      Text('Office approves before paying. Advances are recovered at settlement.', style: context.text.bodySmall),
      const SizedBox(height: 18),
      TextFormField(
        controller: amount, autofocus: true, keyboardType: const TextInputType.numberWithOptions(decimal: true),
        style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w700),
        decoration: const InputDecoration(labelText: 'Amount', prefixText: '₹ '),
        validator: (v) { final value = double.tryParse(v ?? ''); return value == null || value < 1 || value > 200000 ? 'Enter amount between ₹1 and ₹2,00,000' : null; },
      ),
      const SizedBox(height: 14),
      Text('Receive as', style: context.text.bodySmall?.copyWith(fontWeight: FontWeight.w600)),
      const SizedBox(height: 8),
      ChoiceWrap<String>(options: {for (final m in paymentModes) m: humanize(m)}, value: paymentMode, onChanged: (v) => setState(() => paymentMode = v)),
      const SizedBox(height: 16),
      DropdownButtonFormField<int?>(
        initialValue: tripId, isExpanded: true, decoration: const InputDecoration(labelText: 'For trip'),
        borderRadius: BorderRadius.circular(16),
        items: [
          const DropdownMenuItem(value: null, child: Text('Not for a specific trip')),
          for (final trip in widget.trips) DropdownMenuItem(value: trip.id, child: Text('${trip.number} · ${trip.route}', overflow: TextOverflow.ellipsis)),
        ],
        onChanged: (v) => setState(() => tripId = v),
      ),
      const SizedBox(height: 14),
      TextFormField(controller: reason, maxLength: 255, decoration: const InputDecoration(labelText: 'Reason (fuel, toll, food…)'), validator: (v) => v == null || v.trim().isEmpty ? 'Add a reason' : null),
      const SizedBox(height: 8),
      PrimaryButton(label: 'Send request', busyLabel: 'Sending…', busy: busy, onPressed: submit, icon: Icons.send_rounded),
    ]))),
  );
}
