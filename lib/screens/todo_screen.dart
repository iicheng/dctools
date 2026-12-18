import 'package:flutter/material.dart';

import '../services/local_storage.dart';

class TodoScreen extends StatefulWidget {
  const TodoScreen({super.key});

  @override
  State<TodoScreen> createState() => _TodoScreenState();
}

class _TodoScreenState extends State<TodoScreen> {
  final TextEditingController _controller = TextEditingController();
  List<_Todo> _todos = <_Todo>[];
  String _filter = '全部';

  @override
  void initState() {
    super.initState();
    _loadTodos();
  }

  Future<void> _loadTodos() async {
    final rows = await LocalStorage.readList(LocalStorage.todosKey);
    if (!mounted) return;
    setState(() {
      _todos = rows.map(_Todo.fromJson).toList();
    });
  }

  Future<void> _saveTodos() async {
    await LocalStorage.writeList(
      LocalStorage.todosKey,
      _todos.map((todo) => todo.toJson()).toList(),
    );
  }

  Future<void> _addTodo() async {
    final title = _controller.text.trim();
    if (title.isEmpty) return;
    setState(() {
      _todos.add(
        _Todo(
          id: DateTime.now().microsecondsSinceEpoch.toString(),
          title: title,
          done: false,
        ),
      );
    });
    _controller.clear();
    await _saveTodos();
  }

  Future<void> _toggle(_Todo todo) async {
    setState(() {
      final index = _todos.indexWhere((item) => item.id == todo.id);
      if (index != -1) {
        _todos[index] = _Todo(
          id: todo.id,
          title: todo.title,
          done: !todo.done,
        );
      }
    });
    await _saveTodos();
  }

  Future<void> _delete(String id) async {
    setState(() {
      _todos.removeWhere((todo) => todo.id == id);
    });
    await _saveTodos();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final remaining = _todos.where((todo) => !todo.done).length;
    final visible = _todos.where((todo) {
      if (_filter == '未完成') return !todo.done;
      if (_filter == '已完成') return todo.done;
      return true;
    }).toList();

    return Scaffold(
      appBar: AppBar(title: const Text('待办清单')),
      body: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
              child: Row(
                children: [
                  Text('还剩 $remaining 项', style: const TextStyle(fontSize: 15)),
                  const Spacer(),
                  DropdownButton<String>(
                    value: _filter,
                    items: const ['全部', '未完成', '已完成']
                        .map((value) => DropdownMenuItem<String>(
                              value: value,
                              child: Text(value),
                            ))
                        .toList(),
                    onChanged: (value) {
                      if (value != null) setState(() => _filter = value);
                    },
                  ),
                ],
              ),
            ),
            Expanded(
              child: visible.isEmpty
                  ? const Center(
                      child: Text('暂无待办事项',
                          style: TextStyle(color: Colors.grey)),
                    )
                  : ListView.separated(
                      padding: const EdgeInsets.all(12),
                      itemCount: visible.length,
                      separatorBuilder: (_, __) => const Divider(height: 1),
                      itemBuilder: (context, index) {
                        final todo = visible[index];
                        return ListTile(
                          leading: Checkbox(
                            value: todo.done,
                            onChanged: (_) => _toggle(todo),
                          ),
                          title: Text(
                            todo.title,
                            style: TextStyle(
                              decoration: todo.done
                                  ? TextDecoration.lineThrough
                                  : TextDecoration.none,
                              color: todo.done ? Colors.grey : null,
                            ),
                          ),
                          trailing: IconButton(
                            icon: const Icon(Icons.delete_outline,
                                color: Colors.red),
                            onPressed: () => _delete(todo.id),
                          ),
                        );
                      },
                    ),
            ),
            Container(
              decoration: BoxDecoration(
                color: Theme.of(context).cardColor,
                border: Border(top: BorderSide(color: Colors.grey.shade300)),
              ),
              padding: const EdgeInsets.all(12),
              child: Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: _controller,
                      decoration: const InputDecoration(
                        labelText: '新增待办',
                        border: OutlineInputBorder(),
                        isDense: true,
                      ),
                      onSubmitted: (_) => _addTodo(),
                    ),
                  ),
                  const SizedBox(width: 8),
                  FilledButton(
                    onPressed: _addTodo,
                    child: const Text('添加'),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _Todo {
  const _Todo({
    required this.id,
    required this.title,
    required this.done,
  });

  final String id;
  final String title;
  final bool done;

  Map<String, dynamic> toJson() => <String, dynamic>{
        'id': id,
        'title': title,
        'done': done,
      };

  factory _Todo.fromJson(Map<String, dynamic> json) => _Todo(
        id: (json['id'] ?? '').toString(),
        title: (json['title'] ?? '').toString(),
        done: json['done'] == true,
      );
}
