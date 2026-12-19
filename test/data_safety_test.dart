import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:local_toolbox/services/backup_service.dart';
import 'package:local_toolbox/services/reminder_store.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('数据损坏时隔离原始文本且标记 corrupted，不静默清空', () async {
    SharedPreferences.setMockInitialValues(<String, Object>{
      'dctools.reminders.v2': '{损坏的JSON',
    });
    final result = await ReminderStore.loadResult();
    expect(result.corrupted, isTrue);
    expect(result.items, isEmpty);
    expect(await ReminderStore.hasQuarantine(), isTrue);
    final prefs = await SharedPreferences.getInstance();
    expect(prefs.getString('dctools.reminders.v2'), '{损坏的JSON');
    expect(
      prefs.getString('dctools.reminders.v2.quarantine'),
      '{损坏的JSON',
    );
  });

  test('旧版 v1 备份可导入', () {
    final data = BackupService.parseImport(
      '{"format":"dctools-backup","version":"1","reminders":[],"ledgers":[]}',
    );
    expect(data, isNotNull);
    expect(data!.customCategories, isEmpty);
  });
}
