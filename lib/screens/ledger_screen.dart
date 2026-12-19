import 'package:flutter/material.dart';

import '../models/ledger.dart';
import '../widgets/glass.dart';
import '../widgets/wheel_picker.dart';

/// 记账页：记一笔 + 按日分组明细。
class LedgerScreen extends StatefulWidget {
  const LedgerScreen({
    super.key,
    required this.records,
    required this.onAdd,
    required this.onDelete,
  });

  final List<LedgerRecord> records;
  final Future<void> Function(LedgerRecord) onAdd;
  final Future<void> Function(LedgerRecord) onDelete;

  @override
  State<LedgerScreen> createState() => _LedgerScreenState();
}

class _LedgerScreenState extends State<LedgerScreen> {
  int get _monthExpenseCents {
    final now = DateTime.now();
    return widget.records
        .where((r) =>
            r.type == LedgerType.expense &&
            r.createdAt.year == now.year &&
            r.createdAt.month == now.month)
        .fold(0, (sum, r) => sum + r.amountCents);
  }

  int get _monthIncomeCents {
    final now = DateTime.now();
    return widget.records
        .where((r) =>
            r.type == LedgerType.income &&
            r.createdAt.year == now.year &&
            r.createdAt.month == now.month)
        .fold(0, (sum, r) => sum + r.amountCents);
  }

  Map<String, List<LedgerRecord>> get _grouped {
    final groups = <String, List<LedgerRecord>>{};
    final sorted = [...widget.records]
      ..sort((a, b) => b.createdAt.compareTo(a.createdAt));
    for (final record in sorted) {
      final key =
          '${record.createdAt.year}-${record.createdAt.month.toString().padLeft(2, '0')}-${record.createdAt.day.toString().padLeft(2, '0')}';
      groups.putIfAbsent(key, () => <LedgerRecord>[]).add(record);
    }
    return groups;
  }

  Future<void> _openEditor() async {
    final result = await Navigator.of(context).push<LedgerRecord>(
      MaterialPageRoute<LedgerRecord>(
        builder: (_) => const LedgerEditor(),
      ),
    );
    if (result != null) await widget.onAdd(result);
  }

  String _money(int cents) => formatCents(cents);

  @override
  Widget build(BuildContext context) {
    final balance = _monthIncomeCents - _monthExpenseCents;
    return Stack(
      children: [
        ListView(
          padding: const EdgeInsets.fromLTRB(16, 4, 16, 110),
          children: [
            GlassCard(
              padding: const EdgeInsets.all(18),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Row(
                    children: [
                      Icon(Icons.account_balance_wallet_rounded,
                          size: 20, color: Color(0xFF4C8AA8)),
                      SizedBox(width: 8),
                      Text(
                        '本月账目',
                        style: TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w700,
                          color: Color(0xFF2B5D78),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  Row(
                    children: [
                      Expanded(
                        child: _summaryCell('支出', _money(_monthExpenseCents),
                            Colors.red.shade400),
                      ),
                      Container(width: 1, height: 40, color: Colors.grey.shade300),
                      Expanded(
                        child: _summaryCell('收入', _money(_monthIncomeCents),
                            Colors.green.shade600),
                      ),
                      Container(width: 1, height: 40, color: Colors.grey.shade300),
                      Expanded(
                        child: _summaryCell(
                          '结余',
                          _money(balance),
                          const Color(0xFF3D6E85),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(height: 18),
            if (widget.records.isEmpty)
              Padding(
                padding: const EdgeInsets.only(top: 80),
                child: Center(
                  child: Column(
                    children: [
                      Icon(Icons.receipt_long_outlined,
                          size: 60, color: Colors.grey.shade400),
                      const SizedBox(height: 12),
                      Text('还没有记账记录',
                          style: TextStyle(color: Colors.grey.shade600)),
                      const SizedBox(height: 4),
                      Text('点右下角 + 记下第一笔',
                          style: TextStyle(
                              fontSize: 12, color: Colors.grey.shade500)),
                    ],
                  ),
                ),
              )
            else
              for (final entry in _grouped.entries) ...[
                Padding(
                  padding: const EdgeInsets.fromLTRB(2, 12, 0, 8),
                  child: Text(
                    _dayHeading(entry.key),
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                      color: Colors.grey.shade600,
                    ),
                  ),
                ),
                for (final record in entry.value)
                  _recordCard(record),
              ],
          ],
        ),
        Positioned(
          right: 18,
          bottom: 18,
          child: FloatingActionButton(
            onPressed: _openEditor,
            backgroundColor: const Color(0xFF6CB6D8),
            child: const Icon(Icons.add, color: Colors.white),
          ),
        ),
      ],
    );
  }

  Widget _summaryCell(String label, String value, Color color) => Column(
        children: [
          Text(label, style: TextStyle(fontSize: 12, color: Colors.grey.shade600)),
          const SizedBox(height: 6),
          Text(
            value,
            style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700, color: color),
          ),
        ],
      );

  String _dayHeading(String key) {
    final parts = key.split('-');
    final now = DateTime.now();
    final date = DateTime(int.parse(parts[0]), int.parse(parts[1]), int.parse(parts[2]));
    final today = DateTime(now.year, now.month, now.day);
    final diff = today.difference(date).inDays;
    if (diff == 0) return '今天';
    if (diff == 1) return '昨天';
    return '${date.month}月${date.day}日';
  }

  Widget _recordCard(LedgerRecord record) {
    final isExpense = record.type == LedgerType.expense;
    final color = isExpense ? Colors.red.shade400 : Colors.green.shade600;
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      child: GlassCard(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        child: Row(
          children: [
            Container(
              width: 42,
              height: 42,
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: 0.7),
                shape: BoxShape.circle,
              ),
              alignment: Alignment.center,
              child: Text(record.emoji, style: const TextStyle(fontSize: 21)),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    record.title,
                    style: const TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: 3),
                  Text(
                    '${record.categoryLabel}${record.note.isEmpty ? '' : ' · ${record.note}'}',
                    style: TextStyle(fontSize: 12, color: Colors.grey.shade600),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ],
              ),
            ),
            Text(
              '${isExpense ? '-' : '+'}${_money(record.amountCents)}',
              style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700, color: color),
            ),
            PopupMenuButton<String>(
              onSelected: (value) {
                if (value == 'delete') widget.onDelete(record);
              },
              itemBuilder: (context) => const [
                PopupMenuItem<String>(
                  value: 'delete',
                  child: ListTile(
                    leading: Icon(Icons.delete_outline, color: Colors.red),
                    title: Text('删除', style: TextStyle(color: Colors.red)),
                    dense: true,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

/// 记一笔编辑页。
class LedgerEditor extends StatefulWidget {
  const LedgerEditor({super.key, this.initialTitle = ''});

  /// 从提醒一键记账时预填的名称。
  final String initialTitle;

  @override
  State<LedgerEditor> createState() => _LedgerEditorState();
}

class _LedgerEditorState extends State<LedgerEditor> {
  late final _titleController =
      TextEditingController(text: widget.initialTitle);
  final _amountController = TextEditingController();
  final _noteController = TextEditingController();
  LedgerType _type = LedgerType.expense;
  String _categoryKey = LedgerCategory.expenses.first.key;
  DateTime _date = DateTime.now();

  @override
  void dispose() {
    _titleController.dispose();
    _amountController.dispose();
    _noteController.dispose();
    super.dispose();
  }

  void _setType(LedgerType type) {
    setState(() {
      _type = type;
      _categoryKey = LedgerCategory.of(type).first.key;
    });
  }

  Future<void> _pickDate() async {
    final picked = await showWheelDate(context: context, initial: _date);
    if (picked == null) return;
    setState(() => _date = picked);
  }

  void _save() {
    final title = _titleController.text.trim();
    final amountCents = parseAmountToCents(_amountController.text);
    if (title.isEmpty || amountCents == null || amountCents <= 0) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('请填写名称和有效金额')),
      );
      return;
    }
    final result = LedgerRecord(
      id: DateTime.now().microsecondsSinceEpoch.toString(),
      title: title,
      amountCents: amountCents,
      type: _type,
      categoryKey: _categoryKey,
      createdAt: _date,
      note: _noteController.text.trim(),
    );
    Navigator.of(context).pop<LedgerRecord>(result);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      extendBodyBehindAppBar: true,
      appBar: AppBar(
        centerTitle: true,
        backgroundColor: Colors.transparent,
        elevation: 0,
        title: const Text('记一笔',
            style: TextStyle(fontWeight: FontWeight.w600)),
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
                    const Padding(
                      padding: EdgeInsets.only(bottom: 10),
                      child: Text('类型',
                          style: TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w700,
                              color: Color(0xFF2B5D78))),
                    ),
                    Row(
                      children: LedgerType.values.map((type) {
                        return Expanded(
                          child: Padding(
                            padding: const EdgeInsets.only(right: 8),
                            child: ChoiceChip(
                              label: Text(type.label),
                              selected: _type == type,
                              onSelected: (_) => _setType(type),
                            ),
                          ),
                        );
                      }).toList(),
                    ),
                    const SizedBox(height: 16),
                    TextField(
                      controller: _amountController,
                      keyboardType: const TextInputType.numberWithOptions(decimal: true),
                      decoration: glassInputDecoration('金额，例如 28.50',
                          icon: Icons.currency_yuan_rounded),
                    ),
                    const SizedBox(height: 10),
                    TextField(
                      controller: _titleController,
                      decoration: glassInputDecoration('名称，例如：午餐',
                          icon: Icons.title_rounded),
                    ),
                    const SizedBox(height: 10),
                    TextField(
                      controller: _noteController,
                      decoration: glassInputDecoration('备注（可选）',
                          icon: Icons.notes_rounded),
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
                      padding: EdgeInsets.only(bottom: 10),
                      child: Text('分类',
                          style: TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w700,
                              color: Color(0xFF2B5D78))),
                    ),
                    Wrap(
                      spacing: 8,
                      runSpacing: 6,
                      children: LedgerCategory.of(_type).map((category) {
                        final selected = _categoryKey == category.key;
                        return FilterChip(
                          label: Text('${category.emoji} ${category.label}'),
                          selected: selected,
                          onSelected: (_) =>
                              setState(() => _categoryKey = category.key),
                        );
                      }).toList(),
                    ),
                    const SizedBox(height: 12),
                    ListTile(
                      contentPadding: EdgeInsets.zero,
                      leading: const Icon(Icons.event_rounded,
                          color: Color(0xFF4C8AA8)),
                      title: const Text('日期'),
                      trailing: Text(
                        '${_date.month}月${_date.day}日',
                        style: const TextStyle(fontWeight: FontWeight.w600),
                      ),
                      onTap: _pickDate,
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 20),
              GlassButton(
                label: '保存',
                icon: Icons.check_rounded,
                primary: true,
                expanded: true,
                onPressed: _save,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
