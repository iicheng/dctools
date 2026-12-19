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
    this.snoozeUntil,
    this.iconImageBase64,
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

  /// 稍后提醒时间点；到点额外提醒一次，不改变到期时间。
  final DateTime? snoozeUntil;

  /// 自定义图标图片（压缩后缩略图的 base64），为空时显示 [emoji]。
  ///
  /// 存 base64 而非文件路径：随记录一起进 shared_preferences 和备份 JSON，
  /// 覆盖安装、换机恢复都不会丢图；编辑页选图时已压到 256px 以内，
  /// 单张通常几十 KB，不会把本地存储撑爆。
  final String? iconImageBase64;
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
    'snoozeUntil': snoozeUntil?.millisecondsSinceEpoch,
    if (iconImageBase64 != null) 'iconImageBase64': iconImageBase64,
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
      snoozeUntil: json['snoozeUntil'] == null
          ? null
          : DateTime.fromMillisecondsSinceEpoch(
              (json['snoozeUntil'] as num).toInt(),
            ),
      iconImageBase64: (json['iconImageBase64'] as String?)?.isNotEmpty == true
          ? json['iconImageBase64'] as String
          : null,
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
    DateTime? snoozeUntil,
    bool? clearSnooze,
    String? iconImageBase64,
    bool? clearIconImage,
    bool? done,
    DateTime? createdAt,
  }) => Reminder(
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
    lastNotifiedAt: clearLastNotified == true
        ? null
        : lastNotifiedAt ?? this.lastNotifiedAt,
    snoozeUntil: clearSnooze == true ? null : snoozeUntil ?? this.snoozeUntil,
    iconImageBase64: clearIconImage == true
        ? null
        : iconImageBase64 ?? this.iconImageBase64,
    done: done ?? this.done,
    createdAt: createdAt ?? this.createdAt,
  );

  /// 稳定哈希得到的通知 ID，范围 0..0x1FFFFFF（25 bit）。
  ///
  /// 不用 String.hashCode：它跨进程不稳定，且旧代码用 `& 0x7fffff00`
  /// 把低 8 位清零后，多条记录极易落到同一个 base，通知互相覆盖。
  /// 这里改用 FNV-1a，并由 [notificationBase] 为每条记录预留 64 个连续 ID。
  int get notificationId => _stableHash(id) % 0x2000000;

  /// 该记录第 0 个通知点的 ID，后续点为 base+1 ... base+63。
  int get notificationBase => notificationId * 64;

  static int _stableHash(String value) {
    var hash = 0x811c9dc5;
    for (final unit in value.codeUnits) {
      hash ^= unit;
      hash = (hash * 0x01000193) & 0xffffffff;
    }
    return hash & 0x7fffffff;
  }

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
  List<DateTime> leadTimes() =>
      leadMinutes.map((m) => expireAt.subtract(Duration(minutes: m))).toList();

  /// 生成 [from] 到 [until] 之间的全部提醒时间点，升序、相邻 30 秒内去重。
  /// Web 轮询和原生调度共用此方法，避免两套逻辑漂移。
  List<DateTime> _timesBetween(DateTime from, DateTime until) {
    if (done) return <DateTime>[];

    final points = <DateTime>[];
    final snooze = snoozeUntil;
    if (snooze != null && !snooze.isBefore(from) && !snooze.isAfter(until)) {
      points.add(snooze);
    }
    for (final t in leadTimes()) {
      if (!t.isBefore(from) && !t.isAfter(until)) points.add(t);
    }

    final interval = repeatMode.intervalDays;
    final startDay = DateTime(createdAt.year, createdAt.month, createdAt.day);
    final endDay = DateTime(expireAt.year, expireAt.month, expireAt.day);
    var day = DateTime(from.year, from.month, from.day);
    var guard = 0;
    while (!day.isAfter(endDay) && guard < 120) {
      final due = DateTime(
        day.year,
        day.month,
        day.day,
        remindHour,
        remindMinute,
      );
      if (!due.isBefore(from) && !due.isAfter(until)) {
        final offset = day.difference(startDay).inDays;
        final matches = interval == null
            ? day == endDay
            : offset >= 0 && offset % interval == 0;
        if (matches) points.add(due);
      }
      day = day.add(const Duration(days: 1));
      guard++;
    }

    points.sort();
    final unique = <DateTime>[];
    for (final t in points) {
      if (unique.isEmpty || t.difference(unique.last).inSeconds > 30) {
        unique.add(t);
      }
    }
    return unique;
  }

  /// 当前时刻是否应该提醒（供 Web 轮询使用）。
  /// 只检查 [now-60s, now] 这个窗口，避免每次轮询重算全部未来时间点。
  bool shouldNotifyAt(DateTime now) {
    if (done) return false;
    final points = _timesBetween(
      now.subtract(const Duration(seconds: 60)),
      now,
    );
    for (final point in points) {
      if (lastNotifiedAt != null &&
          lastNotifiedAt!.difference(point).inSeconds.abs() < 90) {
        return false;
      }
      return true;
    }
    return false;
  }

  /// 从现在到到期日之间最近的 maxPoints 个提醒点（供 iOS 批量调度）。
  /// 取「最早」的 maxPoints 而非最晚，避免长期提醒丢掉近期时间点。
  List<DateTime> upcomingNotificationTimes({int maxPoints = 64}) {
    if (done) return <DateTime>[];
    final now = DateTime.now();
    final endDay = DateTime(expireAt.year, expireAt.month, expireAt.day);
    var until = endDay.add(const Duration(days: 1));
    final snooze = snoozeUntil;
    if (snooze != null && snooze.isAfter(until)) until = snooze;
    final points = _timesBetween(now, until);
    return points.length > maxPoints ? points.sublist(0, maxPoints) : points;
  }
}
