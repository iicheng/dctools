import 'package:flutter/material.dart';

import '../services/local_storage.dart';

class NotesScreen extends StatefulWidget {
  const NotesScreen({super.key});

  @override
  State<NotesScreen> createState() => _NotesScreenState();
}

class _NotesScreenState extends State<NotesScreen> {
  final TextEditingController _titleController = TextEditingController();
  final TextEditingController _bodyController = TextEditingController();
  List<_Note> _notes = <_Note>[];
  String? _editingId;

  @override
  void initState() {
    super.initState();
    _loadNotes();
  }

  Future<void> _loadNotes() async {
    final rows = await LocalStorage.readList(LocalStorage.notesKey);
    if (!mounted) return;
    setState(() {
      _notes = rows.map(_Note.fromJson).toList();
    });
  }

  Future<void> _saveNotes() async {
    await LocalStorage.writeList(
      LocalStorage.notesKey,
      _notes.map((note) => note.toJson()).toList(),
    );
  }

  Future<void> _saveNote() async {
    final title = _titleController.text.trim();
    final body = _bodyController.text.trim();
    if (title.isEmpty) {
      _showMessage('请输入标题');
      return;
    }
    final now = DateTime.now().toString().substring(0, 16);
    setState(() {
      if (_editingId != null) {
        final index = _notes.indexWhere((note) => note.id == _editingId);
        if (index != -1) {
          _notes[index] = _Note(
            id: _editingId!,
            title: title,
            body: body,
            time: _notes[index].time,
          );
        }
      } else {
        _notes.add(
          _Note(
            id: DateTime.now().microsecondsSinceEpoch.toString(),
            title: title,
            body: body,
            time: now,
          ),
        );
      }
    });
    await _saveNotes();
    _clearEditor();
  }

  void _startEdit(_Note note) {
    setState(() {
      _editingId = note.id;
      _titleController.text = note.title;
      _bodyController.text = note.body;
    });
  }

  Future<void> _deleteNote(String id) async {
    setState(() {
      _notes.removeWhere((note) => note.id == id);
      if (_editingId == id) _clearEditor();
    });
    await _saveNotes();
  }

  void _clearEditor() {
    _editingId = null;
    _titleController.clear();
    _bodyController.clear();
  }

  void _showMessage(String text) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(text), duration: const Duration(seconds: 2)),
    );
  }

  @override
  void dispose() {
    _titleController.dispose();
    _bodyController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final reversed = _notes.reversed.toList();
    return Scaffold(
      appBar: AppBar(
        title: const Text('备忘录'),
        actions: [
          if (_editingId != null)
            TextButton(
              onPressed: () => setState(_clearEditor),
              child: const Text('取消编辑'),
            ),
        ],
      ),
      body: SafeArea(
        child: Column(
          children: [
            Expanded(
              child: reversed.isEmpty
                  ? const Center(
                      child: Text('还没有备忘录，在下方写一条吧',
                          style: TextStyle(color: Colors.grey)),
                    )
                  : ListView.separated(
                      padding: const EdgeInsets.all(12),
                      itemCount: reversed.length,
                      separatorBuilder: (_, __) => const Divider(height: 1),
                      itemBuilder: (context, index) {
                        final note = reversed[index];
                        return ListTile(
                          title: Text(note.title),
                          subtitle: Text(
                            '${note.time}${note.body.isEmpty ? '' : '\n${note.body}'}',
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                          ),
                          onTap: () => _startEdit(note),
                          trailing: IconButton(
                            icon: const Icon(Icons.delete_outline,
                                color: Colors.red),
                            onPressed: () => _deleteNote(note.id),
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
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  TextField(
                    controller: _titleController,
                    decoration: const InputDecoration(
                      labelText: '标题',
                      border: OutlineInputBorder(),
                      isDense: true,
                    ),
                  ),
                  const SizedBox(height: 8),
                  TextField(
                    controller: _bodyController,
                    maxLines: 2,
                    decoration: const InputDecoration(
                      labelText: '内容（可选）',
                      border: OutlineInputBorder(),
                      isDense: true,
                    ),
                  ),
                  const SizedBox(height: 8),
                  SizedBox(
                    width: double.infinity,
                    child: FilledButton(
                      onPressed: _saveNote,
                      child: Text(_editingId == null ? '保存' : '更新'),
                    ),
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

class _Note {
  const _Note({
    required this.id,
    required this.title,
    required this.body,
    required this.time,
  });

  final String id;
  final String title;
  final String body;
  final String time;

  Map<String, dynamic> toJson() => <String, dynamic>{
        'id': id,
        'title': title,
        'body': body,
        'time': time,
      };

  factory _Note.fromJson(Map<String, dynamic> json) => _Note(
        id: (json['id'] ?? '').toString(),
        title: (json['title'] ?? '').toString(),
        body: (json['body'] ?? '').toString(),
        time: (json['time'] ?? '').toString(),
      );
}
