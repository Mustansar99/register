import 'account_type.dart';
import 'ledger_entry.dart';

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

/// Computed spending & allowance metrics for a [CategoryBudget] in the active period.
class CategoryBudgetStats {
  const CategoryBudgetStats({
    required this.budget,
    required this.periodStart,
    required this.periodEndExclusive,
    required this.totalSpent,
    required this.cashSpent,
    required this.cardSpent,
    required this.remaining,
    required this.daysRemaining,
    required this.dailyAllowance,
  });

  final CategoryBudget budget;
  final DateTime periodStart;
  final DateTime periodEndExclusive;
  final double totalSpent;
  final double cashSpent;
  final double cardSpent;
  final double remaining;
  final int daysRemaining;
  final double dailyAllowance;

  bool get isOverspent => remaining < 0;

  /// Returns `[start, endExclusive)` for [period] containing [now].
  /// Weekly periods start on Monday (weekday 1) and end after Sunday.
  static (DateTime, DateTime) periodBounds(BudgetPeriod period, DateTime now) {
    final today = DateTime(now.year, now.month, now.day);
    if (period == BudgetPeriod.weekly) {
      final daysFromMonday = today.weekday - DateTime.monday;
      final start = today.subtract(Duration(days: daysFromMonday));
      final end = start.add(const Duration(days: 7));
      return (start, end);
    } else {
      final start = DateTime(today.year, today.month, 1);
      final end = DateTime(today.year, today.month + 1, 1);
      return (start, end);
    }
  }

  static CategoryBudgetStats compute({
    required CategoryBudget budget,
    required List<LedgerEntry> entries,
    DateTime? now,
  }) {
    final ref = now ?? DateTime.now();
    final today = DateTime(ref.year, ref.month, ref.day);
    final (start, end) = periodBounds(budget.period, ref);

    double total = 0;
    double cash = 0;
    double card = 0;

    for (final e in entries) {
      if (e.type != EntryType.expense || e.isBalanceAdjustment) continue;
      if (e.categoryId != budget.categoryId) continue;
      if (e.timestamp.isBefore(start) || !e.timestamp.isBefore(end)) continue;

      total += e.amount;
      if (e.account == AccountType.cash) cash += e.amount;
      if (e.account == AccountType.card) card += e.amount;
    }

    final remaining = budget.limitAmount - total;
    final daysRemaining = end.difference(today).inDays.clamp(1, 31);
    final dailyAllowance = remaining > 0 ? (remaining / daysRemaining) : 0.0;

    return CategoryBudgetStats(
      budget: budget,
      periodStart: start,
      periodEndExclusive: end,
      totalSpent: total,
      cashSpent: cash,
      cardSpent: card,
      remaining: remaining,
      daysRemaining: daysRemaining,
      dailyAllowance: dailyAllowance,
    );
  }
}
