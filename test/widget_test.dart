import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:local_toolbox/config.dart';
import 'package:local_toolbox/main.dart';
import 'package:local_toolbox/models/reminder.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    SharedPreferences.setMockInitialValues(<String, Object>{});
  });

  testWidgets('首页显示清单与底部导航', (WidgetTester tester) async {
    await tester.pumpWidget(const ReminderApp());
    // v1.4 起底部导航为全部/优惠券/事项/记账/我的。
    expect(find.text('全部'), findsWidgets);
    expect(find.text('事项'), findsWidgets);
    expect(find.text('优惠券'), findsWidgets);
    expect(find.text('记账'), findsWidgets);
    expect(find.text('我的'), findsWidgets);
  });

  test('应用信息为小金库，开发者 Like', () {
    expect(AppConfig.name, '小金库');
    expect(AppConfig.developer, 'Like');
  });

  test('到期前可选多个提醒时间', () {
    final reminder = Reminder(
      id: 't1',
      title: '测试券',
      note: '',
      category: ReminderCategory.coupon,
      emoji: '🎫',
      colorIndex: 0,
      expireAt: DateTime.now().add(const Duration(days: 1)),
      repeatMode: ReminderRepeat.once,
      remindHour: 9,
      remindMinute: 0,
      leadMinutes: const <int>[0, 30, 60],
      createdAt: DateTime.now(),
    );
    expect(reminder.leadTimes().length, 3);
    expect(reminder.leadLabel, contains('前 30 分钟'));
  });
}
