import 'dart:convert';
import 'dart:typed_data';

import 'package:file_picker/file_picker.dart';
import 'package:share_plus/share_plus.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../models/ledger.dart';
import '../models/reminder.dart';
import 'ledger_store.dart';
import 'reminder_store.dart';
import 'settings_store.dart';

/// 一份可序列化的本地备份内容。
class BackupData {
  const BackupData({
    required this.reminders,
    required this.ledgers,
    this.customCategories = const <LedgerCategory>[],
    this.monthlyBudgetCents,
  });

  final List<Reminder> reminders;
  final List<LedgerRecord> ledgers;
  final List<LedgerCategory> customCategories;
  final int? monthlyBudgetCents;
}

/// 备份服务：提醒 + 记账导出为 JSON，可复制文本，也可分享为文件。
class BackupService {
  static const String _format = 'dctools-backup';
  static const String _version = '2';
  static const String _lastBackupKey = 'dctools.lastBackupAt';

  static String exportJson({
    required List<Reminder> reminders,
    required List<LedgerRecord> ledgers,
    List<LedgerCategory> customCategories = const <LedgerCategory>[],
    int? monthlyBudgetCents,
  }) {
    final Map<String, dynamic> data = <String, dynamic>{
      'format': _format,
      'version': _version,
      'exportedAt': DateTime.now().toIso8601String(),
      'reminders': reminders.map((e) => e.toJson()).toList(),
      'ledgers': ledgers.map((e) => e.toJson()).toList(),
      'customCategories': customCategories.map((e) => e.toJson()).toList(),
      'monthlyBudgetCents': monthlyBudgetCents,
    };
    return const JsonEncoder.withIndent('  ').convert(data);
  }

  /// 解析备份文本；兼容旧版 v1（无自定义分类/预算、金额为元）。
  static BackupData? parseImport(String raw) {
    try {
      final decoded = jsonDecode(raw);
      if (decoded is! Map<String, dynamic>) return null;
      if (decoded['format'] != _format) return null;

      final remindersRaw = decoded['reminders'];
      final ledgersRaw = decoded['ledgers'];
      if (remindersRaw is! List || ledgersRaw is! List) return null;

      final categoriesRaw = decoded['customCategories'];
      return BackupData(
        reminders: remindersRaw
            .whereType<Map<String, dynamic>>()
            .map(Reminder.fromJson)
            .toList(),
        ledgers: ledgersRaw
            .whereType<Map<String, dynamic>>()
            .map(LedgerRecord.fromJson)
            .toList(),
        customCategories: categoriesRaw is List
            ? categoriesRaw
                  .whereType<Map<String, dynamic>>()
                  .map(LedgerCategory.fromJson)
                  .toList()
            : const <LedgerCategory>[],
        monthlyBudgetCents: (decoded['monthlyBudgetCents'] as num?)?.toInt(),
      );
    } catch (_) {
      return null;
    }
  }

  /// 导出为 .json 文件并调起系统分享（微信、网盘、「文件」App 等）。
  static Future<void> exportAsFile({
    required List<Reminder> reminders,
    required List<LedgerRecord> ledgers,
    List<LedgerCategory> customCategories = const <LedgerCategory>[],
    int? monthlyBudgetCents,
  }) async {
    final text = exportJson(
      reminders: reminders,
      ledgers: ledgers,
      customCategories: customCategories,
      monthlyBudgetCents: monthlyBudgetCents,
    );
    final now = DateTime.now();
    final stamp =
        '${now.year}${now.month.toString().padLeft(2, '0')}${now.day.toString().padLeft(2, '0')}';
    await SharePlus.instance.share(
      ShareParams(
        files: <XFile>[
          XFile.fromData(
            Uint8List.fromList(utf8.encode(text)),
            name: 'xiaojinku-backup-$stamp.json',
            mimeType: 'application/json',
          ),
        ],
        subject: '小金库备份',
      ),
    );
    await markExported();
  }

  /// 从文件导入：用户取消选择返回 null，格式不对返回 null 并由上层提示。
  static Future<BackupData?> pickAndParseFile() async {
    final result = await FilePicker.platform.pickFiles(
      type: FileType.custom,
      allowedExtensions: <String>['json', 'txt'],
      withData: true,
    );
    final bytes = result?.files.single.bytes;
    if (bytes == null) return null;
    return parseImport(utf8.decode(bytes));
  }

  static Future<void> markExported() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt(_lastBackupKey, DateTime.now().millisecondsSinceEpoch);
  }

  static Future<DateTime?> lastBackupAt() async {
    final prefs = await SharedPreferences.getInstance();
    final ms = prefs.getInt(_lastBackupKey);
    return ms == null ? null : DateTime.fromMillisecondsSinceEpoch(ms);
  }

  /// 覆盖式恢复本地数据。调用方负责随后刷新 UI 与重建通知。
  static Future<void> restore(BackupData data) async {
    await ReminderStore.save(data.reminders);
    await LedgerStore.save(data.ledgers);
    // 旧备份没有分类/预算字段时保留现有设置，不清空。
    if (data.customCategories.isNotEmpty || data.monthlyBudgetCents != null) {
      final current = await SettingsStore.load();
      await SettingsStore.save(
        AppSettings(
          monthlyBudgetCents:
              data.monthlyBudgetCents ?? current.monthlyBudgetCents,
          customCategories: data.customCategories.isNotEmpty
              ? data.customCategories
              : current.customCategories,
        ),
      );
    }
  }
}
