import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:intl/intl.dart';

import '../data/database_helper.dart';
import '../models/account_type.dart';
import '../models/ledger_entry.dart';
import '../state/register_controller.dart';
import '../theme/register_theme.dart';

/// Bridges Register's active theme, today's spending & entry details,
/// Scratch Book recent notes, and quick-capture widget entries with Android widgets.
class WidgetSyncService {
  WidgetSyncService._();
  static final WidgetSyncService instance = WidgetSyncService._();

  static const MethodChannel _channel = MethodChannel('register/widget');

  Future<void> sync(RegisterController controller) async {
    if (kIsWeb || defaultTargetPlatform != TargetPlatform.android) return;
    try {
      final brightness =
          WidgetsBinding.instance.platformDispatcher.platformBrightness;
      final theme = buildRegisterThemeForId(controller.themeId, brightness);
      final rc = theme.extension<RegisterColors>()!;
      final spec = theme.extension<RegisterThemeSpec>()!;

      final topExpense = controller
          .topCategories(isIncome: false, limit: 6)
          .map((c) => {'id': c.id, 'name': c.name, 'icon': c.iconCodePoint})
          .toList();
      final topIncome = controller
          .topCategories(isIncome: true, limit: 6)
          .map((c) => {'id': c.id, 'name': c.name, 'icon': c.iconCodePoint})
          .toList();

      // Build concise summary of today's entries (all entries, not just widget ones)
      final todayList = controller.todayEntriesForTab(AccountType.all);
      final summaryLines = todayList.take(3).map((e) {
        final sign = switch (e.type) {
          EntryType.expense => '-',
          EntryType.income => '+',
          EntryType.transfer => '⇄',
        };
        final title = e.displayTitle();
        final note = e.note.trim().isNotEmpty ? ' (${e.note.trim()})' : '';
        return '$title$note · $sign ${controller.formatAmount(e.amount)}';
      }).join('\n');

      // Recent Scratch Book note
      String scratchDate = 'Tap to open';
      String scratchLines = '';
      try {
        final notes = await DatabaseHelper.instance.getScratchNotes();
        if (notes.isNotEmpty) {
          final latest = notes.first;
          scratchDate = DateFormat('EEE, MMM d').format(latest.date);
          scratchLines = latest.content
              .split('\n')
              .where((l) => l.trim().isNotEmpty)
              .take(4)
              .join('\n');
        }
      } catch (_) {}

      await _channel.invokeMethod('syncWidget', {
        'card_bg': rc.cardBg.toARGB32(),
        'paper_bg': rc.paperBg.toARGB32(),
        'ink_primary': rc.inkPrimary.toARGB32(),
        'ink_secondary': rc.inkSecondary.toARGB32(),
        'accent_blue': rc.accentBlue.toARGB32(),
        'income_green': rc.incomeGreen.toARGB32(),
        'expense_red': rc.expenseRed.toARGB32(),
        'transfer_amber': rc.transferAmber.toARGB32(),
        'border_color': spec.borderColor.toARGB32(),
        'currency_symbol': controller.currencySymbol,
        'show_decimals': controller.showDecimals,
        'today_spent': controller.todaySpentForTab(AccountType.all),
        'theme_label': controller.themeId.label,
        'theme_id': controller.themeId.id,
        'add_label': spec.addLabel,
        'spend_label': spec.spendLabel,
        'today_entries_summary': summaryLines,
        'scratch_recent_date': scratchDate,
        'scratch_recent_lines': scratchLines,
        'top_expense_categories': jsonEncode(topExpense),
        'top_income_categories': jsonEncode(topIncome),
      });
    } on MissingPluginException {
      // Ignored in tests or non-Android environments.
    } catch (_) {
      // Best-effort widget sync.
    }
  }

  Future<String?> consumeLaunchWindow() async {
    if (kIsWeb || defaultTargetPlatform != TargetPlatform.android) return null;
    try {
      return await _channel.invokeMethod<String>('consumeLaunchWindow');
    } on MissingPluginException {
      return null;
    } catch (_) {
      return null;
    }
  }

  Future<List<LedgerEntry>> drainPendingEntries() async {
    if (kIsWeb || defaultTargetPlatform != TargetPlatform.android) return [];
    try {
      final raw = await _channel.invokeMethod<String>('drainPendingEntries');
      if (raw == null || raw.isEmpty || raw == '[]') return [];
      final list = jsonDecode(raw) as List<dynamic>;
      return list.map((item) {
        final m = item as Map<String, dynamic>;
        final type = EntryType.fromId(m['type'] as String? ?? 'expense');
        final account = AccountType.fromId(m['account'] as String? ?? 'cash');
        final toAccStr = m['to_account'] as String?;
        return LedgerEntry(
          type: type,
          amount: (m['amount'] as num).toDouble(),
          account: account,
          toAccount: toAccStr != null ? AccountType.fromId(toAccStr) : null,
          categoryId: m['category_id'] as String? ?? 'uncategorized',
          categoryName: m['category_name'] as String? ?? 'Select Category',
          iconCodePoint:
              (m['icon_code_point'] as num?)?.toInt() ?? Icons.category_rounded.codePoint,
          note: m['note'] as String? ?? '',
          timestamp: DateTime.fromMillisecondsSinceEpoch(
            (m['timestamp'] as num).toInt(),
          ),
        );
      }).toList();
    } on MissingPluginException {
      return [];
    } catch (_) {
      return [];
    }
  }
}
