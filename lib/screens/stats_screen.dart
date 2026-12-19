import 'package:flutter/material.dart';

import '../theme.dart';

import '../models/ledger.dart';
import '../models/reminder.dart';
import '../widgets/glass.dart';

/// 数据统计页：提醒统计 + 记账分类占比。
class StatsScreen extends StatelessWidget {
  const StatsScreen({
    super.key,
    required this.reminders,
    required this.records,
    this.customCategories = const <LedgerCategory>[],
  });

  final List<Reminder> reminders;
  final List<LedgerRecord> records;
  final List<LedgerCategory> customCategories;

  @override
  Widget build(BuildContext context) {
    final pending = reminders.where((r) => !r.done).length;
    final done = reminders.where((r) => r.done).length;
    final expired = reminders.where((r) => !r.done && r.isExpired).length;
    final soon = reminders
        .where((r) => !r.done && !r.isExpired && r.daysLeft <= 7)
        .length;
    final coupons = reminders
        .where((r) => r.category == ReminderCategory.coupon)
        .length;
    final tasks = reminders
        .where((r) => r.category == ReminderCategory.task)
        .length;

    final now = DateTime.now();
    final monthRecords = records
        .where(
          (r) => r.createdAt.year == now.year && r.createdAt.month == now.month,
        )
        .toList();
    final monthExpense = monthRecords
        .where((r) => r.type == LedgerType.expense)
        .fold(0, (sum, r) => sum + r.amountCents);
    final monthIncome = monthRecords
        .where((r) => r.type == LedgerType.income)
        .fold(0, (sum, r) => sum + r.amountCents);

    return Scaffold(
      extendBodyBehindAppBar: true,
      appBar: AppBar(
        centerTitle: true,
        backgroundColor: Colors.transparent,
        elevation: 0,
        title: const Text(
          '数据统计',
          style: TextStyle(fontWeight: FontWeight.w600),
        ),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new_rounded),
          onPressed: () => Navigator.of(context).pop(),
        ),
      ),
      body: GlassBackground(
        child: SafeArea(
          child: ListView(
            padding: const EdgeInsets.fromLTRB(16, 76, 16, 32),
            children: [
              GlassCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Icon(
                          Icons.assignment_turned_in_rounded,
                          size: 20,
                          color: Color(0xFF4C8AA8),
                        ),
                        SizedBox(width: 8),
                        Text(
                          '提醒概况',
                          style: TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.w700,
                            color: context.ink,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),
                    Row(
                      children: [
                        _statCell('总记录', '${reminders.length}', Colors.blue),
                        _statCell('待办', '$pending', Colors.orange),
                        _statCell('已完成', '$done', Colors.green),
                        _statCell('已过期', '$expired', Colors.red),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Row(
                      children: [
                        _statCell('7天内到期', '$soon', const Color(0xFF8E6BAE)),
                        _statCell('优惠券', '$coupons', Colors.teal),
                        _statCell('事项', '$tasks', Colors.indigo),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),
              GlassCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Icon(
                          Icons.pie_chart_outline_rounded,
                          size: 20,
                          color: Color(0xFF4C8AA8),
                        ),
                        SizedBox(width: 8),
                        Text(
                          '本月收支',
                          style: TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.w700,
                            color: context.ink,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),
                    Row(
                      children: [
                        Expanded(
                          child: _moneyCell(
                            '收入',
                            monthIncome,
                            Colors.green.shade600,
                          ),
                        ),
                        Expanded(
                          child: _moneyCell(
                            '支出',
                            monthExpense,
                            Colors.red.shade400,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),
                    if (_expenseBreakdown.isEmpty)
                      Text(
                        '本月还没有支出记录',
                        style: TextStyle(
                          color: Colors.grey.shade500,
                          fontSize: 13,
                        ),
                      )
                    else
                      ..._expenseBreakdown.entries.map((entry) {
                        final ratio = monthExpense == 0
                            ? 0.0
                            : entry.value / monthExpense;
                        return Padding(
                          padding: const EdgeInsets.only(bottom: 10),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                mainAxisAlignment:
                                    MainAxisAlignment.spaceBetween,
                                children: [
                                  Text(
                                    '${LedgerCategory.emojiOf(entry.key, customCategories)} ${LedgerCategory.labelOf(entry.key, customCategories)}',
                                    style: const TextStyle(fontSize: 13),
                                  ),
                                  Text(
                                    '${formatCents(entry.value)}  ${(ratio * 100).toStringAsFixed(0)}%',
                                    style: TextStyle(
                                      fontSize: 12,
                                      color: Colors.grey.shade600,
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 5),
                              ClipRRect(
                                borderRadius: BorderRadius.circular(6),
                                child: LinearProgressIndicator(
                                  value: ratio,
                                  minHeight: 8,
                                  backgroundColor: Colors.grey.shade200
                                      .withValues(alpha: 0.6),
                                  color: const Color(0xFF6CB6D8),
                                ),
                              ),
                            ],
                          ),
                        );
                      }),
                  ],
                ),
              ),
              const SizedBox(height: 16),
              GlassCard(
                padding: const EdgeInsets.all(16),
                child: Text(
                  '数据全部保存在本机，不会上传云端。统计会随记录实时更新。',
                  style: TextStyle(fontSize: 12, color: Colors.grey.shade600),
                  textAlign: TextAlign.center,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Map<String, int> get _expenseBreakdown {
    final result = <String, int>{};
    final now = DateTime.now();
    for (final record in records) {
      if (record.type != LedgerType.expense) continue;
      if (record.createdAt.year != now.year ||
          record.createdAt.month != now.month) {
        continue;
      }
      result[record.categoryKey] =
          (result[record.categoryKey] ?? 0) + record.amountCents;
    }
    final sorted = result.entries.toList()
      ..sort((a, b) => b.value.compareTo(a.value));
    return Map<String, int>.fromEntries(sorted);
  }

  Widget _statCell(String label, String value, Color color) => Expanded(
    child: Column(
      children: [
        Text(
          value,
          style: TextStyle(
            fontSize: 22,
            fontWeight: FontWeight.w800,
            color: color,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          label,
          style: TextStyle(fontSize: 11, color: Colors.grey.shade600),
        ),
      ],
    ),
  );

  Widget _moneyCell(String label, int cents, Color color) => Container(
    padding: const EdgeInsets.symmetric(vertical: 12),
    decoration: BoxDecoration(
      color: Colors.white.withValues(alpha: 0.5),
      borderRadius: BorderRadius.circular(14),
    ),
    child: Column(
      children: [
        Text(
          label,
          style: TextStyle(fontSize: 12, color: Colors.grey.shade600),
        ),
        const SizedBox(height: 6),
        Text(
          formatCents(cents),
          style: TextStyle(
            fontSize: 17,
            fontWeight: FontWeight.w700,
            color: color,
          ),
        ),
      ],
    ),
  );
}
