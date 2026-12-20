import 'package:flutter/material.dart';

import '../state/register_controller.dart';
import '../theme/register_theme.dart';

class _TutorialStep {
  const _TutorialStep({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.details,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final String details;
}

const List<_TutorialStep> _steps = [
  _TutorialStep(
    icon: Icons.menu_book_rounded,
    title: 'Your Daily Ledger',
    subtitle: 'Fast, tactile personal bookkeeping',
    details:
        'Tap + Add or - Spend at the bottom to record entries. Step day-by-day with the arrows, or long-press the month pill to jump via the calendar.',
  ),
  _TutorialStep(
    icon: Icons.tab_rounded,
    title: 'Account Binder Tabs',
    subtitle: 'All · Cash · Card · Savings',
    details:
        'Swipe or tap the binder tabs to inspect your combined balance or isolate Cash, Card, and Savings individually.',
  ),
  _TutorialStep(
    icon: Icons.filter_alt_outlined,
    title: 'Totals & Entry Filters',
    subtitle: "Today's Total · Monthly Spend · Filter Bar",
    details:
        "See Today's Total and Spent This Month right at the top. Use the All / Spending / Addition / Transfer bar to filter any day's entries.",
  ),
  _TutorialStep(
    icon: Icons.swap_horiz_rounded,
    title: 'Better Transfer Tracking',
    subtitle: 'Clear From → To account movement',
    details:
        'Use ⇄ to move money between Cash, Card, and Savings with live account balances. Tap any transfer row later to edit or delete it.',
  ),
  _TutorialStep(
    icon: Icons.tune_rounded,
    title: 'Reset Account Balance',
    subtitle: 'Adjust without losing history',
    details:
        'Tap the Tune icon in the top header to update an account balance directly. Register logs a readable adjustment (e.g. Cash: Changed from 1980 to 1900) without touching past entries.',
  ),
  _TutorialStep(
    icon: Icons.edit_note_rounded,
    title: 'Scratch Book',
    subtitle: 'Daily notebook with Combine & Separate',
    details:
        'Open Scratch Book from the top header to jot daily notes with headings, bullets, and checklists. Tap Combine to view all days continuously, or Separate to split them back.',
  ),
  _TutorialStep(
    icon: Icons.pie_chart_outline_rounded,
    title: 'Category Budgets',
    subtitle: 'Weekly (Mon–Sun) & Monthly limits',
    details:
        'Open Budgets from the top header to set Weekly or Monthly limits per category. Track Total, Cash, and Card spending, remaining/overspent status, and your dynamic daily allowance.',
  ),
  _TutorialStep(
    icon: Icons.widgets_outlined,
    title: 'Home-Screen Widget',
    subtitle: 'Theme-matched 1-tap quick capture',
    details:
        'Add the Register widget to your Android home screen. Tap +, -, or ⇄ for an instant overlay with your top categories—or tap Select Later to save the amount now and pick a category later.',
  ),
];

/// Shows the interactive first-run / replayable tutorial dialog.
Future<void> showRegisterTutorial(
  BuildContext context, {
  required RegisterController controller,
}) async {
  await showDialog<void>(
    context: context,
    barrierDismissible: false,
    builder: (ctx) => _TutorialDialog(controller: controller),
  );
  await controller.markTutorialSeen();
}

class _TutorialDialog extends StatefulWidget {
  const _TutorialDialog({required this.controller});
  final RegisterController controller;

  @override
  State<_TutorialDialog> createState() => _TutorialDialogState();
}

class _TutorialDialogState extends State<_TutorialDialog> {
  final PageController _pageCtrl = PageController();
  int _index = 0;

  @override
  void dispose() {
    _pageCtrl.dispose();
    super.dispose();
  }

  void _next() {
    widget.controller.hapticSelection();
    if (_index < _steps.length - 1) {
      _pageCtrl.nextPage(
        duration: const Duration(milliseconds: 220),
        curve: Curves.easeOutCubic,
      );
    } else {
      Navigator.of(context).pop();
    }
  }

  void _back() {
    widget.controller.hapticSelection();
    if (_index > 0) {
      _pageCtrl.previousPage(
        duration: const Duration(milliseconds: 220),
        curve: Curves.easeOutCubic,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final rc = Theme.of(context).extension<RegisterColors>()!;
    final spec = Theme.of(context).extension<RegisterThemeSpec>()!;
    final isLast = _index == _steps.length - 1;

    return Dialog(
      backgroundColor: rc.cardBg,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(spec.cardRadius),
        side: BorderSide(color: spec.borderColor, width: spec.borderWidth),
      ),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 380, maxHeight: 470),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(18, 14, 18, 16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    'STEP ${_index + 1} OF ${_steps.length}',
                    style: TextStyle(
                      fontFamily: 'monospace',
                      fontSize: 10.5,
                      fontWeight: FontWeight.w800,
                      letterSpacing: 0.8,
                      color: rc.inkSecondary,
                    ),
                  ),
                  TextButton(
                    onPressed: () {
                      widget.controller.hapticLight();
                      Navigator.of(context).pop();
                    },
                    child: Text(
                      'Skip',
                      style: TextStyle(
                        fontWeight: FontWeight.w700,
                        color: rc.inkSecondary,
                      ),
                    ),
                  ),
                ],
              ),
              Expanded(
                child: PageView.builder(
                  controller: _pageCtrl,
                  itemCount: _steps.length,
                  onPageChanged: (i) => setState(() => _index = i),
                  itemBuilder: (context, i) {
                    final s = _steps[i];
                    return Center(
                      child: SingleChildScrollView(
                        padding: const EdgeInsets.symmetric(horizontal: 4),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                          Container(
                            width: 64,
                            height: 64,
                            decoration: BoxDecoration(
                              color: rc.accentBlue.withValues(alpha: 0.12),
                              borderRadius: BorderRadius.circular(18),
                              border: Border.all(
                                color: rc.accentBlue.withValues(alpha: 0.35),
                              ),
                            ),
                            child: Icon(
                              s.icon,
                              size: 32,
                              color: rc.accentBlue,
                            ),
                          ),
                          const SizedBox(height: 16),
                          Text(
                            s.title,
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.w800,
                              color: rc.inkPrimary,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            s.subtitle,
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              fontSize: 12.5,
                              fontWeight: FontWeight.w700,
                              color: rc.accentBlue,
                            ),
                          ),
                          const SizedBox(height: 12),
                          Text(
                            s.details,
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              fontSize: 13.5,
                              height: 1.45,
                              color: rc.inkSecondary,
                            ),
                          ),
                        ],
                        ),
                      ),
                    );
                  },
                ),
              ),
              const SizedBox(height: 10),
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: List.generate(_steps.length, (i) {
                  final active = i == _index;
                  return AnimatedContainer(
                    duration: const Duration(milliseconds: 180),
                    margin: const EdgeInsets.symmetric(horizontal: 3),
                    width: active ? 18 : 6,
                    height: 6,
                    decoration: BoxDecoration(
                      color: active ? rc.accentBlue : rc.ruledLine,
                      borderRadius: BorderRadius.circular(999),
                    ),
                  );
                }),
              ),
              const SizedBox(height: 14),
              Row(
                children: [
                  if (_index > 0)
                    TextButton(
                      onPressed: _back,
                      child: const Text('Back'),
                    )
                  else
                    const SizedBox(width: 64),
                  const Spacer(),
                  FilledButton(
                    onPressed: _next,
                    child: Text(isLast ? 'Get Started' : 'Next'),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
