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
    this.window = RegisterWindow.ledger,
    this.previewAction,
  });

  final String title;
  final String description;
  final GlobalKey? targetKey;
  final RegisterWindow window;
  final String? previewAction; // 'add' | 'spend' | 'transfer'
}

/// Runs a live, spotlight-guided tutorial that points to actual UI elements,
/// switches windows (Scratch Book, Budgets), and opens the Add/Spend/Transfer
/// sheets while explaining them.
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
          'Switch instantly between Ledger, Scratch Book, Budgets, Calendar, PDF, and Settings from anywhere—no swiping needed.',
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
          'Tap + Add to log income. Let\'s open the Add menu so you can see how quick category selection works.',
      targetKey: controller.keyAddBtn,
      window: RegisterWindow.ledger,
      previewAction: 'add',
    ),
    _SpotlightStep(
      title: 'Logging Spending (- Spend)',
      description:
          'Tap - Spend to record expenses. Here is the Spending menu—pick a category, enter the amount, and save.',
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
    const _SpotlightStep(
      title: 'Scratch Book Window',
      description:
          'Here is your Scratch Book: use real H1/H2 headings, smart auto-continuing bullets, and Combine/Separate daily views.',
      window: RegisterWindow.scratchBook,
    ),
    const _SpotlightStep(
      title: 'Category Budgets Window',
      description:
          'Here are Category Budgets: track Weekly (Mon–Sun) or Monthly limits, remaining/overspent alerts, and daily allowance.',
      window: RegisterWindow.budgets,
    ),
    const _SpotlightStep(
      title: 'Home-Screen Widgets',
      description:
          'Add the Spending Widget (with today\'s details + fast Select Later capture) and Scratch Book Widget to your Android home screen!',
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
  bool _sheetOpen = false;

  @override
  void initState() {
    super.initState();
    _applyStep();
  }

  void _applyStep() {
    final step = widget.steps[_index];
    widget.controller.setActiveWindow(step.window);

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      Rect? rect;
      final key = step.targetKey;
      if (key?.currentContext != null) {
        final box = key!.currentContext!.findRenderObject() as RenderBox?;
        if (box != null && box.hasSize) {
          final offset = box.localToGlobal(Offset.zero);
          rect = (offset & box.size).inflate(6);
        }
      }
      setState(() => _targetRect = rect);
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

    // Position callout card above or below the spotlighted target
    final showBelow = _targetRect == null ||
        _targetRect!.center.dy < mq.size.height * 0.5;

    return Material(
      type: MaterialType.transparency,
      child: Stack(
        children: [
          Positioned.fill(
            child: CustomPaint(
              painter: _SpotlightPainter(
                rect: _targetRect,
                borderColor: rc.accentBlue,
              ),
            ),
          ),
          Positioned(
            left: 16,
            right: 16,
            top: showBelow
                ? ((_targetRect?.bottom ?? mq.padding.top + 64) + 14)
                    .clamp(mq.padding.top + 16, mq.size.height - 250)
                : null,
            bottom: showBelow
                ? null
                : ((mq.size.height - (_targetRect?.top ?? mq.size.height * 0.6)) +
                        14)
                    .clamp(mq.padding.bottom + 16, mq.size.height - 250),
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
  const _SpotlightPainter({required this.rect, required this.borderColor});
  final Rect? rect;
  final Color borderColor;

  @override
  void paint(Canvas canvas, Size size) {
    final bgPath = Path()
      ..addRect(Rect.fromLTWH(0, 0, size.width, size.height));

    if (rect != null) {
      final rrect = RRect.fromRectAndRadius(rect!, const Radius.circular(14));
      bgPath.addRRect(rrect);
      bgPath.fillType = PathFillType.evenOdd;
      canvas.drawPath(
        bgPath,
        Paint()..color = Colors.black.withValues(alpha: 0.68),
      );
      canvas.drawRRect(
        rrect,
        Paint()
          ..color = borderColor
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2.5,
      );
    } else {
      canvas.drawPath(
        bgPath,
        Paint()..color = Colors.black.withValues(alpha: 0.68),
      );
    }
  }

  @override
  bool shouldRepaint(covariant _SpotlightPainter old) =>
      old.rect != rect || old.borderColor != borderColor;
}
