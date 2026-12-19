import 'dart:ui' show ImageFilter;

import 'package:flutter/material.dart';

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

/// 仿 iOS Liquid Glass 的底部导航：毛玻璃背景 + 高光描边 + 弹性滑动的液态指示器。
///
/// 交互：点按切换，或**按住导航条左右拖动**切换（指示器跟手，松手落定）。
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
  static const double _pad = 8;
  static const Color _activeColor = Color(0xFF3D8CA6);

  /// 拖动过程中的预览索引，用于让指示器/图标跟手。
  int _previewIndex = 0;
  bool _dragging = false;
  double _accumDx = 0;

  @override
  void initState() {
    super.initState();
    _previewIndex = widget.selectedIndex;
  }

  @override
  void didUpdateWidget(LiquidBottomNav oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!_dragging && _previewIndex != widget.selectedIndex) {
      setState(() => _previewIndex = widget.selectedIndex);
    }
  }

  int _indexFromDx(double dx, double itemWidth) {
    if (itemWidth <= 0) return widget.selectedIndex;
    final delta = (dx / itemWidth).round();
    final target = widget.selectedIndex + delta;
    return target.clamp(0, widget.items.length - 1);
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 0, 20, 14),
      child: LayoutBuilder(
        builder: (context, constraints) {
          final itemWidth =
              (constraints.maxWidth - _pad * 2) / widget.items.length;
          final indicatorLeft = _pad + _previewIndex * itemWidth;

          return GestureDetector(
            behavior: HitTestBehavior.translucent,
            onHorizontalDragStart: (_) {
              _dragging = true;
              _accumDx = 0;
              setState(() => _previewIndex = widget.selectedIndex);
            },
            onHorizontalDragUpdate: (details) {
              _accumDx += details.delta.dx;
              final target = _indexFromDx(_accumDx, itemWidth);
              if (target != _previewIndex) {
                setState(() => _previewIndex = target);
              }
            },
            onHorizontalDragEnd: (_) {
              _dragging = false;
              final target = _previewIndex;
              if (target != widget.selectedIndex) widget.onTap(target);
            },
            onHorizontalDragCancel: () {
              _dragging = false;
              setState(() => _previewIndex = widget.selectedIndex);
            },
            child: DecoratedBox(
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(28),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.14),
                    blurRadius: 24,
                    offset: const Offset(0, 8),
                  ),
                ],
              ),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(28),
                child: BackdropFilter(
                  filter: ImageFilter.blur(sigmaX: 18, sigmaY: 18),
                  child: Container(
                    height: _height,
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.42),
                      borderRadius: BorderRadius.circular(28),
                      border: Border.all(
                        color: Colors.white.withValues(alpha: 0.65),
                        width: 1.4,
                      ),
                    ),
                    child: Stack(
                      children: [
                        // 顶部高光渐变，模拟玻璃折射
                        Positioned.fill(
                          child: DecoratedBox(
                            decoration: BoxDecoration(
                              gradient: LinearGradient(
                                begin: Alignment.topCenter,
                                end: Alignment.bottomCenter,
                                colors: [
                                  Colors.white.withValues(alpha: 0.35),
                                  Colors.transparent,
                                  Colors.white.withValues(alpha: 0.05),
                                ],
                              ),
                              borderRadius: BorderRadius.circular(28),
                            ),
                          ),
                        ),
                        // 液态指示器：拖动时立即跟手，松手回弹
                        AnimatedPositioned(
                          duration: _dragging
                              ? Duration.zero
                              : const Duration(milliseconds: 450),
                          curve: _dragging ? Curves.linear : Curves.elasticOut,
                          left: indicatorLeft + 3,
                          top: 6,
                          width: itemWidth - 6,
                          height: _height - 12,
                          child: Container(
                            decoration: BoxDecoration(
                              color: Colors.white.withValues(alpha: 0.62),
                              borderRadius: BorderRadius.circular(22),
                              boxShadow: [
                                BoxShadow(
                                  color: Colors.white.withValues(alpha: 0.9),
                                  blurRadius: 16,
                                  spreadRadius: 1,
                                ),
                                BoxShadow(
                                  color: Colors.black.withValues(alpha: 0.08),
                                  blurRadius: 10,
                                  offset: const Offset(0, 4),
                                ),
                              ],
                            ),
                          ),
                        ),
                        // 图标行
                        Positioned.fill(
                          child: Row(
                            children: List.generate(widget.items.length, (index) {
                              final item = widget.items[index];
                              final selected = index == _previewIndex;
                              return Expanded(
                                child: GestureDetector(
                                  behavior: HitTestBehavior.opaque,
                                  onTap: () => widget.onTap(index),
                                  child: AnimatedScale(
                                    scale: selected ? 1.08 : 1.0,
                                    duration: const Duration(milliseconds: 260),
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
                                          color: selected
                                              ? _activeColor
                                              : Colors.grey.shade600,
                                        ),
                                        const SizedBox(height: 3),
                                        Text(
                                          item.label,
                                          style: TextStyle(
                                            fontSize: 10,
                                            color: selected
                                                ? _activeColor
                                                : Colors.grey.shade600,
                                            fontWeight: selected
                                                ? FontWeight.w600
                                                : FontWeight.w400,
                                          ),
                                        ),
                                      ],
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
