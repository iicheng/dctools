import 'package:flutter/material.dart';

import '../models/reminder.dart';
import '../theme.dart';
import '../widgets/glass.dart';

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
    this.showCategoryTag = false,
    this.emptyIcon = Icons.card_giftcard_outlined,
    this.emptyHint = '点右上角 + 记下券或事项，设好到期时间和提醒频率',
    this.searchQuery = '',
    this.onSearchChange,
  });

  final List<Reminder> items;
  final int timeFilter;
  final ValueChanged<int> onTimeFilterChange;
  final Future<void> Function(Reminder?) onEdit;
  final Future<void> Function(Reminder) onDelete;
  final Future<void> Function(Reminder) onToggleDone;
  final bool showCategoryTag;
  final IconData emptyIcon;
  final String emptyHint;
  final String searchQuery;
  final ValueChanged<String>? onSearchChange;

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
          .where((r) =>
              r.title.toLowerCase().contains(keyword) ||
              r.note.toLowerCase().contains(keyword))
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
            child: TextField(
              onChanged: onSearchChange,
              decoration: InputDecoration(
                hintText: '搜索标题或备注',
                prefixIcon: const Icon(Icons.search_rounded, size: 20),
                suffixIcon: searchQuery.isEmpty
                    ? null
                    : IconButton(
                        icon: const Icon(Icons.clear_rounded, size: 18),
                        onPressed: () => onSearchChange!(''),
                      ),
                isDense: true,
                contentPadding: const EdgeInsets.symmetric(vertical: 10),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
            ),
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
                          color: const Color(0xFF6CB6D8).withValues(alpha: 0.15),
                          blurRadius: 24,
                          offset: const Offset(0, 8),
                        ),
                      ],
                    ),
                    child: Icon(emptyIcon, size: 46, color: const Color(0xFF9EC6D8)),
                  ),
                  const SizedBox(height: 18),
                  Text(
                    '这里还没有记录',
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w600,
                      color: Colors.grey.shade700,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 32),
                    child: Text(
                      emptyHint,
                      style: TextStyle(
                        fontSize: 12,
                        color: Colors.grey.shade500,
                      ),
                      textAlign: TextAlign.center,
                    ),
                  ),
                ],
              ),
            )
              : ListView(
                  padding: const EdgeInsets.fromLTRB(16, 4, 16, 110),
                  children: _buildGroupWidgets(visible),
                ),
        ),
      ],
    );
  }

  List<Widget> _buildGroupWidgets(List<Reminder> list) {
    final widgets = <Widget>[];
    for (final entry in _grouped(list).entries) {
      widgets.add(
        Padding(
          padding: const EdgeInsets.fromLTRB(2, 10, 0, 8),
          child: Row(
            children: [
              Text(
                entry.key,
                style: const TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w700,
                  color: Color(0xFF2B5D78),
                ),
              ),
              const SizedBox(width: 6),
              GlassTag(text: '${entry.value.length} 条'),
            ],
          ),
        ),
      );
      for (var i = 0; i < entry.value.length; i++) {
        widgets.add(_animatedCard(entry.value[i], i));
      }
    }
    return widgets;
  }

  /// 卡片入场：轻微上浮 + 淡入，按序号错开，避免列表一次涌出。
  Widget _animatedCard(Reminder reminder, int index) {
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
      child: _buildCard(reminder),
    );
  }

  Widget _buildCard(Reminder reminder) {
    final color = CardPalette.accent(reminder.colorIndex);
    final days = reminder.daysLeft;
    final isExpired = reminder.isExpired;
    final isSoon = !isExpired && days <= 2;
    final stateColor = isExpired ? Colors.red.shade400 : color;

    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      child: GlassCard(
        tint: CardPalette.bg(reminder.colorIndex).withValues(alpha: 0.55),
        borderColor: CardPalette.border(reminder.colorIndex)
            .withValues(alpha: 0.65),
        padding: const EdgeInsets.all(14),
        onTap: () => onEdit(reminder),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              width: 46,
              height: 46,
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: 0.8),
                shape: BoxShape.circle,
                boxShadow: <BoxShadow>[
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.05),
                    blurRadius: 8,
                    offset: const Offset(0, 3),
                  ),
                ],
              ),
              alignment: Alignment.center,
              child: Text(reminder.emoji, style: const TextStyle(fontSize: 23)),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    reminder.title,
                    style: const TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w700,
                      color: Color(0xFF244C60),
                    ),
                  ),
                  if (reminder.note.isNotEmpty) ...[
                    const SizedBox(height: 3),
                    Text(
                      reminder.note,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 12,
                        color: Colors.grey.shade700,
                      ),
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
                        text:
                            '${reminder.leadLabel} · ${reminder.timeLabel}',
                        color: Colors.grey.shade700,
                      ),
                      if (showCategoryTag)
                        GlassTag(
                          icon: Icons.label_outline_rounded,
                          text: reminder.category.label,
                          color: Colors.grey.shade700,
                        ),
                    ],
                  ),
                ],
              ),
            ),
            PopupMenuButton<String>(
              onSelected: (value) {
                if (value == 'edit') onEdit(reminder);
                if (value == 'done') onToggleDone(reminder);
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
