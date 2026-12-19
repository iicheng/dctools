import 'package:flutter_test/flutter_test.dart';
import 'package:local_toolbox/models/reminder.dart';

Reminder makeReminder({
  required DateTime now,
  required ReminderRepeat repeat,
  List<int> leads = const <int>[0],
  int remindHour = 9,
}) {
  return Reminder(
    id: 'test-reminder',
    title: '测试券',
    note: '',
    category: ReminderCategory.coupon,
    emoji: '🎫',
    colorIndex: 0,
    expireAt: now.add(const Duration(days: 3)),
    repeatMode: repeat,
    remindHour: remindHour,
    remindMinute: 0,
    leadMinutes: leads,
    createdAt: now.subtract(const Duration(days: 1)),
  );
}

void main() {
  group('提醒时间点统一逻辑', () {
    final now = DateTime(2026, 12, 18, 8, 0);

    test('once 模式在到期日按 remindHour 生成时间点', () {
      final r = makeReminder(
        now: now,
        repeat: ReminderRepeat.once,
        remindHour: 9,
      );
      final points = r.upcomingNotificationTimes();
      // 到期日 21 日的 09:00 必须在调度点里
      expect(
        points.any(
          (p) => p.year == 2026 && p.month == 12 && p.day == 21 && p.hour == 9,
        ),
        isTrue,
      );
    });

    test('once 模式 shouldNotifyAt 与调度点一致', () {
      final r = makeReminder(
        now: now,
        repeat: ReminderRepeat.once,
        remindHour: 9,
      );
      final atDueDay = DateTime(2026, 12, 21, 9, 0, 10);
      expect(r.shouldNotifyAt(atDueDay), isTrue);
    });

    test('过期后不再调度', () {
      final r = makeReminder(now: now, repeat: ReminderRepeat.daily);
      final afterExpire = r.expireAt.add(const Duration(days: 2));
      expect(
        r.upcomingNotificationTimes().any((p) => p.isAfter(afterExpire)),
        isFalse,
      );
    });

    test('调度点数量受 maxPoints 限制且取最早', () {
      final r = makeReminder(now: now, repeat: ReminderRepeat.daily);
      final points = r.upcomingNotificationTimes(maxPoints: 2);
      expect(points.length, 2);
      expect(points.first.isBefore(points.last), isTrue);
    });
  });

  group('通知 ID 稳定性', () {
    test('同一 id 多次访问得到相同 base', () {
      final r = makeReminder(now: DateTime.now(), repeat: ReminderRepeat.once);
      expect(r.notificationBase, r.notificationBase);
      expect(r.notificationBase >= 0, isTrue);
    });

    test('base 预留 64 个 ID 不与相邻记录重叠', () {
      final a = makeReminder(
        now: DateTime.now(),
        repeat: ReminderRepeat.once,
      ).copyWith(id: 'a');
      final b = makeReminder(
        now: DateTime.now(),
        repeat: ReminderRepeat.once,
      ).copyWith(id: 'b');
      // 两个不同 id 的 base 至少相差 64（极小概率哈希冲突除外）
      expect((a.notificationBase - b.notificationBase).abs() >= 64, isTrue);
    });
  });
}
