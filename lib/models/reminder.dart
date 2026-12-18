/// 一条提醒记录。数据只保存在本机，不联网。
class Reminder {
  const Reminder({
    required this.id,
    required this.title,
    required this.note,
    required this.dueAt,
    this.done = false,
    this.notified = false,
  });

  final String id;
  final String title;
  final String note;
  final DateTime dueAt;
  final bool done;
  final bool notified;

  Map<String, dynamic> toJson() => <String, dynamic>{
        'id': id,
        'title': title,
        'note': note,
        'dueAt': dueAt.millisecondsSinceEpoch,
        'done': done,
        'notified': notified,
      };

  factory Reminder.fromJson(Map<String, dynamic> json) => Reminder(
        id: json['id'] as String? ?? '',
        title: json['title'] as String? ?? '',
        note: json['note'] as String? ?? '',
        dueAt: DateTime.fromMillisecondsSinceEpoch(
          (json['dueAt'] as num?)?.toInt() ?? 0,
        ),
        done: json['done'] as bool? ?? false,
        notified: json['notified'] as bool? ?? false,
      );

  Reminder copyWith({
    String? id,
    String? title,
    String? note,
    DateTime? dueAt,
    bool? done,
    bool? notified,
  }) =>
      Reminder(
        id: id ?? this.id,
        title: title ?? this.title,
        note: note ?? this.note,
        dueAt: dueAt ?? this.dueAt,
        done: done ?? this.done,
        notified: notified ?? this.notified,
      );

  /// 用作本地通知的稳定 ID（int 范围内正整数）。
  int get notificationId => id.hashCode & 0x7fffffff;

  bool isOverdue(DateTime now) => !done && dueAt.isBefore(now);
}
