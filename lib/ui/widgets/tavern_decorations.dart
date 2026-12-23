import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

class TavernHaptics {
  const TavernHaptics._();

  static void keyTap() => HapticFeedback.selectionClick();
  static void light() => HapticFeedback.lightImpact();
  static void submit() => HapticFeedback.mediumImpact();
  static void heavy() => HapticFeedback.heavyImpact();
}

/// Subtle procedural oak grain (dark mode) or parchment fiber texture (light mode).
class TavernTexturePainter extends CustomPainter {
  const TavernTexturePainter({
    required this.isDark,
    required this.accentColor,
  });

  final bool isDark;
  final Color accentColor;

  @override
  void paint(Canvas canvas, Size size) {
    if (size.isEmpty) return;

    if (isDark) {
      // Subtle oak plank seams & wood grain
      final plankPaint = Paint()
        ..color = Colors.black.withAlpha(32)
        ..strokeWidth = 1.0;
      const plankSpacing = 96.0;
      for (var y = plankSpacing; y < size.height; y += plankSpacing) {
        canvas.drawLine(Offset(0, y), Offset(size.width, y), plankPaint);
      }

      final grainPaint = Paint()
        ..color = accentColor.withAlpha(11)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 0.9;

      for (var i = 0; i < 16; i++) {
        final baseY = (size.height / 16) * i + 14;
        final path = Path()..moveTo(0, baseY);
        final amp = 3.0 + (i % 4) * 1.6;
        final freq = 0.008 + (i % 3) * 0.003;
        final phase = i * 1.1;
        for (var x = 0.0; x <= size.width; x += 28) {
          final dy = math.sin(x * freq + phase) * amp;
          path.lineTo(x, baseY + dy);
        }
        canvas.drawPath(path, grainPaint);
      }
    } else {
      // Warm parchment subtle horizontal fibers and aged edge tint
      final fiberPaint = Paint()
        ..color = accentColor.withAlpha(16)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 0.7;

      for (var i = 0; i < 18; i++) {
        final y = (size.height / 18) * i + 10;
        final path = Path()..moveTo(0, y);
        for (var x = 0.0; x <= size.width; x += 36) {
          final dy = math.cos(x * 0.011 + i * 0.9) * 2.0;
          path.lineTo(x, y + dy);
        }
        canvas.drawPath(path, fiberPaint);
      }
    }

    // Soft vignette around edges for candlelight depth
    final vignetteRect = Offset.zero & size;
    final vignettePaint = Paint()
      ..shader = RadialGradient(
        center: const Alignment(0, -0.35),
        radius: 1.15,
        colors: [
          Colors.transparent,
          isDark
              ? Colors.black.withAlpha(70)
              : const Color(0xFF7B5326).withAlpha(24),
        ],
        stops: const [0.62, 1.0],
      ).createShader(vignetteRect);
    canvas.drawRect(vignetteRect, vignettePaint);
  }

  @override
  bool shouldRepaint(covariant TavernTexturePainter oldDelegate) {
    return oldDelegate.isDark != isDark ||
        oldDelegate.accentColor != accentColor;
  }
}

/// Decorative forged metal corner clasps that follow the card's exact rounded
/// border radius, echoing the curved forged iron corners on the wooden dice icon.
class ForgedCornerFrame extends StatelessWidget {
  const ForgedCornerFrame({
    super.key,
    required this.child,
    this.borderRadius = 18,
    this.cornerColor,
    this.rivetColor,
    this.legLength = 9,
    this.strokeWidth = 3.0,
    this.showCorners = true,
  });

  final Widget child;
  final double borderRadius;
  final Color? cornerColor;
  final Color? rivetColor;
  final double legLength;
  final double strokeWidth;
  final bool showCorners;

  @override
  Widget build(BuildContext context) {
    if (!showCorners) return child;
    final scheme = Theme.of(context).colorScheme;
    final resolvedCorner = cornerColor ?? scheme.primary;
    final resolvedRivet = rivetColor ?? scheme.primary.withAlpha(220);

    return CustomPaint(
      foregroundPainter: _ForgedCornersPainter(
        borderRadius: borderRadius,
        cornerColor: resolvedCorner,
        rivetColor: resolvedRivet,
        legLength: legLength,
        strokeWidth: strokeWidth,
      ),
      child: child,
    );
  }
}

class _ForgedCornersPainter extends CustomPainter {
  const _ForgedCornersPainter({
    required this.borderRadius,
    required this.cornerColor,
    required this.rivetColor,
    required this.legLength,
    required this.strokeWidth,
  });

  final double borderRadius;
  final Color cornerColor;
  final Color rivetColor;
  final double legLength;
  final double strokeWidth;

  @override
  void paint(Canvas canvas, Size size) {
    final minSide = math.min(size.width, size.height);
    if (minSide < borderRadius * 2 + 4) return;

    final offset = strokeWidth / 2;
    final r = math.max(2.0, borderRadius - offset);
    final maxLeg = math.max(0.0, (minSide / 2) - borderRadius - 4);
    final leg = math.min(legLength, maxLeg);

    final claspPaint = Paint()
      ..color = cornerColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;

    final rivetPaint = Paint()
      ..color = rivetColor
      ..style = PaintingStyle.fill;

    final w = size.width;
    final h = size.height;
    const diag = 0.70710678; // cos(45 deg)
    const rivetInset = 3.6;

    // Top-left curved clasp
    final tlCenter = Offset(offset + r, offset + r);
    canvas.drawPath(
      Path()
        ..moveTo(offset, offset + r + leg)
        ..lineTo(offset, offset + r)
        ..arcTo(
          Rect.fromCircle(center: tlCenter, radius: r),
          math.pi,
          math.pi / 2,
          false,
        )
        ..lineTo(offset + r + leg, offset),
      claspPaint,
    );
    canvas.drawCircle(
      tlCenter + Offset(-r * diag + rivetInset, -r * diag + rivetInset),
      1.5,
      rivetPaint,
    );

    // Top-right curved clasp
    final trCenter = Offset(w - offset - r, offset + r);
    canvas.drawPath(
      Path()
        ..moveTo(w - offset - r - leg, offset)
        ..lineTo(w - offset - r, offset)
        ..arcTo(
          Rect.fromCircle(center: trCenter, radius: r),
          -math.pi / 2,
          math.pi / 2,
          false,
        )
        ..lineTo(w - offset, offset + r + leg),
      claspPaint,
    );
    canvas.drawCircle(
      trCenter + Offset(r * diag - rivetInset, -r * diag + rivetInset),
      1.5,
      rivetPaint,
    );

    // Bottom-right curved clasp
    final brCenter = Offset(w - offset - r, h - offset - r);
    canvas.drawPath(
      Path()
        ..moveTo(w - offset, h - offset - r - leg)
        ..lineTo(w - offset, h - offset - r)
        ..arcTo(
          Rect.fromCircle(center: brCenter, radius: r),
          0,
          math.pi / 2,
          false,
        )
        ..lineTo(w - offset - r - leg, h - offset),
      claspPaint,
    );
    canvas.drawCircle(
      brCenter + Offset(r * diag - rivetInset, r * diag - rivetInset),
      1.5,
      rivetPaint,
    );

    // Bottom-left curved clasp
    final blCenter = Offset(offset + r, h - offset - r);
    canvas.drawPath(
      Path()
        ..moveTo(offset + r + leg, h - offset)
        ..lineTo(offset + r, h - offset)
        ..arcTo(
          Rect.fromCircle(center: blCenter, radius: r),
          math.pi / 2,
          math.pi / 2,
          false,
        )
        ..lineTo(offset, h - offset - r - leg),
      claspPaint,
    );
    canvas.drawCircle(
      blCenter + Offset(-r * diag + rivetInset, r * diag - rivetInset),
      1.5,
      rivetPaint,
    );
  }

  @override
  bool shouldRepaint(covariant _ForgedCornersPainter oldDelegate) {
    return oldDelegate.borderRadius != borderRadius ||
        oldDelegate.cornerColor != cornerColor ||
        oldDelegate.rivetColor != rivetColor ||
        oldDelegate.legLength != legLength ||
        oldDelegate.strokeWidth != strokeWidth;
  }
}

/// Ornamental medieval divider: ───── ◆ ─────
class TavernDivider extends StatelessWidget {
  const TavernDivider({super.key, this.label});

  final String? label;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final lineColor = scheme.primary.withAlpha(90);

    return Row(
      children: [
        Expanded(
          child: Container(
            height: 1,
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: [Colors.transparent, lineColor],
              ),
            ),
          ),
        ),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 10),
          child: label == null
              ? Transform.rotate(
                  angle: math.pi / 4,
                  child: Container(
                    width: 6,
                    height: 6,
                    color: scheme.primary,
                  ),
                )
              : Text(
                  '◆  $label  ◆',
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                    letterSpacing: 1.2,
                    color: scheme.primary,
                  ),
                ),
        ),
        Expanded(
          child: Container(
            height: 1,
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: [lineColor, Colors.transparent],
              ),
            ),
          ),
        ),
      ],
    );
  }
}

/// Crisp vector wooden barrel with iron hoops.
/// Shows an intact shielded barrel when protected, or a cracked barrel when vulnerable.
class BarrelIcon extends StatelessWidget {
  const BarrelIcon({
    super.key,
    required this.protected,
    required this.color,
    this.size = 15,
  });

  final bool protected;
  final Color color;
  final double size;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: size,
      height: size,
      child: CustomPaint(
        painter: _BarrelIconPainter(protected: protected, color: color),
      ),
    );
  }
}

class _BarrelIconPainter extends CustomPainter {
  const _BarrelIconPainter({required this.protected, required this.color});

  final bool protected;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;

    final bodyPath = Path()
      ..moveTo(w * 0.24, h * 0.1)
      ..lineTo(w * 0.76, h * 0.1)
      ..quadraticBezierTo(w * 0.94, h * 0.5, w * 0.76, h * 0.9)
      ..lineTo(w * 0.24, h * 0.9)
      ..quadraticBezierTo(w * 0.06, h * 0.5, w * 0.24, h * 0.1)
      ..close();

    final fillPaint = Paint()
      ..color = color.withAlpha(48)
      ..style = PaintingStyle.fill;
    final strokePaint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.4
      ..strokeJoin = StrokeJoin.round;

    canvas.drawPath(bodyPath, fillPaint);
    canvas.drawPath(bodyPath, strokePaint);

    // Horizontal iron hoops
    final hoopPaint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.5;
    canvas.drawLine(Offset(w * 0.16, h * 0.34), Offset(w * 0.84, h * 0.34), hoopPaint);
    canvas.drawLine(Offset(w * 0.16, h * 0.66), Offset(w * 0.84, h * 0.66), hoopPaint);

    if (protected) {
      // Center vertical stave gleam
      final stavePaint = Paint()
        ..color = color.withAlpha(180)
        ..strokeWidth = 1.1;
      canvas.drawLine(Offset(w * 0.5, h * 0.12), Offset(w * 0.5, h * 0.88), stavePaint);
    } else {
      // Jagged crack across vulnerable barrel
      final crackPaint = Paint()
        ..color = color
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.6
        ..strokeCap = StrokeCap.round;
      final crack = Path()
        ..moveTo(w * 0.62, h * 0.14)
        ..lineTo(w * 0.44, h * 0.46)
        ..lineTo(w * 0.58, h * 0.56)
        ..lineTo(w * 0.36, h * 0.86);
      canvas.drawPath(crack, crackPaint);
    }
  }

  @override
  bool shouldRepaint(covariant _BarrelIconPainter oldDelegate) {
    return oldDelegate.protected != protected || oldDelegate.color != color;
  }
}
