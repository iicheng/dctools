import 'package:flutter/material.dart';
import 'package:qr_flutter/qr_flutter.dart';

class QrScreen extends StatefulWidget {
  const QrScreen({super.key});

  @override
  State<QrScreen> createState() => _QrScreenState();
}

class _QrScreenState extends State<QrScreen> {
  final TextEditingController _controller = TextEditingController();
  String _text = '';

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final data = _text.trim();
    return Scaffold(
      appBar: AppBar(title: const Text('二维码生成')),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            TextField(
              controller: _controller,
              maxLines: 3,
              decoration: InputDecoration(
                labelText: '输入文字或链接',
                border: const OutlineInputBorder(),
                suffixIcon: IconButton(
                  icon: const Icon(Icons.clear),
                  onPressed: () {
                    _controller.clear();
                    setState(() => _text = '');
                  },
                ),
              ),
              onChanged: (value) => setState(() => _text = value),
            ),
            const SizedBox(height: 24),
            Center(
              child: Container(
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  color: Colors.white,
                  border: Border.all(color: Colors.grey.shade300),
                  borderRadius: BorderRadius.circular(16),
                ),
                child: data.isEmpty
                    ? const SizedBox(
                        height: 220,
                        width: 220,
                        child: Center(
                          child: Text(
                            '输入内容后\n自动生成二维码',
                            textAlign: TextAlign.center,
                            style: TextStyle(color: Colors.grey, fontSize: 13),
                          ),
                        ),
                      )
                    : QrImageView(
                        data: data,
                        version: QrVersions.auto,
                        size: 220,
                        backgroundColor: Colors.white,
                        foregroundColor: Colors.black,
                      ),
              ),
            ),
            const SizedBox(height: 16),
            const Center(
              child: Text(
                '二维码在本机生成，内容不会上传',
                style: TextStyle(fontSize: 12, color: Colors.grey),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
