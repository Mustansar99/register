enum BudgetPeriod {
  weekly('weekly', 'Weekly'),
  monthly('monthly', 'Monthly');

  const BudgetPeriod(this.id, this.label);
  final String id;
  final String label;

  static BudgetPeriod fromId(String id) {
    return BudgetPeriod.values.firstWhere(
      (p) => p.id == id,
      orElse: () => BudgetPeriod.monthly,
    );
  }
}

/// A category-level spending budget (Weekly Mon-Sun or Monthly).
class CategoryBudget {
  const CategoryBudget({
    required this.id,
    required this.categoryId,
    required this.categoryName,
    required this.period,
    required this.limitAmount,
    required this.createdAt,
  });

  final String id;
  final String categoryId;
  final String categoryName;
  final BudgetPeriod period;
  final double limitAmount;
  final DateTime createdAt;

  Map<String, Object?> toMap() => {
        'id': id,
        'category_id': categoryId,
        'category_name': categoryName,
        'period': period.id,
        'limit_amount': limitAmount,
        'created_at': createdAt.millisecondsSinceEpoch,
      };

  factory CategoryBudget.fromMap(Map<String, Object?> map) {
    return CategoryBudget(
      id: map['id']! as String,
      categoryId: map['category_id']! as String,
      categoryName: map['category_name']! as String,
      period: BudgetPeriod.fromId(map['period']! as String),
      limitAmount: (map['limit_amount']! as num).toDouble(),
      createdAt:
          DateTime.fromMillisecondsSinceEpoch(map['created_at']! as int),
    );
  }
}
