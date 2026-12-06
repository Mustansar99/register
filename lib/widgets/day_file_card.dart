import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../models/account_type.dart';
import '../models/ledger_entry.dart';
import '../theme/register_theme.dart';
import 'ink_entry_row.dart';

String formatDayTitle(DateTime date) {
  final dayName = DateFormat('EEEE').format(date);
  final monthName = DateFormat('MMMM').format(date);
  final d = date.day;
  final suffix = (d >= 11 && d <= 13)
      ? 'th'
      : switch (d % 10) {
          1 => 'st',
          2 => 'nd',
          3 => 'rd',
          _ => 'th',
        };
  return '$dayName, $d$suffix of $monthName';
}

/// A day's ledger card ("file") showing date, daily spent total, and entries.
class DayFileCard extends StatefulWidget {
  const DayFileCard({
    super.key,
    required this.date,
    required this.isToday,
    required this.entries,
    required this.activeTab,
    required this.formatAmount,
    required this.onLongPress,
    required this.onTapEntry,
  });

  final DateTime date;
  final bool isToday;
  final List<LedgerEntry> entries;
  final AccountType activeTab;
  final String Function(double) formatAmount;
  final VoidCallback onLongPress;
  final void Function(LedgerEntry entry) onTapEntry;

  @override
  State<DayFileCard> createState() => _DayFileCardState();
}

class _DayFileCardState extends State<DayFileCard> {
  bool _pressing = false;

  double get _daySpent {
    double total = 0;
    for (final e in widget.entries) {
      if (e.type == EntryType.expense) {
        total += e.amount;
      }
    }
    return total;
  }

  @override
  Widget build(BuildContext context) {
    final rc = Theme.of(context).extension<RegisterColors>()!;
    final dayLabel = formatDayTitle(widget.date);

    return GestureDetector(
      onLongPressStart: (_) => setState(() => _pressing = true),
      onLongPressEnd: (_) => setState(() => _pressing = false),
      onLongPressCancel: () => setState(() => _pressing = false),
      onLongPress: widget.onLongPress,
      child: AnimatedScale(
        scale: _pressing ? 0.97 : 1.0,
        duration: const Duration(milliseconds: 140),
        curve: Curves.easeOut,
        child: Container(
          margin: const EdgeInsets.only(bottom: 14),
          decoration: BoxDecoration(
            color: rc.cardBg,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(
              color: widget.isToday
                  ? rc.accentBlue.withValues(alpha: 0.45)
                  : rc.ruledLine,
              width: widget.isToday ? 1.4 : 1.0,
            ),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.04),
                blurRadius: 10,
                offset: const Offset(0, 3),
              ),
            ],
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // File header
              Container(
                padding: const EdgeInsets.fromLTRB(14, 11, 14, 10),
                decoration: BoxDecoration(
                  color: widget.isToday
                      ? rc.accentBlue.withValues(alpha: 0.07)
                      : rc.paperBg.withValues(alpha: 0.55),
                  borderRadius: const BorderRadius.vertical(
                    top: Radius.circular(15),
                  ),
                ),
                child: Row(
                  children: [
                    if (widget.isToday) ...[
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 7,
                          vertical: 2,
                        ),
                        margin: const EdgeInsets.only(right: 8),
                        decoration: BoxDecoration(
                          color: rc.accentBlue,
                          borderRadius: BorderRadius.circular(6),
                        ),
                        child: const Text(
                          'TODAY',
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: 10,
                            fontWeight: FontWeight.w700,
                            letterSpacing: 0.6,
                          ),
                        ),
                      ),
                    ],
                    Expanded(
                      child: Text(
                        dayLabel,
                        style: TextStyle(
                          fontSize: 13.5,
                          fontWeight: FontWeight.w700,
                          color: rc.inkPrimary,
                        ),
                      ),
                    ),
                    Text(
                      '${widget.formatAmount(_daySpent)} spent',
                      style: TextStyle(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w600,
                        color: _daySpent > 0 ? rc.expenseRed : rc.inkSecondary,
                        fontFeatures: const [FontFeature.tabularFigures()],
                      ),
                    ),
                  ],
                ),
              ),
              Divider(height: 1, color: rc.ruledLine),
              if (widget.entries.isEmpty)
                Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 16,
                  ),
                  child: Row(
                    children: [
                      Icon(
                        Icons.edit_note_rounded,
                        size: 18,
                        color: rc.inkSecondary.withValues(alpha: 0.7),
                      ),
                      const SizedBox(width: 8),
                      Text(
                        'No entries yet · Tap + or - to record',
                        style: TextStyle(
                          fontSize: 13,
                          color: rc.inkSecondary,
                        ),
                      ),
                    ],
                  ),
                )
              else
                ListView.separated(
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  itemCount: widget.entries.length,
                  separatorBuilder: (_, _) => Divider(
                    height: 1,
                    indent: 62,
                    color: rc.ruledLine.withValues(alpha: 0.7),
                  ),
                  itemBuilder: (context, index) {
                    final entry = widget.entries[index];
                    return InkEntryRow(
                      entry: entry,
                      activeTab: widget.activeTab,
                      formattedAmount: widget.formatAmount(entry.amount),
                      onTap: () => widget.onTapEntry(entry),
                    );
                  },
                ),
            ],
          ),
        ),
      ),
    );
  }
}
