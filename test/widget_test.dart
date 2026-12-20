import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:register/models/account_type.dart';
import 'package:register/models/ledger_entry.dart';
import 'package:register/screens/home_screen.dart';
import 'package:register/state/register_controller.dart';
import 'package:register/theme/register_theme.dart';
import 'package:register/widgets/entry_sheet.dart';

void main() {
  testWidgets('Register HomeScreen renders balance header, tabs, and 0 balance',
      (WidgetTester tester) async {
    final controller = RegisterController();
    controller.isLoading = false;

    await tester.pumpWidget(
      MaterialApp(
        theme: buildRegisterThemeForId(
          RegisterThemeId.archivalPaper,
          Brightness.light,
        ),
        home: HomeScreen(controller: controller),
      ),
    );

    expect(find.text('REGISTER · TOTAL REMAINING'), findsOneWidget);
    expect(find.text('All'), findsWidgets);
    expect(find.text('Spending'), findsOneWidget);
    expect(find.text('Addition'), findsOneWidget);
    expect(find.text('Transfer'), findsOneWidget);
    expect(find.text("TODAY'S TOTAL"), findsOneWidget);
    expect(find.text('SPENT THIS MONTH'), findsOneWidget);
    expect(find.text('Cash'), findsWidgets);
    expect(find.text('Card'), findsWidgets);
    expect(find.text('Savings'), findsWidgets);
    expect(find.text('Rs'), findsWidgets);
    expect(find.text('0'), findsWidgets);
  });

  test('RegisterController defaults to no decimals and enforces month bounds', () {
    final controller = RegisterController();
    expect(controller.showDecimals, isFalse);
    expect(controller.formatNumber(125.75), '126');
    expect(controller.canGoNextMonth, isFalse);
    expect(
      controller.minAllowedMonth,
      DateTime(DateTime.now().year, 1),
    );
  });

  test('suggestIconForCategoryName assigns relevant icons from keywords', () {
    expect(
      suggestIconForCategoryName('Morning Coffee', isIncome: false),
      Icons.local_cafe_rounded,
    );
    expect(
      suggestIconForCategoryName('Gym Membership', isIncome: false),
      Icons.fitness_center_rounded,
    );
    expect(
      suggestIconForCategoryName('Client Salary', isIncome: true),
      Icons.work_rounded,
    );
  });

  test('LedgerEntry transfer displayTitle formats From -> To', () {
    final entry = LedgerEntry(
      type: EntryType.transfer,
      amount: 500,
      account: AccountType.card,
      toAccount: AccountType.cash,
      categoryId: 'transfer',
      categoryName: 'Card → Cash',
      iconCodePoint: Icons.swap_horiz_rounded.codePoint,
      timestamp: DateTime(2026, 12, 1, 14, 30),
    );
    expect(entry.displayTitle(), 'Card → Cash');
    expect(entry.involvesAccount(AccountType.card), isTrue);
    expect(entry.involvesAccount(AccountType.cash), isTrue);
    expect(entry.involvesAccount(AccountType.savings), isFalse);
  });

  test('EntryFilter and totals exclude balance_reset adjustments', () {
    final controller = RegisterController();
    final now = DateTime.now();
    controller.selectedDate = DateTime(now.year, now.month, now.day);
    controller.selectedMonth = DateTime(now.year, now.month);
    controller.monthEntries = [
      LedgerEntry(
        type: EntryType.expense,
        amount: 200,
        account: AccountType.cash,
        categoryId: 'food',
        categoryName: 'Food',
        iconCodePoint: Icons.restaurant_rounded.codePoint,
        timestamp: now,
      ),
      LedgerEntry(
        type: EntryType.expense,
        amount: 80,
        account: AccountType.cash,
        categoryId: 'balance_reset',
        categoryName: 'Cash: Changed from 1980 to 1900',
        iconCodePoint: Icons.tune_rounded.codePoint,
        timestamp: now,
      ),
      LedgerEntry(
        type: EntryType.income,
        amount: 500,
        account: AccountType.card,
        categoryId: 'salary',
        categoryName: 'Salary',
        iconCodePoint: Icons.work_rounded.codePoint,
        timestamp: now,
      ),
      LedgerEntry(
        type: EntryType.transfer,
        amount: 150,
        account: AccountType.card,
        toAccount: AccountType.cash,
        categoryId: 'transfer',
        categoryName: 'Card → Cash',
        iconCodePoint: Icons.swap_horiz_rounded.codePoint,
        timestamp: now,
      ),
    ];
    controller.todayEntries = List.of(controller.monthEntries);

    expect(controller.monthlySpentForTab(AccountType.all), 200);
    expect(controller.todaySpentForTab(AccountType.all), 200);
    expect(controller.todayIncomeForTab(AccountType.all), 500);

    controller.setEntryFilter(EntryFilter.transfer);
    expect(controller.entriesForSelectedDay(AccountType.all).length, 1);

    controller.setEntryFilter(EntryFilter.expense);
    expect(controller.entriesForSelectedDay(AccountType.all).length, 2);

    controller.setEntryFilter(EntryFilter.all);
    expect(controller.entriesForSelectedDay(AccountType.all).length, 4);
  });

  test('buildBalanceResetEntry creates readable adjustment for decrease and increase', () {
    final controller = RegisterController();
    controller.accountBalances = {
      AccountType.cash: 1980,
      AccountType.card: 500,
      AccountType.savings: 0,
    };

    final decrease = controller.buildBalanceResetEntry(
      account: AccountType.cash,
      newBalance: 1900,
    );
    expect(decrease, isNotNull);
    expect(decrease!.type, EntryType.expense);
    expect(decrease.amount, 80);
    expect(decrease.categoryId, 'balance_reset');
    expect(decrease.categoryName, 'Cash: Changed from 1980 to 1900');
    expect(decrease.isBalanceAdjustment, isTrue);

    final increase = controller.buildBalanceResetEntry(
      account: AccountType.card,
      newBalance: 750,
    );
    expect(increase, isNotNull);
    expect(increase!.type, EntryType.income);
    expect(increase.amount, 250);
    expect(increase.categoryName, 'Card: Changed from 500 to 750');

    final noChange = controller.buildBalanceResetEntry(
      account: AccountType.cash,
      newBalance: 1980,
    );
    expect(noChange, isNull);
  });
}
