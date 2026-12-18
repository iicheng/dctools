import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';

import 'glass.dart';

/// iOS 闹钟风格的滚轮选择器（底部弹出玻璃面板）。
/// 返回选中的索引，取消返回 null。
Future<int?> showWheelPicker({
  required BuildContext context,
  required List<String> items,
  required int initialIndex,
  required String title,
}) {
  return showModalBottomSheet<int>(
    context: context,
    backgroundColor: Colors.transparent,
    isScrollControlled: true,
    builder: (ctx) => _WheelSheet(
      items: items,
      initialIndex: initialIndex,
      title: title,
    ),
  );
}

class _WheelSheet extends StatefulWidget {
  const _WheelSheet({
    required this.items,
    required this.initialIndex,
    required this.title,
  });

  final List<String> items;
  final int initialIndex;
  final String title;

  @override
  State<_WheelSheet> createState() => _WheelSheetState();
}

class _WheelSheetState extends State<_WheelSheet> {
  late FixedExtentScrollController _controller;
  int _selected = 0;

  @override
  void initState() {
    super.initState();
    _selected = widget.initialIndex.clamp(0, widget.items.length - 1);
    _controller = FixedExtentScrollController(initialItem: _selected);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 20),
      child: GlassCard(
        padding: const EdgeInsets.fromLTRB(12, 12, 12, 10),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                TextButton(
                  onPressed: () => Navigator.of(context).pop(),
                  child: const Text('取消'),
                ),
                Text(
                  widget.title,
                  style: const TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w600,
                    color: Color(0xFF2B5D78),
                  ),
                ),
                TextButton(
                  onPressed: () => Navigator.of(context).pop<int>(_selected),
                  child: const Text('完成'),
                ),
              ],
            ),
            SizedBox(
              height: 200,
              child: CupertinoPicker(
                magnification: 1.25,
                squeeze: 1.1,
                useMagnifier: true,
                itemExtent: 42,
                scrollController: _controller,
                onSelectedItemChanged: (index) {
                  setState(() => _selected = index);
                },
                children: widget.items
                    .map(
                      (text) => Center(
                        child: Text(
                          text,
                          style: const TextStyle(
                            fontSize: 21,
                            color: Color(0xFF244C60),
                          ),
                        ),
                      ),
                    )
                    .toList(),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// 日期滚轮（年 / 月 / 日 三列）。
Future<DateTime?> showWheelDate({
  required BuildContext context,
  required DateTime initial,
}) async {
  final now = DateTime.now();
  final years = List<int>.generate(8, (i) => now.year - 1 + i);
  final months = List<int>.generate(12, (i) => i + 1);
  final days = List<int>.generate(31, (i) => i + 1);

  var year = initial.year;
  var month = initial.month;
  var day = initial.day;

  final picked = await showModalBottomSheet<List<int>>(
    context: context,
    backgroundColor: Colors.transparent,
    isScrollControlled: true,
    builder: (ctx) => _TripleWheelSheet(
      title: '选择到期日期',
      columns: <List<String>>[
        years.map((e) => '$e 年').toList(),
        months.map((e) => '$e 月').toList(),
        days.map((e) => '$e 日').toList(),
      ],
      initials: <int>[
        years.indexOf(year).clamp(0, years.length - 1),
        month - 1,
        day - 1,
      ],
    ),
  );
  if (picked == null) return null;
  year = years[picked[0].clamp(0, years.length - 1)];
  month = months[picked[1].clamp(0, 11)];
  final maxDay = DateTime(year, month + 1, 0).day;
  day = days[picked[2].clamp(0, maxDay - 1)].clamp(1, maxDay);
  return DateTime(year, month, day, initial.hour, initial.minute);
}

/// 时间滚轮（时 / 分 两列），仿 iOS 闹钟。
Future<TimeOfDay?> showWheelTime({
  required BuildContext context,
  required TimeOfDay initial,
}) async {
  final hours = List<int>.generate(24, (i) => i);
  final minutes = List<int>.generate(60, (i) => i);

  final picked = await showModalBottomSheet<List<int>>(
    context: context,
    backgroundColor: Colors.transparent,
    isScrollControlled: true,
    builder: (ctx) => _TripleWheelSheet(
      title: '选择提醒时间',
      columns: <List<String>>[
        hours.map((e) => e.toString().padLeft(2, '0')).toList(),
        minutes.map((e) => e.toString().padLeft(2, '0')).toList(),
      ],
      initials: <int>[initial.hour, initial.minute],
    ),
  );
  if (picked == null) return null;
  return TimeOfDay(
    hour: hours[picked[0].clamp(0, 23)],
    minute: minutes[picked[1].clamp(0, 59)],
  );
}

class _TripleWheelSheet extends StatefulWidget {
  const _TripleWheelSheet({
    required this.title,
    required this.columns,
    required this.initials,
  });

  final String title;
  final List<List<String>> columns;
  final List<int> initials;

  @override
  State<_TripleWheelSheet> createState() => _TripleWheelSheetState();
}

class _TripleWheelSheetState extends State<_TripleWheelSheet> {
  late List<FixedExtentScrollController> _controllers;
  late List<int> _selected;

  @override
  void initState() {
    super.initState();
    _selected = List<int>.from(widget.initials);
    _controllers = widget.columns
        .asMap()
        .entries
        .map(
          (entry) => FixedExtentScrollController(
            initialItem: _selected[entry.key].clamp(
              0,
              entry.value.length - 1,
            ),
          ),
        )
        .toList();
  }

  @override
  void dispose() {
    for (final controller in _controllers) {
      controller.dispose();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 20),
      child: GlassCard(
        padding: const EdgeInsets.fromLTRB(12, 12, 12, 10),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                TextButton(
                  onPressed: () => Navigator.of(context).pop(),
                  child: const Text('取消'),
                ),
                Text(
                  widget.title,
                  style: const TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w600,
                    color: Color(0xFF2B5D78),
                  ),
                ),
                TextButton(
                  onPressed: () => Navigator.of(context).pop<List<int>>(_selected),
                  child: const Text('完成'),
                ),
              ],
            ),
            SizedBox(
              height: 190,
              child: Row(
                children: widget.columns.asMap().entries.map((entry) {
                  final index = entry.key;
                  final items = entry.value;
                  return Expanded(
                    child: CupertinoPicker(
                      magnification: 1.2,
                      squeeze: 1.05,
                      useMagnifier: true,
                      itemExtent: 42,
                      scrollController: _controllers[index],
                      onSelectedItemChanged: (value) {
                        setState(() => _selected[index] = value);
                      },
                      children: items
                          .map(
                            (text) => Center(
                              child: Text(
                                text,
                                style: const TextStyle(
                                  fontSize: 20,
                                  color: Color(0xFF244C60),
                                ),
                              ),
                            ),
                          )
                          .toList(),
                    ),
                  );
                }).toList(),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
