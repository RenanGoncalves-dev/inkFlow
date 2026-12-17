import 'package:flutter_test/flutter_test.dart';
import 'package:ink_flow/main.dart';

void main() {
  testWidgets('InkFlowApp renders studio screen', (tester) async {
    await tester.pumpWidget(const InkFlowApp());
    expect(find.text('Página 1'), findsOneWidget);
  });
}
