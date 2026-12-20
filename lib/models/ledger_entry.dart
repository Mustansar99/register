import 'package:flutter/material.dart';
import 'account_type.dart';
import 'category_item.dart';

enum EntryType {
  expense('expense'),
  income('income'),
  transfer('transfer');

  const EntryType(this.id);
  final String id;

  static EntryType fromId(String id) {
    return EntryType.values.firstWhere(
      (e) => e.id == id,
      orElse: () => EntryType.expense,
    );
  }
}

/// A single financial record in Register (spending, income, or transfer).
class LedgerEntry {
  const LedgerEntry({
    this.id,
    required this.type,
    required this.amount,
    required this.account,
    this.toAccount,
    required this.categoryId,
    required this.categoryName,
    required this.iconCodePoint,
    this.note = '',
    required this.timestamp,
  });

  final int? id;
  final EntryType type;
  final double amount;
  final AccountType account;
  final AccountType? toAccount;
  final String categoryId;
  final String categoryName;
  final int iconCodePoint;
  final String note;
  final DateTime timestamp;

  IconData get icon => type == EntryType.transfer
      ? Icons.swap_horiz_rounded
      : resolveCategoryIcon(iconCodePoint);

  bool get isBalanceAdjustment => categoryId == 'balance_reset';

  bool get isUncategorized => categoryId == 'uncategorized';

  bool involvesAccount(AccountType target) {
    if (target == AccountType.all) return true;
    return account == target || toAccount == target;
  }

  /// Display title: e.g. "Card → Cash" for transfers, or categoryName otherwise.
  String displayTitle() {
    if (type == EntryType.transfer && toAccount != null) {
      return '${account.label} → ${toAccount!.label}';
    }
    return categoryName;
  }

  LedgerEntry copyWith({
    int? id,
    EntryType? type,
    double? amount,
    AccountType? account,
    AccountType? toAccount,
    String? categoryId,
    String? categoryName,
    int? iconCodePoint,
    String? note,
    DateTime? timestamp,
  }) {
    return LedgerEntry(
      id: id ?? this.id,
      type: type ?? this.type,
      amount: amount ?? this.amount,
      account: account ?? this.account,
      toAccount: toAccount ?? this.toAccount,
      categoryId: categoryId ?? this.categoryId,
      categoryName: categoryName ?? this.categoryName,
      iconCodePoint: iconCodePoint ?? this.iconCodePoint,
      note: note ?? this.note,
      timestamp: timestamp ?? this.timestamp,
    );
  }

  Map<String, Object?> toMap() {
    return {
      if (id != null) 'id': id,
      'type': type.id,
      'amount': amount,
      'account': account.id,
      'to_account': toAccount?.id,
      'category_id': categoryId,
      'category_name': categoryName,
      'icon_code_point': iconCodePoint,
      'note': note,
      'timestamp': timestamp.millisecondsSinceEpoch,
    };
  }

  factory LedgerEntry.fromMap(Map<String, Object?> map) {
    return LedgerEntry(
      id: map['id'] as int?,
      type: EntryType.fromId(map['type']! as String),
      amount: (map['amount']! as num).toDouble(),
      account: AccountType.fromId(map['account']! as String),
      toAccount: map['to_account'] != null
          ? AccountType.fromId(map['to_account']! as String)
          : null,
      categoryId: map['category_id']! as String,
      categoryName: map['category_name']! as String,
      iconCodePoint: map['icon_code_point']! as int,
      note: (map['note'] as String?) ?? '',
      timestamp: DateTime.fromMillisecondsSinceEpoch(map['timestamp']! as int),
    );
  }
}
