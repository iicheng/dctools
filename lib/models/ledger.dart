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
  const LedgerCategory(this.key, this.emoji, this.label);

  final String key;
  final String emoji;
  final String label;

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
    LedgerCategory('salary', '💰', '工资'),
    LedgerCategory('bonus', '🎁', '奖金'),
    LedgerCategory('invest', '📈', '理财'),
    LedgerCategory('other_income', '📦', '其他'),
  ];

  static List<LedgerCategory> of(LedgerType type) =>
      type == LedgerType.expense ? expenses : incomes;

  static String emojiOf(String key) => [...expenses, ...incomes]
      .where((c) => c.key == key)
      .map((c) => c.emoji)
      .firstWhere((_) => true, orElse: () => '📦');

  static String labelOf(String key) => [...expenses, ...incomes]
      .where((c) => c.key == key)
      .map((c) => c.label)
      .firstWhere((_) => true, orElse: () => '其他');
}

/// 一条记账记录。
class LedgerRecord {
  const LedgerRecord({
    required this.id,
    required this.title,
    required this.amount,
    required this.type,
    required this.categoryKey,
    required this.createdAt,
    this.note = '',
  });

  final String id;
  final String title;
  final double amount;
  final LedgerType type;
  final String categoryKey;
  final DateTime createdAt;
  final String note;

  String get emoji => LedgerCategory.emojiOf(categoryKey);
  String get categoryLabel => LedgerCategory.labelOf(categoryKey);

  Map<String, dynamic> toJson() => <String, dynamic>{
        'id': id,
        'title': title,
        'amount': amount,
        'type': type.name,
        'categoryKey': categoryKey,
        'createdAt': createdAt.millisecondsSinceEpoch,
        'note': note,
      };

  factory LedgerRecord.fromJson(Map<String, dynamic> json) => LedgerRecord(
        id: json['id'] as String? ?? '',
        title: json['title'] as String? ?? '',
        amount: (json['amount'] as num?)?.toDouble() ?? 0,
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
    double? amount,
    LedgerType? type,
    String? categoryKey,
    DateTime? createdAt,
    String? note,
  }) =>
      LedgerRecord(
        id: id ?? this.id,
        title: title ?? this.title,
        amount: amount ?? this.amount,
        type: type ?? this.type,
        categoryKey: categoryKey ?? this.categoryKey,
        createdAt: createdAt ?? this.createdAt,
        note: note ?? this.note,
      );
}
