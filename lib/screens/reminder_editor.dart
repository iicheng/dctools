import 'package:flutter/material.dart';

import '../models/reminder.dart';
import '../theme.dart';

/// 新增 / 编辑一条券或事项的到期提醒。
class ReminderEditor extends StatefulWidget {
  const ReminderEditor({super.key, this.reminder});

  final Reminder? reminder;

  @override
  State<ReminderEditor> createState() => _ReminderEditorState();
}

class _ReminderEditorState extends State<ReminderEditor> {
  late final TextEditingController _titleController;
  late final TextEditingController _noteController;
  late DateTime _expireAt;
  late ReminderCategory _category;
  late ReminderRepeat _repeatMode;
  late int _hour;
  late int _minute;
  late String _emoji;
  late int _colorIndex;

  @override
  void initState() {
    super.initState();
    final existing = widget.reminder;
    _titleController = TextEditingController(text: existing?.title ?? '');
    _noteController = TextEditingController(text: existing?.note ?? '');
    _category = existing?.category ?? ReminderCategory.coupon;
    _emoji = existing?.emoji ?? _category.defaultEmoji;
    _colorIndex = existing?.colorIndex ?? 0;
    _repeatMode = existing?.repeatMode ?? ReminderRepeat.daily;
    _hour = existing?.remindHour ?? 9;
    _minute = existing?.remindMinute ?? 0;
    _expireAt = existing?.expireAt ?? DateTime.now()
        .add(const Duration(days: 7))
        .copyWith(hour: 23, minute: 59);
  }

  @override
  void dispose() {
    _titleController.dispose();
    _noteController.dispose();
    super.dispose();
  }

  void _setCategory(ReminderCategory category) {
    setState(() {
      _category = category;
      _emoji = category.defaultEmoji;
    });
  }

  Future<void> _pickExpireDate() async {
    final now = DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: _expireAt.isBefore(now) ? now : _expireAt,
      firstDate: DateTime(now.year - 1),
      lastDate: DateTime(now.year + 5),
    );
    if (picked == null) return;
    setState(() {
      _expireAt = DateTime(
        picked.year,
        picked.month,
        picked.day,
        _expireAt.hour,
        _expireAt.minute,
      );
    });
  }

  Future<void> _pickExpireTime() async {
    final picked = await showTimePicker(
      context: context,
      initialTime: TimeOfDay.fromDateTime(_expireAt),
    );
    if (picked == null) return;
    setState(() {
      _expireAt = DateTime(
        _expireAt.year,
        _expireAt.month,
        _expireAt.day,
        picked.hour,
        picked.minute,
      );
    });
  }

  Future<void> _pickRemindTime() async {
    final picked = await showTimePicker(
      context: context,
      initialTime: TimeOfDay(hour: _hour, minute: _minute),
    );
    if (picked == null) return;
    setState(() {
      _hour = picked.hour;
      _minute = picked.minute;
    });
  }

  void _quickExpire(int days) {
    setState(() {
      _expireAt = DateTime.now()
          .add(Duration(days: days))
          .copyWith(hour: 23, minute: 59);
    });
  }

  void _save() {
    final title = _titleController.text.trim();
    if (title.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('请先填写标题')),
      );
      return;
    }
    final existing = widget.reminder;
    final result = Reminder(
      id: existing?.id ?? DateTime.now().microsecondsSinceEpoch.toString(),
      title: title,
      note: _noteController.text.trim(),
      category: _category,
      emoji: _emoji,
      colorIndex: _colorIndex,
      expireAt: _expireAt,
      repeatMode: _repeatMode,
      remindHour: _hour,
      remindMinute: _minute,
      createdAt: existing?.createdAt ?? DateTime.now(),
      lastNotifiedAt: null,
      done: existing?.done ?? false,
    );
    Navigator.of(context).pop<Reminder>(result);
  }

  Widget _sectionTitle(String text) => Padding(
        padding: const EdgeInsets.only(bottom: 10),
        child: Text(
          text,
          style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
        ),
      );

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(
        title: Text(widget.reminder == null ? '新增提醒' : '编辑提醒'),
        centerTitle: true,
        actions: [
          IconButton(
            icon: const Icon(Icons.check),
            tooltip: '保存',
            onPressed: _save,
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 32),
        children: [
          _sectionTitle('选个图标'),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: CardPalette.emojis.map((emoji) {
              final selected = emoji == _emoji;
              return GestureDetector(
                onTap: () => setState(() => _emoji = emoji),
                child: Container(
                  width: 44,
                  height: 44,
                  decoration: BoxDecoration(
                    color: selected
                        ? theme.colorScheme.primaryContainer
                        : Colors.grey.shade100,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(
                      color: selected
                          ? theme.colorScheme.primary
                          : Colors.grey.shade300,
                      width: selected ? 2 : 1,
                    ),
                  ),
                  alignment: Alignment.center,
                  child: Text(emoji, style: const TextStyle(fontSize: 22)),
                ),
              );
            }).toList(),
          ),
          const SizedBox(height: 24),
          _sectionTitle('内容'),
          TextField(
            controller: _titleController,
            autofocus: true,
            style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w600),
            decoration: InputDecoration(
              hintText: '例如：星巴克买一送一券',
              filled: true,
              fillColor: Colors.grey.shade50,
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(14),
                borderSide: BorderSide(color: Colors.grey.shade300),
              ),
            ),
          ),
          const SizedBox(height: 10),
          TextField(
            controller: _noteController,
            maxLines: 3,
            decoration: InputDecoration(
              hintText: '备注（可选），提醒时一并显示',
              filled: true,
              fillColor: Colors.grey.shade50,
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(14),
                borderSide: BorderSide(color: Colors.grey.shade300),
              ),
            ),
          ),
          const SizedBox(height: 24),
          _sectionTitle('分类'),
          Wrap(
            spacing: 8,
            children: ReminderCategory.values.map((category) {
              return ChoiceChip(
                label: Text(category.label),
                selected: _category == category,
                onSelected: (_) => _setCategory(category),
              );
            }).toList(),
          ),
          const SizedBox(height: 24),
          _sectionTitle('到期时间'),
          Card(
            elevation: 0,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(14),
              side: BorderSide(color: Colors.grey.shade300),
            ),
            child: Column(
              children: [
                ListTile(
                  leading: const Icon(Icons.event_outlined),
                  title: const Text('日期'),
                  trailing: Text(
                    '${_expireAt.year}-${_expireAt.month.toString().padLeft(2, '0')}-${_expireAt.day.toString().padLeft(2, '0')}',
                    style: const TextStyle(fontWeight: FontWeight.w500),
                  ),
                  onTap: _pickExpireDate,
                ),
                const Divider(height: 1),
                ListTile(
                  leading: const Icon(Icons.schedule_outlined),
                  title: const Text('时间'),
                  trailing: Text(
                    '${_expireAt.hour.toString().padLeft(2, '0')}:${_expireAt.minute.toString().padLeft(2, '0')}',
                    style: const TextStyle(fontWeight: FontWeight.w500),
                  ),
                  onTap: _pickExpireTime,
                ),
              ],
            ),
          ),
          const SizedBox(height: 10),
          Wrap(
            spacing: 8,
            children: [
              ActionChip(
                label: const Text('3 天后'),
                onPressed: () => _quickExpire(3),
              ),
              ActionChip(
                label: const Text('7 天后'),
                onPressed: () => _quickExpire(7),
              ),
              ActionChip(
                label: const Text('1 个月后'),
                onPressed: () => _quickExpire(30),
              ),
            ],
          ),
          const SizedBox(height: 24),
          _sectionTitle('提醒频率'),
          Wrap(
            spacing: 8,
            runSpacing: 4,
            children: ReminderRepeat.values.map((mode) {
              return ChoiceChip(
                label: Text(mode.label),
                selected: _repeatMode == mode,
                onSelected: (_) => setState(() => _repeatMode = mode),
              );
            }).toList(),
          ),
          const SizedBox(height: 8),
          ListTile(
            contentPadding: EdgeInsets.zero,
            leading: const Icon(Icons.alarm_outlined),
            title: const Text('每天几点提醒'),
            trailing: Text(
              '${_hour.toString().padLeft(2, '0')}:${_minute.toString().padLeft(2, '0')}',
              style: const TextStyle(fontWeight: FontWeight.w500),
            ),
            onTap: _pickRemindTime,
          ),
          const SizedBox(height: 24),
          _sectionTitle('卡片颜色'),
          Wrap(
            spacing: 12,
            children: List.generate(CardPalette.backgrounds.length, (index) {
              final selected = _colorIndex == index;
              return GestureDetector(
                onTap: () => setState(() => _colorIndex = index),
                child: Container(
                  width: 32,
                  height: 32,
                  decoration: BoxDecoration(
                    color: CardPalette.bg(index),
                    shape: BoxShape.circle,
                    border: Border.all(
                      color: CardPalette.accent(index),
                      width: selected ? 3 : 1,
                    ),
                  ),
                ),
              );
            }),
          ),
        ],
      ),
    );
  }
}
