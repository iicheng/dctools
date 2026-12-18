import 'package:flutter/material.dart';

import '../config.dart';
import '../models/ledger.dart';
import '../models/reminder.dart';
import '../widgets/glass.dart';

/// 我的页：记录概况 + 入口（数据统计 / 清除已完成）+ 开发者与版本。
class ProfileScreen extends StatelessWidget {
  const ProfileScreen({
    super.key,
    required this.reminders,
    required this.records,
    required this.onOpenStats,
    required this.onClearFinished,
  });

  final List<Reminder> reminders;
  final List<LedgerRecord> records;
  final VoidCallback onOpenStats;
  final VoidCallback onClearFinished;

  @override
  Widget build(BuildContext context) {
    final total = reminders.length;
    final done = reminders.where((r) => r.done).length;
    final pending = total - done;
    final expired = reminders.where((r) => !r.done && r.isExpired).length;
    final expenseTotal = records
        .where((r) => r.type == LedgerType.expense)
        .fold(0.0, (sum, r) => sum + r.amount);
    final incomeTotal = records
        .where((r) => r.type == LedgerType.income)
        .fold(0.0, (sum, r) => sum + r.amount);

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
                      style: const TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.w800,
                        color: Color(0xFF2B5D78),
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      '管好券与事项，也管好每一笔账',
                      style: TextStyle(fontSize: 12, color: Colors.grey.shade600),
                    ),
                    const SizedBox(height: 8),
                    GlassTag(text: AppConfig.versionLabel, icon: Icons.info_outline),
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
              const Padding(
                padding: EdgeInsets.only(bottom: 14),
                child: Row(
                  children: [
                    Icon(Icons.insights_rounded,
                        size: 20, color: Color(0xFF4C8AA8)),
                    SizedBox(width: 8),
                    Text(
                      '我的记录',
                      style: TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w700,
                        color: Color(0xFF2B5D78),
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
                  _countCell('累计支出',
                      '¥${expenseTotal.toStringAsFixed(0)}', Colors.red.shade400),
                  _countCell('累计收入',
                      '¥${incomeTotal.toStringAsFixed(0)}', Colors.green.shade600),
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
                  child: const Icon(Icons.bar_chart_rounded,
                      color: Color(0xFF3D8CA6), size: 20),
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
                    color: const Color(0xFFFFEBEA),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: const Icon(Icons.delete_sweep_outlined,
                      color: Colors.red, size: 20),
                ),
                title: const Text('清除已完成'),
                subtitle: Text('当前有 $done 条已完成记录'),
                trailing: const Icon(Icons.chevron_right_rounded),
                onTap: onClearFinished,
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),
        GlassCard(
          padding: const EdgeInsets.all(16),
          child: Column(
            children: [
              const Icon(Icons.favorite_border_rounded,
                  size: 22, color: Color(0xFFE08AA0)),
              const SizedBox(height: 8),
              Text(
                '开发者：${AppConfig.developer}',
                style: const TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                  color: Color(0xFF2B5D78),
                ),
              ),
              const SizedBox(height: 4),
              Text(
                AppConfig.versionLabel,
                style: TextStyle(fontSize: 12, color: Colors.grey.shade600),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _countCell(String label, String value, Color color) => Expanded(
        child: Column(
          children: [
            Text(value,
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w800,
                  color: color,
                )),
            const SizedBox(height: 3),
            Text(label,
                style: TextStyle(fontSize: 11, color: Colors.grey.shade600),
                textAlign: TextAlign.center),
          ],
        ),
      );
}
