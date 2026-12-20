import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:intl/intl.dart';

import '../models/account_type.dart';
import '../models/ledger_entry.dart';
import '../services/pdf_report_service.dart';
import '../state/register_controller.dart';
import '../theme/register_theme.dart';
import '../widgets/calendar_menu_modal.dart';
import '../widgets/day_file_modal.dart';
import '../widgets/entry_sheet.dart';
import '../widgets/ink_entry_row.dart';
import '../widgets/register_decorations.dart';
import '../widgets/reset_balance_dialog.dart';
import '../widgets/transfer_sheet.dart';
import '../widgets/tutorial_dialog.dart';
import 'category_budgets_screen.dart';
import 'scratch_book_screen.dart';
import 'settings_screen.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key, required this.controller});
  final RegisterController controller;

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> with WidgetsBindingObserver {
  late final PageController _pageController;
  bool _generatingReport = false;
  bool _tutorialLaunched = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _pageController = PageController(
      initialPage: widget.controller.selectedTab.index,
    );
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _pageController.dispose();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      widget.controller.drainPendingWidgetEntries();
    }
  }

  void _selectTab(AccountType tab) {
    if (widget.controller.selectedTab == tab) return;
    widget.controller.hapticSelection();
    widget.controller.setTab(tab);
    _pageController.animateToPage(
      tab.index,
      duration: const Duration(milliseconds: 240),
      curve: Curves.easeOutCubic,
    );
  }

  Future<void> _sharePdfReport() async {
    if (_generatingReport) return;
    widget.controller.hapticLight();
    setState(() => _generatingReport = true);
    try {
      await PdfReportService.generateAndShareReport(widget.controller);
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Could not generate report: $e')),
        );
      }
    } finally {
      if (mounted) setState(() => _generatingReport = false);
    }
  }

  Future<void> _editMonthlyBudget() async {
    final c = widget.controller;
    c.hapticLight();
    final current = c.monthlyBudget;
    final ctrl = TextEditingController(
      text: current > 0 ? current.toStringAsFixed(0) : '',
    );

    final result = await showDialog<double>(
      context: context,
      builder: (ctx) {
        final rc = Theme.of(ctx).extension<RegisterColors>()!;
        return AlertDialog(
          backgroundColor: rc.cardBg,
          title: Text(
            '${DateFormat('MMMM yyyy').format(c.selectedMonth)} Budget',
            style: TextStyle(color: rc.inkPrimary),
          ),
          content: TextField(
            controller: ctrl,
            autofocus: true,
            keyboardType:
                const TextInputType.numberWithOptions(decimal: true),
            inputFormatters: [
              FilteringTextInputFormatter.allow(RegExp(r'^\d*\.?\d{0,2}')),
            ],
            decoration: InputDecoration(
              prefixText: '${c.currencySymbol} ',
              hintText: '0',
              border: const OutlineInputBorder(),
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(ctx).pop(),
              child: const Text('Cancel'),
            ),
            FilledButton(
              onPressed: () {
                final v = double.tryParse(ctrl.text.trim()) ?? 0;
                Navigator.of(ctx).pop(v);
              },
              child: const Text('Save'),
            ),
          ],
        );
      },
    );

    if (result != null) {
      await c.setMonthlyBudget(result);
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = widget.controller;
    if (!c.isLoading && !c.hasSeenTutorial && !_tutorialLaunched) {
      _tutorialLaunched = true;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) {
          showRegisterTutorial(context, controller: c);
        }
      });
    }
    final rc = Theme.of(context).extension<RegisterColors>()!;
    final spec = Theme.of(context).extension<RegisterThemeSpec>()!;

    return AnimatedBuilder(
      animation: widget.controller,
      builder: (context, _) {
        final c = widget.controller;

        return Scaffold(
          body: RegisterPatternBackground(
            child: SafeArea(
              bottom: false,
              child: Stack(
                children: [
                  Column(
                    children: [
                      _TopBalanceHeader(
                        controller: c,
                        generatingReport: _generatingReport,
                        onOpenCalendar: () {
                          c.hapticLight();
                          showCalendarMenuModal(context, controller: c);
                        },
                        onOpenScratchBook: () {
                          c.hapticLight();
                          Navigator.of(context).push(
                            MaterialPageRoute(
                              builder: (_) => ScratchBookScreen(controller: c),
                            ),
                          );
                        },
                        onOpenBudgets: () {
                          c.hapticLight();
                          Navigator.of(context).push(
                            MaterialPageRoute(
                              builder: (_) =>
                                  CategoryBudgetsScreen(controller: c),
                            ),
                          );
                        },
                        onResetBalance: () {
                          c.hapticLight();
                          showResetBalanceDialog(
                            context,
                            controller: c,
                            initialAccount: c.selectedTab,
                          );
                        },
                        onShareReport: _sharePdfReport,
                        onOpenSettings: () {
                          c.hapticLight();
                          Navigator.of(context).push(
                            MaterialPageRoute(
                              builder: (_) => SettingsScreen(controller: c),
                            ),
                          );
                        },
                      ),
                      _BinderIndexTabs(
                        controller: c,
                        onSelectTab: _selectTab,
                      ),
                      _DayNavigationBar(
                        controller: c,
                        onOpenCalendar: () {
                          c.hapticMedium();
                          showCalendarMenuModal(context, controller: c);
                        },
                      ),
                      Expanded(
                        child: PageView.builder(
                          controller: _pageController,
                          itemCount: AccountType.values.length,
                          onPageChanged: (idx) {
                            final tab = AccountType.values[idx];
                            if (c.selectedTab != tab) {
                              c.hapticSelection();
                              c.setTab(tab);
                            }
                          },
                          itemBuilder: (context, idx) {
                            final tab = AccountType.values[idx];
                            return _SingleDayFeed(
                              controller: c,
                              tab: tab,
                              onEditBudget: _editMonthlyBudget,
                            );
                          },
                        ),
                      ),
                    ],
                  ),

                  // Bottom Mechanical Register Console
                  Positioned(
                    left: 0,
                    right: 0,
                    bottom: 0,
                    child: Container(
                      padding: EdgeInsets.fromLTRB(
                        14,
                        14,
                        14,
                        MediaQuery.of(context).padding.bottom + 14,
                      ),
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          begin: Alignment.bottomCenter,
                          end: Alignment.topCenter,
                          colors: [
                            rc.paperBg,
                            rc.paperBg.withValues(alpha: 0.92),
                            rc.paperBg.withValues(alpha: 0.0),
                          ],
                          stops: const [0.0, 0.72, 1.0],
                        ),
                      ),
                      child: Row(
                        children: [
                          Expanded(
                            flex: 12,
                            child: _RegisterConsoleKey(
                              label: '+ ${spec.addLabel}',
                              background: rc.incomeGreen,
                              foreground: Colors.white,
                              borderColor: spec.borderColor,
                              onTap: () {
                                c.hapticMedium();
                                showEntrySheet(
                                  context,
                                  controller: c,
                                  isIncome: true,
                                  targetDate: c.selectedDate,
                                );
                              },
                            ),
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            flex: 6,
                            child: _RegisterConsoleKey(
                              label: '⇄',
                              icon: Icons.swap_horiz_rounded,
                              background: rc.cardBg,
                              foreground: rc.transferAmber,
                              borderColor: spec.borderColor,
                              onTap: () {
                                c.hapticMedium();
                                showTransferSheet(
                                  context,
                                  controller: c,
                                  targetDate: c.selectedDate,
                                );
                              },
                            ),
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            flex: 12,
                            child: _RegisterConsoleKey(
                              label: '- ${spec.spendLabel}',
                              background: rc.expenseRed,
                              foreground: Colors.white,
                              borderColor: spec.borderColor,
                              onTap: () {
                                c.hapticMedium();
                                showEntrySheet(
                                  context,
                                  controller: c,
                                  isIncome: false,
                                  targetDate: c.selectedDate,
                                );
                              },
                            ),
                          ),
                        ],
                      ),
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

class _TopBalanceHeader extends StatelessWidget {
  const _TopBalanceHeader({
    required this.controller,
    required this.generatingReport,
    required this.onOpenCalendar,
    required this.onOpenScratchBook,
    required this.onOpenBudgets,
    required this.onResetBalance,
    required this.onShareReport,
    required this.onOpenSettings,
  });

  final RegisterController controller;
  final bool generatingReport;
  final VoidCallback onOpenCalendar;
  final VoidCallback onOpenScratchBook;
  final VoidCallback onOpenBudgets;
  final VoidCallback onResetBalance;
  final VoidCallback onShareReport;
  final VoidCallback onOpenSettings;

  @override
  Widget build(BuildContext context) {
    final rc = Theme.of(context).extension<RegisterColors>()!;
    final spec = Theme.of(context).extension<RegisterThemeSpec>()!;
    final activeTab = controller.selectedTab;
    final activeBal = controller.activeBalance;
    final isNeg = activeBal < 0;

    return Container(
      padding: const EdgeInsets.fromLTRB(16, 10, 12, 12),
      decoration: BoxDecoration(
        color: rc.cardBg,
        border: Border(
          bottom: BorderSide(color: rc.ruledLine, width: spec.borderWidth),
        ),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  activeTab == AccountType.all
                      ? spec.eyebrowAll
                      : '${activeTab.label.toUpperCase()} · ${spec.eyebrowAcc}',
                  style: TextStyle(
                    fontFamily: 'monospace',
                    fontSize: 10.5,
                    fontWeight: FontWeight.w700,
                    letterSpacing: 0.9,
                    color: rc.inkSecondary,
                  ),
                ),
                const SizedBox(height: 5),
                AnimatedSwitcher(
                  duration: const Duration(milliseconds: 180),
                  child: Align(
                    alignment: Alignment.centerLeft,
                    key: ValueKey(
                      '${activeTab.id}_${activeBal}_${controller.showDecimals}_${controller.currencySymbol}',
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.center,
                      children: [
                        CurrencyBadge(
                          symbol: controller.currencySymbol,
                          size: CurrencyBadgeSize.lg,
                        ),
                        const SizedBox(width: 8),
                        Flexible(
                          child: Text(
                            '${isNeg ? '-' : ''}${controller.formatNumber(activeBal)}',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontFamily: spec.useSerifDisplay
                                  ? 'Georgia'
                                  : (spec.useMonoDisplay ? 'monospace' : null),
                              fontSize: 30,
                              fontWeight: FontWeight.w800,
                              letterSpacing: -0.6,
                              color: isNeg ? rc.expenseRed : rc.inkPrimary,
                              fontFeatures: const [
                                FontFeature.tabularFigures()
                              ],
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
          ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 162),
            child: Wrap(
              spacing: 6,
              runSpacing: 6,
              alignment: WrapAlignment.end,
              children: [
                _HeaderSquareButton(
                  tooltip: 'Scratch Book',
                  icon: Icons.edit_note_rounded,
                  onTap: onOpenScratchBook,
                ),
                _HeaderSquareButton(
                  tooltip: 'Category Budgets',
                  icon: Icons.pie_chart_outline_rounded,
                  onTap: onOpenBudgets,
                ),
                _HeaderSquareButton(
                  tooltip: 'Reset Balance',
                  icon: Icons.tune_rounded,
                  onTap: onResetBalance,
                ),
                _HeaderSquareButton(
                  tooltip: 'Calendar Menu',
                  icon: Icons.calendar_month_rounded,
                  onTap: onOpenCalendar,
                ),
                _HeaderSquareButton(
                  tooltip: 'Share PDF Report',
                  icon: Icons.picture_as_pdf_rounded,
                  isLoading: generatingReport,
                  onTap: onShareReport,
                ),
                _HeaderSquareButton(
                  tooltip: 'Settings',
                  icon: Icons.settings_rounded,
                  onTap: onOpenSettings,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _HeaderSquareButton extends StatelessWidget {
  const _HeaderSquareButton({
    required this.tooltip,
    required this.icon,
    required this.onTap,
    this.isLoading = false,
  });

  final String tooltip;
  final IconData icon;
  final VoidCallback onTap;
  final bool isLoading;

  @override
  Widget build(BuildContext context) {
    final rc = Theme.of(context).extension<RegisterColors>()!;
    final spec = Theme.of(context).extension<RegisterThemeSpec>()!;

    return Tooltip(
      message: tooltip,
      child: InkWell(
        onTap: isLoading ? null : onTap,
        borderRadius: BorderRadius.circular(spec.buttonRadius),
        child: Container(
          width: 36,
          height: 36,
          decoration: BoxDecoration(
            color: rc.paperBg,
            borderRadius: BorderRadius.circular(spec.buttonRadius),
            border: Border.all(
              color: rc.ruledLine,
              width: spec.borderWidth,
            ),
          ),
          child: isLoading
              ? const Padding(
                  padding: EdgeInsets.all(9),
                  child: CircularProgressIndicator(strokeWidth: 2),
                )
              : Icon(icon, size: 18, color: rc.inkPrimary),
        ),
      ),
    );
  }
}

/// Binder index tabs where the selected account physically pulls upward.
class _BinderIndexTabs extends StatelessWidget {
  const _BinderIndexTabs({
    required this.controller,
    required this.onSelectTab,
  });

  final RegisterController controller;
  final ValueChanged<AccountType> onSelectTab;

  @override
  Widget build(BuildContext context) {
    final rc = Theme.of(context).extension<RegisterColors>()!;
    final spec = Theme.of(context).extension<RegisterThemeSpec>()!;

    return Container(
      padding: const EdgeInsets.fromLTRB(12, 10, 12, 0),
      color: rc.tabBarBg,
      child: Stack(
        alignment: Alignment.bottomCenter,
        children: [
          Positioned(
            left: 0,
            right: 0,
            bottom: 0,
            child: Container(
              height: spec.borderWidth,
              color: spec.borderColor,
            ),
          ),
          Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: AccountType.values.map((tab) {
              final isSelected = controller.selectedTab == tab;
              final bal = controller.balanceFor(tab);

              return Expanded(
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 2.5),
                  child: GestureDetector(
                    onTap: () => onSelectTab(tab),
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 220),
                      curve: Curves.easeOutCubic,
                      padding: EdgeInsets.fromLTRB(
                        4,
                        isSelected ? 12 : 6,
                        4,
                        isSelected ? 10 : 7,
                      ),
                      decoration: BoxDecoration(
                        color: isSelected
                            ? rc.cardBg
                            : rc.paperBg.withValues(alpha: 0.72),
                        borderRadius: BorderRadius.vertical(
                          top: Radius.circular(spec.tabRadius),
                        ),
                        border: Border(
                          top: BorderSide(
                            color:
                                isSelected ? spec.borderColor : rc.ruledLine,
                            width: spec.borderWidth,
                          ),
                          left: BorderSide(
                            color:
                                isSelected ? spec.borderColor : rc.ruledLine,
                            width: spec.borderWidth,
                          ),
                          right: BorderSide(
                            color:
                                isSelected ? spec.borderColor : rc.ruledLine,
                            width: spec.borderWidth,
                          ),
                        ),
                      ),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          if (isSelected)
                            Container(
                              width: 28,
                              height: 3,
                              margin: const EdgeInsets.only(bottom: 4),
                              decoration: BoxDecoration(
                                color: rc.accentBlue,
                                borderRadius: BorderRadius.circular(2),
                              ),
                            ),
                          Text(
                            tab.label,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 11.5,
                              fontWeight: isSelected
                                  ? FontWeight.w800
                                  : FontWeight.w600,
                              color:
                                  isSelected ? rc.inkPrimary : rc.inkSecondary,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              CurrencyBadge(
                                symbol: controller.currencySymbol,
                                size: CurrencyBadgeSize.xs,
                              ),
                              Flexible(
                                child: Text(
                                  controller.formatNumber(bal),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                    fontFamily: 'monospace',
                                    fontSize: 9.5,
                                    fontWeight: FontWeight.w700,
                                    color: bal < 0
                                        ? rc.expenseRed
                                        : (isSelected
                                            ? rc.inkPrimary
                                            : rc.inkSecondary),
                                    fontFeatures: const [
                                      FontFeature.tabularFigures()
                                    ],
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              );
            }).toList(),
          ),
        ],
      ),
    );
  }
}

/// Day-by-day navigation bar with a long-pressable Month pill in the middle.
class _DayNavigationBar extends StatefulWidget {
  const _DayNavigationBar({
    required this.controller,
    required this.onOpenCalendar,
  });

  final RegisterController controller;
  final VoidCallback onOpenCalendar;

  @override
  State<_DayNavigationBar> createState() => _DayNavigationBarState();
}

class _DayNavigationBarState extends State<_DayNavigationBar>
    with SingleTickerProviderStateMixin {
  late final AnimationController _holdCtrl;

  @override
  void initState() {
    super.initState();
    _holdCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 420),
    )..addStatusListener((status) {
        if (status == AnimationStatus.completed) {
          _holdCtrl.reset();
          widget.onOpenCalendar();
        }
      });
  }

  @override
  void dispose() {
    _holdCtrl.dispose();
    super.dispose();
  }

  String _formatDayLabel(DateTime d) {
    final dayName = DateFormat('EEE').format(d);
    final n = d.day;
    final suffix = (n >= 11 && n <= 13)
        ? 'th'
        : switch (n % 10) {
            1 => 'st',
            2 => 'nd',
            3 => 'rd',
            _ => 'th',
          };
    return '$dayName, $n$suffix';
  }

  @override
  Widget build(BuildContext context) {
    final rc = Theme.of(context).extension<RegisterColors>()!;
    final spec = Theme.of(context).extension<RegisterThemeSpec>()!;
    final c = widget.controller;
    final monthLabel = DateFormat('MMMM yyyy').format(c.selectedDate);
    final dayLabel = _formatDayLabel(c.selectedDate);

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: rc.cardBg,
        border: Border(
          bottom: BorderSide(color: rc.ruledLine, width: spec.borderWidth),
        ),
      ),
      child: Row(
        children: [
          _DayStepButton(
            icon: Icons.chevron_left_rounded,
            enabled: c.canGoPreviousDay,
            onTap: () {
              c.hapticLight();
              c.stepDay(-1);
            },
          ),
          Expanded(
            child: Column(
              children: [
                GestureDetector(
                  onTapDown: (_) => _holdCtrl.forward(from: 0),
                  onTapUp: (_) => _holdCtrl.reset(),
                  onTapCancel: () => _holdCtrl.reset(),
                  child: AnimatedBuilder(
                    animation: _holdCtrl,
                    builder: (context, _) {
                      return ClipRRect(
                        borderRadius: BorderRadius.circular(999),
                        child: Stack(
                          alignment: Alignment.center,
                          children: [
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 10,
                                vertical: 3,
                              ),
                              decoration: BoxDecoration(
                                color: rc.tabBarBg,
                                borderRadius: BorderRadius.circular(999),
                                border: Border.all(color: rc.ruledLine),
                              ),
                              child: Text(
                                '$monthLabel · hold',
                                style: TextStyle(
                                  fontSize: 10.5,
                                  fontWeight: FontWeight.w700,
                                  color: rc.inkSecondary,
                                ),
                              ),
                            ),
                            if (_holdCtrl.value > 0)
                              Positioned.fill(
                                child: FractionallySizedBox(
                                  alignment: Alignment.centerLeft,
                                  widthFactor: _holdCtrl.value,
                                  child: Container(
                                    color: rc.accentBlue.withValues(alpha: 0.25),
                                  ),
                                ),
                              ),
                          ],
                        ),
                      );
                    },
                  ),
                ),
                const SizedBox(height: 4),
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    if (c.isSelectedToday) ...[
                      Transform.rotate(
                        angle: spec.useMonoDisplay ? 0 : -0.035,
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 5,
                            vertical: 1.5,
                          ),
                          margin: const EdgeInsets.only(right: 7),
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(4),
                            border: Border.all(
                              color: rc.accentBlue,
                              width: 1.4,
                            ),
                          ),
                          child: Text(
                            spec.todayStamp,
                            style: TextStyle(
                              fontFamily: 'monospace',
                              fontSize: 9.5,
                              fontWeight: FontWeight.w800,
                              letterSpacing: 0.7,
                              color: rc.accentBlue,
                            ),
                          ),
                        ),
                      ),
                    ],
                    Text(
                      dayLabel,
                      style: TextStyle(
                        fontFamily: spec.useSerifDisplay
                            ? 'Georgia'
                            : (spec.useMonoDisplay ? 'monospace' : null),
                        fontSize: 15,
                        fontWeight: FontWeight.w800,
                        color: rc.inkPrimary,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          _DayStepButton(
            icon: Icons.chevron_right_rounded,
            enabled: c.canGoNextDay,
            onTap: () {
              c.hapticLight();
              c.stepDay(1);
            },
          ),
        ],
      ),
    );
  }
}

class _DayStepButton extends StatelessWidget {
  const _DayStepButton({
    required this.icon,
    required this.enabled,
    required this.onTap,
  });

  final IconData icon;
  final bool enabled;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final rc = Theme.of(context).extension<RegisterColors>()!;
    final spec = Theme.of(context).extension<RegisterThemeSpec>()!;

    return InkWell(
      onTap: enabled ? onTap : null,
      borderRadius: BorderRadius.circular(spec.buttonRadius),
      child: Container(
        width: 36,
        height: 36,
        decoration: BoxDecoration(
          color: rc.paperBg,
          borderRadius: BorderRadius.circular(spec.buttonRadius),
          border: Border.all(
            color: enabled
                ? rc.ruledLine
                : rc.ruledLine.withValues(alpha: 0.35),
            width: spec.borderWidth,
          ),
        ),
        child: Icon(
          icon,
          color: enabled
              ? rc.inkPrimary
              : rc.inkSecondary.withValues(alpha: 0.3),
        ),
      ),
    );
  }
}

class _SingleDayFeed extends StatelessWidget {
  const _SingleDayFeed({
    required this.controller,
    required this.tab,
    required this.onEditBudget,
  });

  final RegisterController controller;
  final AccountType tab;
  final VoidCallback onEditBudget;

  @override
  Widget build(BuildContext context) {
    final rc = Theme.of(context).extension<RegisterColors>()!;
    final spec = Theme.of(context).extension<RegisterThemeSpec>()!;
    final dayEntries = controller.entriesForSelectedDay(tab);
    final todaySpent = controller.todaySpentForTab(tab);
    final todayAdded = controller.todayIncomeForTab(tab);
    final monthSpent = controller.monthlySpentForTab(tab);

    double dayAdded = 0;
    double daySpent = 0;
    for (final e in dayEntries) {
      if (e.type == EntryType.income && !e.isBalanceAdjustment) {
        dayAdded += e.amount;
      }
      if (e.type == EntryType.expense && !e.isBalanceAdjustment) {
        daySpent += e.amount;
      }
    }

    final mSpent = monthSpent;
    final budget = controller.monthlyBudget;
    final ratio = budget > 0 ? (mSpent / budget).clamp(0.0, 1.0) : 0.0;
    final overBudget = budget > 0 && mSpent > budget;

    return ListView(
      padding: const EdgeInsets.fromLTRB(14, 12, 14, 120),
      children: [
        // Clearer Totals Strip: Today's Total + Total Spending This Month
        Row(
          children: [
            Expanded(
              child: TactileLedgerCard(
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 10,
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        "TODAY'S TOTAL",
                        style: TextStyle(
                          fontFamily: 'monospace',
                          fontSize: 9.5,
                          fontWeight: FontWeight.w700,
                          letterSpacing: 0.7,
                          color: rc.inkSecondary,
                        ),
                      ),
                      const SizedBox(height: 3),
                      Text(
                        controller.formatAmount(todaySpent),
                        style: TextStyle(
                          fontFamily: 'monospace',
                          fontSize: 16,
                          fontWeight: FontWeight.w800,
                          color: todaySpent > 0 ? rc.expenseRed : rc.inkPrimary,
                          fontFeatures: const [FontFeature.tabularFigures()],
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                      const SizedBox(height: 2),
                      Text(
                        '+${controller.formatAmount(todayAdded)} added',
                        style: TextStyle(
                          fontSize: 10.5,
                          fontWeight: FontWeight.w600,
                          color: rc.incomeGreen,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ],
                  ),
                ),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: TactileLedgerCard(
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 10,
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'SPENT THIS MONTH',
                        style: TextStyle(
                          fontFamily: 'monospace',
                          fontSize: 9.5,
                          fontWeight: FontWeight.w700,
                          letterSpacing: 0.7,
                          color: rc.inkSecondary,
                        ),
                      ),
                      const SizedBox(height: 3),
                      Text(
                        controller.formatAmount(monthSpent),
                        style: TextStyle(
                          fontFamily: 'monospace',
                          fontSize: 16,
                          fontWeight: FontWeight.w800,
                          color: rc.inkPrimary,
                          fontFeatures: const [FontFeature.tabularFigures()],
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                      const SizedBox(height: 2),
                      Text(
                        DateFormat('MMMM yyyy').format(controller.selectedMonth),
                        style: TextStyle(
                          fontSize: 10.5,
                          fontWeight: FontWeight.w600,
                          color: rc.inkSecondary,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 10),

        // Entry-Type Toggle Bar: All / Spending / Addition / Transfer
        _EntryFilterBar(controller: controller),
        const SizedBox(height: 10),

        TactileLedgerCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Container(
                padding: const EdgeInsets.fromLTRB(16, 10, 16, 10),
                decoration: BoxDecoration(
                  color: rc.tabBarBg,
                  border: Border(
                    bottom: BorderSide(
                      color: rc.ruledLine,
                      width: spec.borderWidth,
                    ),
                  ),
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      '${dayEntries.length} ${dayEntries.length == 1 ? 'entry' : 'entries'}',
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                        color: rc.inkSecondary,
                      ),
                    ),
                    Row(
                      children: [
                        Text(
                          '+${controller.formatAmount(dayAdded)}',
                          style: TextStyle(
                            fontFamily: 'monospace',
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                            color: rc.incomeGreen,
                            fontFeatures: const [FontFeature.tabularFigures()],
                          ),
                        ),
                        const SizedBox(width: 10),
                        Text(
                          '-${controller.formatAmount(daySpent)}',
                          style: TextStyle(
                            fontFamily: 'monospace',
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                            color: rc.expenseRed,
                            fontFeatures: const [FontFeature.tabularFigures()],
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              if (dayEntries.isEmpty)
                Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 20,
                    vertical: 38,
                  ),
                  child: Column(
                    children: [
                      Icon(
                        spec.emptyIcon,
                        size: 32,
                        color: rc.inkSecondary.withValues(alpha: 0.65),
                      ),
                      const SizedBox(height: 10),
                      Text(
                        'No entries on ${DateFormat('MMM d').format(controller.selectedDate)}',
                        style: TextStyle(
                          fontSize: 14.5,
                          fontWeight: FontWeight.w700,
                          color: rc.inkPrimary,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        'Tap + ${spec.addLabel}, ⇄, or - ${spec.spendLabel} below to log on this page.',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontSize: 12.5,
                          color: rc.inkSecondary,
                        ),
                      ),
                      if (!controller.isSelectedToday) ...[
                        const SizedBox(height: 14),
                        OutlinedButton(
                          onPressed: () {
                            controller.hapticLight();
                            controller.jumpToToday();
                          },
                          style: OutlinedButton.styleFrom(
                            side: BorderSide(color: rc.ruledLine),
                            shape: RoundedRectangleBorder(
                              borderRadius:
                                  BorderRadius.circular(spec.buttonRadius),
                            ),
                          ),
                          child: Text(
                            'Jump back to Today',
                            style: TextStyle(
                              color: rc.accentBlue,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                      ],
                    ],
                  ),
                )
              else
                ListView.separated(
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  itemCount: dayEntries.length,
                  separatorBuilder: (_, _) => Divider(
                    height: 1,
                    color: rc.ruledLine,
                  ),
                  itemBuilder: (context, idx) {
                    final entry = dayEntries[idx];
                    return InkEntryRow(
                      entry: entry,
                      activeTab: tab,
                      formattedAmount: controller.formatAmount(entry.amount),
                      currencySymbol: controller.currencySymbol,
                      formattedNumber: controller.formatNumber(entry.amount),
                      onTap: () {
                        controller.hapticLight();
                        if (entry.type == EntryType.transfer) {
                          showTransferSheet(
                            context,
                            controller: controller,
                            targetDate: controller.selectedDate,
                            existingEntry: entry,
                          );
                        } else {
                          showEntrySheet(
                            context,
                            controller: controller,
                            isIncome: entry.type == EntryType.income,
                            targetDate: controller.selectedDate,
                            existingEntry: entry,
                          );
                        }
                      },
                    );
                  },
                ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        InkWell(
          onTap: onEditBudget,
          borderRadius: BorderRadius.circular(spec.cardRadius),
          child: TactileLedgerCard(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        '${DateFormat('MMMM').format(controller.selectedDate)} Budget',
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                          color: rc.inkSecondary,
                        ),
                      ),
                      Row(
                        children: [
                          Text(
                            budget > 0
                                ? '${controller.formatAmount(mSpent)} / ${controller.formatAmount(budget)}'
                                : 'Tap to set budget',
                            style: TextStyle(
                              fontFamily: 'monospace',
                              fontSize: 12,
                              fontWeight: FontWeight.w700,
                              color: budget > 0 ? rc.inkPrimary : rc.accentBlue,
                            ),
                          ),
                          const SizedBox(width: 4),
                          Icon(
                            Icons.edit_outlined,
                            size: 13,
                            color: rc.accentBlue,
                          ),
                        ],
                      ),
                    ],
                  ),
                  if (budget > 0) ...[
                    const SizedBox(height: 8),
                    ClipRRect(
                      borderRadius: BorderRadius.circular(4),
                      child: LinearProgressIndicator(
                        value: ratio,
                        minHeight: 6,
                        backgroundColor: rc.ruledLine,
                        valueColor: AlwaysStoppedAnimation<Color>(
                          overBudget ? rc.expenseRed : rc.incomeGreen,
                        ),
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class _RegisterConsoleKey extends StatefulWidget {
  const _RegisterConsoleKey({
    required this.label,
    this.icon,
    required this.background,
    required this.foreground,
    required this.borderColor,
    required this.onTap,
  });

  final String label;
  final IconData? icon;
  final Color background;
  final Color foreground;
  final Color borderColor;
  final VoidCallback onTap;

  @override
  State<_RegisterConsoleKey> createState() => _RegisterConsoleKeyState();
}

class _RegisterConsoleKeyState extends State<_RegisterConsoleKey> {
  bool _pressed = false;

  @override
  Widget build(BuildContext context) {
    final spec = Theme.of(context).extension<RegisterThemeSpec>()!;

    return GestureDetector(
      onTapDown: (_) => setState(() => _pressed = true),
      onTapUp: (_) {
        setState(() => _pressed = false);
        widget.onTap();
      },
      onTapCancel: () => setState(() => _pressed = false),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 80),
        transform: Matrix4.translationValues(0, _pressed ? 2.5 : 0, 0),
        padding: const EdgeInsets.symmetric(vertical: 13, horizontal: 8),
        decoration: BoxDecoration(
          color: widget.background,
          borderRadius: BorderRadius.circular(spec.buttonRadius),
          border: Border.all(
            color: widget.borderColor,
            width: spec.borderWidth,
          ),
          gradient: spec.useMetallicBevel
              ? LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [
                    Color.lerp(widget.background, Colors.white, 0.14)!,
                    widget.background,
                    Color.lerp(widget.background, Colors.black, 0.14)!,
                  ],
                )
              : null,
          boxShadow: _pressed
              ? null
              : [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.35),
                    offset: const Offset(0, 3),
                    blurRadius: 0,
                  ),
                ],
        ),
        child: Center(
          child: widget.icon != null
              ? Icon(
                  widget.icon,
                  size: 22,
                  color: widget.foreground,
                )
              : Text(
                  widget.label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontFamily: spec.useSerifDisplay
                        ? 'Georgia'
                        : (spec.useMonoDisplay ? 'monospace' : null),
                    fontSize: spec.useMonoDisplay ? 12 : 13.5,
                    fontWeight: FontWeight.w800,
                    letterSpacing: spec.useMonoDisplay ? 0.6 : 0.2,
                    color: widget.foreground,
                  ),
                ),
        ),
      ),
    );
  }
}

class _EntryFilterBar extends StatelessWidget {
  const _EntryFilterBar({required this.controller});
  final RegisterController controller;

  @override
  Widget build(BuildContext context) {
    final rc = Theme.of(context).extension<RegisterColors>()!;
    final spec = Theme.of(context).extension<RegisterThemeSpec>()!;

    return Container(
      padding: const EdgeInsets.all(3),
      decoration: BoxDecoration(
        color: rc.tabBarBg,
        borderRadius: BorderRadius.circular(spec.buttonRadius),
        border: Border.all(color: rc.ruledLine, width: spec.borderWidth),
      ),
      child: Row(
        children: EntryFilter.values.map((filter) {
          final selected = controller.entryFilter == filter;
          final activeColor = switch (filter) {
            EntryFilter.all => rc.accentBlue,
            EntryFilter.expense => rc.expenseRed,
            EntryFilter.income => rc.incomeGreen,
            EntryFilter.transfer => rc.transferAmber,
          };
          return Expanded(
            child: GestureDetector(
              onTap: () {
                controller.hapticSelection();
                controller.setEntryFilter(filter);
              },
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 160),
                padding: const EdgeInsets.symmetric(vertical: 7),
                decoration: BoxDecoration(
                  color: selected ? rc.cardBg : Colors.transparent,
                  borderRadius: BorderRadius.circular(
                    (spec.buttonRadius - 3).clamp(4.0, 20.0),
                  ),
                  border: selected
                      ? Border.all(color: activeColor, width: 1.2)
                      : null,
                ),
                child: Text(
                  filter.label,
                  textAlign: TextAlign.center,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 11.5,
                    fontWeight: selected ? FontWeight.w800 : FontWeight.w600,
                    color: selected ? activeColor : rc.inkSecondary,
                  ),
                ),
              ),
            ),
          );
        }).toList(),
      ),
    );
  }
}
