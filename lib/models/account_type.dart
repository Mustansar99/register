import 'package:flutter/material.dart';

/// Represents the four tabs in Register: combined overview + three accounts.
enum AccountType {
  all('all', 'All', Icons.menu_book_rounded),
  cash('cash', 'Cash', Icons.payments_outlined),
  card('card', 'Card', Icons.credit_card_rounded),
  savings('savings', 'Savings', Icons.savings_outlined);

  const AccountType(this.id, this.label, this.icon);

  final String id;
  final String label;
  final IconData icon;

  /// Only the three concrete accounts that hold balances and accept entries.
  static const List<AccountType> concreteAccounts = [
    AccountType.cash,
    AccountType.card,
    AccountType.savings,
  ];

  static AccountType fromId(String id) {
    return AccountType.values.firstWhere(
      (e) => e.id == id,
      orElse: () => AccountType.cash,
    );
  }
}
