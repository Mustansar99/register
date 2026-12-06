import 'dart:async';
import 'dart:math';

import 'package:flutter/material.dart';

import '../services/notification_service.dart';
import '../state/register_controller.dart';
import '../theme/register_theme.dart';
import 'home_screen.dart';

/// Single startup loading screen that runs real initialization in the background
/// while displaying a random Register-themed loading line with animated dots.
class LoadingStartupScreen extends StatefulWidget {
  const LoadingStartupScreen({super.key, required this.controller});
  final RegisterController controller;

  @override
  State<LoadingStartupScreen> createState() => _LoadingStartupScreenState();
}

class _LoadingStartupScreenState extends State<LoadingStartupScreen> {
  static const List<String> _loadingLines = [
    'Gathering Pencils',
    'Erasing Random Doodles',
    'Sharpening Ledgers',
    'Straightening Paper Edges',
    'Counting Loose Coins',
    'Checking Ink Levels',
    'Flipping to Today\'s Page',
  ];

  late final String _line;
  Timer? _dotTimer;
  int _dotCount = 1;
  bool _ready = false;

  @override
  void initState() {
    super.initState();
    _line = _loadingLines[Random().nextInt(_loadingLines.length)];
    _dotTimer = Timer.periodic(const Duration(milliseconds: 360), (_) {
      if (!mounted) return;
      setState(() => _dotCount = (_dotCount % 3) + 1);
    });
    _initializeApp();
  }

  Future<void> _initializeApp() async {
    final minDelay = Future<void>.delayed(const Duration(milliseconds: 950));
    await Future.wait([
      NotificationService.instance.init(),
      widget.controller.init(),
      minDelay,
    ]);
    if (!mounted) return;
    setState(() => _ready = true);
  }

  @override
  void dispose() {
    _dotTimer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final rc = Theme.of(context).extension<RegisterColors>()!;
    if (_ready) {
      return HomeScreen(controller: widget.controller);
    }

    final dots = '.' * _dotCount;

    return Scaffold(
      backgroundColor: rc.paperBg,
      body: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            _ThemeLogoPreview(
              themeId: widget.controller.themeId,
              rc: rc,
            ),
            const SizedBox(height: 22),
            SizedBox(
              width: 260,
              child: Text(
                '$_line$dots',
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w600,
                  color: rc.inkSecondary,
                  letterSpacing: 0.1,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ThemeLogoPreview extends StatelessWidget {
  const _ThemeLogoPreview({required this.themeId, required this.rc});
  final RegisterThemeId themeId;
  final RegisterColors rc;

  @override
  Widget build(BuildContext context) {
    final spec = Theme.of(context).extension<RegisterThemeSpec>()!;
    return Container(
      width: 96,
      height: 96,
      decoration: BoxDecoration(
        color: rc.cardBg,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: spec.borderColor, width: 2),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.14),
            blurRadius: 16,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: CustomPaint(
        painter: _RegisterLogoPainter(rc: rc, spec: spec),
      ),
    );
  }
}

class _RegisterLogoPainter extends CustomPainter {
  const _RegisterLogoPainter({required this.rc, required this.spec});
  final RegisterColors rc;
  final RegisterThemeSpec spec;

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    final bookRect = RRect.fromRectAndRadius(
      Rect.fromLTWH(w * 0.24, h * 0.16, w * 0.52, h * 0.68),
      Radius.circular(spec.useMonoDisplay ? 4 : 6),
    );

    canvas.drawRRect(
      bookRect,
      Paint()..color = rc.paperBg,
    );
    canvas.drawRRect(
      bookRect,
      Paint()
        ..color = spec.borderColor
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.6,
    );

    // Spine line
    canvas.drawLine(
      Offset(w * 0.35, h * 0.16),
      Offset(w * 0.35, h * 0.84),
      Paint()
        ..color = rc.accentBlue
        ..strokeWidth = 2.2,
    );

    // Bookmark ribbon
    final ribbon = Path()
      ..moveTo(w * 0.56, h * 0.16)
      ..lineTo(w * 0.56, h * 0.42)
      ..lineTo(w * 0.62, h * 0.36)
      ..lineTo(w * 0.68, h * 0.42)
      ..lineTo(w * 0.68, h * 0.16)
      ..close();
    canvas.drawPath(ribbon, Paint()..color = rc.accentBlue);

    // Ledger lines
    final linePaint = Paint()
      ..strokeWidth = 2.6
      ..strokeCap = spec.useMonoDisplay ? StrokeCap.square : StrokeCap.round;

    canvas.drawLine(
      Offset(w * 0.43, h * 0.53),
      Offset(w * 0.67, h * 0.53),
      linePaint..color = rc.inkPrimary,
    );
    canvas.drawLine(
      Offset(w * 0.43, h * 0.63),
      Offset(w * 0.62, h * 0.63),
      linePaint..color = rc.incomeGreen,
    );
    canvas.drawLine(
      Offset(w * 0.43, h * 0.73),
      Offset(w * 0.57, h * 0.73),
      linePaint..color = rc.expenseRed,
    );
  }

  @override
  bool shouldRepaint(covariant _RegisterLogoPainter old) =>
      old.rc != rc || old.spec != spec;
}
