import 'package:flutter/material.dart';

import '../theme.dart';

import '../models/ledger.dart';
import '../services/settings_store.dart';
import '../widgets/confirm_dialog.dart';
import '../widgets/glass.dart';
import '../widgets/wheel_picker.dart';

/// 记账页：记一笔 + 按日分组明细。
class LedgerScreen extends StatefulWidget {
  const LedgerScreen({
    super.key,
    required this.records,
    required this.onAdd,
    this.onUpdate,
    required this.onDelete,
    this.settings = const AppSettings(),
    this.onSettingsChanged,
  });

  final List<LedgerRecord> records;
  final Future<void> Function(LedgerRecord) onAdd;
  final Future<void> Function(LedgerRecord)? onUpdate;
  final Future<void> Function(LedgerRecord) onDelete;
  final AppSettings settings;
  final Future<void> Function(AppSettings)? onSettingsChanged;

  @override
  State<LedgerScreen> createState() => _LedgerScreenState();
}

class _LedgerScreenState extends State<LedgerScreen> {
  int get _monthExpenseCents {
    final now = DateTime.now();
    return widget.records
        .where(
          (r) =>
              r.type == LedgerType.expense &&
              r.createdAt.year == now.year &&
              r.createdAt.month == now.month,
        )
        .fold(0, (sum, r) => sum + r.amountCents);
  }

  int get _monthIncomeCents {
    final now = DateTime.now();
    return widget.records
        .where(
          (r) =>
              r.type == LedgerType.income &&
              r.createdAt.year == now.year &&
              r.createdAt.month == now.month,
        )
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

  Future<void> _openEditor([LedgerRecord? existing]) async {
    final result = await Navigator.of(context).push<LedgerRecord>(
      MaterialPageRoute<LedgerRecord>(
        builder: (_) => LedgerEditor(
          existing: existing,
          customCategories: widget.settings.customCategories,
        ),
      ),
    );
    if (result == null) return;
    if (existing != null && widget.onUpdate != null) {
      await widget.onUpdate!(result);
    } else {
      await widget.onAdd(result);
    }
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
                  Row(
                    children: [
                      Icon(
                        Icons.account_balance_wallet_rounded,
                        size: 20,
                        color: Color(0xFF4C8AA8),
                      ),
                      SizedBox(width: 8),
                      Text(
                        '本月账目',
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
                        child: _summaryCell(
                          '支出',
                          _money(_monthExpenseCents),
                          Colors.red.shade400,
                        ),
                      ),
                      Container(
                        width: 1,
                        height: 40,
                        color: Colors.grey.shade300,
                      ),
                      Expanded(
                        child: _summaryCell(
                          '收入',
                          _money(_monthIncomeCents),
                          Colors.green.shade600,
                        ),
                      ),
                      Container(
                        width: 1,
                        height: 40,
                        color: Colors.grey.shade300,
                      ),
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
            const SizedBox(height: 12),
            _budgetCard(),
            const SizedBox(height: 18),
            if (widget.records.isEmpty)
              Padding(
                padding: const EdgeInsets.only(top: 80),
                child: Center(
                  child: Column(
                    children: [
                      Icon(
                        Icons.receipt_long_outlined,
                        size: 60,
                        color: Colors.grey.shade400,
                      ),
                      const SizedBox(height: 12),
                      Text('还没有记账记录', style: TextStyle(color: context.muted)),
                      const SizedBox(height: 4),
                      Text(
                        '点右下角「记一笔」记下第一笔',
                        style: TextStyle(
                          fontSize: 12,
                          color: Colors.grey.shade500,
                        ),
                      ),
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
                for (final record in entry.value) _recordCard(record),
              ],
          ],
        ),
        Positioned(
          right: 18,
          bottom: 96,
          child: FloatingActionButton.extended(
            onPressed: () => _openEditor(),
            tooltip: '记一笔',
            backgroundColor: const Color(0xFF6CB6D8),
            foregroundColor: Colors.white,
            icon: const Icon(Icons.add_rounded),
            label: const Text('记一笔'),
          ),
        ),
      ],
    );
  }

  Widget _budgetCard() {
    final budget = widget.settings.monthlyBudgetCents;
    final spent = _monthExpenseCents;
    final over = budget != null && spent > budget;
    final ratio = (budget == null || budget == 0)
        ? 0.0
        : (spent / budget).clamp(0.0, 1.0);
    return GlassCard(
      padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(
                Icons.savings_outlined,
                size: 18,
                color: over ? Colors.red.shade400 : const Color(0xFF4C8AA8),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  budget == null
                      ? '本月预算：未设置'
                      : over
                      ? '本月已超支 ${formatCents(spent - budget)}'
                      : '本月预算还剩 ${formatCents(budget - spent)}',
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                    color: over ? Colors.red.shade400 : null,
                  ),
                ),
              ),
              TextButton(
                onPressed: _editBudget,
                child: Text(budget == null ? '设置' : '修改'),
              ),
              TextButton(onPressed: _manageCategories, child: const Text('分类')),
            ],
          ),
          if (budget != null) ...[
            const SizedBox(height: 8),
            ClipRRect(
              borderRadius: BorderRadius.circular(6),
              child: LinearProgressIndicator(
                value: ratio,
                minHeight: 8,
                color: over ? Colors.red.shade400 : const Color(0xFF6CB6D8),
                backgroundColor: Colors.grey.shade300.withValues(alpha: 0.5),
              ),
            ),
            const SizedBox(height: 6),
            Text(
              '已花 ${formatCents(spent)} / 预算 ${formatCents(budget)}',
              style: TextStyle(fontSize: 12, color: Colors.grey.shade600),
            ),
          ],
        ],
      ),
    );
  }

  Future<void> _editBudget() async {
    final controller = TextEditingController(
      text: widget.settings.monthlyBudgetCents == null
          ? ''
          : (widget.settings.monthlyBudgetCents! / 100).toStringAsFixed(0),
    );
    final result = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('本月预算（元）'),
        content: TextField(
          controller: controller,
          keyboardType: const TextInputType.numberWithOptions(decimal: true),
          decoration: const InputDecoration(
            hintText: '例如 3000，留空清除预算',
            border: OutlineInputBorder(),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: const Text('取消'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(ctx).pop(controller.text.trim()),
            child: const Text('保存'),
          ),
        ],
      ),
    );
    if (result == null || widget.onSettingsChanged == null) return;
    if (result.isEmpty) {
      await widget.onSettingsChanged!(
        widget.settings.copyWith(clearBudget: true),
      );
      return;
    }
    final cents = parseAmountToCents(result);
    if (cents == null || cents <= 0) {
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(const SnackBar(content: Text('预算金额不正确')));
      }
      return;
    }
    await widget.onSettingsChanged!(
      widget.settings.copyWith(monthlyBudgetCents: cents),
    );
  }

  Future<void> _manageCategories() async {
    await showDialog<void>(
      context: context,
      builder: (ctx) {
        var categories = List<LedgerCategory>.from(
          widget.settings.customCategories,
        );
        return StatefulBuilder(
          builder: (ctx, setLocal) => AlertDialog(
            title: const Text('自定义记账分类'),
            content: SizedBox(
              width: double.maxFinite,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (categories.isEmpty) const Text('还没有自定义分类，点下方添加。'),
                  for (final category in categories)
                    ListTile(
                      dense: true,
                      leading: Text(category.emoji),
                      title: Text(category.label),
                      subtitle: Text(category.type.label),
                      trailing: IconButton(
                        icon: const Icon(
                          Icons.delete_outline,
                          color: Colors.red,
                        ),
                        onPressed: () async {
                          final confirmed = await showDeleteConfirm(
                            ctx,
                            title: '删除分类',
                            content: '确定删除自定义分类「${category.label}」吗？已有账目不会被删除。',
                          );
                          if (!confirmed) return;
                          setLocal(
                            () => categories.removeWhere(
                              (c) => c.key == category.key,
                            ),
                          );
                          await widget.onSettingsChanged?.call(
                            widget.settings.copyWith(
                              customCategories: categories,
                            ),
                          );
                        },
                      ),
                    ),
                ],
              ),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.of(ctx).pop(),
                child: const Text('关闭'),
              ),
              FilledButton(
                onPressed: () async {
                  final added = await _addCategoryDialog(ctx);
                  if (added == null) return;
                  setLocal(() => categories = [...categories, added]);
                  await widget.onSettingsChanged?.call(
                    widget.settings.copyWith(customCategories: categories),
                  );
                },
                child: const Text('添加分类'),
              ),
            ],
          ),
        );
      },
    );
  }

  Future<LedgerCategory?> _addCategoryDialog(BuildContext context) async {
    final labelController = TextEditingController();
    final emojiController = TextEditingController(text: '🏷️');
    var type = LedgerType.expense;
    return showDialog<LedgerCategory>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setLocal) => AlertDialog(
          title: const Text('添加分类'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: labelController,
                decoration: const InputDecoration(
                  labelText: '分类名称',
                  border: OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 10),
              TextField(
                controller: emojiController,
                decoration: const InputDecoration(
                  labelText: '图标 emoji',
                  border: OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 10),
              Row(
                children: LedgerType.values.map((value) {
                  return Expanded(
                    child: ChoiceChip(
                      label: Text(value.label),
                      selected: type == value,
                      onSelected: (_) => setLocal(() => type = value),
                    ),
                  );
                }).toList(),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(ctx).pop(),
              child: const Text('取消'),
            ),
            FilledButton(
              onPressed: () {
                final label = labelController.text.trim();
                if (label.isEmpty) return;
                Navigator.of(ctx).pop(
                  LedgerCategory(
                    'custom_${DateTime.now().microsecondsSinceEpoch}',
                    emojiController.text.trim().isEmpty
                        ? '🏷️'
                        : emojiController.text.trim(),
                    label,
                    type: type,
                    isCustom: true,
                  ),
                );
              },
              child: const Text('添加'),
            ),
          ],
        ),
      ),
    );
  }

  Widget _summaryCell(String label, String value, Color color) => Column(
    children: [
      Text(label, style: TextStyle(fontSize: 12, color: Colors.grey.shade600)),
      const SizedBox(height: 6),
      Text(
        value,
        style: TextStyle(
          fontSize: 15,
          fontWeight: FontWeight.w700,
          color: color,
        ),
      ),
    ],
  );

  String _dayHeading(String key) {
    final parts = key.split('-');
    final now = DateTime.now();
    final date = DateTime(
      int.parse(parts[0]),
      int.parse(parts[1]),
      int.parse(parts[2]),
    );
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
        onTap: () => _openEditor(record),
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
              child: Text(
                LedgerCategory.emojiOf(
                  record.categoryKey,
                  widget.settings.customCategories,
                ),
                style: const TextStyle(fontSize: 21),
              ),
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
                    '${LedgerCategory.labelOf(record.categoryKey, widget.settings.customCategories)}${record.note.isEmpty ? '' : ' · ${record.note}'}',
                    style: TextStyle(fontSize: 12, color: Colors.grey.shade600),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ],
              ),
            ),
            Text(
              '${isExpense ? '-' : '+'}${_money(record.amountCents)}',
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w700,
                color: color,
              ),
            ),
            PopupMenuButton<String>(
              tooltip: '更多操作',
              onSelected: (value) {
                if (value == 'edit') _openEditor(record);
                if (value == 'delete') widget.onDelete(record);
              },
              itemBuilder: (context) => const [
                PopupMenuItem<String>(
                  value: 'edit',
                  child: ListTile(
                    leading: Icon(Icons.edit_outlined),
                    title: Text('编辑'),
                    dense: true,
                  ),
                ),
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
  const LedgerEditor({
    super.key,
    this.initialTitle = '',
    this.existing,
    this.customCategories = const <LedgerCategory>[],
  });

  /// 编辑已有账目时传入，保存保留原 id。
  final LedgerRecord? existing;

  /// 从提醒一键记账时预填的名称。
  final String initialTitle;
  final List<LedgerCategory> customCategories;

  @override
  State<LedgerEditor> createState() => _LedgerEditorState();
}

class _LedgerEditorState extends State<LedgerEditor> {
  late final _titleController = TextEditingController(
    text: widget.existing?.title ?? widget.initialTitle,
  );
  late final _amountController = TextEditingController(
    text: widget.existing == null
        ? ''
        : (widget.existing!.amountCents / 100).toStringAsFixed(2),
  );
  late final _noteController = TextEditingController(
    text: widget.existing?.note ?? '',
  );
  late LedgerType _type = widget.existing?.type ?? LedgerType.expense;
  late String _categoryKey =
      widget.existing?.categoryKey ?? LedgerCategory.expenses.first.key;
  late DateTime _date = widget.existing?.createdAt ?? DateTime.now();
  bool _formError = false;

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
      _categoryKey = LedgerCategory.of(type, widget.customCategories).first.key;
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
      setState(() => _formError = true);
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('请填写名称和有效金额')));
      return;
    }
    final result = LedgerRecord(
      id:
          widget.existing?.id ??
          DateTime.now().microsecondsSinceEpoch.toString(),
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
        title: Text(
          widget.existing == null ? '记一笔' : '编辑账目',
          style: const TextStyle(fontWeight: FontWeight.w600),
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
                    Padding(
                      padding: EdgeInsets.only(bottom: 10),
                      child: Text(
                        '类型',
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w700,
                          color: context.ink,
                        ),
                      ),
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
                      autofocus: widget.existing == null,
                      keyboardType: const TextInputType.numberWithOptions(
                        decimal: true,
                      ),
                      textInputAction: TextInputAction.next,
                      decoration: glassInputDecoration(
                        '金额，例如 28.50',
                        icon: Icons.currency_yuan_rounded,
                      ).copyWith(errorText: _formError ? '请填写名称和有效金额' : null),
                    ),
                    const SizedBox(height: 10),
                    TextField(
                      controller: _titleController,
                      decoration: glassInputDecoration(
                        '名称，例如：午餐',
                        icon: Icons.title_rounded,
                      ),
                    ),
                    const SizedBox(height: 10),
                    TextField(
                      controller: _noteController,
                      decoration: glassInputDecoration(
                        '备注（可选）',
                        icon: Icons.notes_rounded,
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
                      padding: EdgeInsets.only(bottom: 10),
                      child: Text(
                        '分类',
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w700,
                          color: context.ink,
                        ),
                      ),
                    ),
                    Wrap(
                      spacing: 8,
                      runSpacing: 6,
                      children:
                          LedgerCategory.of(_type, widget.customCategories).map(
                            (category) {
                              final selected = _categoryKey == category.key;
                              return FilterChip(
                                label: Text(
                                  '${category.emoji} ${category.label}',
                                ),
                                selected: selected,
                                onSelected: (_) =>
                                    setState(() => _categoryKey = category.key),
                              );
                            },
                          ).toList(),
                    ),
                    const SizedBox(height: 12),
                    ListTile(
                      contentPadding: EdgeInsets.zero,
                      leading: const Icon(
                        Icons.event_rounded,
                        color: Color(0xFF4C8AA8),
                      ),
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
                label: widget.existing == null ? '保存' : '保存修改',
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
