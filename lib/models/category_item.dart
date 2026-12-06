import 'package:flutter/material.dart';

/// A spending or income category with a neat Material icon.
class CategoryItem {
  const CategoryItem({
    required this.id,
    required this.name,
    required this.iconCodePoint,
    required this.isIncome,
    this.isCustom = false,
  });

  final String id;
  final String name;
  final int iconCodePoint;
  final bool isIncome;
  final bool isCustom;

  IconData get icon => resolveCategoryIcon(iconCodePoint);

  Map<String, Object?> toMap() {
    return {
      'id': id,
      'name': name,
      'icon_code_point': iconCodePoint,
      'is_income': isIncome ? 1 : 0,
      'is_custom': isCustom ? 1 : 0,
    };
  }

  factory CategoryItem.fromMap(Map<String, Object?> map) {
    return CategoryItem(
      id: map['id']! as String,
      name: map['name']! as String,
      iconCodePoint: map['icon_code_point']! as int,
      isIncome: (map['is_income']! as int) == 1,
      isCustom: (map['is_custom']! as int) == 1,
    );
  }
}

/// Curated icon palette so release builds keep all selectable icons intact.
final List<IconData> selectableCategoryIcons = [
  Icons.free_breakfast_rounded,
  Icons.lunch_dining_rounded,
  Icons.dinner_dining_rounded,
  Icons.cookie_rounded,
  Icons.local_cafe_rounded,
  Icons.shopping_bag_rounded,
  Icons.shopping_cart_rounded,
  Icons.medical_services_rounded,
  Icons.directions_bus_rounded,
  Icons.local_gas_station_rounded,
  Icons.receipt_long_rounded,
  Icons.home_rounded,
  Icons.bolt_rounded,
  Icons.wifi_rounded,
  Icons.phone_android_rounded,
  Icons.school_rounded,
  Icons.book_rounded,
  Icons.movie_rounded,
  Icons.fitness_center_rounded,
  Icons.pets_rounded,
  Icons.checkroom_rounded,
  Icons.flight_rounded,
  Icons.account_balance_wallet_rounded,
  Icons.savings_rounded,
  Icons.work_rounded,
  Icons.card_giftcard_rounded,
  Icons.replay_rounded,
  Icons.star_rounded,
  Icons.attach_money_rounded,
  Icons.category_rounded,
];

IconData resolveCategoryIcon(int codePoint) {
  for (final icon in selectableCategoryIcons) {
    if (icon.codePoint == codePoint) return icon;
  }
  return Icons.category_rounded;
}

/// Built-in spending and income categories.
final List<CategoryItem> defaultCategories = [
  // Spending
  CategoryItem(
    id: 'sp_breakfast',
    name: 'Breakfast',
    iconCodePoint: Icons.free_breakfast_rounded.codePoint,
    isIncome: false,
  ),
  CategoryItem(
    id: 'sp_lunch',
    name: 'Lunch',
    iconCodePoint: Icons.lunch_dining_rounded.codePoint,
    isIncome: false,
  ),
  CategoryItem(
    id: 'sp_dinner',
    name: 'Dinner',
    iconCodePoint: Icons.dinner_dining_rounded.codePoint,
    isIncome: false,
  ),
  CategoryItem(
    id: 'sp_snack',
    name: 'Snack',
    iconCodePoint: Icons.cookie_rounded.codePoint,
    isIncome: false,
  ),
  CategoryItem(
    id: 'sp_essential',
    name: 'Essential',
    iconCodePoint: Icons.shopping_bag_rounded.codePoint,
    isIncome: false,
  ),
  CategoryItem(
    id: 'sp_medicine',
    name: 'Medicine',
    iconCodePoint: Icons.medical_services_rounded.codePoint,
    isIncome: false,
  ),
  CategoryItem(
    id: 'sp_transport',
    name: 'Transport',
    iconCodePoint: Icons.directions_bus_rounded.codePoint,
    isIncome: false,
  ),
  CategoryItem(
    id: 'sp_bills',
    name: 'Bills',
    iconCodePoint: Icons.receipt_long_rounded.codePoint,
    isIncome: false,
  ),
  CategoryItem(
    id: 'sp_coffee',
    name: 'Coffee',
    iconCodePoint: Icons.local_cafe_rounded.codePoint,
    isIncome: false,
  ),
  CategoryItem(
    id: 'sp_shopping',
    name: 'Shopping',
    iconCodePoint: Icons.checkroom_rounded.codePoint,
    isIncome: false,
  ),

  // Income
  CategoryItem(
    id: 'in_budget',
    name: 'Monthly Budget',
    iconCodePoint: Icons.account_balance_wallet_rounded.codePoint,
    isIncome: true,
  ),
  CategoryItem(
    id: 'in_pocket',
    name: 'Pocket Money',
    iconCodePoint: Icons.savings_rounded.codePoint,
    isIncome: true,
  ),
  CategoryItem(
    id: 'in_salary',
    name: 'Salary',
    iconCodePoint: Icons.work_rounded.codePoint,
    isIncome: true,
  ),
  CategoryItem(
    id: 'in_gift',
    name: 'Gift',
    iconCodePoint: Icons.card_giftcard_rounded.codePoint,
    isIncome: true,
  ),
  CategoryItem(
    id: 'in_refund',
    name: 'Refund',
    iconCodePoint: Icons.replay_rounded.codePoint,
    isIncome: true,
  ),
  CategoryItem(
    id: 'in_bonus',
    name: 'Bonus',
    iconCodePoint: Icons.star_rounded.codePoint,
    isIncome: true,
  ),
];
