import 'package:flutter/material.dart';

/// 删除类动作的统一二次确认弹窗，防止点错。
///
/// 所有删除入口（单条、滑动、批量、记账、自定义分类、清除已完成）
/// 都先走这里；确认后执行删除，单条删除另外保留撤销 SnackBar 兜底。
Future<bool> showDeleteConfirm(
  BuildContext context, {
  required String title,
  required String content,
  String confirmLabel = '删除',
}) async {
  final confirmed = await showDialog<bool>(
    context: context,
    builder: (ctx) => AlertDialog(
      title: Text(title),
      content: Text(content),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(ctx).pop(false),
          child: const Text('取消'),
        ),
        FilledButton(
          style: FilledButton.styleFrom(backgroundColor: Colors.red.shade400),
          onPressed: () => Navigator.of(ctx).pop(true),
          child: Text(confirmLabel),
        ),
      ],
    ),
  );
  return confirmed == true;
}
