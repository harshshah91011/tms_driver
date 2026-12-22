import 'dart:io';

import 'package:flutter/material.dart';
import 'package:open_filex/open_filex.dart';
import 'package:path_provider/path_provider.dart';

import 'api.dart';
import 'ui.dart';

class DocumentCache {
  DocumentCache(this.api);
  final DriverApi api;

  Future<Directory> get _directory async {
    final root = await getApplicationDocumentsDirectory();
    return Directory('${root.path}/driver_documents');
  }

  Future<File> file(int tripId, Map<String, dynamic> item) async {
    final companyId = await api.storage.read(key: 'companyId') ?? '0';
    final extension = switch (item['mimeType']) { 'application/pdf' => 'pdf', 'image/png' => 'png', _ => 'jpg' };
    return File('${(await _directory).path}/$companyId-$tripId-${item['id']}.$extension');
  }

  Future<void> sync(int tripId, Map<String, dynamic> trip) async {
    final files = (trip['documents'] as Map?)?['files'] as List? ?? [];
    for (final raw in files) {
      final item = Map<String, dynamic>.from(raw as Map);
      try {
        final target = await file(tripId, item);
        if (await target.exists()) continue;
        final bytes = await api.downloadBytes('/driver/trips/$tripId/documents/${item['id']}/file');
        if (bytes.length != item['sizeBytes']) continue;
        await target.parent.create(recursive: true);
        final temporary = File('${target.path}.download');
        await temporary.writeAsBytes(bytes, flush: true);
        await temporary.rename(target.path);
      } catch (_) { /* Trip remains usable when a document cannot download. */ }
    }
  }

  Future<void> clear() async {
    final dir = await _directory;
    if (await dir.exists()) await dir.delete(recursive: true);
  }
}

class TripDocumentsScreen extends StatefulWidget {
  const TripDocumentsScreen({super.key, required this.tripId, required this.detail, required this.cache});
  final int tripId;
  final Map<String, dynamic> detail;
  final DocumentCache cache;
  @override
  State<TripDocumentsScreen> createState() => _TripDocumentsScreenState();
}

class _TripDocumentsScreenState extends State<TripDocumentsScreen> {
  String? error;
  bool syncing = false;

  Future<void> sync() async {
    setState(() => syncing = true);
    await widget.cache.sync(widget.tripId, widget.detail);
    if (mounted) setState(() => syncing = false);
  }

  Future<void> open(Map<String, dynamic> item) async {
    final file = await widget.cache.file(widget.tripId, item);
    if (!await file.exists()) { setState(() => error = 'File not saved on this phone yet. Connect and tap Download.'); return; }
    final result = await OpenFilex.open(file.path);
    if (result.type != ResultType.done && mounted) setState(() => error = result.message);
  }



  /// Days until an expiry date, or null when unknown.
  int? _daysLeft(Object? value) {
    final date = DateTime.tryParse('${value ?? ''}');
    if (date == null) return null;
    final now = DateTime.now();
    return DateTime(date.year, date.month, date.day).difference(DateTime(now.year, now.month, now.day)).inDays;
  }

  @override
  Widget build(BuildContext context) {
    final documents = Map<String, dynamic>.from(widget.detail['documents'] as Map? ?? {});
    final vehicle = documents['vehicle'] is Map ? Map<String, dynamic>.from(documents['vehicle'] as Map) : null;
    final files = (documents['files'] as List? ?? []).map((item) => Map<String, dynamic>.from(item as Map)).toList();
    final lrs = (widget.detail['lrs'] as List? ?? []).map((item) => Map<String, dynamic>.from(item as Map)).toList();
    return Scaffold(
      appBar: AppBar(title: const Text('Trip documents')),
      bottomNavigationBar: files.isEmpty ? null : BottomActionBar(children: [
        OutlinedButton.icon(onPressed: syncing ? null : sync, icon: syncing ? const SizedBox.square(dimension: 18, child: CircularProgressIndicator(strokeWidth: 2)) : const Icon(Icons.download_rounded), label: Text(syncing ? 'Downloading…' : 'Download missing files')),
      ]),
      body: ListView(padding: pagePadding, children: [
        const NoticeCard(icon: Icons.offline_pin_outlined, tone: Tone.info, title: 'Available offline', message: 'Uploaded files download to this phone when online. Original documents remain with office.'),
        if (error != null) NoticeCard(icon: Icons.error_outline_rounded, title: error!, error: true),

        SectionTitle('E-way bill', trailing: StatusPill('${documents['eWayBillStatus'] ?? 'Status unavailable'}')),
        GroupCard(children: [
          ListRow(icon: Icons.receipt_outlined, title: '${documents['eWayBillNumber'] ?? 'Number not entered'}', subtitle: 'Trip e-way bill number'),
        ]),

        SectionTitle('LR references', caption: '${lrs.length} consignment${lrs.length == 1 ? '' : 's'}'),
        if (lrs.isEmpty) const EmptyState(icon: Icons.inventory_2_outlined, title: 'No consignments on this trip'),
        if (lrs.isNotEmpty) GroupCard(children: [
          for (final lr in lrs) ListRow(
            icon: Icons.inventory_2_outlined,
            title: '${lr['lrNumber']}',
            subtitle: ['E-way: ${lr['eWayBillNumber'] ?? 'Not entered'}', if ('${lr['articleDescription'] ?? ''}'.isNotEmpty) '${lr['articleDescription']}'].join(' · '),
          ),
        ]),

        const SectionTitle('Vehicle'),
        if (vehicle == null) const EmptyState(icon: Icons.local_shipping_outlined, title: 'Vehicle details not available'),
        if (vehicle != null) GroupCard(children: [
          ListRow(icon: Icons.local_shipping_outlined, title: '${vehicle['registrationNumber']}', subtitle: 'Registration'),
          for (final entry in {'Insurance': vehicle['insuranceExpiry'], 'Fitness': vehicle['fitnessExpiry'], 'PUC': vehicle['pucExpiry'], 'Permit': vehicle['permitExpiry']}.entries)
            Builder(builder: (context) {
              final days = _daysLeft(entry.value);
              final tone = days == null ? Tone.neutral : days < 0 ? Tone.danger : days <= 30 ? Tone.warn : Tone.good;
              return ListRow(
                icon: Icons.verified_outlined, tone: tone,
                title: entry.key,
                subtitle: entry.value == null ? 'Not entered' : 'Valid till ${entry.value}',
                trailing: days == null ? null : StatusPill(days < 0 ? 'Expired' : days <= 30 ? '$days days left' : 'Valid', tone: tone),
              );
            }),
        ]),

        SectionTitle('Uploaded files', caption: '${files.length} file${files.length == 1 ? '' : 's'}'),
        if (files.isEmpty) const EmptyState(icon: Icons.folder_off_outlined, title: 'No files yet', message: 'Office has not uploaded files for this trip.'),
        if (files.isNotEmpty) GroupCard(children: [
          for (final item in files) ListRow(
            icon: item['mimeType'] == 'application/pdf' ? Icons.picture_as_pdf_outlined : Icons.image_outlined,
            tone: item['mimeType'] == 'application/pdf' ? Tone.danger : Tone.info,
            title: '${item['title']}', subtitle: humanize('${item['kind']}'),
            onTap: () => open(item), trailing: Icon(Icons.open_in_new_rounded, color: context.palette.muted, size: 20),
          ),
        ]),
      ]),
    );
  }
}
