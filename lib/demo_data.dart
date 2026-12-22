import 'dart:convert';

import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

/// Offline demo backend. Build with `--dart-define=DEMO=true` to use sample
/// trips, earnings and documents without a server. Any email and password sign in.
const demoMode = bool.fromEnvironment('DEMO');

String _today([int offsetDays = 0]) => DateTime.now().add(Duration(days: offsetDays)).toIso8601String().substring(0, 10);

final _trips = <Map<String, dynamic>>[
  {'id': 1, 'tripNumber': 'TRP-2612-0042', 'tripDate': _today(), 'status': 'Dispatched', 'route': 'Ahmedabad → Mumbai', 'vehicleNumber': 'GJ01 AB 4521', 'totalLrs': 2},
  {'id': 2, 'tripNumber': 'TRP-2612-0047', 'tripDate': _today(2), 'status': 'Planned', 'route': 'Mumbai → Pune', 'vehicleNumber': 'GJ01 AB 4521', 'totalLrs': 1},
  {'id': 3, 'tripNumber': 'TRP-2611-0031', 'tripDate': _today(-6), 'status': 'Completed', 'route': 'Surat → Vadodara', 'vehicleNumber': 'GJ05 CD 1180', 'totalLrs': 2},
];

final _details = <int, Map<String, dynamic>>{
  1: {
    'origin': {'name': 'Ankpal Warehouse, Changodar', 'address': 'Plot 14, GIDC Changodar, Ahmedabad', 'latitude': 22.93, 'longitude': 72.45},
    'destination': {'name': 'Reliance DC Bhiwandi', 'address': 'Gala 7, Rahnal, Bhiwandi, Thane', 'latitude': 19.29, 'longitude': 73.06},
    'officeContact': {'name': 'Demo Roadways Office', 'phone': '+919800000000'},
    'events': <Map<String, dynamic>>[
      {'eventType': 'accepted'}, {'eventType': 'arrived_pickup'},
      {'eventType': 'issue', 'issueType': 'delay', 'note': 'Traffic jam near Vapi toll, 40 min late'},
    ],
    'lrs': <Map<String, dynamic>>[
      {'id': 11, 'lrNumber': 'LR-55102', 'consigneeName': 'Reliance Retail Ltd', 'consigneePhone': '+919811111111', 'destinationCode': 'BWD', 'articleDescription': 'FMCG cartons', 'totalPackages': 120, 'pod': null},
      {'id': 12, 'lrNumber': 'LR-55103', 'consigneeName': 'DMart Thane', 'destinationCode': 'THN', 'articleDescription': 'Household goods', 'totalPackages': 48, 'pod': {'status': 'verified'}},
    ],
    'documents': {
      'eWayBillNumber': '3412 9087 5521', 'eWayBillStatus': 'Active',
      'vehicle': {'registrationNumber': 'GJ01 AB 4521', 'insuranceExpiry': _today(250), 'fitnessExpiry': _today(16), 'pucExpiry': _today(-5), 'permitExpiry': null},
      'files': <Map<String, dynamic>>[],
    },
  },
  2: {
    'origin': {'name': 'Reliance DC Bhiwandi', 'address': 'Bhiwandi, Thane'},
    'destination': {'name': 'Chakan Industrial Area', 'address': 'Phase 2, Chakan, Pune'},
    'officeContact': {'name': 'Demo Roadways Office', 'phone': '+919800000000'},
    'events': <Map<String, dynamic>>[],
    'lrs': <Map<String, dynamic>>[
      {'id': 21, 'lrNumber': 'LR-55140', 'consigneeName': 'Bajaj Auto Ltd', 'destinationCode': 'PNQ', 'articleDescription': 'Auto parts', 'totalPackages': 60, 'pod': null},
    ],
    'documents': {'eWayBillNumber': null, 'eWayBillStatus': 'Not generated', 'files': <Map<String, dynamic>>[]},
  },
  3: {
    'origin': {'name': 'Surat Textile Market', 'address': 'Ring Road, Surat'},
    'destination': {'name': 'Vadodara GIDC', 'address': 'Makarpura, Vadodara'},
    'officeContact': {'name': 'Demo Roadways Office', 'phone': '+919800000000'},
    'events': <Map<String, dynamic>>[
      {'eventType': 'accepted'}, {'eventType': 'arrived_pickup'}, {'eventType': 'departed_pickup'}, {'eventType': 'arrived_delivery'},
    ],
    'lrs': <Map<String, dynamic>>[
      {'id': 31, 'lrNumber': 'LR-54980', 'consigneeName': 'Alok Fabrics', 'destinationCode': 'BRC', 'articleDescription': 'Fabric rolls', 'totalPackages': 30, 'pod': {'status': 'verified'}},
    ],
    'documents': {'eWayBillNumber': '3411 2200 1189', 'eWayBillStatus': 'Closed', 'files': <Map<String, dynamic>>[]},
  },
};

final _expenses = <int, List<Map<String, dynamic>>>{
  1: [
    {'category': 'fuel', 'amount': 4200, 'status': 'Approved', 'entryDate': _today(), 'remarks': 'Odometer 128450 km · HP Vapi', 'hasReceipt': true},
    {'category': 'toll', 'amount': 685, 'status': 'Pending', 'entryDate': _today(), 'remarks': ''},
  ],
};

final _advances = <Map<String, dynamic>>[
  {'entryType': 'advance', 'amount': 2000, 'status': 'Approved', 'entryDate': _today(-1), 'remarks': 'Trip cash'},
];

Map<String, dynamic> _trip(int id) => {..._trips.firstWhere((t) => t['id'] == id), ..._details[id]!};

Object? _get(String path) {
  if (path == '/driver/me') return {'name': 'Vikram Singh', 'licenseExpiry': _today(14)};
  if (path == '/driver/trips') return _trips;
  if (path == '/driver/earnings') {
    return {
      'entries': [
        for (final entry in _expenses.entries)
          for (final e in entry.value) {...e, 'entryType': 'expense', 'tripNumber': _trips.firstWhere((t) => t['id'] == entry.key)['tripNumber']},
        ..._advances,
      ],
      'settlements': [{'tripNumber': 'TRP-2611-0031', 'number': 'STL-0091', 'date': _today(-5), 'netAmount': 3150, 'status': 'settled'}],
    };
  }
  final expenses = RegExp(r'^/driver/trips/(\d+)/expenses$').firstMatch(path);
  if (expenses != null) return _expenses[int.parse(expenses[1]!)] ?? [];
  final trip = RegExp(r'^/driver/trips/(\d+)$').firstMatch(path);
  if (trip != null && _details.containsKey(int.parse(trip[1]!))) return _trip(int.parse(trip[1]!));
  return null;
}

Object? _post(String path, Map<String, dynamic> body) {
  switch (path) {
    case '/auth/login':
      return {'loginToken': 'demo', 'companies': [{'companyId': 1, 'name': 'Demo Roadways', 'code': 'DEMO', 'available': true}]};
    case '/auth/switch-company':
    case '/auth/refresh':
      return {'accessToken': 'demo-access', 'refreshToken': 'demo-refresh'};
    case '/driver/advances':
      _advances.insert(0, {'entryType': 'advance', 'amount': body['amount'], 'status': 'Pending', 'entryDate': _today(), 'remarks': body['remarks']});
      return {};
  }
  final match = RegExp(r'^/driver/trips/(\d+)/(\w[\w-]*)$').firstMatch(path);
  if (match == null) return {};
  final id = int.parse(match[1]!);
  final detail = _details[id];
  if (detail == null) return {};
  switch (match[2]) {
    case 'events':
      (detail['events'] as List).add({'eventType': body['eventType'], 'issueType': body['issueType'], 'note': body['note']});
    case 'pretrip-check':
      final failed = body.entries.where((e) => e.value == false).map((e) => e.key).toList();
      (detail['events'] as List).add({'eventType': 'pretrip_check', 'note': failed.isEmpty ? 'All items passed' : 'Defects: ${failed.join(', ')}'});
    case 'pods':
      final lr = (detail['lrs'] as List).cast<Map<String, dynamic>>().where((lr) => lr['id'] == body['lrId']).firstOrNull;
      if (lr != null) lr['pod'] = {'status': 'submitted'};
    case 'expenses':
      _expenses.putIfAbsent(id, () => []).insert(0, {
        'category': body['category'], 'amount': body['amount'], 'status': 'Pending', 'entryDate': _today(),
        'remarks': body['remarks'], 'hasReceipt': body['photoBase64'] != null,
      });
  }
  return {};
}

/// HTTP client that answers every API call from the sample data above.
http.Client demoClient() => MockClient((request) async {
  await Future<void>.delayed(const Duration(milliseconds: 250));
  final index = request.url.path.indexOf('/api/');
  final path = index < 0 ? request.url.path : request.url.path.substring(index + 4);
  final Object? result = request.method == 'GET'
      ? _get(path)
      : _post(path, request.body.isEmpty ? {} : Map<String, dynamic>.from(jsonDecode(request.body) as Map));
  if (result == null) return http.Response(jsonEncode({'message': 'Not available in demo'}), 404);
  return http.Response(jsonEncode(result), 200, headers: {'content-type': 'application/json; charset=utf-8'});
});
