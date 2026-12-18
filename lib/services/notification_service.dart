import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:timezone/data/latest_all.dart' as tzdata;
import 'package:timezone/timezone.dart' as tz;

import '../models/reminder.dart';

/// 通知服务。
///
/// - Web（Chrome 预览）：不调用插件，到期提醒由页面内的轮询弹窗完成，
///   因为浏览器不允许后台定时通知，且申请通知权限必须由用户点击触发。
/// - iOS / Android：用 flutter_local_notifications 在指定时刻调度本地通知，
///   即使 App 没打开也能收到提醒。
class NotificationService {
  NotificationService._internal();

  static final NotificationService instance = NotificationService._internal();

  final FlutterLocalNotificationsPlugin _plugin =
      FlutterLocalNotificationsPlugin();

  bool _ready = false;

  bool get isNativeReady => _ready;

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

  /// 请求 iOS 通知权限（首次启动后调用一次）。
  Future<void> requestIOSPermission() async {
    if (kIsWeb || !_ready) return;
    await _plugin
        .resolvePlatformSpecificImplementation<
            IOSFlutterLocalNotificationsPlugin>()
        ?.requestPermissions(alert: true, badge: true, sound: true);
  }

  /// 在提醒的截止时间调度一条本地通知。已过期的不调度（交给页面轮询补提醒）。
  Future<void> schedule(Reminder reminder) async {
    if (kIsWeb || !_ready || reminder.done) return;

    final scheduled = tz.TZDateTime.from(reminder.dueAt, tz.local);
    if (!scheduled.isAfter(tz.TZDateTime.now(tz.local))) return;

    await _plugin.zonedSchedule(
      id: reminder.notificationId,
      title: '别忘了：${reminder.title}',
      body:
          reminder.note.trim().isEmpty ? '到时间了，去看看这件事' : reminder.note,
      scheduledDate: scheduled,
      payload: reminder.id,
      notificationDetails: const NotificationDetails(
        android: AndroidNotificationDetails(
          'reminder_channel',
          '到期提醒',
          channelDescription: '提醒事项到点时通知',
          importance: Importance.max,
          priority: Priority.high,
        ),
        iOS: DarwinNotificationDetails(
          presentAlert: true,
          presentBadge: true,
          presentSound: true,
        ),
      ),
      androidScheduleMode: AndroidScheduleMode.exactAllowWhileIdle,
    );
  }

  /// 取消一条已调度的通知（编辑时间、删除、标记完成时调用）。
  Future<void> cancel(Reminder reminder) async {
    if (kIsWeb || !_ready) return;
    await _plugin.cancel(id: reminder.notificationId);
  }

  /// App 启动时重新为所有未完成且未到期的记录调度通知。
  Future<void> rescheduleAll(List<Reminder> reminders) async {
    if (kIsWeb || !_ready) return;
    await _plugin.cancelAll();
    for (final reminder in reminders) {
      await schedule(reminder);
    }
  }
}
