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
    '🎫', '🛒', '💳', '🎁', '📌', '⏰',
    '📅', '🏷️', '🎬', '🍜', '📝', '💡',
    '🪙', '💰', '🧾', '🏦', '☕', '🚕',
  ];

  static Color bg(int index) => backgrounds[index % backgrounds.length];
  static Color border(int index) => borders[index % borders.length];
  static Color accent(int index) => accents[index % accents.length];
}
