/// 提醒的分类：优惠券 / 事项 / 其他。
enum ReminderCategory { coupon, task, other }

extension ReminderCategoryX on ReminderCategory {
  String get label => switch (this) {
        ReminderCategory.coupon => '优惠券',
        ReminderCategory.task => '事项',
        ReminderCategory.other => '其他',
      };

  String get defaultEmoji => switch (this) {
        ReminderCategory.coupon => '🎫',
        ReminderCategory.task => '📌',
        ReminderCategory.other => '📝',
      };
}

/// 提醒频率：仅到期当天 / 每天 / 隔天 / 每3天 / 每周。
enum ReminderRepeat { once, daily, every2Days, every3Days, weekly }

extension ReminderRepeatX on ReminderRepeat {
  String get label => switch (this) {
        ReminderRepeat.once => '仅到期日',
        ReminderRepeat.daily => '每天',
        ReminderRepeat.every2Days => '隔天',
        ReminderRepeat.every3Days => '每 3 天',
        ReminderRepeat.weekly => '每周',
      };

  /// 每次提醒间隔的天数；null 表示只在到期当天提醒一次。
  int? get intervalDays => switch (this) {
        ReminderRepeat.once => null,
        ReminderRepeat.daily => 1,
        ReminderRepeat.every2Days => 2,
        ReminderRepeat.every3Days => 3,
        ReminderRepeat.weekly => 7,
      };
}

/// 一条「券 / 事项」到期提醒记录。
class Reminder {
  const Reminder({
    required this.id,
    required this.title,
    required this.note,
    required this.category,
    required this.emoji,
    required this.colorIndex,
    required this.expireAt,
    required this.repeatMode,
    required this.remindHour,
    required this.remindMinute,
    required this.createdAt,
    this.lastNotifiedAt,
    this.done = false,
  });

  final String id;
  final String title;
  final String note;
  final ReminderCategory category;
  final String emoji;
  final int colorIndex;
  final DateTime expireAt;
  final ReminderRepeat repeatMode;
  final int remindHour;
  final int remindMinute;
  final DateTime? lastNotifiedAt;
  final bool done;
  final DateTime createdAt;

  Map<String, dynamic> toJson() => <String, dynamic>{
        'id': id,
        'title': title,
        'note': note,
        'category': category.name,
        'emoji': emoji,
        'colorIndex': colorIndex,
        'expireAt': expireAt.millisecondsSinceEpoch,
        'repeatMode': repeatMode.name,
        'remindHour': remindHour,
        'remindMinute': remindMinute,
        'lastNotifiedAt': lastNotifiedAt?.millisecondsSinceEpoch,
        'done': done,
        'createdAt': createdAt.millisecondsSinceEpoch,
      };

  factory Reminder.fromJson(Map<String, dynamic> json) => Reminder(
        id: json['id'] as String? ?? '',
        title: json['title'] as String? ?? '',
        note: json['note'] as String? ?? '',
        category: ReminderCategory.values.firstWhere(
          (e) => e.name == json['category'],
          orElse: () => ReminderCategory.other,
        ),
        emoji: json['emoji'] as String? ?? '📝',
        colorIndex: (json['colorIndex'] as num?)?.toInt() ?? 0,
        expireAt: DateTime.fromMillisecondsSinceEpoch(
          (json['expireAt'] as num?)?.toInt() ?? 0,
        ),
        repeatMode: ReminderRepeat.values.firstWhere(
          (e) => e.name == json['repeatMode'],
          orElse: () => ReminderRepeat.daily,
        ),
        remindHour: (json['remindHour'] as num?)?.toInt() ?? 9,
        remindMinute: (json['remindMinute'] as num?)?.toInt() ?? 0,
        lastNotifiedAt: json['lastNotifiedAt'] == null
            ? null
            : DateTime.fromMillisecondsSinceEpoch(
                (json['lastNotifiedAt'] as num).toInt(),
              ),
        done: json['done'] as bool? ?? false,
        createdAt: DateTime.fromMillisecondsSinceEpoch(
          (json['createdAt'] as num?)?.toInt() ??
              DateTime.now().millisecondsSinceEpoch,
        ),
      );

  Reminder copyWith({
    String? id,
    String? title,
    String? note,
    ReminderCategory? category,
    String? emoji,
    int? colorIndex,
    DateTime? expireAt,
    ReminderRepeat? repeatMode,
    int? remindHour,
    int? remindMinute,
    DateTime? lastNotifiedAt,
    bool? clearLastNotified,
    bool? done,
    DateTime? createdAt,
  }) =>
      Reminder(
        id: id ?? this.id,
        title: title ?? this.title,
        note: note ?? this.note,
        category: category ?? this.category,
        emoji: emoji ?? this.emoji,
        colorIndex: colorIndex ?? this.colorIndex,
        expireAt: expireAt ?? this.expireAt,
        repeatMode: repeatMode ?? this.repeatMode,
        remindHour: remindHour ?? this.remindHour,
        remindMinute: remindMinute ?? this.remindMinute,
        lastNotifiedAt:
            clearLastNotified == true ? null : lastNotifiedAt ?? this.lastNotifiedAt,
        done: done ?? this.done,
        createdAt: createdAt ?? this.createdAt,
      );

  int get notificationId => id.hashCode & 0x7fffffff;

  bool get isExpired => DateTime.now().isAfter(expireAt);

  /// 距到期还剩几天（负数表示已过期）。
  int get daysLeft {
    final now = DateTime.now();
    final end = DateTime(expireAt.year, expireAt.month, expireAt.day);
    final today = DateTime(now.year, now.month, now.day);
    return end.difference(today).inDays;
  }

  String get timeLabel =>
      '${remindHour.toString().padLeft(2, '0')}:${remindMinute.toString().padLeft(2, '0')}';

  /// 当前时刻是否应该提醒（供 Web 轮询使用）。
  /// 同一天只提醒一次，过期后不再提醒。
  bool shouldNotifyAt(DateTime now) {
    if (done) return false;
    final today = DateTime(now.year, now.month, now.day);
    final end = DateTime(expireAt.year, expireAt.month, expireAt.day);
    if (today.isAfter(end)) return false;

    final due = DateTime(today.year, today.month, today.day, remindHour, remindMinute);
    if (now.isBefore(due)) return false;

    if (lastNotifiedAt != null) {
      final last = DateTime(
        lastNotifiedAt!.year,
        lastNotifiedAt!.month,
        lastNotifiedAt!.day,
      );
      if (last == today) return false;
    }

    final interval = repeatMode.intervalDays;
    if (interval == null) return today == end;

    final start = DateTime(createdAt.year, createdAt.month, createdAt.day);
    return today.difference(start).inDays % interval == 0;
  }

  /// 从今天到到期日之间所有需要提醒的时间点（供 iOS 批量调度本地通知）。
  List<DateTime> upcomingNotificationTimes({int maxDays = 60}) {
    if (done) return <DateTime>[];

    final result = <DateTime>[];
    final now = DateTime.now();
    var day = DateTime(now.year, now.month, now.day);
    final end = DateTime(expireAt.year, expireAt.month, expireAt.day);
    final start = DateTime(createdAt.year, createdAt.month, createdAt.day);
    final interval = repeatMode.intervalDays;
    var count = 0;

    while (!day.isAfter(end) && count < maxDays) {
      final due = DateTime(day.year, day.month, day.day, remindHour, remindMinute);
      if (due.isAfter(now)) {
        final offset = day.difference(start).inDays;
        final matches =
            interval == null ? day == end : offset % interval == 0;
        if (matches) result.add(due);
      }
      day = day.add(const Duration(days: 1));
      count++;
    }
    return result;
  }
}
