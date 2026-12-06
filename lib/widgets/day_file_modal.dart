import 'package:flutter/material.dart';

import '../models/ledger_entry.dart';
import '../state/register_controller.dart';
import '../theme/register_theme.dart';
import 'day_file_card.dart';
import 'entry_sheet.dart';
import 'ink_entry_row.dart';

/// Opens a day's "file" with a smooth pull-out animation so you can add, edit,
/// or delete entries for that specific day (including past days).
Future<void> showDayFileModal(
  BuildContext context, {
  required DateTime date,
  required RegisterController controller,
}) {
  return showGeneralDialog(
    context: context,
    barrierDismissible: true,
    barrierLabel: 'Day File',
    barrierColor: Colors.black54,
    transitionDuration: const Duration(milliseconds: 240),
    pageBuilder: (context, anim1, anim2) {
      return _DayFileDialog(date: date, controller: controller);
    },
    transitionBuilder: (context, anim, _, child) {
      final curved = CurvedAnimation(parent: anim, curve: Curves.easeOutCubic);
      return FadeTransition(
        opacity: curved,
        child: ScaleTransition(
          scale: Tween<double>(begin: 0.90, end: 1.0).animate(curved),
          child: child,
        ),
      );
    },
  );
}

class _DayFileDialog extends StatelessWidget {
  const _DayFileDialog({
    required this.date,
    required this.controller,
  });

  final DateTime date;
  final RegisterController controller;

  @override
  Widget build(BuildContext context) {
    final rc = Theme.of(context).extension<RegisterColors>()!;

    return AnimatedBuilder(
      animation: controller,
      builder: (context, _) {
        final tab = controller.selectedTab;
        final dayEntries = controller.entriesForTab(tab).where((e) {
          return e.timestamp.year == date.year &&
              e.timestamp.month == date.month &&
              e.timestamp.day == date.day;
        }).toList();

        double spent = 0;
        for (final e in dayEntries) {
          if (e.type == EntryType.expense) spent += e.amount;
        }

        return Center(
          child: Material(
            color: Colors.transparent,
            child: Container(
              width: MediaQuery.of(context).size.width * 0.92,
              constraints: BoxConstraints(
                maxHeight: MediaQuery.of(context).size.height * 0.78,
              ),
              decoration: BoxDecoration(
                color: rc.cardBg,
                borderRadius: BorderRadius.circular(22),
                border: Border.all(color: rc.ruledLine, width: 1.2),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.25),
                    blurRadius: 28,
                    offset: const Offset(0, 12),
                  ),
                ],
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  // Top file tab header
                  Container(
                    padding: const EdgeInsets.fromLTRB(18, 16, 12, 14),
                    decoration: BoxDecoration(
                      color: rc.paperBg,
                      borderRadius: const BorderRadius.vertical(
                        top: Radius.circular(21),
                      ),
                    ),
                    child: Row(
                      children: [
                        Icon(Icons.folder_open_rounded,
                            color: rc.accentBlue, size: 22),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                formatDayTitle(date),
                                style: TextStyle(
                                  fontSize: 16,
                                  fontWeight: FontWeight.w700,
                                  color: rc.inkPrimary,
                                ),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                '${controller.formatAmount(spent)} spent · ${tab.label}',
                                style: TextStyle(
                                  fontSize: 12.5,
                                  color: rc.inkSecondary,
                                  fontFeatures: const [
                                    FontFeature.tabularFigures()
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ),
                        IconButton(
                          icon: Icon(Icons.close_rounded, color: rc.inkSecondary),
                          onPressed: () => Navigator.of(context).pop(),
                        ),
                      ],
                    ),
                  ),
                  Divider(height: 1, color: rc.ruledLine),
                  Flexible(
                    child: dayEntries.isEmpty
                        ? Padding(
                            padding: const EdgeInsets.all(28),
                            child: Text(
                              'No entries for this day.',
                              style: TextStyle(color: rc.inkSecondary),
                            ),
                          )
                        : ListView.separated(
                            shrinkWrap: true,
                            padding: const EdgeInsets.symmetric(vertical: 6),
                            itemCount: dayEntries.length,
                            separatorBuilder: (_, _) => Divider(
                              height: 1,
                              indent: 62,
                              color: rc.ruledLine,
                            ),
                            itemBuilder: (context, index) {
                              final entry = dayEntries[index];
                              return InkEntryRow(
                                entry: entry,
                                activeTab: tab,
                                formattedAmount:
                                    controller.formatAmount(entry.amount),
                                onTap: () {
                                  showEntrySheet(
                                    context,
                                    controller: controller,
                                    isIncome: entry.type == EntryType.income,
                                    targetDate: date,
                                    existingEntry: entry,
                                  );
                                },
                                trailingAction: IconButton(
                                  icon: Icon(
                                    Icons.delete_outline_rounded,
                                    size: 19,
                                    color: rc.inkSecondary,
                                  ),
                                  onPressed: () {
                                    if (entry.id != null) {
                                      controller.deleteEntry(entry.id!);
                                    }
                                  },
                                ),
                              );
                            },
                          ),
                  ),
                  Divider(height: 1, color: rc.ruledLine),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(16, 12, 16, 14),
                    child: Row(
                      children: [
                        Expanded(
                          child: OutlinedButton.icon(
                            onPressed: () {
                              showEntrySheet(
                                context,
                                controller: controller,
                                isIncome: true,
                                targetDate: date,
                              );
                            },
                            icon: Icon(Icons.add_rounded,
                                color: rc.incomeGreen, size: 18),
                            label: Text(
                              'Add Money',
                              style: TextStyle(color: rc.incomeGreen),
                            ),
                            style: OutlinedButton.styleFrom(
                              side: BorderSide(
                                color: rc.incomeGreen.withValues(alpha: 0.4),
                              ),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(12),
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: FilledButton.icon(
                            onPressed: () {
                              showEntrySheet(
                                context,
                                controller: controller,
                                isIncome: false,
                                targetDate: date,
                              );
                            },
                            icon: const Icon(Icons.remove_rounded, size: 18),
                            label: const Text('Add Spending'),
                            style: FilledButton.styleFrom(
                              backgroundColor: rc.expenseRed,
                              foregroundColor: Colors.white,
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(12),
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}
