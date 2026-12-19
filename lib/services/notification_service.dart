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

  /// 每条预留的连续通知 ID 数量，与 Reminder.notificationBase 配套。
  static const int _idsPerReminder = 64;

  /// 为一条记录调度所有未来的提醒时间点。
  Future<void> schedule(Reminder reminder) async {
    if (kIsWeb || !_ready || reminder.done) return;

    final times = reminder.upcomingNotificationTimes(maxPoints: _idsPerReminder);
    final base = reminder.notificationBase;
    final body = _notificationBody(reminder);

    for (var i = 0; i < times.length && i < _idsPerReminder; i++) {
      final point = times[i];
      final lead = reminder.expireAt.difference(point).inMinutes;
      final leadText = lead <= 0
          ? '到期提醒'
          : lead < 60
              ? '还有 $lead 分钟到期'
              : lead < 1440
                  ? '还有 ${lead ~/ 60} 小时到期'
                  : '还有 ${lead ~/ 1440} 天到期';
      await _plugin.zonedSchedule(
        id: base + i,
        title: '${reminder.emoji} ${reminder.title} · $leadText',
        body: body,
        scheduledDate: tz.TZDateTime.from(point, tz.local),
        payload: reminder.id,
        notificationDetails: _details,
        androidScheduleMode: AndroidScheduleMode.exactAllowWhileIdle,
      );
    }
  }

  /// 取消一条记录已调度的所有通知。
  Future<void> cancel(Reminder reminder) async {
    if (kIsWeb || !_ready) return;
    final base = reminder.notificationBase;
    for (var i = 0; i < _idsPerReminder; i++) {
      await _plugin.cancel(id: base + i);
    }
  }

  /// App 启动时按当前数据重建全部通知。
  Future<void> rescheduleAll(List<Reminder> reminders) async {
    if (kIsWeb || !_ready) return;
    await _plugin.cancelAll();
    for (final reminder in reminders) {
      await schedule(reminder);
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
