import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../models/ledger.dart';

/// 记账记录的本地持久化服务。
class LedgerStore {
  static const String _key = 'dctools.ledger.v1';

  static Future<List<LedgerRecord>> load() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_key);
    if (raw == null || raw.isEmpty) return <LedgerRecord>[];
    try {
      final decoded = jsonDecode(raw);
      if (decoded is! List) return <LedgerRecord>[];
      return decoded
          .whereType<Map<String, dynamic>>()
          .map(LedgerRecord.fromJson)
          .toList();
    } catch (_) {
      return <LedgerRecord>[];
    }
  }

  static Future<void> save(List<LedgerRecord> items) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(
      _key,
      jsonEncode(items.map((e) => e.toJson()).toList()),
    );
  }
}
