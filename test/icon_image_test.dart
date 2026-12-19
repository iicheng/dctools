import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:local_toolbox/models/reminder.dart';
import 'package:local_toolbox/services/backup_service.dart';

Reminder _r({String? icon}) => Reminder(
  id: 'r1',
  title: '券',
  note: '',
  category: ReminderCategory.coupon,
  emoji: '🎫',
  iconImageBase64: icon,
  colorIndex: 0,
  expireAt: DateTime(2027),
  repeatMode: ReminderRepeat.once,
  remindHour: 9,
  remindMinute: 0,
  createdAt: DateTime(2026),
);

void main() {
  final png = base64Encode(<int>[137, 80, 78, 71, 1, 2, 3]);

  test('图片图标随 JSON 与备份往返不丢失', () {
    final r = _r(icon: png);
    expect(Reminder.fromJson(r.toJson()).iconImageBase64, png);
    final backup = BackupService.exportJson(reminders: [r], ledgers: []);
    final parsed = BackupService.parseImport(backup);
    expect(parsed?.reminders.single.iconImageBase64, png);
  });

  test('旧数据无图片字段时回退 emoji 且不写空字段', () {
    final old = _r().toJson()..remove('iconImageBase64');
    expect(Reminder.fromJson(old).iconImageBase64, isNull);
    expect(_r().toJson().containsKey('iconImageBase64'), isFalse);
  });

  test('copyWith 可移除图片恢复 emoji，复制保留图片', () {
    final r = _r(icon: png);
    expect(r.copyWith(clearIconImage: true).iconImageBase64, isNull);
    expect(r.copyWith(id: 'r2').iconImageBase64, png);
  });
}
