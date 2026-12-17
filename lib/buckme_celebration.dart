import 'dart:math' as math;
import 'dart:ui' show lerpDouble;

import 'package:material_ui/material_ui.dart';

import 'buckme_format.dart';
import 'buckme_style.dart';

/// Displays the pixel-faithful GTA VI "BuckMe concluído" animation (M182I6t8KwA 0:34-0:38):
/// 0.00-0.05: Empty soft mint-green stage (#C5DFD0)
/// 0.05-0.21: Green cash bundle drops straight down from top (stretched) and squashes onto floor
/// 0.14-0.45: 4 individual gold coins drop one-by-one from above and bounce into a neat stack
/// 0.08-0.46: Single green dollar bill glides in a silky pendulum-leaf arc down to the far left
/// 0.46-0.57: Brief calm settle pause
/// 0.57-0.72: Cash bundle + 3 coins get pulled sharply off the right edge
/// 0.58-0.88: Top gold coin detaches, rises to center as the purple circle pops behind it,
///            spins rapidly over the circle, and falls straight down off the bottom of the stage
/// 0.58-0.86: Loose green dollar bill lifts off the floor and orbits counter-clockwise around
///            the purple circle (right -> top -> left -> bottom -> lower-right), fluttering & fading out
/// 0.82-0.96: Crisp white checkmark draws from left dot -> short down stroke -> long up stroke
Future<void> showBuckMeTransferSuccess(
  BuildContext context, {
  String subtitle = 'Dinheiro transferido!',
  num? amount,
}) {
  return showGeneralDialog<void>(
    context: context,
    barrierDismissible: true,
    barrierLabel: 'Fechar confirmação',
    barrierColor: const Color(0xffe9e7f0),
    transitionDuration: const Duration(milliseconds: 180),
    pageBuilder: (dialogContext, _, _) => _BuckMeCelebrationOverlay(
      subtitle: subtitle,
      amount: amount,
      onClose: () {
        if (Navigator.of(dialogContext).canPop()) {
          Navigator.of(dialogContext).pop();
        }
      },
    ),
  );
}

class _BuckMeCelebrationOverlay extends StatefulWidget {
  const _BuckMeCelebrationOverlay({
    required this.subtitle,
    required this.amount,
    required this.onClose,
  });

  final String subtitle;
  final num? amount;
  final VoidCallback onClose;

  @override
  State<_BuckMeCelebrationOverlay> createState() =>
      _BuckMeCelebrationOverlayState();
}

class _BuckMeCelebrationOverlayState extends State<_BuckMeCelebrationOverlay>
    with SingleTickerProviderStateMixin {
  late final _controller = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 3350),
  );

  @override
  void initState() {
    super.initState();
    _controller.addStatusListener((status) {
      if (status == AnimationStatus.completed && mounted) {
        widget.onClose();
      }
    });
    _controller.forward();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final reduced = MediaQuery.disableAnimationsOf(context);
    return Scaffold(
      backgroundColor: const Color(0xffe9e7f0),
      body: SafeArea(
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: widget.onClose,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 14, 16, 20),
            child: Column(
              children: [
                Expanded(
                  flex: 5,
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(18),
                    child: ColoredBox(
                      color: const Color(0xffc5dfd0),
                      child: AnimatedBuilder(
                        animation: _controller,
                        builder: (context, _) {
                          final t = reduced ? 1.0 : _controller.value;
                          return CustomPaint(
                            painter: _TransferStagePainter(t),
                            child: const SizedBox.expand(),
                          );
                        },
                      ),
                    ),
                  ),
                ),
                Expanded(
                  flex: 5,
                  child: Padding(
                    padding: const EdgeInsets.only(top: 34),
                    child: Column(
                      children: [
                        const Text(
                          'BuckMe concluído',
                          style: TextStyle(
                            fontSize: 22,
                            fontWeight: FontWeight.w800,
                            color: Color(0xff2c2838),
                            letterSpacing: -0.3,
                          ),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          widget.subtitle,
                          textAlign: TextAlign.center,
                          style: const TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.w500,
                            color: bmMuted,
                          ),
                        ),
                        if (widget.amount != null) ...[
                          const SizedBox(height: 10),
                          Text(
                            formatMoney(widget.amount),
                            style: const TextStyle(
                              fontSize: 20,
                              fontWeight: FontWeight.w800,
                              color: bmPurple,
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _TransferStagePainter extends CustomPainter {
  const _TransferStagePainter(this.t);

  final double t;

  double _seg(double start, double end) =>
      ((t - start) / (end - start)).clamp(0.0, 1.0);

  @override
  void paint(Canvas canvas, Size size) {
    final cx = size.width / 2;
    final cy = size.height / 2;
    final floorY = size.height - 30.0;

    // ------------------------------------------------------------------
    // 1. PULLED PILE (Cash bundle + shadow + 3 lower/front coins)
    //    Drops in during 0.05-0.45, rests, then gets yanked sharply right (0.57-0.72)
    // ------------------------------------------------------------------
    if (t >= 0.04 && t < 0.73) {
      double pileDx = 0.0;
      double pullStretchX = 1.0;
      double pileAlpha = 1.0;

      if (t >= 0.57 && t < 0.60) {
        // Subtle anticipation tug left before being pulled right
        final tug = _seg(0.57, 0.60);
        pileDx = -4.5 * math.sin(tug * math.pi);
      } else if (t >= 0.60) {
        final pull = Curves.easeInCubic.transform(_seg(0.60, 0.72));
        pileDx = pull * (size.width * 0.74);
        pullStretchX = 1.0 + 0.14 * math.sin(pull * math.pi);
        pileAlpha = (1.0 - _seg(0.67, 0.72)).clamp(0.0, 1.0);
      }

      canvas.save();
      canvas.translate(cx + pileDx, floorY);
      if (pullStretchX != 1.0) {
        canvas.scale(pullStretchX, 1.0 / math.sqrt(pullStretchX));
      }

      // 1a. Cash bundle drops vertically & squashes onto floor (0.05 -> 0.21)
      final bDrop = _seg(0.05, 0.21);
      if (bDrop > 0) {
        double yOff;
        double sx = 1.0;
        double sy = 1.0;
        if (bDrop < 0.55) {
          final f = Curves.easeIn.transform(bDrop / 0.55);
          yOff = -(size.height * 0.68) * (1.0 - f);
          sx = 0.78 + 0.14 * f;
          sy = 1.32 - 0.22 * f;
        } else if (bDrop < 0.76) {
          final f = (bDrop - 0.55) / 0.21;
          yOff = 2.0 * math.sin(f * math.pi);
          sx = 1.0 + 0.24 * math.sin(f * math.pi);
          sy = 1.0 - 0.28 * math.sin(f * math.pi);
        } else {
          final f = (bDrop - 0.76) / 0.24;
          yOff = -4.0 * math.sin(f * math.pi);
          sx = 1.0 - 0.06 * math.sin(f * math.pi);
          sy = 1.0 + 0.08 * math.sin(f * math.pi);
        }

        final shScale = 0.25 + 0.75 * (bDrop / 0.55).clamp(0.0, 1.0);
        canvas.drawOval(
          Rect.fromCenter(
            center: const Offset(16, 4),
            width: 58 * shScale,
            height: 9 * shScale,
          ),
          Paint()
            ..color = const Color(0xff1a4a30).withValues(alpha: 0.14 * pileAlpha),
        );

        canvas.save();
        canvas.translate(16, yOff);
        canvas.scale(sx, sy);
        _drawCashBundle(canvas, pileAlpha);
        canvas.restore();
      }

      // 1b. Three coins that stay with the bundle and get pulled right with it
      const pulledCoins = [
        (start: 0.14, end: 0.28, x: -10.0, y: 0.0), // Bottom of stack
        (start: 0.21, end: 0.35, x: -10.0, y: -7.5), // Middle of stack
        (start: 0.32, end: 0.45, x: 6.0, y: 2.5), // Front-right coin
      ];
      for (final c in pulledCoins) {
        final ct = _seg(c.start, c.end);
        if (ct <= 0) continue;
        final cyOff = _coinDropOffset(ct, c.y, size.height * 0.58);
        final cAlpha = (_seg(c.start, c.start + 0.03) * pileAlpha).clamp(0.0, 1.0);
        _drawFlatCoin(canvas, Offset(c.x, cyOff), cAlpha);
      }

      canvas.restore();
    }

    // ------------------------------------------------------------------
    // 2. PURPLE CIRCLE PORTAL + WHITE CHECKMARK (0.67 -> 1.00)
    //    Drawn BEHIND the hero spinning coin and orbiting dollar bill
    // ------------------------------------------------------------------
    if (t >= 0.67) {
      final popT = Curves.elasticOut.transform(_seg(0.67, 0.79));
      final radius = 29.0 * popT;
      final center = Offset(cx, cy);

      canvas.drawCircle(
        center + const Offset(0, 6),
        radius,
        Paint()
          ..color = const Color(0x365b2fd6)
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 12),
      );
      canvas.drawCircle(center, radius, Paint()..color = bmPurple);

      // White dot -> crisp white checkmark draws cleanly (0.82 -> 0.96)
      if (t >= 0.82) {
        final p1 = Offset(cx - 10.5, cy + 1);
        final p2 = Offset(cx - 2.5, cy + 8.5);
        final p3 = Offset(cx + 11.5, cy - 7.5);
        final dotAlpha = _seg(0.82, 0.845);
        if (t < 0.855) {
          canvas.drawCircle(
            p1,
            2.2 * dotAlpha,
            Paint()..color = Colors.white.withValues(alpha: dotAlpha),
          );
        } else {
          final ck = Curves.easeOut.transform(_seg(0.855, 0.96));
          final path = Path()..moveTo(p1.dx, p1.dy);
          if (ck <= 0.38) {
            final f = ck / 0.38;
            path.lineTo(
              p1.dx + (p2.dx - p1.dx) * f,
              p1.dy + (p2.dy - p1.dy) * f,
            );
          } else {
            final f = (ck - 0.38) / 0.62;
            path
              ..lineTo(p2.dx, p2.dy)
              ..lineTo(
                p2.dx + (p3.dx - p2.dx) * f,
                p2.dy + (p3.dy - p2.dy) * f,
              );
          }
          canvas.drawPath(
            path,
            Paint()
              ..color = Colors.white
              ..style = PaintingStyle.stroke
              ..strokeWidth = 4.0
              ..strokeCap = StrokeCap.round
              ..strokeJoin = StrokeJoin.round,
          );
        }
      }
    }

    // ------------------------------------------------------------------
    // 3. HERO GOLD COIN (Top coin of the stack, #3)
    //    0.28-0.42: Drops onto top of stack
    //    0.42-0.58: Rests on top of stack
    //    0.58-0.69: Detaches as bundle is pulled right, pops up to center spinning
    //    0.69-0.77: Spins/tumbles right over the expanding purple circle
    //    0.77-0.89: Accelerates downward spinning & falls completely off the bottom of the stage
    // ------------------------------------------------------------------
    if (t >= 0.28 && t < 0.90) {
      final restPos = Offset(cx - 10.0, floorY - 15.0);
      if (t < 0.58) {
        final ct = _seg(0.28, 0.42);
        final cyOff = _coinDropOffset(ct, 0.0, size.height * 0.58);
        final cAlpha = _seg(0.28, 0.31);
        _drawFlatCoin(canvas, Offset(restPos.dx, restPos.dy + cyOff), cAlpha);
      } else if (t < 0.69) {
        final lift = Curves.easeInOutCubic.transform(_seg(0.58, 0.69));
        final x = lerpDouble(restPos.dx, cx, lift)!;
        final y = lerpDouble(restPos.dy, cy, lift)! - 18.0 * math.sin(lift * math.pi);
        final spin = lift * math.pi * 2.0;
        final roundness = lerpDouble(0.50, 1.0, Curves.easeOut.transform(lift))!;
        _drawSpinningCoin(
          canvas,
          Offset(x, y),
          spinAngle: spin,
          tiltZ: -0.25 * math.sin(lift * math.pi),
          heightScale: roundness,
          alpha: 1.0,
        );
      } else if (t < 0.77) {
        final hover = _seg(0.69, 0.77);
        final y = cy - 1.5 + 4.0 * hover;
        final spin = math.pi * 2.0 + hover * math.pi * 2.5;
        _drawSpinningCoin(
          canvas,
          Offset(cx, y),
          spinAngle: spin,
          tiltZ: 0.22 * math.sin(hover * math.pi * 2.0),
          heightScale: 1.0,
          alpha: 1.0,
        );
      } else {
        final fall = _seg(0.77, 0.89);
        final gravity = fall * fall;
        final x = cx + 3.5 * fall;
        final y = cy + 2.5 + gravity * (size.height - cy + 32.0);
        final spin = math.pi * 4.5 + fall * math.pi * 4.2;
        final tiltZ = 0.25 + fall * 1.45;
        final alpha = (1.0 - _seg(0.86, 0.895)).clamp(0.0, 1.0);
        _drawSpinningCoin(
          canvas,
          Offset(x, y),
          spinAngle: spin,
          tiltZ: tiltZ,
          heightScale: 1.0,
          alpha: alpha,
        );
      }
    }

    // ------------------------------------------------------------------
    // 4. LOOSE GREEN DOLLAR BILL
    //    0.08-0.46: Silky pendulum-leaf glide down-left onto far-left floor
    //    0.46-0.58: Rests flat on far-left floor
    //    0.58-0.69: Sweeps up gracefully from floor to 3 o'clock right beside purple circle
    //    0.69-0.86: Orbits counter-clockwise around the purple circle (3h -> 12h -> 9h -> 6h -> 4h)
    //               fluttering smoothly and spiraling out & fading away
    // ------------------------------------------------------------------
    if (t >= 0.08 && t < 0.87) {
      final billRest = Offset(cx - 48.0, floorY - 1.5);
      const orbitRadius = 39.0;

      if (t < 0.58) {
        final leafT = _seg(0.08, 0.46);
        final yProg = 1.0 - math.pow(1.0 - leafT, 1.75).toDouble();
        final swingAmp = 20.0 * (1.0 - leafT * 0.85);
        final lx = cx + 4.0 - 52.0 * yProg + math.sin(leafT * math.pi * 2.0) * swingAmp;
        final ly = floorY - 1.5 - (size.height * 0.64) * (1.0 - yProg);
        final tilt = math.cos(leafT * math.pi * 2.0) * 0.48 * (1.0 - leafT * 0.94);
        final paperCurve = 0.66 + 0.34 * math.sin(leafT * math.pi * 2.0 + 0.8).abs();
        final settleFlat = leafT > 0.82
            ? 1.0 - 0.32 * ((leafT - 0.82) / 0.18)
            : 1.0;
        final lAlpha = _seg(0.08, 0.13);

        canvas.save();
        canvas.translate(lx, ly);
        canvas.rotate(tilt);
        canvas.scale(1.0, paperCurve * settleFlat);
        _drawFlutterBill(canvas, leafT * 4.0, 1.0 - leafT * 0.85, lAlpha);
        canvas.restore();
      } else if (t < 0.69) {
        // C1-smooth quadratic Bezier sweep from billRest -> (cx + orbitRadius, cy)
        // Control point directly below orbit entry so it enters tangent-vertical heading up!
        final lift = Curves.easeInOutSine.transform(_seg(0.58, 0.69));
        final p0 = billRest;
        final p1 = Offset(cx + orbitRadius + 4.0, floorY - 24.0);
        final p2 = Offset(cx + orbitRadius, cy);
        final inv = 1.0 - lift;
        final bx = inv * inv * p0.dx + 2 * inv * lift * p1.dx + lift * lift * p2.dx;
        final by = inv * inv * p0.dy + 2 * inv * lift * p1.dy + lift * lift * p2.dy;
        final angle = lerpDouble(0.0, -math.pi / 2, lift)!;
        final sy = lerpDouble(0.66, 0.92, lift)!;

        canvas.save();
        canvas.translate(bx, by);
        canvas.rotate(angle);
        canvas.scale(1.0, sy);
        _drawFlutterBill(canvas, 4.0 + lift * 2.0, 0.65, 1.0);
        canvas.restore();
      } else {
        // Counter-clockwise orbit around purple circle (3h -> 12h -> 9h -> 6h -> spiral out 4h)
        final orb = _seg(0.69, 0.86);
        // Smooth angular progression: 0 -> -1.88 * pi (nearly full circle, exiting lower-right)
        final theta = -orb * math.pi * 1.88;
        final spiralOut = orb > 0.68
            ? Curves.easeInQuad.transform((orb - 0.68) / 0.32)
            : 0.0;
        final r = orbitRadius - 2.0 * math.sin(orb * math.pi) + spiralOut * 34.0;
        final bx = cx + r * math.cos(theta);
        final by = cy + r * math.sin(theta);
        // Tangent angle (theta - pi/2) + soft undulating paper wobble
        final angle = (theta - math.pi / 2) + 0.18 * math.sin(orb * math.pi * 4.5);
        final twistY = 0.60 + 0.35 * math.cos(orb * math.pi * 3.0).abs();
        final shrink = 1.0 - 0.38 * spiralOut;
        final alpha = (1.0 - _seg(0.80, 0.86)).clamp(0.0, 1.0);

        canvas.save();
        canvas.translate(bx, by);
        canvas.rotate(angle);
        canvas.scale(shrink, shrink * twistY);
        _drawFlutterBill(canvas, 6.0 + orb * 5.0, 0.85, alpha);
        canvas.restore();
      }
    }
  }

  double _coinDropOffset(double ct, double baseY, double dropDist) {
    if (ct < 0.65) {
      final f = Curves.easeIn.transform(ct / 0.65);
      return baseY - dropDist * (1.0 - f);
    }
    final f = (ct - 0.65) / 0.35;
    return baseY - 7.5 * math.sin(f * math.pi);
  }

  void _drawCashBundle(Canvas canvas, double alpha) {
    final layers = [
      const Color(0xff1e964d),
      const Color(0xff2ec268),
      const Color(0xff46e080),
    ];
    for (var i = 0; i < 3; i++) {
      final rect = RRect.fromRectAndRadius(
        Rect.fromLTWH(-23, -18.0 - i * 6.5, 46, 18),
        const Radius.circular(4.5),
      );
      canvas.drawRRect(
        rect,
        Paint()..color = layers[i].withValues(alpha: alpha),
      );
      canvas.drawRRect(
        rect,
        Paint()
          ..color = const Color(0xff146b36).withValues(alpha: alpha)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.4,
      );
    }
    canvas.drawRect(
      const Rect.fromLTWH(-5, -31, 10, 18),
      Paint()..color = const Color(0xfff2f1d5).withValues(alpha: alpha),
    );
    canvas.drawCircle(
      const Offset(0, -22),
      3.0,
      Paint()..color = const Color(0xff24a858).withValues(alpha: alpha),
    );
  }

  void _drawFlatCoin(Canvas canvas, Offset center, double alpha) {
    canvas.drawOval(
      Rect.fromCenter(center: center + const Offset(0, 2.5), width: 22, height: 9.5),
      Paint()..color = const Color(0xffcf8710).withValues(alpha: alpha),
    );
    canvas.drawOval(
      Rect.fromCenter(center: center, width: 22, height: 9.5),
      Paint()..color = const Color(0xffffd65a).withValues(alpha: alpha),
    );
    canvas.drawOval(
      Rect.fromCenter(center: center, width: 22, height: 9.5),
      Paint()
        ..color = const Color(0xffb57008).withValues(alpha: alpha)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.2,
    );
  }

  void _drawSpinningCoin(
    Canvas canvas,
    Offset center, {
    required double spinAngle,
    required double tiltZ,
    required double heightScale,
    required double alpha,
  }) {
    final cosA = math.cos(spinAngle);
    final coinW = (19.0 * cosA.abs()).clamp(3.8, 19.0);
    final coinH = 19.0 * heightScale;
    final edgeShift = (cosA >= 0 ? -2.2 : 2.2) * (1.0 - cosA.abs() * 0.5);

    canvas.save();
    canvas.translate(center.dx, center.dy);
    canvas.rotate(tiltZ);

    // Metallic 3D rim
    canvas.drawOval(
      Rect.fromCenter(center: Offset(edgeShift, 0), width: coinW, height: coinH),
      Paint()..color = const Color(0xffcf8710).withValues(alpha: alpha),
    );
    // Bright gold face
    canvas.drawOval(
      Rect.fromCenter(center: Offset.zero, width: coinW, height: coinH),
      Paint()..color = const Color(0xffffd65a).withValues(alpha: alpha),
    );
    // Inner gleam ring when coin face is visible
    if (coinW > 7.0) {
      canvas.drawOval(
        Rect.fromCenter(
          center: Offset.zero,
          width: coinW * 0.62,
          height: coinH * 0.62,
        ),
        Paint()
          ..color = const Color(0xffe5a41c).withValues(alpha: alpha * 0.85)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.2,
      );
    }
    canvas.drawOval(
      Rect.fromCenter(center: Offset.zero, width: coinW, height: coinH),
      Paint()
        ..color = const Color(0xffb57008).withValues(alpha: alpha)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.2,
    );

    canvas.restore();
  }

  void _drawFlutterBill(
    Canvas canvas,
    double phase,
    double flexAmp,
    double alpha,
  ) {
    final flex = math.sin(phase * math.pi) * 3.0 * flexAmp;
    final path = Path()
      ..moveTo(-15, -5 + flex)
      ..quadraticBezierTo(-5, -8 - flex, 4, -5 + flex * 0.6)
      ..quadraticBezierTo(11, -3, 15, -6 - flex)
      ..lineTo(14, 6 - flex * 0.6)
      ..quadraticBezierTo(5, 9 + flex, -4, 6 - flex * 0.5)
      ..quadraticBezierTo(-11, 4, -16, 7 + flex * 0.8)
      ..close();
    canvas.drawPath(
      path,
      Paint()..color = const Color(0xff4ad981).withValues(alpha: alpha),
    );
    canvas.drawPath(
      path,
      Paint()
        ..color = const Color(0xff1e8b4b).withValues(alpha: alpha)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.3,
    );
    canvas.drawRect(
      const Rect.fromLTWH(-4, -5, 8, 11),
      Paint()..color = const Color(0xffeef2d6).withValues(alpha: alpha),
    );
  }

  @override
  bool shouldRepaint(_TransferStagePainter oldDelegate) => oldDelegate.t != t;
}
