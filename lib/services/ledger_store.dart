import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../models/ledger.dart';
import 'store_result.dart';

/// 记账记录的本地持久化服务。
///
/// 数据损坏保护：解析失败时把原始文本原样存入隔离 key 并标记 corrupted，
/// 绝不静默返回空列表后被下一次保存覆盖掉原始数据。
class LedgerStore {
  static const String _key = 'dctools.ledger.v1';
  static const String _quarantineKey = 'dctools.ledger.v1.quarantine';

  static Future<StoreLoadResult<LedgerRecord>> loadResult() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_key);
    if (raw == null || raw.isEmpty) {
      return StoreLoadResult<LedgerRecord>(items: <LedgerRecord>[]);
    }
    try {
      final decoded = jsonDecode(raw);
      if (decoded is! List) throw const FormatException('not a list');
      final items = decoded
          .whereType<Map<String, dynamic>>()
          .map(LedgerRecord.fromJson)
          .toList();
      // 有元素不是对象说明数据不完整，按损坏处理，避免悄悄丢记录。
      if (items.length != decoded.length) {
        throw const FormatException('bad element');
      }
      return StoreLoadResult<LedgerRecord>(items: items);
    } catch (_) {
      // 隔离原始文本（只存第一次的，避免反复覆盖证据），主 key 不动。
      if (!prefs.containsKey(_quarantineKey)) {
        await prefs.setString(_quarantineKey, raw);
      }
      return StoreLoadResult<LedgerRecord>(
        items: <LedgerRecord>[],
        corrupted: true,
      );
    }
  }

  static Future<List<LedgerRecord>> load() async => (await loadResult()).items;

  /// 是否存在被隔离的损坏数据（供「我的」页提示导出排查）。
  static Future<bool> hasQuarantine() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.containsKey(_quarantineKey);
  }

  static Future<void> save(List<LedgerRecord> items) async {
    final prefs = await SharedPreferences.getInstance();
    // 覆盖前若现有数据已损坏，先确保原始文本进了隔离区再写新数据。
    final raw = prefs.getString(_key);
    if (raw != null && raw.isNotEmpty && !prefs.containsKey(_quarantineKey)) {
      try {
        if (jsonDecode(raw) is! List) throw const FormatException('bad');
      } catch (_) {
        await prefs.setString(_quarantineKey, raw);
      }
    }
    await prefs.setString(
      _key,
      jsonEncode(items.map((e) => e.toJson()).toList()),
    );
  }
}
