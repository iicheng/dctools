import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:local_toolbox/main.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    SharedPreferences.setMockInitialValues(<String, Object>{});
  });

  testWidgets('首页显示提醒备忘标题', (WidgetTester tester) async {
    await tester.pumpWidget(const ReminderApp());
    expect(find.text('提醒备忘'), findsOneWidget);
  });
}
