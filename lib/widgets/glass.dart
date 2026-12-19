import 'dart:ui' show ImageFilter;

import 'package:flutter/material.dart';

import '../theme.dart';

/// 全局液态玻璃视觉：柔和渐变背景 + 彩色光斑。
class GlassBackground extends StatelessWidget {
  const GlassBackground({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    final dark = context.isDark;
    return Stack(
      children: [
        Positioned.fill(
          child: DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: dark
                    ? const <Color>[
                        Color(0xFF0E1B26),
                        Color(0xFF1B1420),
                        Color(0xFF201A10),
                      ]
                    : const <Color>[
                        Color(0xFFEAF3FF),
                        Color(0xFFFDF3F7),
                        Color(0xFFFFF6E6),
                      ],
              ),
            ),
          ),
        ),
        const Positioned(
          top: -120,
          left: -90,
          child: _Glow(size: 300, color: Color(0x55A9D8FF)),
        ),
        const Positioned(
          top: 220,
          right: -110,
          child: _Glow(size: 340, color: Color(0x55FFC7DE)),
        ),
        const Positioned(
          bottom: -140,
          left: 40,
          child: _Glow(size: 320, color: Color(0x55FFE0A8)),
        ),
        Positioned.fill(child: child),
      ],
    );
  }
}

class _Glow extends StatelessWidget {
  const _Glow({required this.size, required this.color});

  final double size;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        gradient: RadialGradient(
          colors: <Color>[color, color.withValues(alpha: 0)],
        ),
      ),
    );
  }
}

/// 毛玻璃卡片：外阴影 + 模糊 + 半透明 + 高光描边 + 顶部折射。
class GlassCard extends StatelessWidget {
  const GlassCard({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(16),
    this.radius = 20,
    this.tint,
    this.blur = 16,
    this.onTap,
    this.borderColor,
  });

  final Widget child;
  final EdgeInsetsGeometry padding;
  final double radius;
  final Color? tint;
  final double blur;
  final VoidCallback? onTap;
  final Color? borderColor;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(radius),
        boxShadow: <BoxShadow>[
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.08),
            blurRadius: 18,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(radius),
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: blur, sigmaY: blur),
          child: Stack(
            children: [
              Positioned.fill(
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: <Color>[
                        context.glassSurface(0.5),
                        context.glassSurface(0.16),
                      ],
                    ),
                  ),
                ),
              ),
              Material(
                color: tint ?? Colors.transparent,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(radius),
                  side: BorderSide(
                    color: borderColor ?? context.glassSurface(0.8),
                    width: 1.2,
                  ),
                ),
                child: InkWell(
                  onTap: onTap,
                  borderRadius: BorderRadius.circular(radius),
                  child: Padding(padding: padding, child: child),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// 玻璃态按钮：primary 为蓝金渐变强调，其余为半透明玻璃。
class GlassButton extends StatelessWidget {
  const GlassButton({
    super.key,
    required this.label,
    this.icon,
    this.onPressed,
    this.primary = false,
    this.expanded = false,
    this.danger = false,
  });

  final String label;
  final IconData? icon;
  final VoidCallback? onPressed;
  final bool primary;
  final bool expanded;
  final bool danger;

  @override
  Widget build(BuildContext context) {
    final enabled = onPressed != null;
    final content = Row(
      mainAxisSize: expanded ? MainAxisSize.max : MainAxisSize.min,
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        if (icon != null) ...[Icon(icon, size: 18), const SizedBox(width: 8)],
        Text(
          label,
          style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w600),
        ),
      ],
    );

    final child = DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(16),
        gradient: primary
            ? (danger
                  ? const LinearGradient(
                      colors: <Color>[Color(0xFFFF9A9E), Color(0xFFF26D7D)],
                    )
                  : const LinearGradient(
                      colors: <Color>[Color(0xFF7FC8E8), Color(0xFF5A9FD4)],
                    ))
            : null,
        color: primary ? null : context.glassSurface(enabled ? 0.6 : 0.3),
        boxShadow: <BoxShadow>[
          BoxShadow(
            color: (danger ? Colors.red : Colors.blue).withValues(
              alpha: primary && enabled ? 0.28 : 0.06,
            ),
            blurRadius: 14,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onPressed,
          borderRadius: BorderRadius.circular(16),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
            child: DefaultTextStyle(
              style: TextStyle(
                color: primary
                    ? Colors.white
                    : (enabled ? context.ink : Colors.grey),
              ),
              child: IconTheme(
                data: IconThemeData(
                  color: primary
                      ? Colors.white
                      : (enabled ? context.ink : Colors.grey),
                  size: 18,
                ),
                child: content,
              ),
            ),
          ),
        ),
      ),
    );
    return expanded ? SizedBox(width: double.infinity, child: child) : child;
  }
}

/// 玻璃态小标签。
class GlassTag extends StatelessWidget {
  const GlassTag({super.key, required this.text, this.color, this.icon});

  final String text;
  final Color? color;
  final IconData? icon;

  @override
  Widget build(BuildContext context) {
    final c =
        color ??
        (context.isDark ? const Color(0xFFB9D4E4) : const Color(0xFF3D6E85));
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: context.glassSurface(0.6),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: context.glassSurface(0.85)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (icon != null) ...[
            Icon(icon, size: 12, color: c),
            const SizedBox(width: 4),
          ],
          Text(
            text,
            style: TextStyle(
              fontSize: 11,
              color: c,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }
}

/// 玻璃态输入框样式。
InputDecoration glassInputDecoration(String hint, {IconData? icon}) {
  final dark =
      WidgetsBinding.instance.platformDispatcher.platformBrightness ==
      Brightness.dark;
  final surface = dark
      ? Colors.white.withValues(alpha: 0.12)
      : Colors.white.withValues(alpha: 0.55);
  final border = dark
      ? Colors.white.withValues(alpha: 0.25)
      : Colors.white.withValues(alpha: 0.9);
  return InputDecoration(
    hintText: hint,
    filled: true,
    fillColor: surface,
    prefixIcon: icon == null
        ? null
        : Icon(icon, size: 20, color: const Color(0xFF6B93A8)),
    contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
    border: OutlineInputBorder(
      borderRadius: BorderRadius.circular(16),
      borderSide: BorderSide(color: border),
    ),
    enabledBorder: OutlineInputBorder(
      borderRadius: BorderRadius.circular(16),
      borderSide: BorderSide(color: border),
    ),
    focusedBorder: OutlineInputBorder(
      borderRadius: BorderRadius.circular(16),
      borderSide: const BorderSide(color: Color(0xFF6CB6D8), width: 1.6),
    ),
  );
}
