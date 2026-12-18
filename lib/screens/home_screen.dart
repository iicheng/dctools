import 'dart:async';

import 'package:flutter/material.dart';

import '../models/reminder.dart';
import '../services/notification_service.dart';
import '../services/reminder_store.dart';
import '../theme.dart';
import 'reminder_editor.dart';

/// 到期提醒首页：券与事项的列表、筛选、到期弹窗提醒。
class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  List<Reminder> _items = <Reminder>[];
  bool _loading = true;
  bool _checking = false;
  Timer? _ticker;

  int _navIndex = 0;
  int _timeFilter = 0; // 0 全部 / 1 七天内到期 / 2 已过期

  @override
  void initState() {
    super.initState();
    _load();
    // Web 端靠轮询按频率触发提醒；原生端同时调度了系统本地通知。
    _ticker = Timer.periodic(const Duration(seconds: 5), (_) => _tick());
  }

  @override
  void dispose() {
    _ticker?.cancel();
    super.dispose();
  }

  Future<void> _load() async {
    final items = await ReminderStore.load();
    if (!mounted) return;
    setState(() {
      _items = items;
      _loading = false;
    });
    await NotificationService.instance.rescheduleAll(items);
  }

  Future<void> _persist() => ReminderStore.save(_items);

  void _tick() {
    final now = DateTime.now();
    if (mounted) setState(() {});
    _checkDue(now);
  }

  Future<void> _checkDue(DateTime now) async {
    if (_checking) return;
    final due = _items.where((r) => r.shouldNotifyAt(now)).toList();
    if (due.isEmpty) return;

    _checking = true;
    try {
      if (mounted) {
        setState(() {
          _items = _items.map((r) {
            final hit = due.any((d) => d.id == r.id);
            return hit ? r.copyWith(lastNotifiedAt: now) : r;
          }).toList();
        });
      }
      await _persist();
      if (mounted) {
        _showDueDialog(due.first);
        if (due.length > 1) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('另有 ${due.length - 1} 条也到期待提醒')),
          );
        }
      }
    } finally {
      _checking = false;
    }
  }

  Future<void> _openEditor([Reminder? existing]) async {
    final result = await Navigator.of(context).push<Reminder>(
      MaterialPageRoute<Reminder>(
        builder: (_) => ReminderEditor(reminder: existing),
      ),
    );
    if (result == null) return;

    if (existing != null) {
      await NotificationService.instance.cancel(existing);
    }
    setState(() {
      if (existing != null) {
        final index = _items.indexWhere((e) => e.id == existing.id);
        if (index >= 0) {
          _items[index] = result;
        } else {
          _items.add(result);
        }
      } else {
        _items.add(result);
      }
      _items.sort((a, b) => a.expireAt.compareTo(b.expireAt));
    });
    await _persist();
    await NotificationService.instance.schedule(result);
  }

  Future<void> _delete(Reminder reminder) async {
    await NotificationService.instance.cancel(reminder);
    setState(() => _items.removeWhere((e) => e.id == reminder.id));
    await _persist();
  }

  Future<void> _toggleDone(Reminder reminder) async {
    await NotificationService.instance.cancel(reminder);
    final updated = reminder.copyWith(done: !reminder.done, clearLastNotified: true);
    setState(() {
      final index = _items.indexWhere((e) => e.id == reminder.id);
      if (index >= 0) _items[index] = updated;
    });
    await _persist();
  }

  Future<void> _clearFinished() async {
    final finished = _items.where((r) => r.done).toList();
    if (finished.isEmpty) return;
    for (final reminder in finished) {
      await NotificationService.instance.cancel(reminder);
    }
    setState(() => _items.removeWhere((r) => r.done));
    await _persist();
  }

  void _testReminder() {
    _showDueDialog(
      Reminder(
        id: 'preview-demo',
        title: '星巴克买一送一券',
        note: '今天不用就过期啦，记得用掉',
        category: ReminderCategory.coupon,
        emoji: '🎫',
        colorIndex: 0,
        expireAt: DateTime.now(),
        repeatMode: ReminderRepeat.daily,
        remindHour: 9,
        remindMinute: 0,
        createdAt: DateTime.now(),
      ),
    );
  }

  void _showDueDialog(Reminder reminder) {
    showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
        ),
        backgroundColor: CardPalette.bg(reminder.colorIndex),
        title: Row(
          children: [
            Text(reminder.emoji, style: const TextStyle(fontSize: 26)),
            const SizedBox(width: 10),
            const Expanded(
              child: Text(
                '该提醒你了',
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.w600),
              ),
            ),
          ],
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              reminder.title,
              style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700),
            ),
            if (reminder.note.isNotEmpty) ...[
              const SizedBox(height: 8),
              Text(reminder.note),
            ],
            const SizedBox(height: 12),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: 0.6),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Text(
                '${reminder.repeatMode.label} ${reminder.timeLabel} · ${_dayLabel(reminder.daysLeft)}',
                style: const TextStyle(fontSize: 12),
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: const Text('知道了'),
          ),
          FilledButton(
            onPressed: () {
              Navigator.of(ctx).pop();
              _toggleDone(reminder);
            },
            child: const Text('标记完成'),
          ),
        ],
      ),
    );
  }

  List<Reminder> get _visibleItems {
    var list = _items.where((reminder) {
      switch (_navIndex) {
        case 1:
          return reminder.category == ReminderCategory.coupon && !reminder.done;
        case 2:
          return reminder.category == ReminderCategory.task && !reminder.done;
        case 3:
          return reminder.done;
        default:
          return !reminder.done;
      }
    }).toList();

    if (_timeFilter == 1) {
      list = list
          .where((r) => !r.isExpired && r.daysLeft <= 7)
          .toList();
    } else if (_timeFilter == 2) {
      list = list.where((r) => r.isExpired).toList();
    }

    list.sort((a, b) => a.expireAt.compareTo(b.expireAt));
    return list;
  }

  Map<String, List<Reminder>> _grouped(List<Reminder> list) {
    final groups = <String, List<Reminder>>{
      '即将过期': <Reminder>[],
      '以后到期': <Reminder>[],
      '已过期': <Reminder>[],
      '已完成': <Reminder>[],
    };
    for (final reminder in list) {
      if (reminder.done) {
        groups['已完成']!.add(reminder);
      } else if (reminder.isExpired) {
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
    final pendingCount = _items.where((r) => !r.done).length;

    return Scaffold(
      appBar: AppBar(
        centerTitle: true,
        title: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text(
              '到期提醒',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.w600),
            ),
            Text(
              '管理你的券与事项 · $pendingCount 条待办',
              style: TextStyle(fontSize: 11, color: Colors.grey.shade600),
            ),
          ],
        ),
        actions: [
          PopupMenuButton<String>(
            onSelected: (value) {
              if (value == 'test') _testReminder();
              if (value == 'clear') _clearFinished();
            },
            itemBuilder: (context) => const [
              PopupMenuItem<String>(value: 'test', child: Text('预览提醒效果')),
              PopupMenuItem<String>(value: 'clear', child: Text('清除已完成')),
            ],
          ),
          IconButton(
            icon: const Icon(Icons.add),
            tooltip: '新增提醒',
            onPressed: () => _openEditor(),
          ),
        ],
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : Column(
              children: [
                _buildTimeFilter(),
                Expanded(
                  child: _visibleItems.isEmpty
                      ? _buildEmpty()
                      : ListView(
                          padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
                          children: _buildGroupWidgets(),
                        ),
                ),
              ],
            ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _navIndex,
        onDestinationSelected: (index) => setState(() => _navIndex = index),
        destinations: const <NavigationDestination>[
          NavigationDestination(
            icon: Icon(Icons.list_alt_outlined),
            selectedIcon: Icon(Icons.list_alt),
            label: '清单',
          ),
          NavigationDestination(
            icon: Icon(Icons.local_offer_outlined),
            selectedIcon: Icon(Icons.local_offer),
            label: '优惠券',
          ),
          NavigationDestination(
            icon: Icon(Icons.push_pin_outlined),
            selectedIcon: Icon(Icons.push_pin),
            label: '事项',
          ),
          NavigationDestination(
            icon: Icon(Icons.check_circle_outline),
            selectedIcon: Icon(Icons.check_circle),
            label: '已完成',
          ),
        ],
      ),
    );
  }

  Widget _buildTimeFilter() {
    const labels = <String>['全部', '7 天内到期', '已过期'];
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        child: Row(
          children: List.generate(labels.length, (index) {
            return Padding(
              padding: const EdgeInsets.only(right: 8),
              child: ChoiceChip(
                label: Text(labels[index]),
                selected: _timeFilter == index,
                onSelected: (_) => setState(() => _timeFilter = index),
              ),
            );
          }),
        ),
      ),
    );
  }

  Widget _buildEmpty() {
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(Icons.card_giftcard_outlined, size: 64, color: Colors.grey.shade400),
          const SizedBox(height: 12),
          Text(
            '这里还没有记录',
            style: TextStyle(fontSize: 16, color: Colors.grey.shade600),
          ),
          const SizedBox(height: 6),
          Text(
            '点右上角 + 记下券或事项，设好到期时间和提醒频率',
            style: TextStyle(fontSize: 12, color: Colors.grey.shade500),
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }

  List<Widget> _buildGroupWidgets() {
    final widgets = <Widget>[];
    for (final entry in _grouped(_visibleItems).entries) {
      widgets.add(
        Padding(
          padding: const EdgeInsets.fromLTRB(2, 10, 0, 8),
          child: Text(
            '${entry.key} · ${entry.value.length}',
            style: TextStyle(
              fontSize: 13,
              color: Colors.grey.shade600,
              fontWeight: FontWeight.w500,
            ),
          ),
        ),
      );
      widgets.addAll(entry.value.map(_buildCard));
    }
    return widgets;
  }

  Widget _buildCard(Reminder reminder) {
    final color = CardPalette.accent(reminder.colorIndex);
    final days = reminder.daysLeft;

    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      decoration: BoxDecoration(
        color: CardPalette.bg(reminder.colorIndex),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: CardPalette.border(reminder.colorIndex)
              .withValues(alpha: 0.7),
        ),
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: () => _openEditor(reminder),
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.75),
                  shape: BoxShape.circle,
                ),
                alignment: Alignment.center,
                child: Text(reminder.emoji, style: const TextStyle(fontSize: 22)),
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
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    if (reminder.note.isNotEmpty) ...[
                      const SizedBox(height: 4),
                      Text(
                        reminder.note,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(fontSize: 12, color: Colors.grey.shade700),
                      ),
                    ],
                    const SizedBox(height: 10),
                    Wrap(
                      spacing: 6,
                      runSpacing: 4,
                      children: [
                        _tag(
                          '⏳ ${reminder.expireAt.month}月${reminder.expireAt.day}日 · ${_dayLabel(days)}',
                          color,
                        ),
                        _tag(
                          '🔔 ${reminder.repeatMode.label} ${reminder.timeLabel}',
                          Colors.grey.shade700,
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              PopupMenuButton<String>(
                onSelected: (value) {
                  if (value == 'edit') _openEditor(reminder);
                  if (value == 'done') _toggleDone(reminder);
                  if (value == 'delete') _delete(reminder);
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
                      leading: Icon(reminder.done
                          ? Icons.undo_outlined
                          : Icons.check_circle_outline),
                      title: Text(reminder.done ? '设为待办' : '标记完成'),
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
      ),
    );
  }

  Widget _tag(String text, Color color) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
        decoration: BoxDecoration(
          color: Colors.white.withValues(alpha: 0.65),
          borderRadius: BorderRadius.circular(10),
        ),
        child: Text(
          text,
          style: TextStyle(
            fontSize: 11,
            color: color,
            fontWeight: FontWeight.w500,
          ),
        ),
      );

  String _dayLabel(int days) => switch (days) {
        > 0 => '剩 $days 天',
        0 => '今天到期',
        _ => '已过期 ${-days} 天',
      };
}
