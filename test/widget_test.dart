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
    expect(find.text('All'), findsOneWidget);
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
}
