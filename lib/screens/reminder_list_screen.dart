import 'package:flutter/material.dart';

import '../models/reminder.dart';
import '../theme.dart';
import '../widgets/glass.dart';
import '../widgets/reminder_icon.dart';

const List<String> kTimeFilterLabels = <String>['全部', '7 天内到期', '已过期'];

/// 提醒列表页（清单 / 优惠券 / 事项共用），按配置区分视觉与内容。
class ReminderListPage extends StatelessWidget {
  const ReminderListPage({
    super.key,
    required this.items,
    required this.timeFilter,
    required this.onTimeFilterChange,
    required this.onEdit,
    required this.onDelete,
    required this.onToggleDone,
    this.onDuplicate,
    this.onSnooze,
    this.onRecordExpense,
    this.showCategoryTag = false,
    this.emptyIcon = Icons.card_giftcard_outlined,
    this.emptyHint = '点右上角 + 记下券或事项，设好到期时间和提醒频率',
    this.searchQuery = '',
    this.onSearchChange,
    this.onAdd,
  });

  final List<Reminder> items;
  final int timeFilter;
  final ValueChanged<int> onTimeFilterChange;
  final Future<void> Function(Reminder?) onEdit;
  final Future<void> Function(Reminder) onDelete;
  final Future<void> Function(Reminder) onToggleDone;
  final Future<void> Function(Reminder)? onDuplicate;
  final Future<void> Function(Reminder, Duration)? onSnooze;
  final Future<void> Function(Reminder)? onRecordExpense;
  final bool showCategoryTag;
  final IconData emptyIcon;
  final String emptyHint;
  final String searchQuery;
  final ValueChanged<String>? onSearchChange;
  final VoidCallback? onAdd;

  List<Reminder> get _visible {
    var list = items.where((r) => !r.done).toList();
    if (timeFilter == 1) {
      list = list.where((r) => !r.isExpired && r.daysLeft <= 7).toList();
    } else if (timeFilter == 2) {
      list = list.where((r) => r.isExpired).toList();
    }
    final keyword = searchQuery.trim().toLowerCase();
    if (keyword.isNotEmpty) {
      list = list
          .where(
            (r) =>
                r.title.toLowerCase().contains(keyword) ||
                r.note.toLowerCase().contains(keyword),
          )
          .toList();
    }
    list.sort((a, b) => a.expireAt.compareTo(b.expireAt));
    return list;
  }

  Map<String, List<Reminder>> _grouped(List<Reminder> list) {
    final groups = <String, List<Reminder>>{
      '即将过期': <Reminder>[],
      '以后到期': <Reminder>[],
      '已过期': <Reminder>[],
    };
    for (final reminder in list) {
      if (reminder.isExpired) {
        groups['已过期']!.add(reminder);
      } else if (reminder.daysLeft <= 7) {
        groups['即将过期']!.add(reminder);
      } else {
        groups['以后到期']!.add(reminder);
      }
    }
    return groups..removeWhere((key, value) => value.isEmpty);
  }

  @override
  Widget build(BuildContext context) {
    final visible = _visible;
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
          child: SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: List.generate(kTimeFilterLabels.length, (index) {
                return Padding(
                  padding: const EdgeInsets.only(right: 8),
                  child: ChoiceChip(
                    label: Text(kTimeFilterLabels[index]),
                    selected: timeFilter == index,
                    onSelected: (_) => onTimeFilterChange(index),
                  ),
                );
              }),
            ),
          ),
        ),
        if (onSearchChange != null)
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: _SearchField(query: searchQuery, onChanged: onSearchChange!),
          ),
        Expanded(
          child: visible.isEmpty
              ? Center(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Container(
                        width: 96,
                        height: 96,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          gradient: LinearGradient(
                            colors: <Color>[
                              Colors.white.withValues(alpha: 0.9),
                              Colors.white.withValues(alpha: 0.5),
                            ],
                            begin: Alignment.topLeft,
                            end: Alignment.bottomRight,
                          ),
                          boxShadow: <BoxShadow>[
                            BoxShadow(
                              color: const Color(
                                0xFF6CB6D8,
                              ).withValues(alpha: 0.15),
                              blurRadius: 24,
                              offset: const Offset(0, 8),
                            ),
                          ],
                        ),
                        child: Icon(
                          emptyIcon,
                          size: 46,
                          color: const Color(0xFF9EC6D8),
                        ),
                      ),
                      const SizedBox(height: 18),
                      Text(
                        searchQuery.trim().isNotEmpty
                            ? '没有找到「${searchQuery.trim()}」'
                            : '这里还没有记录',
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w600,
                          color: context.ink,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 32),
                        child: Text(
                          searchQuery.trim().isNotEmpty
                              ? '换个关键词试试，或清除搜索看全部'
                              : emptyHint,
                          style: TextStyle(
                            fontSize: 12.5,
                            color: context.muted,
                          ),
                          textAlign: TextAlign.center,
                        ),
                      ),
                      const SizedBox(height: 18),
                      if (searchQuery.trim().isNotEmpty)
                        OutlinedButton.icon(
                          onPressed: () => onSearchChange?.call(''),
                          icon: const Icon(Icons.clear_rounded, size: 18),
                          label: const Text('清除搜索'),
                        )
                      else if (onAdd != null)
                        FilledButton.icon(
                          onPressed: onAdd,
                          icon: const Icon(Icons.add_rounded, size: 18),
                          label: const Text('新增提醒'),
                        ),
                    ],
                  ),
                )
              : ListView(
                  padding: const EdgeInsets.fromLTRB(16, 4, 16, 110),
                  children: _buildGroupWidgets(context, visible),
                ),
        ),
      ],
    );
  }

  List<Widget> _buildGroupWidgets(BuildContext context, List<Reminder> list) {
    final widgets = <Widget>[];
    for (final entry in _grouped(list).entries) {
      widgets.add(
        Padding(
          padding: const EdgeInsets.fromLTRB(2, 10, 0, 8),
          child: Row(
            children: [
              Text(
                entry.key,
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w700,
                  color: context.ink,
                ),
              ),
              const SizedBox(width: 6),
              GlassTag(text: '${entry.value.length} 条'),
            ],
          ),
        ),
      );
      for (var i = 0; i < entry.value.length; i++) {
        widgets.add(_animatedCard(context, entry.value[i], i));
      }
    }
    return widgets;
  }

  /// 卡片入场：轻微上浮 + 淡入，按序号错开，避免列表一次涌出。
  Widget _animatedCard(BuildContext context, Reminder reminder, int index) {
    final delayMs = (index % 8) * 35;
    return TweenAnimationBuilder<double>(
      tween: Tween<double>(begin: 0, end: 1),
      duration: Duration(milliseconds: 320 + delayMs),
      curve: Curves.easeOutCubic,
      builder: (context, value, child) {
        return Opacity(
          opacity: value,
          child: Transform.translate(
            offset: Offset(0, (1 - value) * 14),
            child: child,
          ),
        );
      },
      child: Dismissible(
        key: ValueKey<String>('reminder-${reminder.id}'),
        // 右滑完成、左滑删除；不真正 dismiss，由主页处理并提供撤销。
        background: _swipeBackground(
          Alignment.centerLeft,
          Colors.green.shade500,
          Icons.check_circle_outline,
          '完成',
        ),
        secondaryBackground: _swipeBackground(
          Alignment.centerRight,
          Colors.red.shade400,
          Icons.delete_outline,
          '删除',
        ),
        confirmDismiss: (direction) async {
          if (direction == DismissDirection.startToEnd) {
            await onToggleDone(reminder);
          } else {
            await onDelete(reminder);
          }
          return false;
        },
        child: _buildCard(context, reminder),
      ),
    );
  }

  Widget _swipeBackground(
    Alignment alignment,
    Color color,
    IconData icon,
    String label,
  ) {
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.symmetric(horizontal: 20),
      alignment: alignment,
      decoration: BoxDecoration(
        color: color,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, color: Colors.white),
          const SizedBox(width: 6),
          Text(label, style: const TextStyle(color: Colors.white)),
        ],
      ),
    );
  }

  Widget _buildCard(BuildContext context, Reminder reminder) {
    final color = CardPalette.accent(reminder.colorIndex);
    final days = reminder.daysLeft;
    final isExpired = reminder.isExpired;
    final isSoon = !isExpired && days <= 2;
    final stateColor = isExpired ? Colors.red.shade400 : color;

    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      child: GlassCard(
        tint: CardPalette.bgFor(
          reminder.colorIndex,
          Theme.of(context).brightness,
        ).withValues(alpha: 0.55),
        borderColor: CardPalette.border(
          reminder.colorIndex,
        ).withValues(alpha: 0.65),
        padding: const EdgeInsets.all(14),
        onTap: () => onEdit(reminder),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            ReminderIcon(reminder: reminder),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    reminder.title,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 15.5,
                      fontWeight: FontWeight.w700,
                      color: context.ink,
                    ),
                  ),
                  if (reminder.note.isNotEmpty) ...[
                    const SizedBox(height: 3),
                    Text(
                      reminder.note,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(fontSize: 12.5, color: context.muted),
                    ),
                  ],
                  const SizedBox(height: 10),
                  Wrap(
                    spacing: 6,
                    runSpacing: 4,
                    children: [
                      GlassTag(
                        icon: isExpired
                            ? Icons.error_outline_rounded
                            : Icons.schedule_rounded,
                        text:
                            '${reminder.expireAt.month}月${reminder.expireAt.day}日 · ${_dayLabel(days)}',
                        color: stateColor,
                      ),
                      if (isSoon)
                        GlassTag(
                          icon: Icons.priority_high_rounded,
                          text: '临近到期',
                          color: Colors.orange.shade700,
                        ),
                      GlassTag(
                        icon: Icons.notifications_none_rounded,
                        text: '${reminder.leadLabel} · ${reminder.timeLabel}',
                        color: context.muted,
                      ),
                      if (reminder.snoozeUntil != null &&
                          reminder.snoozeUntil!.isAfter(DateTime.now()))
                        GlassTag(
                          icon: Icons.snooze_rounded,
                          text:
                              '稍后 ${reminder.snoozeUntil!.month}月${reminder.snoozeUntil!.day}日 '
                              '${reminder.snoozeUntil!.hour.toString().padLeft(2, '0')}:${reminder.snoozeUntil!.minute.toString().padLeft(2, '0')}',
                          color: Colors.indigo.shade400,
                        ),
                      if (showCategoryTag)
                        GlassTag(
                          icon: Icons.label_outline_rounded,
                          text: reminder.category.label,
                          color: context.muted,
                        ),
                    ],
                  ),
                ],
              ),
            ),
            PopupMenuButton<String>(
              tooltip: '更多操作',
              onSelected: (value) {
                if (value == 'edit') onEdit(reminder);
                if (value == 'done') onToggleDone(reminder);
                if (value == 'duplicate') onDuplicate?.call(reminder);
                if (value == 'snooze1h') {
                  onSnooze?.call(reminder, const Duration(hours: 1));
                }
                if (value == 'snoozeTomorrow') {
                  final now = DateTime.now();
                  final tomorrow9 = DateTime(
                    now.year,
                    now.month,
                    now.day + 1,
                    9,
                  );
                  onSnooze?.call(reminder, tomorrow9.difference(now));
                }
                if (value == 'expense') onRecordExpense?.call(reminder);
                if (value == 'delete') onDelete(reminder);
              },
              itemBuilder: (context) => [
                const PopupMenuItem<String>(
                  value: 'edit',
                  child: ListTile(
                    leading: Icon(Icons.edit_outlined),
                    title: Text('编辑'),
                    dense: true,
                  ),
                ),
                PopupMenuItem<String>(
                  value: 'done',
                  child: ListTile(
                    leading: const Icon(Icons.check_circle_outline),
                    title: const Text('标记完成'),
                    dense: true,
                  ),
                ),
                const PopupMenuItem<String>(
                  value: 'duplicate',
                  child: ListTile(
                    leading: Icon(Icons.copy_outlined),
                    title: Text('复制一条'),
                    dense: true,
                  ),
                ),
                const PopupMenuItem<String>(
                  value: 'snooze1h',
                  child: ListTile(
                    leading: Icon(Icons.snooze_rounded),
                    title: Text('1 小时后再提醒'),
                    dense: true,
                  ),
                ),
                const PopupMenuItem<String>(
                  value: 'snoozeTomorrow',
                  child: ListTile(
                    leading: Icon(Icons.wb_sunny_outlined),
                    title: Text('明天 9 点再提醒'),
                    dense: true,
                  ),
                ),
                const PopupMenuItem<String>(
                  value: 'expense',
                  child: ListTile(
                    leading: Icon(Icons.receipt_long_outlined),
                    title: Text('记一笔支出'),
                    dense: true,
                  ),
                ),
                const PopupMenuItem<String>(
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

  String _dayLabel(int days) => switch (days) {
    > 0 => '剩 $days 天',
    0 => '今天到期',
    _ => '已过期 ${-days} 天',
  };
}

/// 带控制器的搜索框：清除按钮能真正清掉输入框文字，
/// 外部 query 变化时同步，避免显示与实际筛选不一致。
class _SearchField extends StatefulWidget {
  const _SearchField({required this.query, required this.onChanged});

  final String query;
  final ValueChanged<String> onChanged;

  @override
  State<_SearchField> createState() => _SearchFieldState();
}

class _SearchFieldState extends State<_SearchField> {
  late final TextEditingController _controller = TextEditingController(
    text: widget.query,
  );

  @override
  void didUpdateWidget(_SearchField oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.query != _controller.text) {
      _controller.text = widget.query;
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return TextField(
      controller: _controller,
      onChanged: widget.onChanged,
      textInputAction: TextInputAction.search,
      decoration: InputDecoration(
        hintText: '搜索标题或备注',
        prefixIcon: const Icon(Icons.search_rounded, size: 20),
        suffixIcon: widget.query.isEmpty
            ? null
            : IconButton(
                tooltip: '清除搜索',
                icon: const Icon(Icons.clear_rounded, size: 18),
                onPressed: () {
                  _controller.clear();
                  widget.onChanged('');
                },
              ),
        isDense: true,
        contentPadding: const EdgeInsets.symmetric(vertical: 12),
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(14)),
      ),
    );
  }
}
