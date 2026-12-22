import 'package:url_launcher/url_launcher.dart';

import 'api.dart';

Uri directionsUri(Map<String, dynamic>? destination) {
  if (destination == null) throw const ApiFailure('Destination unavailable', 0);
  final latitude = destination['latitude']?.toString();
  final longitude = destination['longitude']?.toString();
  final coordinates = double.tryParse(latitude ?? '') != null && double.tryParse(longitude ?? '') != null;
  final target = coordinates
      ? '$latitude,$longitude'
      : [destination['name'], destination['city'], destination['address']]
          .whereType<String>().where((part) => part.trim().isNotEmpty).join(', ');
  if (target.isEmpty) throw const ApiFailure('Destination unavailable', 0);
  return Uri.https('www.google.com', '/maps/dir/', {
    'api': '1', 'destination': target, 'travelmode': 'driving', 'dir_action': 'navigate',
  });
}

Future<void> openDirections(Map<String, dynamic>? destination) async {
  final uri = directionsUri(destination);
  if (!await launchUrl(uri, mode: LaunchMode.externalApplication)) throw const ApiFailure('Could not open maps', 0);
}

Future<void> callNumber(String number) async {
  if (!await launchUrl(Uri(scheme: 'tel', path: number), mode: LaunchMode.externalApplication)) {
    throw const ApiFailure('Could not open phone dialer', 0);
  }
}
