import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../models/reminder.dart';

/// 提醒记录的本地持久化服务。
class ReminderStore {
  static const String _key = 'dctools.reminders.v1';

  static Future<List<Reminder>> load() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_key);
    if (raw == null || raw.isEmpty) return <Reminder>[];
    try {
      final decoded = jsonDecode(raw);
      if (decoded is! List) return <Reminder>[];
      return decoded
          .whereType<Map<String, dynamic>>()
          .map(Reminder.fromJson)
          .toList();
    } catch (_) {
      return <Reminder>[];
    }
  }

  static Future<void> save(List<Reminder> items) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(
      _key,
      jsonEncode(items.map((e) => e.toJson()).toList()),
    );
  }
}
