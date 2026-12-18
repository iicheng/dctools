import 'package:flutter/material.dart';

class CalculatorScreen extends StatefulWidget {
  const CalculatorScreen({super.key});

  @override
  State<CalculatorScreen> createState() => _CalculatorScreenState();
}

class _CalculatorScreenState extends State<CalculatorScreen> {
  String _display = '0';
  double _firstOperand = 0;
  String? _operator;
  bool _waiting = true;

  void _pressDigit(String digit) {
    setState(() {
      if (_waiting || _display == '0' || _display == '错误') {
        _display = digit;
        _waiting = false;
      } else if (_display.replaceAll('-', '').replaceAll('.', '').length < 12) {
        _display += digit;
      }
    });
  }

  void _pressDot() {
    setState(() {
      if (_waiting || _display == '错误') {
        _display = '0.';
        _waiting = false;
      } else if (!_display.contains('.')) {
        _display += '.';
      }
    });
  }

  void _pressOperator(String op) {
    setState(() {
      final current = double.tryParse(_display) ?? 0;
      if (_operator != null && !_waiting) {
        _firstOperand = _calculate(_firstOperand, current, _operator!);
        _display = _format(_firstOperand);
      } else {
        _firstOperand = current;
      }
      _operator = op;
      _waiting = true;
    });
  }

  void _pressEquals() {
    setState(() {
      if (_operator == null || _waiting) return;
      final current = double.tryParse(_display) ?? 0;
      final result = _calculate(_firstOperand, current, _operator!);
      _display = _format(result);
      _firstOperand = result;
      _operator = null;
      _waiting = true;
    });
  }

  void _pressClear() {
    setState(() {
      _display = '0';
      _firstOperand = 0;
      _operator = null;
      _waiting = true;
    });
  }

  void _pressSign() {
    setState(() {
      if (_display == '0' || _display == '错误') return;
      _display = _display.startsWith('-')
          ? _display.substring(1)
          : '-$_display';
    });
  }

  void _pressPercent() {
    setState(() {
      final value = double.tryParse(_display) ?? 0;
      _display = _format(value / 100);
      _waiting = true;
    });
  }

  double _calculate(double a, double b, String op) {
    switch (op) {
      case '+':
        return a + b;
      case '-':
        return a - b;
      case '×':
        return a * b;
      case '÷':
        return b == 0 ? double.nan : a / b;
      default:
        return b;
    }
  }

  String _format(double value) {
    if (value.isNaN || value.isInfinite) return '错误';
    if (value == value.roundToDouble() && value.abs() < 1e15) {
      return value.toStringAsFixed(0);
    }
    final fixed = value.toStringAsFixed(6);
    return fixed
        .replaceFirst(RegExp(r'0+$'), '')
        .replaceFirst(RegExp(r'\.$'), '');
  }

  Widget _button(
    String label, {
    int flex = 1,
    bool accent = false,
    required VoidCallback onPressed,
  }) {
    return Expanded(
      flex: flex,
      child: Padding(
        padding: const EdgeInsets.all(5),
        child: SizedBox(
          height: 62,
          child: ElevatedButton(
            onPressed: onPressed,
            style: ElevatedButton.styleFrom(
              backgroundColor: accent ? Colors.indigo : Colors.grey.shade100,
              foregroundColor: accent ? Colors.white : Colors.black87,
              elevation: 0,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(14),
              ),
            ),
            child: Text(label, style: const TextStyle(fontSize: 20)),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('计算器')),
      body: SafeArea(
        child: Column(
          children: [
            Expanded(
              child: Container(
                width: double.infinity,
                alignment: Alignment.bottomRight,
                padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text(
                    _display,
                    style: const TextStyle(
                      fontSize: 48,
                      fontWeight: FontWeight.w300,
                    ),
                  ),
                ),
              ),
            ),
            Column(
              children: [
                Row(
                  children: [
                    _button('C', onPressed: _pressClear),
                    _button('±', onPressed: _pressSign),
                    _button('%', onPressed: _pressPercent),
                    _button('÷', accent: true,
                        onPressed: () => _pressOperator('÷')),
                  ],
                ),
                Row(
                  children: [
                    _button('7', onPressed: () => _pressDigit('7')),
                    _button('8', onPressed: () => _pressDigit('8')),
                    _button('9', onPressed: () => _pressDigit('9')),
                    _button('×', accent: true,
                        onPressed: () => _pressOperator('×')),
                  ],
                ),
                Row(
                  children: [
                    _button('4', onPressed: () => _pressDigit('4')),
                    _button('5', onPressed: () => _pressDigit('5')),
                    _button('6', onPressed: () => _pressDigit('6')),
                    _button('−', accent: true,
                        onPressed: () => _pressOperator('-')),
                  ],
                ),
                Row(
                  children: [
                    _button('1', onPressed: () => _pressDigit('1')),
                    _button('2', onPressed: () => _pressDigit('2')),
                    _button('3', onPressed: () => _pressDigit('3')),
                    _button('+', accent: true,
                        onPressed: () => _pressOperator('+')),
                  ],
                ),
                Row(
                  children: [
                    _button('0', flex: 2, onPressed: () => _pressDigit('0')),
                    _button('.', onPressed: _pressDot),
                    _button('=', accent: true, onPressed: _pressEquals),
                  ],
                ),
              ],
            ),
            const SizedBox(height: 16),
          ],
        ),
      ),
    );
  }
}
