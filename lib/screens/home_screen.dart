import 'dart:async';

import 'package:flutter/material.dart';

import '../models/reminder.dart';
import '../services/notification_service.dart';
import '../services/reminder_store.dart';
import 'reminder_editor.dart';

/// 提醒备忘首页：新增记录、选择截止时间、到期弹窗提醒。
class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  List<Reminder> _items = <Reminder>[];
  bool _loading = true;
  bool _checking = false;
  DateTime _now = DateTime.now();
  Timer? _ticker;

  @override
  void initState() {
    super.initState();
    _load();
    // Web 预览靠轮询检测到期；原生端也会同步调度系统本地通知。
    _ticker = Timer.periodic(const Duration(seconds: 5), (_) => _tick());
  }

  @override
  void dispose() {
    _ticker?.cancel();
    super.dispose();
  }

  Future<void> _load() async {
    final items = await ReminderStore.load();
    items.sort((a, b) => a.dueAt.compareTo(b.dueAt));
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
    if (mounted) setState(() => _now = now);
    _checkDue(now);
  }

  Future<void> _checkDue(DateTime now) async {
    if (_checking) return;
    final due = _items
        .where((r) => !r.done && !r.notified && !r.dueAt.isAfter(now))
        .toList();
    if (due.isEmpty) return;

    _checking = true;
    try {
      final ids = due.map((e) => e.id).toSet();
      if (mounted) {
        setState(() {
          _items = _items
              .map((r) => ids.contains(r.id) ? r.copyWith(notified: true) : r)
              .toList();
        });
      }
      await _persist();
      if (mounted) _showDueDialog(due.first);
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
      _items.sort((a, b) => a.dueAt.compareTo(b.dueAt));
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
    final updated = reminder.copyWith(done: !reminder.done, notified: true);
    setState(() {
      final index = _items.indexWhere((e) => e.id == reminder.id);
      if (index >= 0) _items[index] = updated;
    });
    await _persist();
  }

  void _testReminder() {
    final demo = Reminder(
      id: 'preview-demo',
      title: '这是一条测试提醒',
      note: '到时间后，就会这样弹出来提醒你',
      dueAt: DateTime.now(),
    );
    _showDueDialog(demo);
  }

  void _showDueDialog(Reminder reminder) {
    showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
        ),
        title: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: Colors.red.withValues(alpha: 0.1),
                shape: BoxShape.circle,
              ),
              child: const Icon(Icons.alarm, color: Colors.red),
            ),
            const SizedBox(width: 10),
            const Text('时间到了'),
          ],
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              reminder.title,
              style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w600),
            ),
            if (reminder.note.isNotEmpty) ...[
              const SizedBox(height: 10),
              Text(reminder.note),
            ],
            const SizedBox(height: 12),
            Text(
              '提醒时间：${_formatDateTime(reminder.dueAt)}',
              style: TextStyle(fontSize: 12, color: Colors.grey.shade600),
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

  @override
  Widget build(BuildContext context) {
    final pending =
        _items.where((r) => !r.done).toList()..sort((a, b) => a.dueAt.compareTo(b.dueAt));
    final finished =
        _items.where((r) => r.done).toList()..sort((a, b) => b.dueAt.compareTo(a.dueAt));

    return Scaffold(
      appBar: AppBar(
        title: const Text('提醒备忘'),
        centerTitle: true,
        actions: [
          PopupMenuButton<String>(
            onSelected: (value) {
              if (value == 'test') _testReminder();
              if (value == 'clear') _clearFinished();
            },
            itemBuilder: (context) => const [
              PopupMenuItem<String>(
                value: 'test',
                child: ListTile(
                  leading: Icon(Icons.notifications_active_outlined),
                  title: Text('预览提醒效果'),
                  dense: true,
                ),
              ),
              PopupMenuItem<String>(
                value: 'clear',
                child: ListTile(
                  leading: Icon(Icons.delete_sweep_outlined),
                  title: Text('清除已完成'),
                  dense: true,
                ),
              ),
            ],
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _openEditor(),
        icon: const Icon(Icons.add),
        label: const Text('新增提醒'),
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : _items.isEmpty
              ? _buildEmpty()
              : ListView(
                  padding: const EdgeInsets.fromLTRB(16, 12, 16, 96),
                  children: [
                    Text(
                      '待办 ${pending.length} 条 · 已完成 ${finished.length} 条',
                      style: TextStyle(
                        fontSize: 13,
                        color: Colors.grey.shade600,
                      ),
                    ),
                    const SizedBox(height: 12),
                    if (pending.isNotEmpty) ...[
                      _sectionTitle('待办'),
                      ...pending.map(_buildCard),
                      const SizedBox(height: 16),
                    ],
                    if (finished.isNotEmpty) ...[
                      _sectionTitle('已完成'),
                      ...finished.map(_buildCard),
                    ],
                  ],
                ),
    );
  }

  Widget _buildEmpty() {
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(Icons.notifications_none, size: 64, color: Colors.grey.shade400),
          const SizedBox(height: 12),
          Text(
            '还没有提醒事项',
            style: TextStyle(fontSize: 16, color: Colors.grey.shade600),
          ),
          const SizedBox(height: 6),
          Text(
            '点右下角「新增提醒」，设个时间就能到点提醒你',
            style: TextStyle(fontSize: 12, color: Colors.grey.shade500),
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }

  Widget _sectionTitle(String text) => Padding(
        padding: const EdgeInsets.only(bottom: 8),
        child: Text(
          text,
          style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600),
        ),
      );

  Widget _buildCard(Reminder reminder) {
    final overdue = reminder.isOverdue(_now);
    final soon = !reminder.done &&
        !overdue &&
        reminder.dueAt.difference(_now).inMinutes < 60;

    Color accent = Colors.indigo;
    if (reminder.done) accent = Colors.green;
    if (soon) accent = Colors.orange;
    if (overdue) accent = Colors.red;

    final remaining = reminder.dueAt.difference(_now);
    final status = reminder.done
        ? '已完成'
        : overdue
            ? '已逾期 ${_formatDuration(remaining.abs())}'
            : '还有 ${_formatDuration(remaining)}';

    return Card(
      elevation: 0,
      margin: const EdgeInsets.only(bottom: 10),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(14),
        side: BorderSide(
          color: overdue ? Colors.red.withValues(alpha: 0.4) : Colors.grey.shade300,
        ),
      ),
      child: ListTile(
        contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
        leading: CircleAvatar(
          backgroundColor: accent.withValues(alpha: 0.14),
          foregroundColor: accent,
          child: Icon(
            reminder.done ? Icons.check : Icons.alarm,
          ),
        ),
        title: Text(
          reminder.title,
          style: TextStyle(
            fontSize: 15,
            fontWeight: FontWeight.w600,
            decoration: reminder.done ? TextDecoration.lineThrough : null,
            color: reminder.done ? Colors.grey : null,
          ),
        ),
        subtitle: Padding(
          padding: const EdgeInsets.only(top: 5),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Icon(Icons.schedule, size: 13, color: Colors.grey.shade600),
                  const SizedBox(width: 4),
                  Text(
                    _formatDateTime(reminder.dueAt),
                    style: TextStyle(fontSize: 12, color: Colors.grey.shade600),
                  ),
                  const SizedBox(width: 10),
                  Text(
                    status,
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: accent,
                    ),
                  ),
                ],
              ),
              if (reminder.note.isNotEmpty) ...[
                const SizedBox(height: 4),
                Text(
                  reminder.note,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(fontSize: 12, color: Colors.grey.shade600),
                ),
              ],
            ],
          ),
        ),
        trailing: PopupMenuButton<String>(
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
        onTap: () => _openEditor(reminder),
      ),
    );
  }

  Future<void> _clearFinished() async {
    final finishedIds =
        _items.where((r) => r.done).map((e) => e.id).toSet();
    if (finishedIds.isEmpty) return;
    for (final reminder in _items.where((r) => r.done)) {
      await NotificationService.instance.cancel(reminder);
    }
    setState(() => _items.removeWhere((r) => finishedIds.contains(r.id)));
    await _persist();
  }

  String _formatDateTime(DateTime dt) {
    final now = DateTime.now();
    final time =
        '${dt.hour.toString().padLeft(2, '0')}:${dt.minute.toString().padLeft(2, '0')}';
    if (dt.year == now.year && dt.month == now.month && dt.day == now.day) {
      return '今天 $time';
    }
    final tomorrow = now.add(const Duration(days: 1));
    if (dt.year == tomorrow.year &&
        dt.month == tomorrow.month &&
        dt.day == tomorrow.day) {
      return '明天 $time';
    }
    return '${dt.month}月${dt.day}日 $time';
  }

  String _formatDuration(Duration duration) {
    final minutes = duration.inMinutes;
    if (minutes < 1) return '不到 1 分钟';
    if (minutes < 60) return '$minutes 分钟';
    final hours = duration.inHours;
    if (hours < 24) return '$hours 小时 ${minutes % 60} 分';
    return '${duration.inDays} 天 ${hours % 24} 小时';
  }
}
