import 'dart:ui' show ImageFilter;

import 'package:flutter/material.dart';

import '../theme.dart';

class LiquidNavItem {
  const LiquidNavItem({
    required this.icon,
    required this.selectedIcon,
    required this.label,
  });

  final IconData icon;
  final IconData selectedIcon;
  final String label;
}

/// 仿 iOS 27 Liquid Glass 底部导航：胶囊浮动、半透明毛玻璃、
/// 选中态玻璃高光指示器带折射描边。
///
/// 交互：点按切换；或按住导航条左右拖动，指示器连续跟手并轻微拉伸，
/// 松手按位置+速度吸附到最近 tab。手势只作用于导航条本身，
/// 与页面 PageView 的左右滑动互不冲突。
class LiquidBottomNav extends StatefulWidget {
  const LiquidBottomNav({
    super.key,
    required this.selectedIndex,
    required this.onTap,
    required this.items,
  });

  final int selectedIndex;
  final ValueChanged<int> onTap;
  final List<LiquidNavItem> items;

  @override
  State<LiquidBottomNav> createState() => _LiquidBottomNavState();
}

class _LiquidBottomNavState extends State<LiquidBottomNav> {
  static const double _height = 64;
  static const double _pad = 6;
  static const Color _activeColor = Color(0xFF2E7FA3);

  /// 指示器连续位置（以 tab 为单位，可为小数，拖动时跟手）。
  double _position = 0;
  bool _dragging = false;
  double _dragVelocity = 0;

  @override
  void initState() {
    super.initState();
    _position = widget.selectedIndex.toDouble();
  }

  @override
  void didUpdateWidget(LiquidBottomNav oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!_dragging) _position = widget.selectedIndex.toDouble();
  }

  void _onDragStart(DragStartDetails details, double itemWidth) {
    setState(() {
      _dragging = true;
      _dragVelocity = 0;
    });
  }

  void _onDragUpdate(DragUpdateDetails details, double itemWidth) {
    if (itemWidth <= 0) return;
    setState(() {
      _dragVelocity = details.primaryDelta ?? 0;
      _position = (_position + (details.primaryDelta ?? 0) / itemWidth).clamp(
        0.0,
        (widget.items.length - 1).toDouble(),
      );
    });
  }

  void _onDragEnd(DragEndDetails details) {
    // 按位置吸附最近 tab，快速甩动时顺势多走一格。
    var target = _position.round();
    final velocity = details.primaryVelocity ?? 0;
    if (velocity > 600 && target < widget.items.length - 1) target++;
    if (velocity < -600 && target > 0) target--;
    target = target.clamp(0, widget.items.length - 1);
    setState(() {
      _dragging = false;
      _position = target.toDouble();
    });
    if (target != widget.selectedIndex) widget.onTap(target);
  }

  @override
  Widget build(BuildContext context) {
    final dark = context.isDark;
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 0, 20, 14),
      child: LayoutBuilder(
        builder: (context, constraints) {
          final itemWidth =
              (constraints.maxWidth - _pad * 2) / widget.items.length;
          final indicatorLeft = _pad + _position * itemWidth;
          // 拖动越快指示器拉伸越明显，模拟液态形变。
          final stretch = _dragging
              ? (_dragVelocity.abs() / 40).clamp(0.0, 10.0)
              : 0.0;
          final previewIndex = _position.round().clamp(
            0,
            widget.items.length - 1,
          );

          return GestureDetector(
            behavior: HitTestBehavior.translucent,
            onHorizontalDragStart: (d) => _onDragStart(d, itemWidth),
            onHorizontalDragUpdate: (d) => _onDragUpdate(d, itemWidth),
            onHorizontalDragEnd: _onDragEnd,
            onHorizontalDragCancel: () => setState(() {
              _dragging = false;
              _position = widget.selectedIndex.toDouble();
            }),
            child: DecoratedBox(
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(32),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: dark ? 0.35 : 0.14),
                    blurRadius: 28,
                    offset: const Offset(0, 10),
                  ),
                ],
              ),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(32),
                child: BackdropFilter(
                  filter: ImageFilter.blur(sigmaX: 22, sigmaY: 22),
                  child: Container(
                    height: _height,
                    decoration: BoxDecoration(
                      // 半透明玻璃底 + 高光描边
                      gradient: LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                        colors: [
                          context.glassSurface(0.55),
                          context.glassSurface(0.32),
                        ],
                      ),
                      borderRadius: BorderRadius.circular(32),
                      border: Border.all(
                        color: context.glassSurface(0.75),
                        width: 1.2,
                      ),
                    ),
                    child: Stack(
                      children: [
                        // 顶部折射高光带
                        Positioned(
                          top: 1,
                          left: 24,
                          right: 24,
                          height: 18,
                          child: DecoratedBox(
                            decoration: BoxDecoration(
                              borderRadius: BorderRadius.circular(16),
                              gradient: LinearGradient(
                                begin: Alignment.topCenter,
                                end: Alignment.bottomCenter,
                                colors: [
                                  Colors.white.withValues(
                                    alpha: dark ? 0.18 : 0.45,
                                  ),
                                  Colors.white.withValues(alpha: 0),
                                ],
                              ),
                            ),
                          ),
                        ),
                        // 液态玻璃指示器：跟手、拉伸、松手弹性吸附
                        AnimatedPositioned(
                          duration: _dragging
                              ? Duration.zero
                              : const Duration(milliseconds: 420),
                          curve: _dragging ? Curves.linear : Curves.elasticOut,
                          left: indicatorLeft + 3 - stretch / 2,
                          top: 5,
                          width: itemWidth - 6 + stretch,
                          height: _height - 10,
                          child: DecoratedBox(
                            decoration: BoxDecoration(
                              borderRadius: BorderRadius.circular(26),
                              gradient: LinearGradient(
                                begin: Alignment.topLeft,
                                end: Alignment.bottomRight,
                                colors: [
                                  Colors.white.withValues(
                                    alpha: dark ? 0.28 : 0.78,
                                  ),
                                  Colors.white.withValues(
                                    alpha: dark ? 0.12 : 0.45,
                                  ),
                                ],
                              ),
                              border: Border.all(
                                color: Colors.white.withValues(
                                  alpha: dark ? 0.35 : 0.9,
                                ),
                                width: 1,
                              ),
                              boxShadow: [
                                BoxShadow(
                                  color: Colors.white.withValues(
                                    alpha: dark ? 0.15 : 0.55,
                                  ),
                                  blurRadius: 18,
                                  spreadRadius: 1,
                                ),
                                BoxShadow(
                                  color: Colors.black.withValues(alpha: 0.10),
                                  blurRadius: 12,
                                  offset: const Offset(0, 5),
                                ),
                              ],
                            ),
                          ),
                        ),
                        Positioned.fill(
                          child: Row(
                            children: List.generate(widget.items.length, (
                              index,
                            ) {
                              final item = widget.items[index];
                              final selected = index == previewIndex;
                              final color = selected
                                  ? (dark
                                        ? const Color(0xFF9FD4EE)
                                        : _activeColor)
                                  : (dark
                                        ? const Color(0xFF9FB2C0)
                                        : Colors.grey.shade600);
                              return Expanded(
                                child: Semantics(
                                  button: true,
                                  selected: selected,
                                  label: item.label,
                                  child: GestureDetector(
                                    behavior: HitTestBehavior.opaque,
                                    onTap: () {
                                      setState(
                                        () => _position = index.toDouble(),
                                      );
                                      widget.onTap(index);
                                    },
                                    child: AnimatedScale(
                                      scale: selected ? 1.08 : 1.0,
                                      duration: const Duration(
                                        milliseconds: 260,
                                      ),
                                      curve: Curves.easeOutBack,
                                      child: Column(
                                        mainAxisAlignment:
                                            MainAxisAlignment.center,
                                        children: [
                                          Icon(
                                            selected
                                                ? item.selectedIcon
                                                : item.icon,
                                            size: 22,
                                            color: color,
                                          ),
                                          const SizedBox(height: 3),
                                          Text(
                                            item.label,
                                            style: TextStyle(
                                              fontSize: 11,
                                              color: color,
                                              fontWeight: selected
                                                  ? FontWeight.w600
                                                  : FontWeight.w400,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                  ),
                                ),
                              );
                            }),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}
