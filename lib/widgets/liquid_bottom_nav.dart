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
class LiquidBottomNav extends StatelessWidget {
  const LiquidBottomNav({
    super.key,
    required this.selectedIndex,
    required this.onTap,
    required this.items,
  });

  final int selectedIndex;
  final ValueChanged<int> onTap;
  final List<LiquidNavItem> items;

  static const double _height = 64;
  static const double _pad = 8;
  static const Color _activeColor = Color(0xFF3D8CA6);

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 0, 20, 14),
      child: LayoutBuilder(
        builder: (context, constraints) {
          final itemWidth =
              (constraints.maxWidth - _pad * 2) / items.length;
          final indicatorLeft = _pad + selectedIndex * itemWidth;

          return DecoratedBox(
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
                      // 液态指示器：弹性滑动 + 柔光
                      AnimatedPositioned(
                        duration: const Duration(milliseconds: 450),
                        curve: Curves.elasticOut,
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
                          children: List.generate(items.length, (index) {
                            final item = items[index];
                            final selected = index == selectedIndex;
                            return Expanded(
                              child: GestureDetector(
                                behavior: HitTestBehavior.opaque,
                                onTap: () => onTap(index),
                                child: AnimatedScale(
                                  scale: selected ? 1.08 : 1.0,
                                  duration: const Duration(milliseconds: 260),
                                  curve: Curves.easeOutBack,
                                  child: Column(
                                    mainAxisAlignment:
                                        MainAxisAlignment.center,
                                    children: [
                                      Icon(
                                        selected ? item.selectedIcon : item.icon,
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
          );
        },
      ),
    );
  }
}
