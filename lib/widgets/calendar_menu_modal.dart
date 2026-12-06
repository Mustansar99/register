import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../state/register_controller.dart';
import '../theme/register_theme.dart';

/// Calendar menu modal allowing month navigation and day selection.
Future<void> showCalendarMenuModal(
  BuildContext context, {
  required RegisterController controller,
}) {
  return showModalBottomSheet(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    backgroundColor: Colors.transparent,
    builder: (_) => _CalendarMenuModal(controller: controller),
  );
}

class _CalendarMenuModal extends StatefulWidget {
  const _CalendarMenuModal({required this.controller});
  final RegisterController controller;

  @override
  State<_CalendarMenuModal> createState() => _CalendarMenuModalState();
}

class _CalendarMenuModalState extends State<_CalendarMenuModal> {
  late DateTime _viewMonth;
  Set<int> _daysWithEntries = {};

  @override
  void initState() {
    super.initState();
    _viewMonth = DateTime(
      widget.controller.selectedDate.year,
      widget.controller.selectedDate.month,
    );
    _loadDots();
  }

  Future<void> _loadDots() async {
    final days = await widget.controller.datesWithEntriesInMonth(
      _viewMonth.year,
      _viewMonth.month,
    );
    if (mounted) {
      setState(() => _daysWithEntries = days);
    }
  }

  void _shiftMonth(int delta) {
    final c = widget.controller;
    final next = DateTime(_viewMonth.year, _viewMonth.month + delta);
    if (next.isBefore(c.minAllowedMonth) || next.isAfter(c.maxAllowedMonth)) {
      return;
    }
    c.hapticSelection();
    setState(() => _viewMonth = next);
    _loadDots();
  }

  @override
  Widget build(BuildContext context) {
    final rc = Theme.of(context).extension<RegisterColors>()!;
    final spec = Theme.of(context).extension<RegisterThemeSpec>()!;
    final c = widget.controller;
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);

    final firstDay = DateTime(_viewMonth.year, _viewMonth.month, 1);
    final firstDow = firstDay.weekday % 7; // Sun = 0
    final daysInMonth = DateTime(_viewMonth.year, _viewMonth.month + 1, 0).day;

    final canPrev = _viewMonth.isAfter(c.minAllowedMonth);
    final canNext = _viewMonth.isBefore(c.maxAllowedMonth);

    return Container(
      decoration: BoxDecoration(
        color: rc.cardBg,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(22)),
        border: Border(top: BorderSide(color: spec.borderColor, width: 1.5)),
      ),
      padding: const EdgeInsets.fromLTRB(18, 16, 18, 24),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'Calendar Menu',
                style: TextStyle(
                  fontSize: 17,
                  fontWeight: FontWeight.w800,
                  fontFamily: spec.useSerifDisplay ? 'Georgia' : null,
                  color: rc.inkPrimary,
                ),
              ),
              IconButton(
                onPressed: () => Navigator.of(context).pop(),
                icon: Icon(Icons.close_rounded, color: rc.inkSecondary),
                visualDensity: VisualDensity.compact,
              ),
            ],
          ),
          const SizedBox(height: 8),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
            decoration: BoxDecoration(
              color: rc.paperBg,
              borderRadius: BorderRadius.circular(spec.buttonRadius),
              border: Border.all(color: rc.ruledLine),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                IconButton(
                  onPressed: canPrev ? () => _shiftMonth(-1) : null,
                  icon: Icon(
                    Icons.chevron_left_rounded,
                    color: canPrev
                        ? rc.inkPrimary
                        : rc.inkSecondary.withValues(alpha: 0.3),
                  ),
                  visualDensity: VisualDensity.compact,
                ),
                Text(
                  DateFormat('MMMM yyyy').format(_viewMonth),
                  style: TextStyle(
                    fontSize: 14.5,
                    fontWeight: FontWeight.w800,
                    fontFamily: spec.useSerifDisplay ? 'Georgia' : null,
                    color: rc.inkPrimary,
                  ),
                ),
                IconButton(
                  onPressed: canNext ? () => _shiftMonth(1) : null,
                  icon: Icon(
                    Icons.chevron_right_rounded,
                    color: canNext
                        ? rc.inkPrimary
                        : rc.inkSecondary.withValues(alpha: 0.3),
                  ),
                  visualDensity: VisualDensity.compact,
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          Row(
            children: const ['Sun', 'Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat']
                .map(
                  (d) => Expanded(
                    child: Center(
                      child: Text(
                        d,
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ),
                )
                .toList(),
          ),
          const SizedBox(height: 8),
          GridView.builder(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 7,
              mainAxisSpacing: 4,
              crossAxisSpacing: 4,
            ),
            itemCount: firstDow + daysInMonth,
            itemBuilder: (context, idx) {
              if (idx < firstDow) return const SizedBox.shrink();
              final dayNum = idx - firstDow + 1;
              final cellDate =
                  DateTime(_viewMonth.year, _viewMonth.month, dayNum);
              final isToday = cellDate == today;
              final isSelected = cellDate.year == c.selectedDate.year &&
                  cellDate.month == c.selectedDate.month &&
                  cellDate.day == c.selectedDate.day;
              final isFuture = cellDate.isAfter(today);
              final hasEntries = _daysWithEntries.contains(dayNum);

              return InkWell(
                onTap: isFuture
                    ? null
                    : () async {
                        c.hapticLight();
                        await c.setSelectedDate(cellDate);
                        if (context.mounted) Navigator.of(context).pop();
                      },
                borderRadius: BorderRadius.circular(9),
                child: Container(
                  decoration: BoxDecoration(
                    color: isSelected ? rc.accentBlue : Colors.transparent,
                    borderRadius: BorderRadius.circular(9),
                    border: isToday && !isSelected
                        ? Border.all(color: rc.accentBlue, width: 1.4)
                        : null,
                  ),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Text(
                        '$dayNum',
                        style: TextStyle(
                          fontSize: 12.5,
                          fontWeight: FontWeight.w700,
                          color: isSelected
                              ? Colors.white
                              : isFuture
                                  ? rc.inkSecondary.withValues(alpha: 0.3)
                                  : isToday
                                      ? rc.accentBlue
                                      : rc.inkPrimary,
                        ),
                      ),
                      if (hasEntries) ...[
                        const SizedBox(height: 2),
                        Container(
                          width: 4,
                          height: 4,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: isSelected ? Colors.white : rc.incomeGreen,
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              );
            },
          ),
          const SizedBox(height: 12),
          Divider(color: rc.ruledLine),
          const SizedBox(height: 8),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Row(
                children: [
                  Container(
                    width: 6,
                    height: 6,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: rc.incomeGreen,
                    ),
                  ),
                  const SizedBox(width: 6),
                  Text(
                    'Dots mark days with entries',
                    style: TextStyle(fontSize: 11.5, color: rc.inkSecondary),
                  ),
                ],
              ),
              OutlinedButton(
                onPressed: () async {
                  c.hapticLight();
                  await c.jumpToToday();
                  if (context.mounted) Navigator.of(context).pop();
                },
                style: OutlinedButton.styleFrom(
                  side: BorderSide(color: rc.ruledLine),
                  padding:
                      const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(spec.buttonRadius),
                  ),
                ),
                child: Text(
                  'Go to Today',
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    color: rc.accentBlue,
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
