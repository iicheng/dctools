import 'dart:convert';

import '../models/ledger.dart';
import '../models/reminder.dart';
import 'ledger_store.dart';
import 'reminder_store.dart';

/// 一份可序列化的本地备份内容。
class BackupData {
  const BackupData({required this.reminders, required this.ledgers});

  final List<Reminder> reminders;
  final List<LedgerRecord> ledgers;
}

/// 备份服务：把提醒 + 记账导出为 JSON 文本，或从文本恢复。
///
/// 不引入任何第三方依赖，Web / iOS / Android 通用；
/// 导出后可复制到备忘录、微信收藏或网盘，导入时粘贴回来即可。
class BackupService {
  static const String _format = 'dctools-backup';
  static const String _version = '1';

  static String exportJson({
    required List<Reminder> reminders,
    required List<LedgerRecord> ledgers,
  }) {
    final Map<String, dynamic> data = <String, dynamic>{
      'format': _format,
      'version': _version,
      'exportedAt': DateTime.now().toIso8601String(),
      'reminders': reminders.map((e) => e.toJson()).toList(),
      'ledgers': ledgers.map((e) => e.toJson()).toList(),
    };
    return const JsonEncoder.withIndent('  ').convert(data);
  }

  /// 解析备份文本；格式不对返回 null。
  static BackupData? parseImport(String raw) {
    try {
      final decoded = jsonDecode(raw);
      if (decoded is! Map<String, dynamic>) return null;
      if (decoded['format'] != _format) return null;

      final remindersRaw = decoded['reminders'];
      final ledgersRaw = decoded['ledgers'];
      if (remindersRaw is! List || ledgersRaw is! List) return null;

      final reminders = remindersRaw
          .whereType<Map<String, dynamic>>()
          .map(Reminder.fromJson)
          .toList();
      final ledgers = ledgersRaw
          .whereType<Map<String, dynamic>>()
          .map(LedgerRecord.fromJson)
          .toList();
      return BackupData(reminders: reminders, ledgers: ledgers);
    } catch (_) {
      return null;
    }
  }

  /// 覆盖式恢复本地数据。调用方负责随后刷新 UI 与重建通知。
  static Future<void> restore(BackupData data) async {
    await ReminderStore.save(data.reminders);
    await LedgerStore.save(data.ledgers);
  }
}
