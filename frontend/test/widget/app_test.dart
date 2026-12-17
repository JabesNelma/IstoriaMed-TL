import 'package:flutter_test/flutter_test.dart';
import 'package:istoriamed_tl/app/app.dart';
import 'package:istoriamed_tl/core/constants/app_constants.dart';

void main() {
  testWidgets('Baseline app renders title and DEMO indicator', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(const IstoriaMedApp());

    expect(find.text(AppConstants.appName), findsWidgets);
    expect(find.text(AppConstants.demoLabel), findsOneWidget);
  });
}
