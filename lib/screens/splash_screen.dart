import 'dart:async';
import 'dart:math';

import 'package:flutter/material.dart';

import '../services/notification_service.dart';
import '../state/register_controller.dart';
import '../theme/register_theme.dart';
import 'register_shell_screen.dart';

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
      return RegisterShellScreen(controller: widget.controller);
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

  RegisterThemeId _resolveConcreteTheme(BuildContext context) {
    if (themeId != RegisterThemeId.system) return themeId;
    final b = MediaQuery.platformBrightnessOf(context);
    return b == Brightness.dark
        ? RegisterThemeId.archivalDark
        : RegisterThemeId.archivalPaper;
  }

  @override
  Widget build(BuildContext context) {
    final concrete = _resolveConcreteTheme(context);
    final spec = Theme.of(context).extension<RegisterThemeSpec>()!;

    return Container(
      width: 100,
      height: 100,
      decoration: BoxDecoration(
        color: concrete == RegisterThemeId.militaryLog
            ? const Color(0xFF2C312B)
            : rc.paperBg,
        gradient: concrete == RegisterThemeId.brushedSteel
            ? const LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [Color(0xFF343942), Color(0xFF20242B)],
              )
            : (concrete == RegisterThemeId.maroonFolio
                ? const LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [Color(0xFF5A2230), Color(0xFF3D141E)],
                  )
                : null),
        borderRadius: BorderRadius.circular(26),
        border: Border.all(color: spec.borderColor, width: 2),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.18),
            blurRadius: 18,
            offset: const Offset(0, 7),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(24),
        child: CustomPaint(
          painter: _RegisterLogoPainter(concreteTheme: concrete, rc: rc),
        ),
      ),
    );
  }
}

class _RegisterLogoPainter extends CustomPainter {
  const _RegisterLogoPainter({
    required this.concreteTheme,
    required this.rc,
  });

  final RegisterThemeId concreteTheme;
  final RegisterColors rc;

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;

    // Military Log split olive/grey diagonal backdrop
    if (concreteTheme == RegisterThemeId.militaryLog) {
      final tri = Path()
        ..moveTo(0, 0)
        ..lineTo(w, 0)
        ..lineTo(0, h)
        ..close();
      canvas.drawPath(tri, Paint()..color = const Color(0xFF3A4338));
    }

    final isMilitary = concreteTheme == RegisterThemeId.militaryLog;
    final isSteel = concreteTheme == RegisterThemeId.brushedSteel;
    final isLeather = concreteTheme == RegisterThemeId.saddleLeather;
    final isMaroon = concreteTheme == RegisterThemeId.maroonFolio;

    final bookRadius = isMilitary ? 3.0 : (isSteel ? 4.0 : (isLeather ? 6.0 : 5.0));
    final bookRect = RRect.fromRectAndRadius(
      Rect.fromLTWH(w * 0.22, h * 0.16, w * 0.56, h * 0.68),
      Radius.circular(bookRadius),
    );

    final Color bookStroke = switch (concreteTheme) {
      RegisterThemeId.archivalPaper => const Color(0xFF1E1A16),
      RegisterThemeId.archivalDark => const Color(0xFFF3EFE6),
      RegisterThemeId.maroonFolio => const Color(0xFFF0C475),
      RegisterThemeId.militaryLog => const Color(0xFFE8EDE3),
      RegisterThemeId.saddleLeather => const Color(0xFFE2A25D),
      RegisterThemeId.brushedSteel => const Color(0xFFA6B0BD),
      RegisterThemeId.system => rc.inkPrimary,
    };

    final Color spineColor = switch (concreteTheme) {
      RegisterThemeId.militaryLog => const Color(0xFF8FB37B),
      RegisterThemeId.brushedSteel => const Color(0xFF7EB6E8),
      _ => bookStroke,
    };

    canvas.drawRRect(bookRect, Paint()..color = rc.cardBg);
    canvas.drawRRect(
      bookRect,
      Paint()
        ..color = bookStroke
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.6,
    );

    // Saddle Leather dashed inner stitch
    if (isLeather) {
      final stitchRect = RRect.fromRectAndRadius(
        Rect.fromLTWH(w * 0.265, h * 0.205, w * 0.47, h * 0.59),
        const Radius.circular(3.5),
      );
      final path = Path()..addRRect(stitchRect);
      final stitchPaint = Paint()
        ..color = const Color(0xFFF8ECDD).withValues(alpha: 0.4)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.2;
      for (final m in path.computeMetrics()) {
        double d = 0;
        while (d < m.length) {
          canvas.drawPath(
            m.extractPath(d, (d + 3.5).clamp(0, m.length)),
            stitchPaint,
          );
          d += 6.5;
        }
      }
    }

    // Brushed Steel corner rivets
    if (isSteel) {
      final rivetPaint = Paint()..color = const Color(0xFF7EB6E8);
      for (final offset in [
        Offset(w * 0.28, h * 0.22),
        Offset(w * 0.72, h * 0.22),
        Offset(w * 0.28, h * 0.78),
        Offset(w * 0.72, h * 0.78),
      ]) {
        canvas.drawCircle(offset, 1.8, rivetPaint);
      }
    }

    // Spine line
    canvas.drawLine(
      Offset(w * 0.34, h * 0.16),
      Offset(w * 0.34, h * 0.84),
      Paint()
        ..color = spineColor
        ..strokeWidth = 2.2,
    );

    // Maroon Folio gold spine bands
    if (isMaroon) {
      final bandPaint = Paint()
        ..color = const Color(0xFFF0C475)
        ..strokeWidth = 2.0;
      canvas.drawLine(Offset(w * 0.22, h * 0.33), Offset(w * 0.34, h * 0.33), bandPaint);
      canvas.drawLine(Offset(w * 0.22, h * 0.67), Offset(w * 0.34, h * 0.67), bandPaint);
    }

    // Bookmark ribbon / tactical tag
    if (isSteel) {
      canvas.drawRect(
        Rect.fromLTWH(w * 0.55, h * 0.16, w * 0.12, h * 0.21),
        Paint()..color = const Color(0xFF7EB6E8),
      );
    } else {
      final ribbonColor = switch (concreteTheme) {
        RegisterThemeId.archivalPaper => const Color(0xFF284D7A),
        RegisterThemeId.archivalDark => const Color(0xFF7CA7DB),
        RegisterThemeId.maroonFolio => const Color(0xFFF0C475),
        RegisterThemeId.militaryLog => const Color(0xFF8FB37B),
        RegisterThemeId.saddleLeather => const Color(0xFFE2A25D),
        _ => rc.accentBlue,
      };
      final ribbon = Path()
        ..moveTo(w * 0.56, h * 0.16)
        ..lineTo(w * 0.56, h * 0.40)
        ..lineTo(w * 0.62, h * 0.34)
        ..lineTo(w * 0.68, h * 0.40)
        ..lineTo(w * 0.68, h * 0.16)
        ..close();
      canvas.drawPath(ribbon, Paint()..color = ribbonColor);

      if (concreteTheme == RegisterThemeId.archivalPaper ||
          concreteTheme == RegisterThemeId.archivalDark) {
        canvas.drawPath(
          ribbon,
          Paint()
            ..color = bookStroke
            ..style = PaintingStyle.stroke
            ..strokeWidth = 1.6
            ..strokeJoin = StrokeJoin.round,
        );
      } else if (isMilitary) {
        final chev = Path()
          ..moveTo(w * 0.59, h * 0.26)
          ..lineTo(w * 0.62, h * 0.225)
          ..lineTo(w * 0.65, h * 0.26);
        canvas.drawPath(
          chev,
          Paint()
            ..color = const Color(0xFF2C312B)
            ..style = PaintingStyle.stroke
            ..strokeWidth = 1.8
            ..strokeCap = StrokeCap.square,
        );
      }
    }

    // 3 Ledger Lines
    final linePaint = Paint()
      ..strokeWidth = 2.6
      ..strokeCap = isMilitary ? StrokeCap.square : StrokeCap.round;

    canvas.drawLine(
      Offset(w * 0.42, h * 0.52),
      Offset(w * 0.68, h * 0.52),
      linePaint..color = rc.inkPrimary,
    );
    canvas.drawLine(
      Offset(w * 0.42, h * 0.62),
      Offset(w * 0.63, h * 0.62),
      linePaint..color = rc.incomeGreen,
    );
    canvas.drawLine(
      Offset(w * 0.42, h * 0.72),
      Offset(w * 0.57, h * 0.72),
      linePaint
        ..color = isMilitary ? const Color(0xFFC99438) : rc.expenseRed,
    );
  }

  @override
  bool shouldRepaint(covariant _RegisterLogoPainter old) =>
      old.concreteTheme != concreteTheme || old.rc != rc;
}
