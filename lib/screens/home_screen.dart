import 'dart:async';

import 'package:flutter/material.dart';

import '../config.dart';
import '../models/ledger.dart';
import '../models/reminder.dart';
import '../services/ledger_store.dart';
import '../services/notification_service.dart';
import '../services/reminder_store.dart';
import '../services/settings_store.dart';
import '../theme.dart';
import '../widgets/confirm_dialog.dart';
import '../widgets/glass.dart';
import '../widgets/liquid_bottom_nav.dart';
import '../widgets/reminder_icon.dart';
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
  AppSettings _settings = const AppSettings();
  bool _loading = true;
  bool _checking = false;
  // 5 秒仅用于到期提醒轮询；UI 倒计时低频刷新，避免每 5 秒重建全部页面。
  Timer? _dueTicker;
  Timer? _uiTicker;

  int _navIndex = 0;
  int _timeFilter = 0; // 0 全部 / 1 七天内到期 / 2 已过期
  String _searchQuery = '';

  static const List<LiquidNavItem> _navItems = <LiquidNavItem>[
    LiquidNavItem(
      icon: Icons.home_outlined,
      selectedIcon: Icons.home_rounded,
      label: '全部',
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
    // Web 端靠轮询触发提醒；原生端同时调度了系统本地通知。
    _dueTicker = Timer.periodic(const Duration(seconds: 5), (_) {
      _checkDue(DateTime.now());
    });
    // 天数/倒计时文案按分钟刷新即可，无需跟着提醒轮询走。
    _uiTicker = Timer.periodic(const Duration(minutes: 1), (_) {
      if (mounted) setState(() {});
    });
  }

  @override
  void dispose() {
    _dueTicker?.cancel();
    _uiTicker?.cancel();
    _pageController.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    final reminderResult = await ReminderStore.loadResult();
    final ledgerResult = await LedgerStore.loadResult();
    final items = reminderResult.items;
    final ledgers = ledgerResult.items;
    final settings = await SettingsStore.load();
    if (!mounted) return;
    setState(() {
      _items = items;
      _ledgers = ledgers;
      _settings = settings;
      _loading = false;
    });
    await NotificationService.instance.rescheduleAll(items);
    if ((reminderResult.corrupted || ledgerResult.corrupted) && mounted) {
      // 原始数据已隔离保留，不会被覆盖；提示用户先导出备份排查。
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('检测到本地数据损坏，原始数据已隔离保留，请到「我的」导出备份'),
          duration: Duration(seconds: 6),
        ),
      );
    }
  }

  Future<void> _persistReminders() => ReminderStore.save(_items);
  Future<void> _persistLedgers() => LedgerStore.save(_ledgers);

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
    await NotificationService.instance.rescheduleAll(_items);
  }

  Future<void> _delete(Reminder reminder) async {
    // 单条/滑动删除都先弹窗确认，确认后删除并保留撤销兜底。
    final confirmed = await showDeleteConfirm(
      context,
      title: '删除提醒',
      content: '确定删除「${reminder.title}」吗？',
    );
    if (!confirmed || !mounted) return;
    final index = _items.indexWhere((e) => e.id == reminder.id);
    setState(() => _items.removeWhere((e) => e.id == reminder.id));
    await _persistReminders();
    await NotificationService.instance.rescheduleAll(_items);
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('已删除「${reminder.title}」'),
        action: SnackBarAction(
          label: '撤销',
          onPressed: () async {
            setState(() {
              final at = index < 0 || index > _items.length
                  ? _items.length
                  : index;
              _items.insert(at, reminder);
            });
            await _persistReminders();
            await NotificationService.instance.rescheduleAll(_items);
          },
        ),
      ),
    );
  }

  Future<void> _duplicate(Reminder reminder) async {
    final copy = reminder.copyWith(
      id: DateTime.now().microsecondsSinceEpoch.toString(),
      title: '${reminder.title}（副本）',
      done: false,
      clearLastNotified: true,
      clearSnooze: true,
      createdAt: DateTime.now(),
    );
    setState(() {
      _items.add(copy);
      _items.sort((a, b) => a.expireAt.compareTo(b.expireAt));
    });
    await _persistReminders();
    await NotificationService.instance.rescheduleAll(_items);
    if (mounted) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('已复制一条，点开可改日期')));
    }
  }

  Future<void> _snooze(Reminder reminder, Duration delay) async {
    final until = DateTime.now().add(delay);
    final updated = reminder.copyWith(snoozeUntil: until);
    setState(() {
      final index = _items.indexWhere((e) => e.id == reminder.id);
      if (index >= 0) _items[index] = updated;
    });
    await _persistReminders();
    await NotificationService.instance.rescheduleAll(_items);
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            '将于 ${until.month}月${until.day}日 '
            '${until.hour.toString().padLeft(2, '0')}:${until.minute.toString().padLeft(2, '0')} 再提醒',
          ),
        ),
      );
    }
  }

  /// 从提醒一键记一笔支出，名称预填提醒标题。
  Future<void> _recordExpense(Reminder reminder) async {
    final result = await Navigator.of(context).push<LedgerRecord>(
      MaterialPageRoute<LedgerRecord>(
        builder: (_) => LedgerEditor(
          initialTitle: reminder.title,
          customCategories: _settings.customCategories,
        ),
      ),
    );
    if (result != null) await _addLedger(result);
  }

  Future<void> _toggleDone(Reminder reminder) async {
    final updated = reminder.copyWith(
      done: !reminder.done,
      clearLastNotified: true,
      clearSnooze: !reminder.done,
    );
    setState(() {
      final index = _items.indexWhere((e) => e.id == reminder.id);
      if (index >= 0) _items[index] = updated;
    });
    await _persistReminders();
    await NotificationService.instance.rescheduleAll(_items);
    if (!mounted || reminder.done) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('已完成「${reminder.title}」'),
        action: SnackBarAction(
          label: '撤销',
          onPressed: () => _toggleDone(updated),
        ),
      ),
    );
  }

  /// 备份恢复后重新载入数据并重建本地通知。
  Future<void> _restoreData() async {
    final items = await ReminderStore.load();
    final ledgers = await LedgerStore.load();
    final settings = await SettingsStore.load();
    if (!mounted) return;
    setState(() {
      _items = items..sort((a, b) => a.expireAt.compareTo(b.expireAt));
      _ledgers = ledgers;
      _settings = settings;
    });
    await NotificationService.instance.rescheduleAll(items);
  }

  Future<void> _updateSettings(AppSettings settings) async {
    setState(() => _settings = settings);
    await SettingsStore.save(settings);
  }

  /// 当前导航分类对应的记录集合（用于批量操作）。
  List<Reminder> get _currentScope {
    return switch (_navIndex) {
      1 => _items.where((r) => r.category == ReminderCategory.coupon).toList(),
      2 => _items.where((r) => r.category == ReminderCategory.task).toList(),
      _ => List<Reminder>.from(_items),
    };
  }

  Future<void> _batchDone() async {
    final scope = _currentScope.where((r) => !r.done).toList();
    if (scope.isEmpty) {
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(const SnackBar(content: Text('当前没有待办提醒')));
      }
      return;
    }
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        title: const Text('批量完成'),
        content: Text('将当前列表的 ${scope.length} 条提醒全部标记为完成？'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(c).pop(false),
            child: const Text('取消'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(c).pop(true),
            child: const Text('确定'),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;
    final ids = scope.map((r) => r.id).toSet();
    setState(() {
      _items = _items.map((r) {
        return ids.contains(r.id)
            ? r.copyWith(done: true, clearLastNotified: true)
            : r;
      }).toList();
    });
    await _persistReminders();
    await NotificationService.instance.rescheduleAll(_items);
  }

  Future<void> _batchDelete() async {
    final scope = _currentScope;
    if (scope.isEmpty) {
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(const SnackBar(content: Text('当前没有提醒')));
      }
      return;
    }
    final confirmed = await showDeleteConfirm(
      context,
      title: '批量删除',
      content: '将删除当前列表的全部 ${scope.length} 条提醒，不可恢复。确定继续？',
    );
    if (!confirmed || !mounted) return;
    final ids = scope.map((r) => r.id).toSet();
    setState(() => _items.removeWhere((r) => ids.contains(r.id)));
    await _persistReminders();
    await NotificationService.instance.rescheduleAll(_items);
  }

  Future<void> _clearFinished() async {
    final finished = _items.where((r) => r.done).toList();
    if (finished.isEmpty) {
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(const SnackBar(content: Text('暂无已完成记录')));
      }
      return;
    }
    final confirmed = await showDeleteConfirm(
      context,
      title: '清除已完成',
      content: '将删除全部 ${finished.length} 条已完成提醒，确定继续？',
      confirmLabel: '清除',
    );
    if (!confirmed || !mounted) return;
    setState(() => _items.removeWhere((r) => r.done));
    await _persistReminders();
    await NotificationService.instance.rescheduleAll(_items);
  }

  Future<void> _addLedger(LedgerRecord record) async {
    setState(() => _ledgers.add(record));
    await _persistLedgers();
  }

  Future<void> _updateLedger(LedgerRecord record) async {
    setState(() {
      final index = _ledgers.indexWhere((e) => e.id == record.id);
      if (index >= 0) _ledgers[index] = record;
    });
    await _persistLedgers();
  }

  Future<void> _deleteLedger(LedgerRecord record) async {
    final confirmed = await showDeleteConfirm(
      context,
      title: '删除记账',
      content: '确定删除「${record.title}」${formatCents(record.amountCents)} 吗？',
    );
    if (!confirmed || !mounted) return;
    final index = _ledgers.indexWhere((e) => e.id == record.id);
    setState(() => _ledgers.removeWhere((e) => e.id == record.id));
    await _persistLedgers();
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('已删除「${record.title}」'),
        action: SnackBarAction(
          label: '撤销',
          onPressed: () async {
            setState(() {
              final at = index < 0 || index > _ledgers.length
                  ? _ledgers.length
                  : index;
              _ledgers.insert(at, record);
            });
            await _persistLedgers();
          },
        ),
      ),
    );
  }

  void _openLedgerEditor() async {
    final result = await Navigator.of(context).push<LedgerRecord>(
      MaterialPageRoute<LedgerRecord>(
        builder: (_) =>
            LedgerEditor(customCategories: _settings.customCategories),
      ),
    );
    if (result != null) await _addLedger(result);
  }

  void _openStats() {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => StatsScreen(
          reminders: _items,
          records: _ledgers,
          customCategories: _settings.customCategories,
        ),
      ),
    );
  }

  Future<void> _onAddPressed() async {
    // + 永远是「新增」：记账页记一笔，其余页新增提醒，不再跳统计页。
    if (_navIndex == 3) {
      _openLedgerEditor();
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
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        backgroundColor: CardPalette.bgFor(
          reminder.colorIndex,
          Theme.of(context).brightness,
        ),
        title: Row(
          children: [
            ReminderIcon(reminder: reminder, size: 40, emojiSize: 20),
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

  List<Reminder> _forCategory(ReminderCategory category) =>
      _items.where((r) => r.category == category).map((r) => r).toList();

  Widget _listPage(ReminderCategory? category) {
    final source = category == null ? _items : _forCategory(category);
    return ReminderListPage(
      items: source,
      timeFilter: _timeFilter,
      onTimeFilterChange: (value) => setState(() => _timeFilter = value),
      onEdit: _openEditor,
      onDelete: _delete,
      onToggleDone: _toggleDone,
      onDuplicate: _duplicate,
      onSnooze: _snooze,
      onRecordExpense: _recordExpense,
      searchQuery: _searchQuery,
      onSearchChange: (value) => setState(() => _searchQuery = value),
      showCategoryTag: category == null,
      emptyIcon: category == ReminderCategory.coupon
          ? Icons.local_offer_outlined
          : category == ReminderCategory.task
          ? Icons.push_pin_outlined
          : Icons.checklist_outlined,
      emptyHint: category == ReminderCategory.coupon
          ? '记下即将过期的券，到期前提醒你用掉'
          : category == ReminderCategory.task
          ? '记下要做的事，到期前提醒你'
          : '优惠券、事项、其他分类都在这里汇总',
      onAdd: () => _openEditor(),
    );
  }

  @override
  Widget build(BuildContext context) {
    final pending = _items.where((r) => !r.done).toList();
    final subtitle = switch (_navIndex) {
      0 =>
        '待办 ${pending.length} 条 · 7 天内到期 ${pending.where((r) => !r.isExpired && r.daysLeft <= 7).length} 条',
      1 =>
        '优惠券 · ${_forCategory(ReminderCategory.coupon).where((r) => !r.done).length} 张',
      2 =>
        '事项 · ${_forCategory(ReminderCategory.task).where((r) => !r.done).length} 件',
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
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.w700,
                color: context.ink,
              ),
            ),
            Text(
              subtitle,
              style: TextStyle(fontSize: 12, color: context.muted),
            ),
          ],
        ),
        actions: [
          PopupMenuButton<String>(
            onSelected: (value) {
              if (value == 'test') _testReminder();
              if (value == 'clear') _clearFinished();
              if (value == 'batchDone') _batchDone();
              if (value == 'batchDelete') _batchDelete();
            },
            itemBuilder: (context) => [
              const PopupMenuItem<String>(value: 'test', child: Text('预览提醒效果')),
              if (_navIndex <= 2) ...const [
                PopupMenuItem<String>(
                  value: 'batchDone',
                  child: Text('批量完成本页'),
                ),
                PopupMenuItem<String>(
                  value: 'batchDelete',
                  child: Text('批量删除本页'),
                ),
              ],
              const PopupMenuItem<String>(value: 'clear', child: Text('清除已完成')),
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
                      onUpdate: _updateLedger,
                      onDelete: _deleteLedger,
                      settings: _settings,
                      onSettingsChanged: _updateSettings,
                    ),
                    ProfileScreen(
                      reminders: _items,
                      records: _ledgers,
                      settings: _settings,
                      onOpenStats: _openStats,
                      onClearFinished: _clearFinished,
                      onRestored: _restoreData,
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
