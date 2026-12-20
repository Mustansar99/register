import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../models/account_type.dart';
import '../models/ledger_entry.dart';
import '../theme/register_theme.dart';
import 'register_decorations.dart';

/// A single ledger line styled like crisp ink on register paper.
class InkEntryRow extends StatelessWidget {
  const InkEntryRow({
    super.key,
    required this.entry,
    required this.activeTab,
    required this.formattedAmount,
    this.currencySymbol,
    this.formattedNumber,
    this.onTap,
    this.trailingAction,
  });

  final LedgerEntry entry;
  final AccountType activeTab;
  final String formattedAmount;
  final String? currencySymbol;
  final String? formattedNumber;
  final VoidCallback? onTap;
  final Widget? trailingAction;

  @override
  Widget build(BuildContext context) {
    final rc = Theme.of(context).extension<RegisterColors>()!;
    final timeStr = DateFormat('h:mm a').format(entry.timestamp);

    final Color amountColor;
    final String prefix;
    switch (entry.type) {
      case EntryType.expense:
        amountColor = rc.expenseRed;
        prefix = '- ';
      case EntryType.income:
        amountColor = rc.incomeGreen;
        prefix = '+ ';
      case EntryType.transfer:
        if (activeTab != AccountType.all && entry.toAccount == activeTab) {
          amountColor = rc.incomeGreen;
          prefix = '+ ';
        } else if (activeTab != AccountType.all && entry.account == activeTab) {
          amountColor = rc.expenseRed;
          prefix = '- ';
        } else {
          amountColor = rc.transferAmber;
          prefix = '⇄ ';
        }
    }

    final subtitleParts = <String>[];
    if (entry.type == EntryType.transfer && entry.toAccount != null) {
      if (activeTab == AccountType.all) {
        subtitleParts.add('From ${entry.account.label} to ${entry.toAccount!.label}');
      } else if (entry.toAccount == activeTab) {
        subtitleParts.add('Received from ${entry.account.label}');
      } else {
        subtitleParts.add('Sent to ${entry.toAccount!.label}');
      }
    } else if (activeTab == AccountType.all) {
      subtitleParts.add(entry.account.label);
    }
    if (entry.isBalanceAdjustment) {
      subtitleParts.add('Balance adjustment');
    } else if (entry.isUncategorized) {
      subtitleParts.add('Tap to select category');
    }
    if (entry.note.trim().isNotEmpty) {
      subtitleParts.add(entry.note.trim());
    }
    subtitleParts.add(timeStr);

    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(10),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
        child: Row(
          children: [
            Container(
              width: 36,
              height: 36,
              decoration: BoxDecoration(
                color: amountColor.withValues(alpha: 0.10),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Icon(entry.icon, size: 19, color: amountColor),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    entry.displayTitle(),
                    style: TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w600,
                      color: rc.inkPrimary,
                      letterSpacing: -0.1,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  const SizedBox(height: 2),
                  Text(
                    subtitleParts.join(' · '),
                    style: TextStyle(
                      fontSize: 12,
                      color: rc.inkSecondary,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            if (currencySymbol != null && formattedNumber != null)
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    prefix.trim(),
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w700,
                      color: amountColor,
                    ),
                  ),
                  const SizedBox(width: 3),
                  CurrencyBadge(
                    symbol: currencySymbol!,
                    size: CurrencyBadgeSize.sm,
                  ),
                  const SizedBox(width: 4),
                  Text(
                    formattedNumber!,
                    style: TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w700,
                      color: amountColor,
                      fontFeatures: const [FontFeature.tabularFigures()],
                    ),
                  ),
                ],
              )
            else
              Text(
                '$prefix$formattedAmount',
                style: TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w700,
                  color: amountColor,
                  fontFeatures: const [FontFeature.tabularFigures()],
                ),
              ),
            if (trailingAction != null) ...[
              const SizedBox(width: 4),
              trailingAction!,
            ],
          ],
        ),
      ),
    );
  }
}
