import 'package:flutter/material.dart';

import '../theme.dart';
import 'package:flutter/services.dart';

import '../config.dart';
import '../models/ledger.dart';
import '../models/reminder.dart';
import '../services/backup_service.dart';
import '../services/settings_store.dart';
import '../widgets/glass.dart';

/// 我的页：记录概况 + 入口（数据统计 / 备份恢复 / 清除已完成）+ 开发者与版本。
class ProfileScreen extends StatelessWidget {
  const ProfileScreen({
    super.key,
    required this.reminders,
    required this.records,
    required this.onOpenStats,
    required this.onClearFinished,
    required this.onRestored,
    this.settings = const AppSettings(),
  });

  final List<Reminder> reminders;
  final List<LedgerRecord> records;
  final VoidCallback onOpenStats;
  final VoidCallback onClearFinished;

  /// 导入成功后由主页重新载入数据并重建通知。
  final Future<void> Function() onRestored;
  final AppSettings settings;

  @override
  Widget build(BuildContext context) {
    final total = reminders.length;
    final done = reminders.where((r) => r.done).length;
    final pending = total - done;
    final expired = reminders.where((r) => !r.done && r.isExpired).length;
    final expenseTotal = records
        .where((r) => r.type == LedgerType.expense)
        .fold(0, (sum, r) => sum + r.amountCents);
    final incomeTotal = records
        .where((r) => r.type == LedgerType.income)
        .fold(0, (sum, r) => sum + r.amountCents);

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 4, 16, 110),
      children: [
        GlassCard(
          padding: const EdgeInsets.all(18),
          child: Row(
            children: [
              Container(
                width: 62,
                height: 62,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: const LinearGradient(
                    colors: <Color>[Color(0xFF9ED8F0), Color(0xFFFFD89B)],
                  ),
                  boxShadow: <BoxShadow>[
                    BoxShadow(
                      color: Colors.blue.withValues(alpha: 0.2),
                      blurRadius: 16,
                      offset: const Offset(0, 6),
                    ),
                  ],
                ),
                child: const Center(
                  child: Text('🪙', style: TextStyle(fontSize: 32)),
                ),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      AppConfig.name,
                      style: TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.w800,
                        color: context.ink,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      '管好券与事项，也管好每一笔账',
                      style: TextStyle(
                        fontSize: 12,
                        color: Colors.grey.shade600,
                      ),
                    ),
                    const SizedBox(height: 8),
                    GlassTag(
                      text: AppConfig.versionLabel,
                      icon: Icons.info_outline,
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),
        GlassCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Padding(
                padding: EdgeInsets.only(bottom: 14),
                child: Row(
                  children: [
                    Icon(
                      Icons.insights_rounded,
                      size: 20,
                      color: Color(0xFF4C8AA8),
                    ),
                    SizedBox(width: 8),
                    Text(
                      '我的记录',
                      style: TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w700,
                        color: context.ink,
                      ),
                    ),
                  ],
                ),
              ),
              Row(
                children: [
                  _countCell('提醒总数', '$total', const Color(0xFF3D6E85)),
                  _countCell('待办', '$pending', Colors.orange),
                  _countCell('已完成', '$done', Colors.green),
                  _countCell('已过期', '$expired', Colors.red),
                ],
              ),
              const SizedBox(height: 14),
              Row(
                children: [
                  _countCell('记账笔数', '${records.length}', Colors.teal),
                  _countCell(
                    '累计支出',
                    formatCents(expenseTotal),
                    Colors.red.shade400,
                  ),
                  _countCell(
                    '累计收入',
                    formatCents(incomeTotal),
                    Colors.green.shade600,
                  ),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),
        GlassCard(
          padding: const EdgeInsets.symmetric(vertical: 6, horizontal: 8),
          child: Column(
            children: [
              ListTile(
                leading: Container(
                  width: 36,
                  height: 36,
                  decoration: BoxDecoration(
                    color: const Color(0xFFE3F2FA),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: const Icon(
                    Icons.bar_chart_rounded,
                    color: Color(0xFF3D8CA6),
                    size: 20,
                  ),
                ),
                title: const Text('数据统计'),
                subtitle: const Text('提醒与收支的可视化统计'),
                trailing: const Icon(Icons.chevron_right_rounded),
                onTap: onOpenStats,
              ),
              const Divider(height: 1, indent: 16, endIndent: 16),
              ListTile(
                leading: Container(
                  width: 36,
                  height: 36,
                  decoration: BoxDecoration(
                    color: const Color(0xFFE8F5EC),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: const Icon(
                    Icons.backup_outlined,
                    color: Color(0xFF3D8A6A),
                    size: 20,
                  ),
                ),
                title: const Text('备份与恢复'),
                subtitle: const Text('导出文件或文本备份，换机可恢复'),
                trailing: const Icon(Icons.chevron_right_rounded),
                onTap: () => _showBackupSheet(context),
              ),
              const Divider(height: 1, indent: 16, endIndent: 16),
              ListTile(
                leading: Container(
                  width: 36,
                  height: 36,
                  decoration: BoxDecoration(
                    color: const Color(0xFFFFEBEA),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: const Icon(
                    Icons.delete_sweep_outlined,
                    color: Colors.red,
                    size: 20,
                  ),
                ),
                title: const Text('清除已完成'),
                subtitle: Text('当前有 $done 条已完成记录'),
                trailing: const Icon(Icons.chevron_right_rounded),
                onTap: onClearFinished,
              ),
            ],
          ),
        ),
        const SizedBox(height: 28),
        Column(
          children: [
            const Icon(
              Icons.favorite_border_rounded,
              size: 22,
              color: Color(0xFFE08AA0),
            ),
            const SizedBox(height: 8),
            Text(
              '开发者：${AppConfig.developer}',
              style: TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w600,
                color: context.ink,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              AppConfig.versionLabel,
              style: TextStyle(fontSize: 12, color: Colors.grey.shade600),
            ),
          ],
        ),
      ],
    );
  }

  void _showBackupSheet(BuildContext context) {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) => Padding(
        padding: EdgeInsets.fromLTRB(
          20,
          20,
          20,
          MediaQuery.of(ctx).viewInsets.bottom + 24,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const Text(
              '备份与恢复',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 6),
            const Text(
              '数据只存在本机，导出一份文本可防换机丢失。',
              style: TextStyle(fontSize: 12, color: Colors.grey),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 6),
            FutureBuilder<DateTime?>(
              future: BackupService.lastBackupAt(),
              builder: (context, snapshot) {
                final at = snapshot.data;
                return Text(
                  at == null
                      ? '还没有导出过备份'
                      : '上次备份：${at.year}-${at.month.toString().padLeft(2, '0')}-${at.day.toString().padLeft(2, '0')} '
                            '${at.hour.toString().padLeft(2, '0')}:${at.minute.toString().padLeft(2, '0')}',
                  style: const TextStyle(fontSize: 12, color: Colors.grey),
                  textAlign: TextAlign.center,
                );
              },
            ),
            const SizedBox(height: 18),
            FilledButton.icon(
              icon: const Icon(Icons.ios_share_outlined),
              label: const Text('导出备份文件并分享'),
              onPressed: () async {
                await BackupService.exportAsFile(
                  reminders: reminders,
                  ledgers: records,
                  customCategories: settings.customCategories,
                  monthlyBudgetCents: settings.monthlyBudgetCents,
                );
                if (ctx.mounted) Navigator.of(ctx).pop();
              },
            ),
            const SizedBox(height: 10),
            OutlinedButton.icon(
              icon: const Icon(Icons.file_open_outlined),
              label: const Text('从备份文件恢复'),
              onPressed: () async {
                final data = await BackupService.pickAndParseFile();
                if (data == null) {
                  if (context.mounted) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(content: Text('未选择文件或备份格式不正确')),
                    );
                  }
                  return;
                }
                if (ctx.mounted) Navigator.of(ctx).pop();
                if (context.mounted) {
                  await _confirmAndRestore(context, data);
                }
              },
            ),
            const SizedBox(height: 10),
            OutlinedButton.icon(
              icon: const Icon(Icons.copy_all_outlined),
              label: const Text('导出并复制备份文本'),
              onPressed: () async {
                final text = BackupService.exportJson(
                  reminders: reminders,
                  ledgers: records,
                  customCategories: settings.customCategories,
                  monthlyBudgetCents: settings.monthlyBudgetCents,
                );
                await Clipboard.setData(ClipboardData(text: text));
                await BackupService.markExported();
                if (ctx.mounted) {
                  Navigator.of(ctx).pop();
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('备份已复制，可粘贴到备忘录保存')),
                  );
                }
              },
            ),
            const SizedBox(height: 10),
            OutlinedButton.icon(
              icon: const Icon(Icons.restore_outlined),
              label: const Text('从文本恢复'),
              onPressed: () {
                Navigator.of(ctx).pop();
                _showImportDialog(context);
              },
            ),
          ],
        ),
      ),
    );
  }

  void _showImportDialog(BuildContext context) {
    final controller = TextEditingController();
    showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('粘贴备份文本'),
        content: SizedBox(
          width: double.maxFinite,
          child: TextField(
            controller: controller,
            maxLines: 8,
            decoration: const InputDecoration(
              hintText: '把之前导出的备份文本粘贴到这里',
              border: OutlineInputBorder(),
            ),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: const Text('取消'),
          ),
          FilledButton(
            onPressed: () async {
              final data = BackupService.parseImport(controller.text.trim());
              if (data == null) {
                if (ctx.mounted) {
                  ScaffoldMessenger.of(
                    context,
                  ).showSnackBar(const SnackBar(content: Text('备份文本格式不正确')));
                }
                return;
              }
              if (ctx.mounted) Navigator.of(ctx).pop();
              if (context.mounted) {
                await _confirmAndRestore(context, data);
              }
            },
            child: const Text('恢复'),
          ),
        ],
      ),
    );
  }

  Future<void> _confirmAndRestore(BuildContext context, BackupData data) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        title: const Text('确认恢复'),
        content: Text(
          '将用备份中的 ${data.reminders.length} 条提醒、'
          '${data.ledgers.length} 笔账目覆盖当前数据，确定继续？',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(c).pop(false),
            child: const Text('取消'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(c).pop(true),
            child: const Text('覆盖恢复'),
          ),
        ],
      ),
    );
    if (confirmed != true) return;
    await BackupService.restore(data);
    await onRestored();
    if (context.mounted) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('恢复成功')));
    }
  }

  Widget _countCell(String label, String value, Color color) => Expanded(
    child: Column(
      children: [
        Text(
          value,
          style: TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.w800,
            color: color,
          ),
        ),
        const SizedBox(height: 3),
        Text(
          label,
          style: TextStyle(fontSize: 11, color: Colors.grey.shade600),
          textAlign: TextAlign.center,
        ),
      ],
    ),
  );
}
