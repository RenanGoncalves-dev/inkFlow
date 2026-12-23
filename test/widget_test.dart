import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ink_flow/main.dart';

void main() {
  testWidgets('InkFlowApp renders studio screen', (tester) async {
    await tester.pumpWidget(const InkFlowApp());
    expect(find.text('Página 1'), findsOneWidget);
    expect(find.text('1200×1800'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('InkFlowApp renders cleanly on 375x667 viewport without overflow',
      (tester) async {
    tester.view.physicalSize = const Size(375, 667);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(const InkFlowApp());
    await tester.pumpAndSettle();

    expect(find.text('Página 1'), findsOneWidget);
    expect(find.text('1200×1800'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
