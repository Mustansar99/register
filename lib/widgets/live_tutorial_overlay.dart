import 'package:flutter/material.dart';

import '../models/account_type.dart';
import '../state/register_controller.dart';
import '../theme/register_theme.dart';
import 'entry_sheet.dart';
import 'transfer_sheet.dart';

class _SpotlightStep {
  const _SpotlightStep({
    required this.title,
    required this.description,
    this.targetKey,
    this.navKey,
    this.window = RegisterWindow.ledger,
    this.previewAction,
  });

  final String title;
  final String description;
  final GlobalKey? targetKey;
  final GlobalKey? navKey;
  final RegisterWindow window;
  final String? previewAction; // 'add' | 'spend' | 'transfer'
}

/// Runs a live, spotlight-guided tutorial that points to actual UI elements,
/// highlights the active top-bar tab when switching windows, and opens
/// the Add/Spend/Transfer sheets while explaining them.
Future<void> runLiveRegisterTutorial(
  BuildContext context, {
  required RegisterController controller,
}) async {
  controller.setActiveWindow(RegisterWindow.ledger);
  controller.setTab(AccountType.all);
  await Future<void>.delayed(const Duration(milliseconds: 120));
  if (!context.mounted) return;

  final steps = <_SpotlightStep>[
    _SpotlightStep(
      title: 'Top Navigation Bar',
      description:
          'Switch instantly between Ledger, Scratch, Budgets, and Settings from anywhere—no swiping needed.',
      targetKey: controller.keyTopNav,
      window: RegisterWindow.ledger,
    ),
    _SpotlightStep(
      title: 'Hold Balance to Adjust',
      description:
          'Press and hold your balance number anytime to reset or adjust an account balance without deleting past entries.',
      targetKey: controller.keyBalance,
      window: RegisterWindow.ledger,
    ),
    _SpotlightStep(
      title: 'Calendar Menu',
      description:
          'Tap the Calendar button on the right (or hold the month pill below) to jump to any day or month with activity dots.',
      targetKey: controller.keyCalendarBtn,
      window: RegisterWindow.ledger,
    ),
    _SpotlightStep(
      title: 'Account Binder Tabs',
      description:
          'Tap All, Cash, Card, or Savings to view combined or individual account balances.',
      targetKey: controller.keyAccountTabs,
      window: RegisterWindow.ledger,
    ),
    _SpotlightStep(
      title: 'Budget & Day Totals',
      description:
          'Your monthly budget sits right above your selected day\'s total and monthly spending.',
      targetKey: controller.keyBudgetCard,
      window: RegisterWindow.ledger,
    ),
    _SpotlightStep(
      title: 'Entry-Type Filter Bar',
      description:
          'Tap All, Spending, Addition, or Transfer to filter any day\'s entries.',
      targetKey: controller.keyFilterBar,
      window: RegisterWindow.ledger,
    ),
    _SpotlightStep(
      title: 'Adding Income (+ Add)',
      description:
          'Tap + Add to log income. Open the Add menu below to see quick category selection.',
      targetKey: controller.keyAddBtn,
      window: RegisterWindow.ledger,
      previewAction: 'add',
    ),
    _SpotlightStep(
      title: 'Logging Spending (- Spend)',
      description:
          'Tap - Spend to record expenses. Open the Spending menu to pick a category, enter the amount, and save.',
      targetKey: controller.keySpendBtn,
      window: RegisterWindow.ledger,
      previewAction: 'spend',
    ),
    _SpotlightStep(
      title: 'Transfers (⇄)',
      description:
          'Tap ⇄ to move money between Cash, Card, and Savings with live source and destination balances.',
      targetKey: controller.keyTransferBtn,
      window: RegisterWindow.ledger,
      previewAction: 'transfer',
    ),
    _SpotlightStep(
      title: 'Scratch Book: Combine & Separate',
      description:
          'Write notes in separate daily boxes, or tap Combine here to merge every day into one continuous sheet.',
      navKey: controller.keyNavScratch,
      targetKey: controller.keyScratchCombine,
      window: RegisterWindow.scratchBook,
    ),
    _SpotlightStep(
      title: 'Scratch Book: Headings & Smart Bullets',
      description:
          'Use H1 and H2 for real large headings, — Line for dividers, and • Bullet for smart lists that auto-continue on Enter.',
      navKey: controller.keyNavScratch,
      targetKey: controller.keyScratchToolbar,
      window: RegisterWindow.scratchBook,
    ),
    _SpotlightStep(
      title: 'Category Budgets: Weekly & Monthly',
      description:
          'Tap + New here to set a Weekly (starts Monday) or Monthly budget from recommended categories or create a new category. Track total spent, daily allowance, and "Out of budget" alerts.',
      navKey: controller.keyNavBudgets,
      targetKey: controller.keyBudgetNewBtn,
      window: RegisterWindow.budgets,
    ),
    _SpotlightStep(
      title: 'Settings & PDF Reports',
      description:
          'Export & share monthly PDF statements right here below Google Drive Backup—plus switch themes, currency, reminders, or replay this tutorial.',
      navKey: controller.keyNavSettings,
      targetKey: controller.keySettingsPdf,
      window: RegisterWindow.settings,
    ),
    const _SpotlightStep(
      title: 'Home-Screen Widgets',
      description:
          'Add the Spending Widget (today\'s total + entry details, aligned +, ⇄, - buttons, and fast Select Later capture) and the Scratch Book Widget (recent notes, tap to open Scratch Book).',
      window: RegisterWindow.ledger,
    ),
  ];

  await Navigator.of(context).push(
    PageRouteBuilder<void>(
      opaque: false,
      barrierColor: Colors.transparent,
      pageBuilder: (ctx, _, _) => _LiveTutorialOverlay(
        controller: controller,
        steps: steps,
      ),
    ),
  );

  controller.setActiveWindow(RegisterWindow.ledger);
  await controller.markTutorialSeen();
}

class _LiveTutorialOverlay extends StatefulWidget {
  const _LiveTutorialOverlay({
    required this.controller,
    required this.steps,
  });

  final RegisterController controller;
  final List<_SpotlightStep> steps;

  @override
  State<_LiveTutorialOverlay> createState() => _LiveTutorialOverlayState();
}

class _LiveTutorialOverlayState extends State<_LiveTutorialOverlay> {
  int _index = 0;
  Rect? _targetRect;
  Rect? _navRect;
  bool _sheetOpen = false;

  @override
  void initState() {
    super.initState();
    _applyStep();
  }

  Rect? _measureKey(GlobalKey? key) {
    if (key?.currentContext == null) return null;
    final box = key!.currentContext!.findRenderObject() as RenderBox?;
    if (box == null || !box.hasSize) return null;
    final offset = box.localToGlobal(Offset.zero);
    return (offset & box.size).inflate(6);
  }

  void _applyStep() {
    final step = widget.steps[_index];
    widget.controller.setActiveWindow(step.window);

    WidgetsBinding.instance.addPostFrameCallback((_) async {
      if (!mounted) return;
      final tCtx = step.targetKey?.currentContext;
      if (tCtx != null) {
        await Scrollable.ensureVisible(
          tCtx,
          duration: const Duration(milliseconds: 180),
          alignment: 0.4,
        );
      }
      if (!mounted) return;
      setState(() {
        _navRect = _measureKey(step.navKey);
        _targetRect = _measureKey(step.targetKey);
      });
    });
  }

  Future<void> _previewCurrentSheet() async {
    final step = widget.steps[_index];
    if (step.previewAction == null || _sheetOpen) return;
    _sheetOpen = true;
    if (step.previewAction == 'add') {
      await showEntrySheet(
        context,
        controller: widget.controller,
        isIncome: true,
        targetDate: widget.controller.selectedDate,
      );
    } else if (step.previewAction == 'spend') {
      await showEntrySheet(
        context,
        controller: widget.controller,
        isIncome: false,
        targetDate: widget.controller.selectedDate,
      );
    } else if (step.previewAction == 'transfer') {
      await showTransferSheet(
        context,
        controller: widget.controller,
        targetDate: widget.controller.selectedDate,
      );
    }
    _sheetOpen = false;
  }

  void _next() {
    widget.controller.hapticSelection();
    if (_index < widget.steps.length - 1) {
      setState(() => _index++);
      _applyStep();
    } else {
      Navigator.of(context).pop();
    }
  }

  void _back() {
    widget.controller.hapticSelection();
    if (_index > 0) {
      setState(() => _index--);
      _applyStep();
    }
  }

  @override
  Widget build(BuildContext context) {
    final rc = Theme.of(context).extension<RegisterColors>()!;
    final spec = Theme.of(context).extension<RegisterThemeSpec>()!;
    final step = widget.steps[_index];
    final mq = MediaQuery.of(context);
    final isLast = _index == widget.steps.length - 1;

    final showBelow = _targetRect == null ||
        _targetRect!.center.dy < mq.size.height * 0.48;

    return Material(
      type: MaterialType.transparency,
      child: Stack(
        children: [
          Positioned.fill(
            child: CustomPaint(
              painter: _SpotlightPainter(
                rect: _targetRect,
                navRect: _navRect,
                borderColor: rc.accentBlue,
              ),
            ),
          ),
          Positioned(
            left: 16,
            right: 16,
            top: showBelow
                ? ((_targetRect?.bottom ?? mq.padding.top + 64) + 14)
                    .clamp(mq.padding.top + 16, mq.size.height - 260)
                : null,
            bottom: showBelow
                ? null
                : ((mq.size.height - (_targetRect?.top ?? mq.size.height * 0.6)) +
                        14)
                    .clamp(mq.padding.bottom + 16, mq.size.height - 260),
            child: Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: rc.cardBg,
                borderRadius: BorderRadius.circular(spec.cardRadius),
                border: Border.all(color: rc.accentBlue, width: 2),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.35),
                    blurRadius: 18,
                    offset: const Offset(0, 8),
                  ),
                ],
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        'STEP ${_index + 1} OF ${widget.steps.length}',
                        style: TextStyle(
                          fontFamily: 'monospace',
                          fontSize: 10.5,
                          fontWeight: FontWeight.w800,
                          color: rc.accentBlue,
                        ),
                      ),
                      TextButton(
                        onPressed: () => Navigator.of(context).pop(),
                        style: TextButton.styleFrom(
                          visualDensity: VisualDensity.compact,
                        ),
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
                  Text(
                    step.title,
                    style: TextStyle(
                      fontSize: 17,
                      fontWeight: FontWeight.w800,
                      color: rc.inkPrimary,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    step.description,
                    style: TextStyle(
                      fontSize: 13.5,
                      height: 1.4,
                      color: rc.inkSecondary,
                    ),
                  ),
                  if (step.previewAction != null) ...[
                    const SizedBox(height: 10),
                    OutlinedButton.icon(
                      onPressed: _previewCurrentSheet,
                      icon: Icon(
                        Icons.open_in_new_rounded,
                        size: 16,
                        color: rc.accentBlue,
                      ),
                      label: Text(
                        step.previewAction == 'add'
                            ? 'Open + Add Menu'
                            : (step.previewAction == 'spend'
                                ? 'Open - Spend Menu'
                                : 'Open Transfer Menu'),
                        style: TextStyle(
                          fontWeight: FontWeight.w700,
                          color: rc.accentBlue,
                        ),
                      ),
                    ),
                  ],
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      if (_index > 0)
                        TextButton(
                          onPressed: _back,
                          child: const Text('Back'),
                        ),
                      const Spacer(),
                      FilledButton(
                        onPressed: _next,
                        child: Text(isLast ? 'Finish' : 'Next'),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _SpotlightPainter extends CustomPainter {
  const _SpotlightPainter({
    required this.rect,
    required this.navRect,
    required this.borderColor,
  });

  final Rect? rect;
  final Rect? navRect;
  final Color borderColor;

  @override
  void paint(Canvas canvas, Size size) {
    final bgPath = Path()
      ..addRect(Rect.fromLTWH(0, 0, size.width, size.height));

    final cutouts = <RRect>[
      if (navRect != null)
        RRect.fromRectAndRadius(navRect!, const Radius.circular(12)),
      if (rect != null)
        RRect.fromRectAndRadius(rect!, const Radius.circular(14)),
    ];

    if (cutouts.isNotEmpty) {
      for (final c in cutouts) {
        bgPath.addRRect(c);
      }
      bgPath.fillType = PathFillType.evenOdd;
      canvas.drawPath(
        bgPath,
        Paint()..color = Colors.black.withValues(alpha: 0.68),
      );
      final stroke = Paint()
        ..color = borderColor
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.5;
      for (final c in cutouts) {
        canvas.drawRRect(c, stroke);
      }
    } else {
      canvas.drawPath(
        bgPath,
        Paint()..color = Colors.black.withValues(alpha: 0.68),
      );
    }
  }

  @override
  bool shouldRepaint(covariant _SpotlightPainter old) =>
      old.rect != rect ||
      old.navRect != navRect ||
      old.borderColor != borderColor;
}
