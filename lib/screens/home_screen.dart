import 'package:flutter/material.dart';

import 'calculator_screen.dart';
import 'converter_screen.dart';
import 'notes_screen.dart';
import 'qr_screen.dart';
import 'todo_screen.dart';

class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final tools = <_ToolItem>[
      _ToolItem(
        icon: Icons.calculate_outlined,
        title: '计算器',
        subtitle: '四则运算与常用计算',
        color: Colors.indigo,
        builder: () => const CalculatorScreen(),
      ),
      _ToolItem(
        icon: Icons.sticky_note_2_outlined,
        title: '备忘录',
        subtitle: '本地保存，随时记录',
        color: Colors.orange,
        builder: () => const NotesScreen(),
      ),
      _ToolItem(
        icon: Icons.checklist_outlined,
        title: '待办清单',
        subtitle: '任务与完成状态',
        color: Colors.teal,
        builder: () => const TodoScreen(),
      ),
      _ToolItem(
        icon: Icons.swap_horiz_outlined,
        title: '单位换算',
        subtitle: '长度、重量、温度、数据',
        color: Colors.blue,
        builder: () => const ConverterScreen(),
      ),
      _ToolItem(
        icon: Icons.qr_code_2_outlined,
        title: '二维码生成',
        subtitle: '文字或链接生成二维码',
        color: Colors.purple,
        builder: () => const QrScreen(),
      ),
    ];

    return Scaffold(
      appBar: AppBar(
        title: const Text('本地工具箱'),
        centerTitle: true,
      ),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            Text(
              '全部工具（离线可用）',
              style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w600,
                  ),
            ),
            const SizedBox(height: 12),
            GridView.builder(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: 2,
                mainAxisSpacing: 12,
                crossAxisSpacing: 12,
                childAspectRatio: 1.25,
              ),
              itemCount: tools.length,
              itemBuilder: (context, index) {
                final tool = tools[index];
                return Card(
                  elevation: 0,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(16),
                    side: BorderSide(color: Colors.grey.shade300),
                  ),
                  child: InkWell(
                    borderRadius: BorderRadius.circular(16),
                    onTap: () {
                      Navigator.of(context).push(
                        MaterialPageRoute<void>(
                          builder: (_) => tool.builder(),
                        ),
                      );
                    },
                    child: Padding(
                      padding: const EdgeInsets.all(16),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          CircleAvatar(
                            backgroundColor: tool.color.withOpacity(0.12),
                            foregroundColor: tool.color,
                            child: Icon(tool.icon),
                          ),
                          const Spacer(),
                          Text(
                            tool.title,
                            style: const TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            tool.subtitle,
                            style: TextStyle(
                              fontSize: 12,
                              color: Colors.grey.shade600,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                );
              },
            ),
            const SizedBox(height: 20),
            const Center(
              child: Text(
                '数据仅保存在本机，不会上传',
                style: TextStyle(fontSize: 12, color: Colors.grey),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ToolItem {
  const _ToolItem({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.color,
    required this.builder,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final Color color;
  final Widget Function() builder;
}
