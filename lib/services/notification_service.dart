import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:timezone/data/latest_all.dart' as tzdata;
import 'package:timezone/timezone.dart' as tz;

import '../models/reminder.dart';

/// 通知服务。
///
/// - Web（Chrome 预览）：不调用插件，到期提醒由页面轮询弹窗完成。
/// - iOS / Android：按提醒频率把到期前的所有提醒时间点批量调度为本地通知，
///   App 没打开也能收到。
class NotificationService {
  NotificationService._internal();

  static final NotificationService instance = NotificationService._internal();

  final FlutterLocalNotificationsPlugin _plugin =
      FlutterLocalNotificationsPlugin();

  bool _ready = false;

  bool get isNativeReady => _ready;

  static const NotificationDetails _details = NotificationDetails(
    android: AndroidNotificationDetails(
      'reminder_channel',
      '到期提醒',
      channelDescription: '券和事项到期前按频率提醒',
      importance: Importance.max,
      priority: Priority.high,
    ),
    iOS: DarwinNotificationDetails(
      presentAlert: true,
      presentBadge: true,
      presentSound: true,
    ),
  );

  Future<void> initialize() async {
    if (kIsWeb || _ready) return;

    tzdata.initializeTimeZones();
    try {
      tz.setLocalLocation(tz.getLocation('Asia/Shanghai'));
    } catch (_) {
      // 保留插件默认的本地时区
    }

    const AndroidInitializationSettings androidSettings =
        AndroidInitializationSettings('@mipmap/ic_launcher');
    const DarwinInitializationSettings darwinSettings =
        DarwinInitializationSettings(
      requestAlertPermission: true,
      requestSoundPermission: true,
      requestBadgePermission: true,
    );

    await _plugin.initialize(
      settings: const InitializationSettings(
        android: androidSettings,
        iOS: darwinSettings,
        macOS: darwinSettings,
      ),
    );
    _ready = true;
  }

  Future<void> requestIOSPermission() async {
    if (kIsWeb || !_ready) return;
    await _plugin
        .resolvePlatformSpecificImplementation<
            IOSFlutterLocalNotificationsPlugin>()
        ?.requestPermissions(alert: true, badge: true, sound: true);
  }

  /// iOS 一个 App 最多挂 64 条待发本地通知（全局上限，不是每条 64 条）。
  static const int maxScheduled = 64;

  /// 全 App 统一调度：收集所有提醒的未来时间点，取全局最早的 64 条。
  ///
  /// 每次打开 App、增删改提醒后都调用本方法重建，排不进前 64 的时间点
  /// 会在下次打开 App 时自动补排。通知 ID 仍用每条记录的稳定 base 偏移，
  /// 同一时间点重复调度只会覆盖自己，不会互相挤掉。
  Future<void> rescheduleAll(List<Reminder> reminders) async {
    if (kIsWeb || !_ready) return;
    await _plugin.cancelAll();

    final pending = <(Reminder, DateTime)>[];
    for (final reminder in reminders) {
      if (reminder.done) continue;
      for (final time in reminder.upcomingNotificationTimes()) {
        pending.add((reminder, time));
      }
    }
    pending.sort((a, b) => a.$2.compareTo(b.$2));

    final rankByReminder = <String, int>{};
    for (final (reminder, point) in pending.take(maxScheduled)) {
      final rank = rankByReminder[reminder.id] ?? 0;
      rankByReminder[reminder.id] = rank + 1;
      final lead = reminder.expireAt.difference(point).inMinutes;
      final leadText = lead <= 0
          ? '到期提醒'
          : lead < 60
              ? '还有 $lead 分钟到期'
              : lead < 1440
                  ? '还有 ${lead ~/ 60} 小时到期'
                  : '还有 ${lead ~/ 1440} 天到期';
      await _plugin.zonedSchedule(
        id: reminder.notificationBase + rank,
        title: '${reminder.emoji} ${reminder.title} · $leadText',
        body: _notificationBody(reminder),
        scheduledDate: tz.TZDateTime.from(point, tz.local),
        payload: reminder.id,
        notificationDetails: _details,
        androidScheduleMode: AndroidScheduleMode.exactAllowWhileIdle,
      );
    }
  }

  String _notificationBody(Reminder reminder) {
    final days = reminder.daysLeft;
    final tail = switch (days) {
      > 0 => '还有 $days 天到期',
      0 => '今天到期，别忘了',
      _ => '已过期',
    };
    return reminder.note.trim().isEmpty ? tail : '${reminder.note} · $tail';
  }
}
