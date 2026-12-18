import 'package:flutter/material.dart';

class ConverterScreen extends StatefulWidget {
  const ConverterScreen({super.key});

  @override
  State<ConverterScreen> createState() => _ConverterScreenState();
}

class _ConverterScreenState extends State<ConverterScreen> {
  static const Map<String, List<_Unit>> _groups = <String, List<_Unit>>{
    '长度': <_Unit>[
      _Unit('米', 1),
      _Unit('千米', 1000),
      _Unit('厘米', 0.01),
      _Unit('毫米', 0.001),
      _Unit('英尺', 0.3048),
      _Unit('英寸', 0.0254),
      _Unit('英里', 1609.344),
    ],
    '重量': <_Unit>[
      _Unit('千克', 1),
      _Unit('克', 0.001),
      _Unit('吨', 1000),
      _Unit('斤', 0.5),
      _Unit('磅', 0.45359237),
      _Unit('盎司', 0.0283495231),
    ],
    '温度': <_Unit>[
      _Unit('摄氏度', 1),
      _Unit('华氏度', 1),
      _Unit('开尔文', 1),
    ],
    '数据': <_Unit>[
      _Unit('B', 1),
      _Unit('KB', 1024),
      _Unit('MB', 1024 * 1024),
      _Unit('GB', 1024 * 1024 * 1024),
      _Unit('TB', 1024 * 1024 * 1024 * 1024),
    ],
  };

  final TextEditingController _controller = TextEditingController(text: '1');
  String _category = '长度';
  String _fromUnit = '米';
  String _toUnit = '英尺';

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  double _toBase(double value, String unit) {
    if (_category == '温度') {
      switch (unit) {
        case '华氏度':
          return (value - 32) * 5 / 9;
        case '开尔文':
          return value - 273.15;
        default:
          return value;
      }
    }
    final factor = _groups[_category]!
        .firstWhere((item) => item.name == unit)
        .factor;
    return value * factor;
  }

  double _fromBase(double value, String unit) {
    if (_category == '温度') {
      switch (unit) {
        case '华氏度':
          return value * 9 / 5 + 32;
        case '开尔文':
          return value + 273.15;
        default:
          return value;
      }
    }
    final factor = _groups[_category]!
        .firstWhere((item) => item.name == unit)
        .factor;
    return value / factor;
  }

  String _format(double value) {
    if (!value.isFinite) return '—';
    if (value == value.roundToDouble() && value.abs() < 1e15) {
      return value.toStringAsFixed(0);
    }
    final fixed = value.toStringAsFixed(6);
    return fixed
        .replaceFirst(RegExp(r'0+$'), '')
        .replaceFirst(RegExp(r'\.$'), '');
  }

  List<DropdownMenuItem<String>> _unitItems() {
    return _groups[_category]!
        .map((unit) => DropdownMenuItem<String>(
              value: unit.name,
              child: Text(unit.name),
            ))
        .toList();
  }

  @override
  Widget build(BuildContext context) {
    final input = double.tryParse(_controller.text) ?? 0;
    final base = _toBase(input, _fromUnit);
    final result = _fromBase(base, _toUnit);

    return Scaffold(
      appBar: AppBar(title: const Text('单位换算')),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            const Text('换算类型', style: TextStyle(fontWeight: FontWeight.w600)),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              children: _groups.keys.map((category) {
                return ChoiceChip(
                  label: Text(category),
                  selected: _category == category,
                  onSelected: (_) {
                    final units = _groups[category]!;
                    setState(() {
                      _category = category;
                      _fromUnit = units.first.name;
                      _toUnit = units.last.name;
                    });
                  },
                );
              }).toList(),
            ),
            const SizedBox(height: 20),
            TextField(
              controller: _controller,
              keyboardType: const TextInputType.numberWithOptions(decimal: true),
              decoration: const InputDecoration(
                labelText: '输入数值',
                border: OutlineInputBorder(),
              ),
              onChanged: (_) => setState(() {}),
            ),
            const SizedBox(height: 16),
            Row(
              children: [
                Expanded(
                  child: DropdownButtonFormField<String>(
                    value: _fromUnit,
                    decoration: const InputDecoration(
                      labelText: '从',
                      border: OutlineInputBorder(),
                    ),
                    items: _unitItems(),
                    onChanged: (value) {
                      if (value != null) setState(() => _fromUnit = value);
                    },
                  ),
                ),
                const Padding(
                  padding: EdgeInsets.symmetric(horizontal: 8),
                  child: Icon(Icons.arrow_forward),
                ),
                Expanded(
                  child: DropdownButtonFormField<String>(
                    value: _toUnit,
                    decoration: const InputDecoration(
                      labelText: '到',
                      border: OutlineInputBorder(),
                    ),
                    items: _unitItems(),
                    onChanged: (value) {
                      if (value != null) setState(() => _toUnit = value);
                    },
                  ),
                ),
              ],
            ),
            const SizedBox(height: 24),
            Card(
              color: Colors.indigo.shade50,
              child: Padding(
                padding: const EdgeInsets.all(20),
                child: Center(
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Text(
                      '${_format(input)} ${_fromUnit} = ${_format(result)} ${_toUnit}',
                      style: TextStyle(
                        fontSize: 22,
                        fontWeight: FontWeight.w600,
                        color: Colors.indigo.shade900,
                      ),
                    ),
                  ),
                ),
              ),
            ),
            const SizedBox(height: 20),
            Text('换算为全部单位',
                style: Theme.of(context).textTheme.titleMedium),
            const SizedBox(height: 8),
            Card(
              child: Column(
                children: _groups[_category]!.map((unit) {
                  return ListTile(
                    title: Text(unit.name),
                    trailing: Text(
                      _format(_fromBase(base, unit.name)),
                      style: const TextStyle(fontWeight: FontWeight.w600),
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

class _Unit {
  const _Unit(this.name, this.factor);

  final String name;
  final double factor;
}
