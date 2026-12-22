import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tms_driver/api.dart';
import 'package:tms_driver/driver_actions.dart';
import 'package:tms_driver/offline_queue.dart';

void main() {
  testWidgets('vehicle check requires driver to review each item', (tester) async {
    await tester.pumpWidget(MaterialApp(home: PretripScreen(tripId: 1, queue: OfflineQueue(DriverApi()))));
    await tester.scrollUntilVisible(find.text('Submit vehicle check'), 250, scrollable: find.byType(Scrollable).first);
    await tester.tap(find.text('Submit vehicle check'));
    await tester.pump();
    expect(find.text('Review every check'), findsOneWidget);
  });
}
