class DriverTrip {
  DriverTrip(Map<String, dynamic> data)
      : id = data['id'] as int,
        number = data['tripNumber'] as String? ?? '',
        date = data['tripDate'] as String? ?? '',
        status = data['status'] as String? ?? '',
        route = data['route'] as String? ?? '',
        vehicle = data['vehicleNumber'] as String? ?? '',
        totalLrs = data['totalLrs'] as int? ?? 0;

  final int id;
  final String number, date, status, route, vehicle;
  final int totalLrs;
  bool get active => status == 'Dispatched';
  bool get past => status == 'Completed';
}

/// Warning text when the licence has expired or expires within 30 days.
String? licenceWarning(String? expiry, DateTime today) {
  final date = DateTime.tryParse(expiry ?? '');
  if (date == null) return null;
  final days = DateTime(date.year, date.month, date.day).difference(DateTime(today.year, today.month, today.day)).inDays;
  if (days < 0) return 'Driving licence expired on $expiry';
  if (days == 0) return 'Driving licence expires today';
  if (days <= 30) return 'Driving licence expires in $days day${days == 1 ? '' : 's'}';
  return null;
}

class DriverLr {
  DriverLr(Map<String, dynamic> data)
      : id = data['id'] as int,
        number = data['lrNumber'] as String? ?? '',
        consignee = data['consigneeName'] as String? ?? '',
        consigneePhone = data['consigneePhone'] as String?,
        destination = data['destinationCode'] as String? ?? '',
        description = data['articleDescription'] as String? ?? '',
        packages = data['totalPackages'] as int? ?? 0,
        podStatus = (data['pod'] as Map?)?['status'] as String?;

  final int id, packages;
  final String number, consignee, destination, description;
  final String? consigneePhone;
  final String? podStatus;
}
