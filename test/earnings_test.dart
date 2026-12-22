import 'package:flutter_test/flutter_test.dart';
import 'package:tms_driver/earnings.dart';

void main() {
  test('due counts only approved, unsettled entries: expenses minus advances', () {
    final entries = [
      {'entryType': 'expense', 'category': 'bhatta', 'amount': '1500.00', 'status': 'Approved'},
      {'entryType': 'expense', 'category': 'toll', 'amount': '420.50', 'status': 'Approved'},
      {'entryType': 'advance', 'category': 'advance', 'amount': '1000.00', 'status': 'Approved'},
      {'entryType': 'expense', 'category': 'food', 'amount': '300.00', 'status': 'Pending'},
      {'entryType': 'expense', 'category': 'fuel', 'amount': '5000.00', 'status': 'Settled'},
      {'entryType': 'advance', 'category': 'advance', 'amount': '800.00', 'status': 'Rejected'},
    ];
    expect(unsettledDue(entries), closeTo(920.50, 0.001));
  });

  test('rupees drops paise only for whole amounts', () {
    expect(rupees('1500.00'), '₹1500');
    expect(rupees('420.5'), '₹420.50');
    expect(rupees(-80), '₹80');
  });
}
