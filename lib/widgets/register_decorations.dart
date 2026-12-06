import 'package:flutter/material.dart';

import '../theme/register_theme.dart';

enum CurrencyBadgeSize { xs, sm, lg }

/// Outlined currency badge that keeps the symbol distinct from the digits.
class CurrencyBadge extends StatelessWidget {
  const CurrencyBadge({
    super.key,
    required this.symbol,
    this.size = CurrencyBadgeSize.lg,
    this.color,
  });

  final String symbol;
  final CurrencyBadgeSize size;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final rc = Theme.of(context).extension<RegisterColors>()!;
    final spec = Theme.of(context).extension<RegisterThemeSpec>()!;

    final double fontSize;
    final EdgeInsets padding;
    final double borderRadius;
    final Color borderColor;
    final Color textColor;

    switch (size) {
      case CurrencyBadgeSize.lg:
        fontSize = 12.5;
        padding = const EdgeInsets.symmetric(horizontal: 7, vertical: 3);
        borderRadius = 6;
        borderColor = spec.borderColor;
        textColor = color ?? rc.inkPrimary;
      case CurrencyBadgeSize.sm:
        fontSize = 9.5;
        padding = const EdgeInsets.symmetric(horizontal: 4, vertical: 1.5);
        borderRadius = 4;
        borderColor = rc.ruledLine;
        textColor = color ?? rc.inkSecondary;
      case CurrencyBadgeSize.xs:
        fontSize = 8.0;
        padding = const EdgeInsets.symmetric(horizontal: 3, vertical: 1);
        borderRadius = 3;
        borderColor = rc.ruledLine;
        textColor = rc.inkSecondary;
    }

    return Container(
      padding: padding,
      decoration: BoxDecoration(
        color: rc.paperBg,
        borderRadius: BorderRadius.circular(borderRadius),
        border: Border.all(
          color: borderColor,
          width: size == CurrencyBadgeSize.lg ? 1.5 : 1.0,
        ),
      ),
      child: Text(
        symbol,
        style: TextStyle(
          fontFamily: 'monospace',
          fontSize: fontSize,
          fontWeight: FontWeight.w800,
          letterSpacing: 0.4,
          color: textColor,
          height: 1.0,
        ),
      ),
    );
  }
}

/// Paints the theme's signature physical surface texture behind the scaffold.
class RegisterPatternBackground extends StatelessWidget {
  const RegisterPatternBackground({super.key, required this.child});
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final rc = Theme.of(context).extension<RegisterColors>()!;
    final spec = Theme.of(context).extension<RegisterThemeSpec>()!;

    return CustomPaint(
      painter: _SurfacePatternPainter(
        pattern: spec.pattern,
        ink: rc.inkPrimary,
        accent: rc.accentBlue,
      ),
      child: child,
    );
  }
}

class _SurfacePatternPainter extends CustomPainter {
  const _SurfacePatternPainter({
    required this.pattern,
    required this.ink,
    required this.accent,
  });

  final RegisterSurfacePattern pattern;
  final Color ink;
  final Color accent;

  @override
  void paint(Canvas canvas, Size size) {
    switch (pattern) {
      case RegisterSurfacePattern.dotGrid:
        final paint = Paint()..color = ink.withValues(alpha: 0.065);
        const step = 16.0;
        for (double y = 8; y < size.height; y += step) {
          for (double x = 8; x < size.width; x += step) {
            canvas.drawCircle(Offset(x, y), 1.0, paint);
          }
        }
      case RegisterSurfacePattern.ruledLines:
        final paint = Paint()
          ..color = ink.withValues(alpha: 0.065)
          ..strokeWidth = 1.0;
        const step = 28.0;
        for (double y = step; y < size.height; y += step) {
          canvas.drawLine(Offset(0, y), Offset(size.width, y), paint);
        }
      case RegisterSurfacePattern.tacticalHatch:
        final paint = Paint()
          ..color = accent.withValues(alpha: 0.05)
          ..strokeWidth = 3.0;
        const step = 22.0;
        for (double x = -size.height; x < size.width + size.height; x += step) {
          canvas.drawLine(
            Offset(x, 0),
            Offset(x + size.height, size.height),
            paint,
          );
        }
      case RegisterSurfacePattern.leatherGrain:
        final paint = Paint()..color = accent.withValues(alpha: 0.055);
        const step = 11.0;
        for (double y = 5; y < size.height; y += step) {
          for (double x = 5; x < size.width; x += step) {
            canvas.drawCircle(Offset(x, y), 0.9, paint);
          }
        }
      case RegisterSurfacePattern.brushedMetal:
        final paint = Paint()
          ..color = Colors.white.withValues(alpha: 0.025)
          ..strokeWidth = 1.0;
        const step = 6.0;
        for (double x = 0; x < size.width; x += step) {
          canvas.drawLine(Offset(x, 0), Offset(x, size.height), paint);
        }
    }
  }

  @override
  bool shouldRepaint(covariant _SurfacePatternPainter old) {
    return old.pattern != pattern || old.ink != ink || old.accent != accent;
  }
}

/// Card container that applies leather stitching or metal corner rivets per theme.
class TactileLedgerCard extends StatelessWidget {
  const TactileLedgerCard({
    super.key,
    required this.child,
    this.margin,
  });

  final Widget child;
  final EdgeInsetsGeometry? margin;

  @override
  Widget build(BuildContext context) {
    final rc = Theme.of(context).extension<RegisterColors>()!;
    final spec = Theme.of(context).extension<RegisterThemeSpec>()!;

    return Container(
      margin: margin,
      decoration: BoxDecoration(
        color: rc.cardBg,
        borderRadius: BorderRadius.circular(spec.cardRadius),
        border: Border.all(
          color: spec.useStitchedBorder || spec.useMetallicBevel
              ? spec.borderColor
              : rc.ruledLine,
          width: spec.borderWidth,
        ),
        gradient: spec.useMetallicBevel
            ? LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [
                  Color.lerp(rc.cardBg, Colors.white, 0.05)!,
                  rc.cardBg,
                  Color.lerp(rc.cardBg, Colors.black, 0.08)!,
                ],
              )
            : null,
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.14),
            blurRadius: spec.useMetallicBevel ? 10 : 8,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(spec.cardRadius - 1),
        child: Stack(
          children: [
            child,
            if (spec.useStitchedBorder)
              Positioned.fill(
                child: IgnorePointer(
                  child: CustomPaint(
                    painter: _DashedStitchPainter(
                      color: rc.inkPrimary.withValues(alpha: 0.22),
                      radius: spec.cardRadius - 4,
                    ),
                  ),
                ),
              ),
            if (spec.useCornerRivets) ...[
              const Positioned(top: 7, left: 7, child: _MetalRivet()),
              const Positioned(top: 7, right: 7, child: _MetalRivet()),
            ],
          ],
        ),
      ),
    );
  }
}

class _MetalRivet extends StatelessWidget {
  const _MetalRivet();

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 5.5,
      height: 5.5,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: const Color(0xFF7A8494),
        border: Border.all(color: Colors.black45, width: 0.6),
        boxShadow: const [
          BoxShadow(
            color: Colors.white38,
            offset: Offset(-0.5, -0.5),
            blurRadius: 0.5,
          ),
        ],
      ),
    );
  }
}

class _DashedStitchPainter extends CustomPainter {
  const _DashedStitchPainter({required this.color, required this.radius});
  final Color color;
  final double radius;

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Rect.fromLTWH(4.5, 4.5, size.width - 9, size.height - 9);
    if (rect.width <= 0 || rect.height <= 0) return;
    final rrect = RRect.fromRectAndRadius(rect, Radius.circular(radius));
    final path = Path()..addRRect(rrect);

    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.1;

    const dash = 5.0;
    const gap = 4.0;
    for (final metric in path.computeMetrics()) {
      double distance = 0;
      while (distance < metric.length) {
        final next = (distance + dash).clamp(0.0, metric.length);
        canvas.drawPath(metric.extractPath(distance, next), paint);
        distance += dash + gap;
      }
    }
  }

  @override
  bool shouldRepaint(covariant _DashedStitchPainter old) =>
      old.color != color || old.radius != radius;
}

/// Wraps a bottom sheet so only a deliberate long downward swipe dismisses it,
/// preventing accidental closes during horizontal or short swipes.
class LongSwipeDismissSheet extends StatefulWidget {
  const LongSwipeDismissSheet({
    super.key,
    required this.child,
    this.dismissThreshold = 130.0,
  });

  final Widget child;
  final double dismissThreshold;

  @override
  State<LongSwipeDismissSheet> createState() => _LongSwipeDismissSheetState();
}

class _LongSwipeDismissSheetState extends State<LongSwipeDismissSheet> {
  double _dragY = 0;

  void _onDragUpdate(DragUpdateDetails details) {
    final next = _dragY + details.delta.dy;
    setState(() => _dragY = next < 0 ? 0 : next);
  }

  void _onDragEnd(DragEndDetails details) {
    final vy = details.velocity.pixelsPerSecond.dy;
    final shouldDismiss = _dragY >= widget.dismissThreshold ||
        (vy > 950 && _dragY >= 55);
    if (shouldDismiss) {
      Navigator.of(context).pop();
    } else {
      setState(() => _dragY = 0);
    }
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      behavior: HitTestBehavior.translucent,
      onVerticalDragUpdate: _onDragUpdate,
      onVerticalDragEnd: _onDragEnd,
      onVerticalDragCancel: () => setState(() => _dragY = 0),
      child: AnimatedContainer(
        duration: _dragY == 0
            ? const Duration(milliseconds: 180)
            : Duration.zero,
        curve: Curves.easeOutCubic,
        transform: Matrix4.translationValues(0, _dragY, 0),
        child: widget.child,
      ),
    );
  }
}
