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

/// 可选的「到期前提醒」提前量（分钟），支持多选。
class LeadTime {
  const LeadTime(this.minutes, this.label);

  final int minutes;
  final String label;

  static const List<LeadTime> options = <LeadTime>[
    LeadTime(0, '到期时'),
    LeadTime(30, '前 30 分钟'),
    LeadTime(60, '前 1 小时'),
    LeadTime(180, '前 3 小时'),
    LeadTime(360, '前 6 小时'),
    LeadTime(1440, '前 1 天'),
  ];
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
    this.leadMinutes = const <int>[0],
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
  final List<int> leadMinutes;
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
        'leadMinutes': leadMinutes,
        'lastNotifiedAt': lastNotifiedAt?.millisecondsSinceEpoch,
        'done': done,
        'createdAt': createdAt.millisecondsSinceEpoch,
      };

  factory Reminder.fromJson(Map<String, dynamic> json) {
    final rawLeads = json['leadMinutes'];
    final leads = rawLeads is List
        ? rawLeads.map((e) => (e as num).toInt()).toList()
        : <int>[0];
    return Reminder(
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
      leadMinutes: leads.isEmpty ? <int>[0] : leads,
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
  }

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
    List<int>? leadMinutes,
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
        leadMinutes: leadMinutes ?? this.leadMinutes,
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

  String get leadLabel {
    if (leadMinutes.isEmpty) return '';
    final parts = <String>[];
    for (final m in leadMinutes) {
      var label = '前 $m 分钟';
      for (final option in LeadTime.options) {
        if (option.minutes == m) {
          label = option.label;
          break;
        }
      }
      parts.add(label);
    }
    return parts.join('、');
  }

  /// 到期前提醒的时间点：expireAt 减去各提前量。
  List<DateTime> leadTimes() => leadMinutes
      .map((m) => expireAt.subtract(Duration(minutes: m)))
      .toList();

  /// 当前时刻是否应该提醒（供 Web 轮询使用）。
  /// 命中「到期前提醒点」或当天重复提醒点；同一时刻只提醒一次。
  bool shouldNotifyAt(DateTime now) {
    if (done) return false;

    final candidates = <DateTime>[...leadTimes()];
    final interval = repeatMode.intervalDays;
    if (interval == null) {
      candidates.add(expireAt);
    } else {
      final start = DateTime(createdAt.year, createdAt.month, createdAt.day);
      final end = DateTime(expireAt.year, expireAt.month, expireAt.day);
      for (var d = DateTime(now.year, now.month, now.day);
          !d.isAfter(end);
          d = d.add(const Duration(days: 1))) {
        if (d.difference(start).inDays % interval == 0) {
          candidates.add(
              DateTime(d.year, d.month, d.day, remindHour, remindMinute));
        }
      }
    }

    for (final point in candidates) {
      final diff = now.difference(point).inSeconds;
      if (diff >= 0 && diff <= 60) {
        if (lastNotifiedAt != null &&
            lastNotifiedAt!.difference(point).inSeconds.abs() < 90) {
          return false;
        }
        return true;
      }
    }
    return false;
  }

  /// 从今天到到期日之间所有需要提醒的时间点（供 iOS 批量调度本地通知）。
  /// 包含到期前的多选提醒 + 重复频率提醒，最多 maxPoints 条。
  List<DateTime> upcomingNotificationTimes({int maxPoints = 64}) {
    if (done) return <DateTime>[];

    final result = <DateTime>[];
    final now = DateTime.now();

    // 1. 到期前多选提醒
    for (final t in leadTimes()) {
      if (t.isAfter(now)) result.add(t);
    }

    // 2. 重复频率提醒
    var day = DateTime(now.year, now.month, now.day);
    final end = DateTime(expireAt.year, expireAt.month, expireAt.day);
    final start = DateTime(createdAt.year, createdAt.month, createdAt.day);
    final interval = repeatMode.intervalDays;
    var guard = 0;
    while (!day.isAfter(end) && guard < 120) {
      final due = DateTime(day.year, day.month, day.day, remindHour, remindMinute);
      if (due.isAfter(now)) {
        final offset = day.difference(start).inDays;
        final matches = interval == null ? day == end : offset % interval == 0;
        if (matches) result.add(due);
      }
      day = day.add(const Duration(days: 1));
      guard++;
    }

    result.sort();
    final unique = <DateTime>[];
    for (final t in result) {
      if (unique.isEmpty || t.difference(unique.last).inSeconds > 30) {
        unique.add(t);
      }
    }
    return unique.length > maxPoints
        ? unique.sublist(unique.length - maxPoints)
        : unique;
  }
}
