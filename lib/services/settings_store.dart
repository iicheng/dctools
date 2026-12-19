import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../models/ledger.dart';

/// 应用设置：月预算 + 自定义记账分类，本地持久化。
class AppSettings {
  const AppSettings({
    this.monthlyBudgetCents,
    this.customCategories = const <LedgerCategory>[],
  });

  final int? monthlyBudgetCents;
  final List<LedgerCategory> customCategories;

  AppSettings copyWith({
    int? monthlyBudgetCents,
    bool clearBudget = false,
    List<LedgerCategory>? customCategories,
  }) => AppSettings(
    monthlyBudgetCents: clearBudget
        ? null
        : monthlyBudgetCents ?? this.monthlyBudgetCents,
    customCategories: customCategories ?? this.customCategories,
  );
}

class SettingsStore {
  static const String _budgetKey = 'dctools.monthlyBudgetCents';
  static const String _categoriesKey = 'dctools.customCategories.v1';

  static Future<AppSettings> load() async {
    final prefs = await SharedPreferences.getInstance();
    var categories = const <LedgerCategory>[];
    final raw = prefs.getString(_categoriesKey);
    if (raw != null && raw.isNotEmpty) {
      try {
        final decoded = jsonDecode(raw);
        if (decoded is List) {
          categories = decoded
              .whereType<Map<String, dynamic>>()
              .map(LedgerCategory.fromJson)
              .where((c) => c.key.isNotEmpty)
              .toList();
        }
      } catch (_) {
        // 分类损坏不影响账目本身，退回预置分类。
        categories = const <LedgerCategory>[];
      }
    }
    return AppSettings(
      monthlyBudgetCents: prefs.getInt(_budgetKey),
      customCategories: categories,
    );
  }

  static Future<void> save(AppSettings settings) async {
    final prefs = await SharedPreferences.getInstance();
    final budget = settings.monthlyBudgetCents;
    if (budget == null) {
      await prefs.remove(_budgetKey);
    } else {
      await prefs.setInt(_budgetKey, budget);
    }
    await prefs.setString(
      _categoriesKey,
      jsonEncode(settings.customCategories.map((e) => e.toJson()).toList()),
    );
  }
}
