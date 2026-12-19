import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:local_toolbox/models/ledger.dart';
import 'package:local_toolbox/services/backup_service.dart';
import 'package:local_toolbox/services/settings_store.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('预算与自定义分类持久化并进入备份', () async {
    SharedPreferences.setMockInitialValues(<String, Object>{});
    const category = LedgerCategory('custom_pet', '🐱', '宠物', isCustom: true);
    await SettingsStore.save(
      const AppSettings(
        monthlyBudgetCents: 300000,
        customCategories: <LedgerCategory>[category],
      ),
    );
    final loaded = await SettingsStore.load();
    expect(loaded.monthlyBudgetCents, 300000);
    expect(loaded.customCategories.single.label, '宠物');

    final text = BackupService.exportJson(
      reminders: const [],
      ledgers: const [],
      customCategories: loaded.customCategories,
      monthlyBudgetCents: loaded.monthlyBudgetCents,
    );
    final parsed = BackupService.parseImport(text);
    expect(parsed!.monthlyBudgetCents, 300000);
    expect(parsed.customCategories.single.key, 'custom_pet');
  });
}
