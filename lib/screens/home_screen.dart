import 'dart:async';

import 'package:flutter/material.dart';

import '../config.dart';
import '../models/ledger.dart';
import '../models/reminder.dart';
import '../services/ledger_store.dart';
import '../services/notification_service.dart';
import '../services/reminder_store.dart';
import '../theme.dart';
import '../widgets/glass.dart';
import '../widgets/liquid_bottom_nav.dart';
import 'ledger_screen.dart';
import 'profile_screen.dart';
import 'reminder_editor.dart';
import 'reminder_list_screen.dart';
import 'stats_screen.dart';

/// 主页：5 个页面支持左右滑动切换，底部液态玻璃导航联动。
class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  final PageController _pageController = PageController();
  List<Reminder> _items = <Reminder>[];
  List<LedgerRecord> _ledgers = <LedgerRecord>[];
  bool _loading = true;
  bool _checking = false;
  Timer? _ticker;

  int _navIndex = 0;
  int _timeFilter = 0; // 0 全部 / 1 七天内到期 / 2 已过期

  static const List<LiquidNavItem> _navItems = <LiquidNavItem>[
    LiquidNavItem(
      icon: Icons.checklist_outlined,
      selectedIcon: Icons.checklist_rounded,
      label: '清单',
    ),
    LiquidNavItem(
      icon: Icons.local_offer_outlined,
      selectedIcon: Icons.local_offer_rounded,
      label: '优惠券',
    ),
    LiquidNavItem(
      icon: Icons.push_pin_outlined,
      selectedIcon: Icons.push_pin_rounded,
      label: '事项',
    ),
    LiquidNavItem(
      icon: Icons.account_balance_wallet_outlined,
      selectedIcon: Icons.account_balance_wallet_rounded,
      label: '记账',
    ),
    LiquidNavItem(
      icon: Icons.person_outline_rounded,
      selectedIcon: Icons.person_rounded,
      label: '我的',
    ),
  ];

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
    _pageController.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    final items = await ReminderStore.load();
    final ledgers = await LedgerStore.load();
    if (!mounted) return;
    setState(() {
      _items = items;
      _ledgers = ledgers;
      _loading = false;
    });
    await NotificationService.instance.rescheduleAll(items);
  }

  Future<void> _persistReminders() => ReminderStore.save(_items);
  Future<void> _persistLedgers() => LedgerStore.save(_ledgers);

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
      await _persistReminders();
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
    await _persistReminders();
    await NotificationService.instance.schedule(result);
  }

  Future<void> _delete(Reminder reminder) async {
    await NotificationService.instance.cancel(reminder);
    setState(() => _items.removeWhere((e) => e.id == reminder.id));
    await _persistReminders();
  }

  Future<void> _toggleDone(Reminder reminder) async {
    await NotificationService.instance.cancel(reminder);
    final updated = reminder.copyWith(done: !reminder.done, clearLastNotified: true);
    setState(() {
      final index = _items.indexWhere((e) => e.id == reminder.id);
      if (index >= 0) _items[index] = updated;
    });
    await _persistReminders();
  }

  Future<void> _clearFinished() async {
    final finished = _items.where((r) => r.done).toList();
    if (finished.isEmpty) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('暂无已完成记录')),
        );
      }
      return;
    }
    for (final reminder in finished) {
      await NotificationService.instance.cancel(reminder);
    }
    setState(() => _items.removeWhere((r) => r.done));
    await _persistReminders();
  }

  Future<void> _addLedger(LedgerRecord record) async {
    setState(() => _ledgers.add(record));
    await _persistLedgers();
  }

  Future<void> _deleteLedger(LedgerRecord record) async {
    setState(() => _ledgers.removeWhere((e) => e.id == record.id));
    await _persistLedgers();
  }

  void _openLedgerEditor() async {
    final result = await Navigator.of(context).push<LedgerRecord>(
      MaterialPageRoute<LedgerRecord>(
        builder: (_) => const LedgerEditor(),
      ),
    );
    if (result != null) await _addLedger(result);
  }

  void _openStats() {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => StatsScreen(reminders: _items, records: _ledgers),
      ),
    );
  }

  Future<void> _onAddPressed() async {
    if (_navIndex == 3) {
      _openLedgerEditor();
    } else if (_navIndex == 4) {
      _openStats();
    } else {
      await _openEditor();
    }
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
        repeatMode: ReminderRepeat.once,
        remindHour: 9,
        remindMinute: 0,
        leadMinutes: const <int>[0, 30],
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
            GlassTag(
              icon: Icons.notifications_active_rounded,
              text:
                  '${reminder.leadLabel} · ${reminder.timeLabel} · ${_dayLabel(reminder.daysLeft)}',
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

  String _dayLabel(int days) => switch (days) {
        > 0 => '剩 $days 天',
        0 => '今天到期',
        _ => '已过期 ${-days} 天',
      };

  List<Reminder> _forCategory(ReminderCategory category) => _items
      .where((r) => r.category == category)
      .map((r) => r)
      .toList();

  Widget _listPage(ReminderCategory? category) {
    final source = category == null ? _items : _forCategory(category);
    return ReminderListPage(
      items: source,
      timeFilter: _timeFilter,
      onTimeFilterChange: (value) => setState(() => _timeFilter = value),
      onEdit: _openEditor,
      onDelete: _delete,
      onToggleDone: _toggleDone,
      showCategoryTag: category == null,
      emptyIcon: category == ReminderCategory.coupon
          ? Icons.local_offer_outlined
          : category == ReminderCategory.task
              ? Icons.push_pin_outlined
              : Icons.checklist_outlined,
      emptyHint: category == ReminderCategory.coupon
          ? '右上角 + 记下即将过期的券'
          : category == ReminderCategory.task
              ? '右上角 + 记下要做的事'
              : '右上角 + 记下券或事项',
    );
  }

  @override
  Widget build(BuildContext context) {
    final pendingCount = _items.where((r) => !r.done).length;
    final subtitle = switch (_navIndex) {
      0 => '全部待办 · $pendingCount 条',
      1 => '优惠券 · ${_forCategory(ReminderCategory.coupon).where((r) => !r.done).length} 张',
      2 => '事项 · ${_forCategory(ReminderCategory.task).where((r) => !r.done).length} 件',
      3 => '记录每一笔收支',
      _ => '记录与设置',
    };

    return Scaffold(
      extendBody: true,
      extendBodyBehindAppBar: true,
      appBar: AppBar(
        centerTitle: true,
        backgroundColor: Colors.transparent,
        elevation: 0,
        title: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              _navIndex == 4 ? AppConfig.name : _navItems[_navIndex].label,
              style: const TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.w700,
                color: Color(0xFF2B5D78),
              ),
            ),
            Text(
              subtitle,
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
            icon: const Icon(Icons.add_rounded),
            tooltip: _navIndex == 3 ? '记一笔' : '新增提醒',
            onPressed: _onAddPressed,
          ),
        ],
      ),
      body: GlassBackground(
        child: SafeArea(
          child: _loading
              ? const Center(child: CircularProgressIndicator())
              : PageView(
                  controller: _pageController,
                  onPageChanged: (index) => setState(() => _navIndex = index),
                  children: <Widget>[
                    _listPage(null),
                    _listPage(ReminderCategory.coupon),
                    _listPage(ReminderCategory.task),
                    LedgerScreen(
                      records: _ledgers,
                      onAdd: _addLedger,
                      onDelete: _deleteLedger,
                    ),
                    ProfileScreen(
                      reminders: _items,
                      records: _ledgers,
                      onOpenStats: _openStats,
                      onClearFinished: _clearFinished,
                    ),
                  ],
                ),
        ),
      ),
      bottomNavigationBar: LiquidBottomNav(
        selectedIndex: _navIndex,
        onTap: (index) {
          setState(() => _navIndex = index);
          _pageController.animateToPage(
            index,
            duration: const Duration(milliseconds: 320),
            curve: Curves.easeOutCubic,
          );
        },
        items: _navItems,
      ),
    );
  }
}
