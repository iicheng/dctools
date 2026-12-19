/// 记账类型：支出 / 收入。
enum LedgerType { expense, income }

extension LedgerTypeX on LedgerType {
  String get label => switch (this) {
        LedgerType.expense => '支出',
        LedgerType.income => '收入',
      };
}

/// 记账分类（预置 emoji + 名称）。
class LedgerCategory {
  const LedgerCategory(
    this.key,
    this.emoji,
    this.label, {
    this.type = LedgerType.expense,
    this.isCustom = false,
  });

  final String key;
  final String emoji;
  final String label;
  final LedgerType type;
  final bool isCustom;

  Map<String, dynamic> toJson() => <String, dynamic>{
        'key': key,
        'emoji': emoji,
        'label': label,
        'type': type.name,
      };

  factory LedgerCategory.fromJson(Map<String, dynamic> json) =>
      LedgerCategory(
        json['key'] as String? ?? '',
        json['emoji'] as String? ?? '📦',
        json['label'] as String? ?? '其他',
        type: LedgerType.values.firstWhere(
          (e) => e.name == json['type'],
          orElse: () => LedgerType.expense,
        ),
        isCustom: true,
      );

  static const List<LedgerCategory> expenses = <LedgerCategory>[
    LedgerCategory('food', '🍜', '餐饮'),
    LedgerCategory('transport', '🚌', '交通'),
    LedgerCategory('shopping', '🛍️', '购物'),
    LedgerCategory('daily', '🧻', '日用'),
    LedgerCategory('fun', '🎬', '娱乐'),
    LedgerCategory('health', '💊', '医疗'),
    LedgerCategory('other', '📦', '其他'),
  ];

  static const List<LedgerCategory> incomes = <LedgerCategory>[
    LedgerCategory('salary', '💰', '工资', type: LedgerType.income),
    LedgerCategory('bonus', '🎁', '奖金', type: LedgerType.income),
    LedgerCategory('invest', '📈', '理财', type: LedgerType.income),
    LedgerCategory('other_income', '📦', '其他', type: LedgerType.income),
  ];

  static List<LedgerCategory> of(
    LedgerType type, [
    List<LedgerCategory> custom = const <LedgerCategory>[],
  ]) =>
      <LedgerCategory>[
        ...(type == LedgerType.expense ? expenses : incomes),
        ...custom.where((c) => c.type == type),
      ];

  static String emojiOf(
    String key, [
    List<LedgerCategory> custom = const <LedgerCategory>[],
  ]) =>
      [...expenses, ...incomes, ...custom]
          .where((c) => c.key == key)
          .map((c) => c.emoji)
          .firstWhere((_) => true, orElse: () => '📦');

  static String labelOf(
    String key, [
    List<LedgerCategory> custom = const <LedgerCategory>[],
  ]) =>
      [...expenses, ...incomes, ...custom]
          .where((c) => c.key == key)
          .map((c) => c.label)
          .firstWhere((_) => true, orElse: () => '其他');
}

/// 一条记账记录。
class LedgerRecord {
  const LedgerRecord({
    required this.id,
    required this.title,
    required this.amountCents,
    required this.type,
    required this.categoryKey,
    required this.createdAt,
    this.note = '',
  });

  final String id;
  final String title;
  /// 金额以「分」为单位的整数存储，避免浮点误差。
  final int amountCents;

  /// 元为单位的金额（仅供显示/兼容旧代码）。
  double get amount => amountCents / 100;
  final LedgerType type;
  final String categoryKey;
  final DateTime createdAt;
  final String note;

  String get emoji => LedgerCategory.emojiOf(categoryKey);
  String get categoryLabel => LedgerCategory.labelOf(categoryKey);

  Map<String, dynamic> toJson() => <String, dynamic>{
        'id': id,
        'title': title,
        'amountCents': amountCents,
        // 保留元字段，旧版本 App 也能读新备份。
        'amount': amount,
        'type': type.name,
        'categoryKey': categoryKey,
        'createdAt': createdAt.millisecondsSinceEpoch,
        'note': note,
      };

  factory LedgerRecord.fromJson(Map<String, dynamic> json) => LedgerRecord(
        id: json['id'] as String? ?? '',
        title: json['title'] as String? ?? '',
        // 新格式优先 amountCents；旧数据只有 amount（元），迁移为分。
        amountCents: (json['amountCents'] as num?)?.toInt() ??
            (((json['amount'] as num?)?.toDouble() ?? 0) * 100).round(),
        type: LedgerType.values.firstWhere(
          (e) => e.name == json['type'],
          orElse: () => LedgerType.expense,
        ),
        categoryKey: json['categoryKey'] as String? ?? 'other',
        createdAt: DateTime.fromMillisecondsSinceEpoch(
          (json['createdAt'] as num?)?.toInt() ??
              DateTime.now().millisecondsSinceEpoch,
        ),
        note: json['note'] as String? ?? '',
      );

  LedgerRecord copyWith({
    String? id,
    String? title,
    int? amountCents,
    LedgerType? type,
    String? categoryKey,
    DateTime? createdAt,
    String? note,
  }) =>
      LedgerRecord(
        id: id ?? this.id,
        title: title ?? this.title,
        amountCents: amountCents ?? this.amountCents,
        type: type ?? this.type,
        categoryKey: categoryKey ?? this.categoryKey,
        createdAt: createdAt ?? this.createdAt,
        note: note ?? this.note,
      );
}

/// 把分格式化为 ¥x.xx。
String formatCents(int cents) =>
    '¥${(cents / 100).toStringAsFixed(2)}';

/// 把用户输入的金额文本解析为分；无效返回 null。不走 double，避免误差。
int? parseAmountToCents(String raw) {
  final text = raw.trim();
  final match = RegExp(r'^(\d+)(?:\.(\d{1,2}))?$').firstMatch(text);
  if (match == null) return null;
  final yuan = int.parse(match.group(1)!);
  final fen = (match.group(2) ?? '').padRight(2, '0');
  return yuan * 100 + int.parse(fen);
}
