import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:agriprotect_app/app.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  testWidgets('App boots to splash', (WidgetTester tester) async {
    await tester.pumpWidget(const AgriProtectApp());
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));

    expect(find.textContaining('AgriProtect'), findsWidgets);
    expect(find.textContaining('Get Started'), findsOneWidget);
  });
}
