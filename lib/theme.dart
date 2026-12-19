import 'package:flutter/material.dart';

/// 卡片配色与图标候选，参考截图里的马卡龙色卡片风格。
class CardPalette {
  static const List<Color> backgrounds = <Color>[
    Color(0xFFE6F3F8), // 水蓝
    Color(0xFFFFF6DC), // 奶黄
    Color(0xFFFFEBDC), // 蜜橙
    Color(0xFFFBE3E3), // 柔粉
    Color(0xFFE4F1EA), // 薄荷绿
    Color(0xFFEFE8F8), // 淡紫
  ];

  static const List<Color> borders = <Color>[
    Color(0xFF9ECADB),
    Color(0xFFE4D18C),
    Color(0xFFE6B58D),
    Color(0xFFE5A6A6),
    Color(0xFFA6CCBA),
    Color(0xFFC4B2DE),
  ];

  static const List<Color> accents = <Color>[
    Color(0xFF3D8CA6),
    Color(0xFFA9862A),
    Color(0xFFB87A43),
    Color(0xFFBF6868),
    Color(0xFF57977A),
    Color(0xFF8268AC),
  ];

  static const List<String> emojis = <String>[
    '🎫',
    '🛒',
    '💳',
    '🎁',
    '📌',
    '⏰',
    '📅',
    '🏷️',
    '🎬',
    '🍜',
    '📝',
    '💡',
    '🪙',
    '💰',
    '🧾',
    '🏦',
    '☕',
    '🚕',
  ];

  static const List<Color> darkBackgrounds = <Color>[
    Color(0xFF1D3342),
    Color(0xFF3A3420),
    Color(0xFF3D2C1E),
    Color(0xFF3B252B),
    Color(0xFF21352B),
    Color(0xFF2E2742),
  ];

  static Color bg(int index) => backgrounds[index % backgrounds.length];

  /// 按明暗模式取卡片底色。
  static Color bgFor(int index, Brightness brightness) =>
      brightness == Brightness.dark
      ? darkBackgrounds[index % darkBackgrounds.length]
      : bg(index);
  static Color border(int index) => borders[index % borders.length];
  static Color accent(int index) => accents[index % accents.length];
}

/// 主题感知颜色：深色模式跟随系统，硬编码色统一从这里取。
extension AppThemeX on BuildContext {
  bool get isDark => Theme.of(this).brightness == Brightness.dark;

  /// 主要文字色（原硬编码深蓝）。
  Color get ink => isDark ? const Color(0xFFE6F0F7) : const Color(0xFF2B5D78);

  /// 次要文字色。
  Color get muted => isDark ? const Color(0xFFA9BCC9) : Colors.grey.shade600;

  /// 玻璃面底色。
  Color glassSurface(double alpha) => isDark
      ? Colors.white.withValues(alpha: alpha * 0.35)
      : Colors.white.withValues(alpha: alpha);
}
