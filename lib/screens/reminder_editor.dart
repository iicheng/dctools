import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../models/reminder.dart';
import '../theme.dart';
import '../widgets/glass.dart';
import '../widgets/reminder_icon.dart';
import '../widgets/wheel_picker.dart';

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
  String? _iconImageBase64;
  bool _pickingImage = false;
  bool _titleError = false;
  late int _colorIndex;
  late List<int> _leadMinutes;

  @override
  void initState() {
    super.initState();
    final existing = widget.reminder;
    _titleController = TextEditingController(text: existing?.title ?? '')
      ..addListener(() {
        if (mounted) {
          setState(() {
            if (_titleController.text.trim().isNotEmpty) _titleError = false;
          });
        }
      });
    _noteController = TextEditingController(text: existing?.note ?? '');
    _category = existing?.category ?? ReminderCategory.coupon;
    _emoji = existing?.emoji ?? _category.defaultEmoji;
    _iconImageBase64 = existing?.iconImageBase64;
    _colorIndex = existing?.colorIndex ?? 0;
    _repeatMode = existing?.repeatMode ?? ReminderRepeat.once;
    _hour = existing?.remindHour ?? 9;
    _minute = existing?.remindMinute ?? 0;
    _leadMinutes = List<int>.from(existing?.leadMinutes ?? <int>[0]);
    _expireAt =
        existing?.expireAt ??
        DateTime.now()
            .add(const Duration(days: 7))
            .copyWith(hour: 23, minute: 59);
    if (existing == null) _loadLastChoices();
  }

  /// 新增时沿用上次的分类/颜色/提醒时间/频率，少点几下。
  Future<void> _loadLastChoices() async {
    final prefs = await SharedPreferences.getInstance();
    if (!mounted) return;
    setState(() {
      final category = prefs.getString('editor.category');
      if (category != null) {
        _category = ReminderCategory.values.firstWhere(
          (e) => e.name == category,
          orElse: () => _category,
        );
        _emoji = prefs.getString('editor.emoji') ?? _category.defaultEmoji;
      }
      _colorIndex = prefs.getInt('editor.colorIndex') ?? _colorIndex;
      _hour = prefs.getInt('editor.hour') ?? _hour;
      _minute = prefs.getInt('editor.minute') ?? _minute;
      final repeat = prefs.getString('editor.repeat');
      if (repeat != null) {
        _repeatMode = ReminderRepeat.values.firstWhere(
          (e) => e.name == repeat,
          orElse: () => _repeatMode,
        );
      }
    });
  }

  Future<void> _rememberChoices() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('editor.category', _category.name);
    await prefs.setString('editor.emoji', _emoji);
    await prefs.setInt('editor.colorIndex', _colorIndex);
    await prefs.setInt('editor.hour', _hour);
    await prefs.setInt('editor.minute', _minute);
    await prefs.setString('editor.repeat', _repeatMode.name);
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
      // 只在当前是某个分类的默认 emoji 时才跟随切换，
      // 用户自己选的 emoji / 上传的图片不被覆盖。
      final defaults = ReminderCategory.values.map((e) => e.defaultEmoji);
      if (_iconImageBase64 == null && defaults.contains(_emoji)) {
        _emoji = category.defaultEmoji;
      }
    });
  }

  /// 从相册选一张图做图标：压到 256px 缩略图后存 base64，
  /// 随记录进本地存储与备份，覆盖安装/换机恢复都不丢。
  Future<void> _pickIconImage() async {
    if (_pickingImage) return;
    setState(() => _pickingImage = true);
    try {
      final picked = await ImagePicker().pickImage(
        source: ImageSource.gallery,
        maxWidth: 256,
        maxHeight: 256,
        imageQuality: 72,
      );
      if (picked == null) return;
      final bytes = await picked.readAsBytes();
      if (!mounted) return;
      // 兜底：异常大的图不存，避免撑爆 shared_preferences。
      if (bytes.length > 512 * 1024) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(const SnackBar(content: Text('这张图片太大了，换一张小一点的试试')));
        return;
      }
      setState(() => _iconImageBase64 = base64Encode(bytes));
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(const SnackBar(content: Text('选图失败，请重试')));
      }
    } finally {
      if (mounted) setState(() => _pickingImage = false);
    }
  }

  Future<void> _pickExpireDate() async {
    final picked = await showWheelDate(context: context, initial: _expireAt);
    if (picked == null) return;
    setState(() => _expireAt = picked);
  }

  Future<void> _pickExpireTime() async {
    final picked = await showWheelTime(
      context: context,
      initial: TimeOfDay(hour: _expireAt.hour, minute: _expireAt.minute),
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
    final picked = await showWheelTime(
      context: context,
      initial: TimeOfDay(hour: _hour, minute: _minute),
    );
    if (picked == null) return;
    setState(() {
      _hour = picked.hour;
      _minute = picked.minute;
    });
  }

  void _toggleLead(int minutes) {
    setState(() {
      if (_leadMinutes.contains(minutes)) {
        // 至少保留一个提醒点
        if (_leadMinutes.length > 1) {
          _leadMinutes.remove(minutes);
        }
      } else {
        _leadMinutes.add(minutes);
        _leadMinutes.sort();
      }
    });
  }

  void _quickExpire(int days) {
    setState(() {
      _expireAt = DateTime.now()
          .add(Duration(days: days))
          .copyWith(hour: 23, minute: 59);
    });
  }

  void _quickExpireMonthEnd() {
    final now = DateTime.now();
    setState(() {
      _expireAt = DateTime(now.year, now.month + 1, 0, 23, 59);
    });
  }

  Future<void> _save() async {
    final title = _titleController.text.trim();
    if (title.isEmpty) {
      setState(() => _titleError = true);
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('请先填写标题')));
      return;
    }
    final existing = widget.reminder;
    final result = Reminder(
      id: existing?.id ?? DateTime.now().microsecondsSinceEpoch.toString(),
      title: title,
      note: _noteController.text.trim(),
      category: _category,
      emoji: _emoji,
      iconImageBase64: _iconImageBase64,
      colorIndex: _colorIndex,
      expireAt: _expireAt,
      repeatMode: _repeatMode,
      remindHour: _hour,
      remindMinute: _minute,
      leadMinutes: List<int>.from(_leadMinutes),
      createdAt: existing?.createdAt ?? DateTime.now(),
      lastNotifiedAt: null,
      snoozeUntil: existing?.snoozeUntil,
      done: existing?.done ?? false,
    );
    await _rememberChoices();
    if (mounted) Navigator.of(context).pop<Reminder>(result);
  }

  Widget _sectionTitle(String text, {IconData? icon}) => Padding(
    padding: const EdgeInsets.only(bottom: 10, top: 2),
    child: Row(
      children: [
        if (icon != null) ...[
          Icon(icon, size: 16, color: const Color(0xFF4C8AA8)),
          const SizedBox(width: 6),
        ],
        Text(
          text,
          style: TextStyle(
            fontSize: 13,
            fontWeight: FontWeight.w700,
            color: context.ink,
          ),
        ),
      ],
    ),
  );

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      extendBodyBehindAppBar: true,
      appBar: AppBar(
        centerTitle: true,
        backgroundColor: Colors.transparent,
        elevation: 0,
        title: Text(
          widget.reminder == null ? '新增提醒' : '编辑提醒',
          style: const TextStyle(fontWeight: FontWeight.w600),
        ),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new_rounded),
          onPressed: () => Navigator.of(context).pop(),
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.check_rounded),
            tooltip: '保存',
            onPressed: _save,
          ),
        ],
      ),
      body: GlassBackground(
        child: SafeArea(
          child: ListView(
            padding: const EdgeInsets.fromLTRB(16, 76, 16, 32),
            children: [
              _previewCard(),
              const SizedBox(height: 16),
              GlassCard(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _sectionTitle('内容', icon: Icons.edit_note_rounded),
                    TextField(
                      controller: _titleController,
                      autofocus: widget.reminder == null,
                      textInputAction: TextInputAction.next,
                      style: const TextStyle(
                        fontSize: 17,
                        fontWeight: FontWeight.w600,
                      ),
                      decoration: glassInputDecoration(
                        '例如：星巴克买一送一券',
                        icon: Icons.title_rounded,
                      ).copyWith(errorText: _titleError ? '标题不能为空' : null),
                    ),
                    const SizedBox(height: 10),
                    TextField(
                      controller: _noteController,
                      maxLines: 3,
                      textInputAction: TextInputAction.done,
                      decoration: glassInputDecoration(
                        '备注（可选），提醒时一并显示',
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
                    _sectionTitle('选个图标', icon: Icons.emoji_emotions_outlined),
                    Row(
                      children: [
                        ReminderIcon(
                          reminder: Reminder(
                            id: 'preview',
                            title: '',
                            note: '',
                            category: _category,
                            emoji: _emoji,
                            iconImageBase64: _iconImageBase64,
                            colorIndex: _colorIndex,
                            expireAt: _expireAt,
                            repeatMode: _repeatMode,
                            remindHour: _hour,
                            remindMinute: _minute,
                            createdAt: DateTime.now(),
                          ),
                          size: 52,
                          emojiSize: 26,
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Text(
                            _iconImageBase64 == null
                                ? '可以用 emoji，也可以上传一张图片做图标'
                                : '已使用上传的图片做图标',
                            style: TextStyle(
                              fontSize: 12.5,
                              color: context.muted,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        Semantics(
                          button: true,
                          label: '上传图片做图标',
                          child: GestureDetector(
                            onTap: _pickIconImage,
                            child: AnimatedContainer(
                              duration: const Duration(milliseconds: 180),
                              width: 44,
                              height: 44,
                              decoration: BoxDecoration(
                                color: _iconImageBase64 != null
                                    ? const Color(0xFFDCEFF8)
                                    : Colors.white.withValues(alpha: 0.55),
                                borderRadius: BorderRadius.circular(14),
                                border: Border.all(
                                  color: _iconImageBase64 != null
                                      ? const Color(0xFF5AA6C8)
                                      : Colors.white.withValues(alpha: 0.9),
                                  width: _iconImageBase64 != null ? 2 : 1,
                                ),
                              ),
                              alignment: Alignment.center,
                              child: _pickingImage
                                  ? const SizedBox(
                                      width: 18,
                                      height: 18,
                                      child: CircularProgressIndicator(
                                        strokeWidth: 2,
                                      ),
                                    )
                                  : const Icon(
                                      Icons.add_photo_alternate_outlined,
                                      size: 22,
                                      color: Color(0xFF4C8AA8),
                                    ),
                            ),
                          ),
                        ),
                        ...CardPalette.emojis.map((emoji) {
                          final selected =
                              _iconImageBase64 == null && emoji == _emoji;
                          return GestureDetector(
                            onTap: () => setState(() {
                              _emoji = emoji;
                              _iconImageBase64 = null;
                            }),
                            child: AnimatedContainer(
                              duration: const Duration(milliseconds: 180),
                              width: 44,
                              height: 44,
                              decoration: BoxDecoration(
                                color: selected
                                    ? const Color(0xFFDCEFF8)
                                    : Colors.white.withValues(alpha: 0.55),
                                borderRadius: BorderRadius.circular(14),
                                border: Border.all(
                                  color: selected
                                      ? const Color(0xFF5AA6C8)
                                      : Colors.white.withValues(alpha: 0.9),
                                  width: selected ? 2 : 1,
                                ),
                              ),
                              alignment: Alignment.center,
                              child: Text(
                                emoji,
                                style: const TextStyle(fontSize: 22),
                              ),
                            ),
                          );
                        }),
                      ],
                    ),
                    if (_iconImageBase64 != null)
                      Align(
                        alignment: Alignment.centerLeft,
                        child: TextButton.icon(
                          onPressed: () =>
                              setState(() => _iconImageBase64 = null),
                          icon: const Icon(Icons.restart_alt_rounded, size: 16),
                          label: const Text('移除图片，恢复 emoji'),
                        ),
                      ),
                    const SizedBox(height: 18),
                    _sectionTitle('分类', icon: Icons.category_outlined),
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
                    const SizedBox(height: 18),
                    _sectionTitle('卡片颜色', icon: Icons.palette_outlined),
                    Wrap(
                      spacing: 12,
                      children: List.generate(CardPalette.backgrounds.length, (
                        index,
                      ) {
                        final selected = _colorIndex == index;
                        return Semantics(
                          button: true,
                          selected: selected,
                          label: '卡片颜色 ${index + 1}',
                          child: GestureDetector(
                            onTap: () => setState(() => _colorIndex = index),
                            child: SizedBox(
                              width: 44,
                              height: 44,
                              child: Center(
                                child: AnimatedContainer(
                                  duration: const Duration(milliseconds: 180),
                                  width: 34,
                                  height: 34,
                                  decoration: BoxDecoration(
                                    color: CardPalette.bg(index),
                                    shape: BoxShape.circle,
                                    border: Border.all(
                                      color: CardPalette.accent(index),
                                      width: selected ? 3 : 1,
                                    ),
                                    boxShadow: selected
                                        ? <BoxShadow>[
                                            BoxShadow(
                                              color: CardPalette.accent(
                                                index,
                                              ).withValues(alpha: 0.4),
                                              blurRadius: 10,
                                            ),
                                          ]
                                        : null,
                                  ),
                                ),
                              ),
                            ),
                          ),
                        );
                      }),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),
              GlassCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _sectionTitle('到期时间（上下滑动选择）', icon: Icons.event_rounded),
                    _timeTile(
                      icon: Icons.calendar_month_rounded,
                      label: '日期',
                      value:
                          '${_expireAt.year}年${_expireAt.month}月${_expireAt.day}日',
                      onTap: _pickExpireDate,
                    ),
                    const Divider(height: 1),
                    _timeTile(
                      icon: Icons.schedule_rounded,
                      label: '时间',
                      value:
                          '${_expireAt.hour.toString().padLeft(2, '0')}:${_expireAt.minute.toString().padLeft(2, '0')}',
                      onTap: _pickExpireTime,
                    ),
                    const SizedBox(height: 12),
                    Wrap(
                      spacing: 8,
                      children: [
                        ActionChip(
                          label: const Text('明天'),
                          onPressed: () => _quickExpire(1),
                        ),
                        ActionChip(
                          label: const Text('3 天后'),
                          onPressed: () => _quickExpire(3),
                        ),
                        ActionChip(
                          label: const Text('7 天后'),
                          onPressed: () => _quickExpire(7),
                        ),
                        ActionChip(
                          label: const Text('月底'),
                          onPressed: _quickExpireMonthEnd,
                        ),
                        ActionChip(
                          label: const Text('1 个月后'),
                          onPressed: () => _quickExpire(30),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              if (_expireAt.isBefore(DateTime.now())) ...[
                const SizedBox(height: 10),
                Row(
                  children: [
                    Icon(
                      Icons.warning_amber_rounded,
                      size: 16,
                      color: Colors.orange.shade700,
                    ),
                    const SizedBox(width: 6),
                    Expanded(
                      child: Text(
                        '到期时间已过去，保存后会直接显示为已过期',
                        style: TextStyle(
                          fontSize: 12.5,
                          color: Colors.orange.shade700,
                        ),
                      ),
                    ),
                  ],
                ),
              ],
              const SizedBox(height: 16),
              GlassCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _sectionTitle('到期前提醒（可多选）', icon: Icons.alarm_rounded),
                    Wrap(
                      spacing: 8,
                      runSpacing: 6,
                      children: LeadTime.options.map((option) {
                        final selected = _leadMinutes.contains(option.minutes);
                        return FilterChip(
                          label: Text(option.label),
                          selected: selected,
                          onSelected: (_) => _toggleLead(option.minutes),
                        );
                      }).toList(),
                    ),
                    const SizedBox(height: 16),
                    _sectionTitle('重复频率', icon: Icons.repeat_rounded),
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
                    _timeTile(
                      icon: Icons.notifications_active_outlined,
                      label: '重复提醒时间',
                      value:
                          '${_hour.toString().padLeft(2, '0')}:${_minute.toString().padLeft(2, '0')}',
                      onTap: _pickRemindTime,
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 20),
            ],
          ),
        ),
      ),
      bottomNavigationBar: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
          child: GlassButton(
            label: widget.reminder == null ? '保存提醒' : '保存修改',
            icon: Icons.check_rounded,
            primary: true,
            expanded: true,
            onPressed: _save,
          ),
        ),
      ),
    );
  }

  /// 顶部实时预览：改图标/颜色/标题时立刻看到卡片长什么样。
  Widget _previewCard() {
    final title = _titleController.text.trim();
    return GlassCard(
      tint: CardPalette.bgFor(
        _colorIndex,
        Theme.of(context).brightness,
      ).withValues(alpha: 0.55),
      borderColor: CardPalette.border(_colorIndex).withValues(alpha: 0.65),
      padding: const EdgeInsets.all(14),
      child: Row(
        children: [
          ReminderIcon(
            reminder: Reminder(
              id: 'preview',
              title: title,
              note: '',
              category: _category,
              emoji: _emoji,
              iconImageBase64: _iconImageBase64,
              colorIndex: _colorIndex,
              expireAt: _expireAt,
              repeatMode: _repeatMode,
              remindHour: _hour,
              remindMinute: _minute,
              createdAt: DateTime.now(),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title.isEmpty ? '标题预览' : title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 15.5,
                    fontWeight: FontWeight.w700,
                    color: title.isEmpty ? context.muted : context.ink,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  '${_category.label} · ${_expireAt.month}月${_expireAt.day}日到期',
                  style: TextStyle(fontSize: 12.5, color: context.muted),
                ),
              ],
            ),
          ),
          GlassTag(text: '预览'),
        ],
      ),
    );
  }

  Widget _timeTile({
    required IconData icon,
    required String label,
    required String value,
    required VoidCallback onTap,
  }) {
    return ListTile(
      contentPadding: EdgeInsets.zero,
      leading: Icon(icon, color: const Color(0xFF4C8AA8)),
      title: Text(label, style: const TextStyle(fontSize: 14)),
      trailing: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(value, style: const TextStyle(fontWeight: FontWeight.w600)),
          const SizedBox(width: 4),
          const Icon(
            Icons.keyboard_arrow_down_rounded,
            color: Color(0xFF4C8AA8),
          ),
        ],
      ),
      onTap: onTap,
    );
  }
}
