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

/// Procedural medieval textures:
/// - Dark theme: subtle (0.62) vertical oak tabletop planks with wood grain,
///   knots, dark plank seams with warm bevel highlights, and candlelight glow.
/// - Light theme: medium (1.0) yellowed honey-ochre aged parchment with organic
///   mottled clouds, crisscross paper fibers, speckles, and toasted scroll edges.
class TavernTexturePainter extends CustomPainter {
  const TavernTexturePainter({
    required this.isDark,
  });

  final bool isDark;

  @override
  void paint(Canvas canvas, Size size) {
    if (size.isEmpty) return;
    if (isDark) {
      _paintDarkOak(canvas, size);
    } else {
      _paintYellowedParchment(canvas, size);
    }
  }

  void _paintDarkOak(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    const k = 0.62; // Subtle ("Тонкая") texture strength

    final rect = Offset.zero & size;
    final basePaint = Paint()
      ..shader = const RadialGradient(
        center: Alignment(0, -1.0),
        radius: 1.35,
        colors: [
          Color(0xFF261A11),
          Color(0xFF160F0A),
          Color(0xFF0D0906),
        ],
        stops: [0.0, 0.55, 1.0],
      ).createShader(rect);
    canvas.drawRect(rect, basePaint);

    const plankW = 94.0;
    final plankCount = (w / plankW).ceil();

    for (var p = 0; p < plankCount; p++) {
      final x0 = p * plankW;
      final plankRect = Rect.fromLTWH(x0, 0, plankW, h);

      // Alternating plank tone
      final tonePaint = Paint()
        ..color = p.isEven
            ? const Color.fromRGBO(255, 198, 120, 0.032 * k)
            : const Color.fromRGBO(0, 0, 0, 0.15 * k);
      canvas.drawRect(plankRect, tonePaint);

      // Vertical wood grain fibers
      for (var g = 0; g < 9; g++) {
        final gx = x0 + 8 + g * 9.5 + ((p * 7 + g * 3) % 4);
        final path = Path()..moveTo(gx, 0);
        final amp = 2.0 + (g % 3) * 1.4;
        final freq = 0.011 + (g % 4) * 0.004;
        final phase = p * 2.1 + g * 0.9;
        for (var y = 0.0; y <= h; y += 20) {
          path.lineTo(gx + math.sin(y * freq + phase) * amp, y);
        }
        final grainPaint = Paint()
          ..color = g.isEven
              ? const Color.fromRGBO(228, 179, 90, 0.085 * k)
              : const Color.fromRGBO(6, 3, 1, 0.28 * k)
          ..style = PaintingStyle.stroke
          ..strokeWidth = g % 3 == 0 ? 1.35 : 0.8;
        canvas.drawPath(path, grainPaint);
      }

      // Subtle wood knot oval
      final knotX = x0 + 28 + ((p * 29) % 40);
      final knotY = 120.0 + ((p * 173) % math.max(120, (h - 140).toInt()));
      for (var ring = 1; ring <= 3; ring++) {
        final knotPaint = Paint()
          ..color = Color.fromRGBO(8, 4, 1, (0.22 - ring * 0.05) * k)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.0;
        canvas.drawOval(
          Rect.fromCenter(
            center: Offset(knotX, knotY),
            width: ring * 11.0,
            height: ring * 26.0,
          ),
          knotPaint,
        );
      }

      // Plank seam + warm light bevel edge
      if (p > 0) {
        final seamPaint = Paint()
          ..color = const Color.fromRGBO(0, 0, 0, 0.55 * k)
          ..strokeWidth = 1.6;
        canvas.drawLine(Offset(x0, 0), Offset(x0, h), seamPaint);

        final bevelPaint = Paint()
          ..color = const Color.fromRGBO(235, 185, 105, 0.12 * k)
          ..strokeWidth = 1.0;
        canvas.drawLine(Offset(x0 + 1.5, 0), Offset(x0 + 1.5, h), bevelPaint);
      }
    }

    // Candlelight vignette
    final vigPaint = Paint()
      ..shader = const RadialGradient(
        center: Alignment(0, -0.3),
        radius: 1.15,
        colors: [
          Colors.transparent,
          Color(0x7A000000),
        ],
        stops: [0.45, 1.0],
      ).createShader(rect);
    canvas.drawRect(rect, vigPaint);
  }

  void _paintYellowedParchment(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    const k = 1.0; // Medium ("Средняя") yellowed parchment strength

    final rect = Offset.zero & size;
    final basePaint = Paint()
      ..shader = const RadialGradient(
        center: Alignment(0, -0.55),
        radius: 1.25,
        colors: [
          Color(0xFFF5E4A8),
          Color(0xFFE9D186),
          Color(0xFFD4B361),
        ],
        stops: [0.0, 0.62, 1.0],
      ).createShader(rect);
    canvas.drawRect(rect, basePaint);

    // Mottled warm ochre age blotches
    final patches = [
      (w * 0.15, h * 0.14, 110.0, 0.22),
      (w * 0.86, h * 0.28, 125.0, 0.24),
      (w * 0.22, h * 0.62, 120.0, 0.20),
      (w * 0.80, h * 0.84, 130.0, 0.25),
      (w * 0.50, h * 0.45, 115.0, 0.16),
      (w * 0.60, h * 0.08, 95.0, 0.18),
    ];
    for (final (px, py, pr, a) in patches) {
      final patchRect = Rect.fromCircle(center: Offset(px, py), radius: pr);
      final patchPaint = Paint()
        ..shader = RadialGradient(
          colors: [
            Color.fromRGBO(162, 112, 32, a * k),
            const Color(0x00A27020),
          ],
        ).createShader(patchRect);
      canvas.drawRect(patchRect, patchPaint);
    }

    // Organic crisscross parchment fibers
    for (var i = 0; i < 56; i++) {
      final x1 = ((i * 53 + 17) % math.max(1, w.toInt())).toDouble();
      final y1 = ((i * 89 + 11) % math.max(1, h.toInt())).toDouble();
      final len = 18.0 + (i % 5) * 9.0;
      final ang = ((i * 37) % 180) * math.pi / 180.0;
      final path = Path()
        ..moveTo(x1, y1)
        ..quadraticBezierTo(
          x1 + math.cos(ang) * len * 0.5 + 3,
          y1 + math.sin(ang) * len * 0.5 - 2,
          x1 + math.cos(ang) * len,
          y1 + math.sin(ang) * len,
        );
      final fiberPaint = Paint()
        ..color = i % 3 == 0
            ? const Color.fromRGBO(128, 82, 22, 0.24 * k)
            : const Color.fromRGBO(255, 248, 218, 0.42 * k)
        ..style = PaintingStyle.stroke
        ..strokeWidth = i % 4 == 0 ? 1.15 : 0.75;
      canvas.drawPath(path, fiberPaint);
    }

    // Fine foxing & ink speckles
    for (var s = 0; s < 120; s++) {
      final sx = ((s * 73 + 29) % math.max(1, w.toInt())).toDouble();
      final sy = ((s * 137 + 41) % math.max(1, h.toInt())).toDouble();
      final sr = s % 5 == 0 ? 1.4 : 0.8;
      final dotPaint = Paint()
        ..color = Color.fromRGBO(116, 72, 18, (s % 5 == 0 ? 0.28 : 0.20) * k);
      canvas.drawCircle(Offset(sx, sy), sr, dotPaint);
    }

    // Warm toasted scroll vignette
    final vigPaint = Paint()
      ..shader = const RadialGradient(
        center: Alignment(0, -0.05),
        radius: 1.05,
        colors: [
          Color(0x00825212),
          Color(0x57825212),
        ],
        stops: [0.42, 1.0],
      ).createShader(rect);
    canvas.drawRect(rect, vigPaint);
  }

  @override
  bool shouldRepaint(covariant TavernTexturePainter oldDelegate) {
    return oldDelegate.isDark != isDark;
  }
}

/// Option 4 (Medium): Protruding forged metallic bronze L-brackets clamped
/// over crisp card corners with 3 domed rivets and subtle contact shadow.
class ForgedCornerFrame extends StatelessWidget {
  const ForgedCornerFrame({
    super.key,
    required this.child,
    this.claspSize = 30,
    this.protrusion = 3.0,
    this.showCorners = true,
  });

  final Widget child;
  final double claspSize;
  final double protrusion;
  final bool showCorners;

  @override
  Widget build(BuildContext context) {
    if (!showCorners) return child;
    return CustomPaint(
      foregroundPainter: _ForgedBronzeBracketsPainter(
        claspSize: claspSize,
        protrusion: protrusion,
      ),
      child: child,
    );
  }
}

class _ForgedBronzeBracketsPainter extends CustomPainter {
  const _ForgedBronzeBracketsPainter({
    required this.claspSize,
    required this.protrusion,
  });

  final double claspSize;
  final double protrusion;

  @override
  void paint(Canvas canvas, Size size) {
    if (size.width < claspSize * 2 || size.height < claspSize * 1.8) {
      return;
    }

    final scale = claspSize / 32.0;
    final out = protrusion;

    // Draw all 4 mirrored corners using the exact 32x32 forged bronze L-bracket geometry
    _drawCorner(canvas, Offset(-out, -out), scale, 1, 1);
    _drawCorner(canvas, Offset(size.width + out, -out), scale, -1, 1);
    _drawCorner(canvas, Offset(-out, size.height + out), scale, 1, -1);
    _drawCorner(canvas, Offset(size.width + out, size.height + out), scale, -1, -1);
  }

  void _drawCorner(
    Canvas canvas,
    Offset origin,
    double scale,
    double sx,
    double sy,
  ) {
    canvas.save();
    canvas.translate(origin.dx, origin.dy);
    canvas.scale(sx * scale, sy * scale);

    final bracketPath = Path()
      ..moveTo(0.8, 29.0)
      ..lineTo(0.8, 3.0)
      ..quadraticBezierTo(0.8, 0.8, 3.0, 0.8)
      ..lineTo(29.0, 0.8)
      ..lineTo(31.0, 4.2)
      ..lineTo(29.0, 7.6)
      ..lineTo(10.4, 7.6)
      ..lineTo(7.6, 10.4)
      ..lineTo(7.6, 29.0)
      ..lineTo(4.2, 31.0)
      ..close();

    // Soft contact drop shadow under the bronze plate
    final shadowPaint = Paint()
      ..color = const Color(0x99120A04)
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 2.2);
    canvas.save();
    canvas.translate(0.0, sy > 0 ? 1.8 : -1.8);
    canvas.drawPath(bracketPath, shadowPaint);
    canvas.restore();

    // 5-stop metallic forged bronze fill
    const boxRect = Rect.fromLTWH(0, 0, 32, 32);
    final fillPaint = Paint()
      ..shader = const LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [
          Color(0xFFF7DA96),
          Color(0xFFBC8A3E),
          Color(0xFF583D1B),
          Color(0xFFA87936),
          Color(0xFF2E1F0D),
        ],
        stops: [0.0, 0.20, 0.46, 0.72, 1.0],
      ).createShader(boxRect);
    canvas.drawPath(bracketPath, fillPaint);

    // Metallic rim stroke
    final edgePaint = Paint()
      ..shader = const LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [
          Color(0xFFFFF2C9),
          Color(0xFFD4A050),
          Color(0xFF4A3214),
        ],
      ).createShader(boxRect)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.25
      ..strokeJoin = StrokeJoin.round;
    canvas.drawPath(bracketPath, edgePaint);

    // Bright specular outer bevel ridge
    final outerRidge = Path()
      ..moveTo(2.4, 27.2)
      ..lineTo(2.4, 2.8)
      ..quadraticBezierTo(2.4, 2.4, 2.8, 2.4)
      ..lineTo(27.2, 2.4);
    canvas.drawPath(
      outerRidge,
      Paint()
        ..color = const Color(0x9EFFF5D6)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.0
        ..strokeCap = StrokeCap.round,
    );

    // Dark forged inner bevel edge
    final innerBevel = Path()
      ..moveTo(27.6, 6.3)
      ..lineTo(9.8, 6.3)
      ..lineTo(6.3, 9.8)
      ..lineTo(6.3, 27.6);
    canvas.drawPath(
      innerBevel,
      Paint()
        ..color = const Color(0x9E241406)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 0.95
        ..strokeCap = StrokeCap.round,
    );

    // Diagonal metallic sheen across the corner boss
    canvas.drawLine(
      const Offset(2.5, 9.5),
      const Offset(9.5, 2.5),
      Paint()
        ..color = const Color(0x57FFF2CC)
        ..strokeWidth = 2.1
        ..strokeCap = StrokeCap.round,
    );

    // 3 domed metallic rivets
    _drawRivet(canvas, const Offset(5.2, 5.2), 1.9);
    _drawRivet(canvas, const Offset(24.2, 4.2), 1.45);
    _drawRivet(canvas, const Offset(4.2, 24.2), 1.45);

    canvas.restore();
  }

  void _drawRivet(Canvas canvas, Offset center, double radius) {
    final rect = Rect.fromCircle(center: center, radius: radius);
    final fill = Paint()
      ..shader = const RadialGradient(
        center: Alignment(-0.3, -0.35),
        radius: 0.9,
        colors: [
          Color(0xFFFFF9E3),
          Color(0xFFE2B059),
          Color(0xFF452E0F),
        ],
        stops: [0.0, 0.45, 1.0],
      ).createShader(rect);
    canvas.drawCircle(center, radius, fill);
    canvas.drawCircle(
      center,
      radius,
      Paint()
        ..color = const Color(0x992D1A08)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 0.5,
    );
  }

  @override
  bool shouldRepaint(covariant _ForgedBronzeBracketsPainter oldDelegate) {
    return oldDelegate.claspSize != claspSize ||
        oldDelegate.protrusion != protrusion;
  }
}

/// Ornamental medieval divider: ───── ◆ ─────
class TavernDivider extends StatelessWidget {
  const TavernDivider({super.key, this.label});

  final String? label;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final lineColor = scheme.primary.withAlpha(110);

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
    canvas.drawLine(
      Offset(w * 0.16, h * 0.34),
      Offset(w * 0.84, h * 0.34),
      hoopPaint,
    );
    canvas.drawLine(
      Offset(w * 0.16, h * 0.66),
      Offset(w * 0.84, h * 0.66),
      hoopPaint,
    );

    if (protected) {
      final stavePaint = Paint()
        ..color = color.withAlpha(180)
        ..strokeWidth = 1.1;
      canvas.drawLine(
        Offset(w * 0.5, h * 0.12),
        Offset(w * 0.5, h * 0.88),
        stavePaint,
      );
    } else {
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
