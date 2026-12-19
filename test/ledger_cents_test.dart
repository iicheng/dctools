import 'package:flutter_test/flutter_test.dart';
import 'package:local_toolbox/models/ledger.dart';
import 'package:local_toolbox/models/reminder.dart';

void main() {
  test('旧金额（元）迁移为分', () {
    final record = LedgerRecord.fromJson(<String, dynamic>{
      'id': '1',
      'title': '午餐',
      'amount': 28.5,
      'type': 'expense',
      'categoryKey': 'food',
      'createdAt': 0,
    });
    expect(record.amountCents, 2850);
    expect(record.amount, 28.5);
    expect(record.toJson()['amountCents'], 2850);
  });

  test('金额文本解析为分', () {
    expect(parseAmountToCents('28.50'), 2850);
    expect(parseAmountToCents('28.5'), 2850);
    expect(parseAmountToCents('28'), 2800);
    expect(parseAmountToCents('28.555'), isNull);
    expect(parseAmountToCents('abc'), isNull);
  });

  test('稍后提醒进入调度时间点', () {
    final now = DateTime.now();
    final snooze = now.add(const Duration(hours: 1));
    final reminder = Reminder(
      id: 's1',
      title: '券',
      note: '',
      category: ReminderCategory.coupon,
      emoji: '🎫',
      colorIndex: 0,
      expireAt: now.add(const Duration(days: 3)),
      repeatMode: ReminderRepeat.once,
      remindHour: 9,
      remindMinute: 0,
      snoozeUntil: snooze,
      createdAt: now,
    );
    expect(
      reminder.upcomingNotificationTimes().any(
            (t) => t.difference(snooze).inSeconds.abs() < 2,
          ),
      isTrue,
    );
  });
}
