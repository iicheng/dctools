import 'dart:convert';

import 'package:flutter/material.dart';

import '../models/reminder.dart';

/// 提醒图标：有自定义图片时显示图片（圆形裁切），否则回退 emoji。
/// 图片数据损坏时也回退 emoji，不让一张坏图拖垮整张卡片。
class ReminderIcon extends StatelessWidget {
  const ReminderIcon({
    super.key,
    required this.reminder,
    this.size = 46,
    this.emojiSize = 23,
  });

  final Reminder reminder;
  final double size;
  final double emojiSize;

  @override
  Widget build(BuildContext context) {
    final base64 = reminder.iconImageBase64;
    Widget content;
    if (base64 != null && base64.isNotEmpty) {
      content = Image.memory(
        base64Decode(base64),
        width: size,
        height: size,
        fit: BoxFit.cover,
        gaplessPlayback: true,
        errorBuilder: (context, error, stack) =>
            Text(reminder.emoji, style: TextStyle(fontSize: emojiSize)),
      );
    } else {
      content = Text(reminder.emoji, style: TextStyle(fontSize: emojiSize));
    }
    return Semantics(
      label: base64 == null ? '图标 ${reminder.emoji}' : '自定义图片图标',
      child: Container(
        width: size,
        height: size,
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
        clipBehavior: Clip.antiAlias,
        alignment: Alignment.center,
        child: content,
      ),
    );
  }
}
