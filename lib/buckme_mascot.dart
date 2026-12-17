import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import 'buckme_sound.dart';

class BuckMeMascot extends StatefulWidget {
  const BuckMeMascot({
    super.key,
    required this.tier,
    required this.image,
    required this.background,
    this.height = 152,
  });

  final String tier;
  final String image;
  final Color background;
  final double height;

  @override
  State<BuckMeMascot> createState() => _BuckMeMascotState();
}

class _BuckMeMascotState extends State<BuckMeMascot>
    with TickerProviderStateMixin {
  late final _reaction = AnimationController(vsync: this)
    ..addListener(_playLanding);
  late final _idle = AnimationController(vsync: this);
  bool _playedLanding = false;
  bool _hopping = false;
  bool _started = false;

  static final _drop = _motion([
    (Offset(-192, .86), .0),
    (Offset(11, 1.16), .44),
    (Offset(-16, .94), .60),
    (Offset(5, 1.06), .75),
    (const Offset(0, 1), 1.0),
  ]);

  static final _hop = _motion([
    (const Offset(0, 1), .0),
    (const Offset(4, 1.1), .18),
    (const Offset(-18, .92), .45),
    (const Offset(4, 1.12), .72),
    (const Offset(0, 1), 1.0),
  ]);

  static TweenSequence<Offset> _motion(List<(Offset, double)> frames) =>
      TweenSequence([
        for (var i = 1; i < frames.length; i++)
          TweenSequenceItem(
            tween: Tween(begin: frames[i - 1].$1, end: frames[i].$1),
            weight: frames[i].$2 - frames[i - 1].$2,
          ),
      ]);

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (MediaQuery.disableAnimationsOf(context)) {
      _reaction.stop();
      _idle.stop();
      _started = false;
    } else if (!_started) {
      _started = true;
      _react(hop: false);
      _startIdle();
    }
  }

  @override
  void didUpdateWidget(BuckMeMascot oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.tier != widget.tier && _started) {
      _react(hop: false);
      _startIdle();
    }
  }

  void _startIdle() {
    final duration = switch (widget.tier) {
      'HUSTLER' => 5200,
      'VICE_VIP' => 2400,
      'PREMIUM_BLACK' => 2600,
      _ => 3600,
    };
    _idle.repeat(period: Duration(milliseconds: duration));
  }

  void _playLanding() {
    if (!_started ||
        _playedLanding ||
        _reaction.value < (_hopping ? .69 : .423)) {
      return;
    }
    _playedLanding = true;
    BuckMeSound.landing.play();
  }

  void _react({required bool hop}) {
    _hopping = hop;
    _playedLanding = false;
    _reaction.duration = Duration(milliseconds: hop ? 520 : 780);
    _reaction.forward(from: 0);
  }

  void _tap() {
    BuckMeSound.tap.play();
    if (_started) _react(hop: true);
  }

  @override
  void dispose() {
    _reaction.dispose();
    _idle.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => ClipRRect(
    borderRadius: BorderRadius.circular(13),
    child: ColoredBox(
      color: widget.background,
      child: GestureDetector(
        onTap: _tap,
        child: Semantics(
          button: true,
          label: 'Mascote da poupança',
          child: SizedBox(
            height: widget.height,
            width: double.infinity,
            child: AnimatedBuilder(
              animation: Listenable.merge([_reaction, _idle]),
              builder: (context, _) {
                final reacting = _started && !_reaction.isCompleted;
                final motion = (_hopping ? _hop : _drop).transform(
                  _reaction.value,
                );
                final idleWave = (1 - math.cos(_idle.value * math.pi * 2)) / 2;
                final starter = widget.tier == 'STARTER';
                final hasCoinMascot =
                    widget.tier == 'HUSTLER' || widget.tier == 'VICE_VIP';

                if (hasCoinMascot) {
                  final shift = reacting ? motion.dx : 0.0;
                  final squash = reacting ? motion.dy : 1.0;
                  return CustomPaint(
                    key: const ValueKey('coin-mascot'),
                    painter: _CoinMascotPainter(
                      loop: _started ? _idle.value : 0.0,
                      dropShift: shift,
                      squashX: squash,
                      squashY: 1 + (1 - squash) * .92,
                      reacting: reacting,
                    ),
                    child: const SizedBox.expand(),
                  );
                }

                final impact =
                    reacting && _playedLanding && _reaction.value < .90;
                final path = starter && impact
                    ? 'starter_wince_cutout.png'
                    : widget.image;

                Widget art = Image.asset(
                  'assets/mascots/$path',
                  height: starter ? 112 : null,
                  fit: BoxFit.contain,
                  alignment: starter
                      ? Alignment.center
                      : Alignment.bottomCenter,
                  gaplessPlayback: true,
                  excludeFromSemantics: true,
                );

                if (starter) {
                  final shift = reacting
                      ? motion.dx
                      : _started
                      ? idleWave * 3.0
                      : 0.0;
                  final squash = reacting
                      ? motion.dy
                      : 1.0 + (_started ? .02 * idleWave : 0.0);
                  return Padding(
                    padding: const EdgeInsets.symmetric(vertical: 16),
                    child: Center(
                      child: Transform.translate(
                        offset: Offset(0, shift),
                        child: Transform.scale(
                          scaleX: squash,
                          scaleY: 1 + (1 - squash) * .95,
                          alignment: Alignment.bottomCenter,
                          child: art,
                        ),
                      ),
                    ),
                  );
                }

                // Full-scene family illustrations: strictly uniform scale (never stretched/squashed)
                if (widget.tier == 'PREMIUM_BLACK') {
                  art = Center(
                    child: AspectRatio(
                      aspectRatio: 1.5,
                      child: ShaderMask(
                        blendMode: BlendMode.dstIn,
                        shaderCallback: (bounds) => const LinearGradient(
                          colors: [
                            Color(0x00ffffff),
                            Color(0xffffffff),
                            Color(0xffffffff),
                            Color(0x00ffffff),
                          ],
                          stops: [0.0, 0.08, 0.92, 1.0],
                        ).createShader(bounds),
                        child: art,
                      ),
                    ),
                  );
                }

                final sceneShift = reacting
                    ? (_hopping
                          ? -6.0 * math.sin(_reaction.value * math.pi)
                          : -22.0 *
                                (1.0 -
                                    Curves.easeOutCubic.transform(
                                      _reaction.value,
                                    )))
                    : (_started ? -2.5 * idleWave : 0.0);
                final sceneScale = reacting
                    ? (_hopping
                          ? 1.0 + 0.025 * math.sin(_reaction.value * math.pi)
                          : 0.96 +
                                0.04 *
                                    Curves.easeOutCubic.transform(
                                      _reaction.value,
                                    ))
                    : (_started ? 1.0 + 0.012 * idleWave : 1.0);

                return Transform.translate(
                  offset: Offset(0, sceneShift),
                  child: Transform.scale(
                    scale: sceneScale,
                    alignment: Alignment.bottomCenter,
                    child: art,
                  ),
                );
              },
            ),
          ),
        ),
      ),
    ),
  );
}

/// A single animated mascot for the silver and gold tiers.
/// Looks straight at the user -> blinks -> glances happily down-right at the gleaming gold coin stack
/// while cheerful 4-point stars pop & float upward -> blinks and looks back at the user.
class _CoinMascotPainter extends CustomPainter {
  const _CoinMascotPainter({
    required this.loop,
    required this.dropShift,
    required this.squashX,
    required this.squashY,
    required this.reacting,
  });

  final double loop;
  final double dropShift;
  final double squashX;
  final double squashY;
  final bool reacting;

  double _seg(double value, double start, double end) =>
      ((value - start) / (end - start)).clamp(0.0, 1.0);

  double _smooth(double x) => x * x * (3 - 2 * x);

  @override
  void paint(Canvas canvas, Size size) {
    final cx = size.width / 2;
    final cy = size.height / 2;
    // Scale cleanly to fit the stage height while keeping native 1:1 aspect ratio
    final scale = (size.height / 152.0).clamp(0.75, 1.35);

    // Living animation states (paused gently during initial drop-in)
    final p = reacting ? 0.0 : loop;

    // Blink 1 (0.22..0.28) and Blink 2 (0.78..0.84)
    double eyeOpen = 1.0;
    if (p >= 0.22 && p <= 0.28) {
      eyeOpen = 1.0 - 0.94 * math.sin(_seg(p, 0.22, 0.28) * math.pi);
    } else if (p >= 0.78 && p <= 0.84) {
      eyeOpen = 1.0 - 0.94 * math.sin(_seg(p, 0.78, 0.84) * math.pi);
    }

    // Gaze toward the gold coin stack (0.28..0.36 turn right-down, hold until 0.76, return 0.76..0.84)
    double gaze = 0.0;
    if (p >= 0.28 && p < 0.36) {
      gaze = _smooth(_seg(p, 0.28, 0.36));
    } else if (p >= 0.36 && p <= 0.76) {
      gaze = 1.0;
    } else if (p > 0.76 && p <= 0.84) {
      gaze = 1.0 - _smooth(_seg(p, 0.76, 0.84));
    }

    // Gentle happy breathing bob & subtle lean toward the coins when admiring them
    final bobY = reacting ? 0.0 : -2.2 * math.sin(p * math.pi * 4.0).abs();
    final leanAngle = 0.11 + gaze * 0.045;

    canvas.save();
    canvas.translate(cx, cy + 4 * scale);
    canvas.scale(scale, scale);

    // 1. Ground shadow (stays grounded, reacts softly to mascot height)
    final airRatio = (1.0 - (-dropShift / 180.0).clamp(0.0, 0.75));
    canvas.drawOval(
      Rect.fromCenter(
        center: const Offset(-2, 54),
        width: 84 * airRatio * squashX,
        height: 11.5 * airRatio,
      ),
      Paint()
        ..color = const Color(0xff52406b).withValues(alpha: 0.20 * airRatio),
    );
    // Shadow beneath coin stack
    canvas.drawOval(
      Rect.fromCenter(center: const Offset(36, 56), width: 44, height: 8.5),
      Paint()..color = const Color(0xff52406b).withValues(alpha: 0.17),
    );

    // 2. Happy Purple 3D 'b' Mascot
    canvas.save();
    canvas.translate(-10, 50 + dropShift + bobY);
    canvas.scale(squashX, squashY);
    canvas.translate(0, -50);
    canvas.rotate(leanAngle);

    // 3D Extruded deep purple left/back shell (drawn slightly shifted left & layered cleanly)
    final deepPurple = Paint()..color = const Color(0xff5e22d4);
    for (var dx = -10.5; dx <= -1.0; dx += 1.5) {
      canvas.drawPath(_buildBPath(dx, 0.5), deepPurple);
    }

    // Front lilac face with subtle bright gradient sheen
    final frontPath = _buildBPath(0, 0);
    final frontPaint = Paint()
      ..shader = const LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [Color(0xffcd9ef5), Color(0xffbe8ce9), Color(0xffb27ce2)],
      ).createShader(const Rect.fromLTWH(-34, -52, 82, 108));
    canvas.drawPath(frontPath, frontPaint);

    // Eyes (happy arched cartoon eyes with slightly flattened cheek bottom)
    final gazeDx = gaze * 3.8;
    final gazeDy = gaze * 2.5;
    _drawHappyEye(canvas, const Offset(-4.5, 11), eyeOpen, gazeDx, gazeDy);
    _drawHappyEye(canvas, const Offset(19.5, 11), eyeOpen, gazeDx, gazeDy);

    // Big joyful curved smile (beams a little wider while admiring coins)
    final smileDepth = 35.5 + gaze * 2.4;
    final smilePath = Path()
      ..moveTo(-6.5, 23.5)
      ..quadraticBezierTo(7.5, smileDepth, 21.5, 23.5);
    canvas.drawPath(
      smilePath,
      Paint()
        ..color = const Color(0xff592b96)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 3.6
        ..strokeCap = StrokeCap.round,
    );

    canvas.restore();

    // 3. Gleaming Gold Coin Stack (bottom-right in front of the mascot)
    _drawCoinStack(canvas, p, gaze);

    // 4. Happiness Stars popping & floating upward around mascot while admiring coins
    if (p >= 0.34 && p <= 0.84) {
      const stars = [
        (
          start: 0.36,
          end: 0.66,
          x: -46.0,
          y: -16.0,
          r: 6.2,
          c: Color(0xffffd84d),
        ),
        (
          start: 0.42,
          end: 0.72,
          x: -24.0,
          y: -50.0,
          r: 5.0,
          c: Color(0xffffffff),
        ),
        (
          start: 0.46,
          end: 0.76,
          x: 16.0,
          y: -44.0,
          r: 6.8,
          c: Color(0xffffd84d),
        ),
        (
          start: 0.52,
          end: 0.80,
          x: 44.0,
          y: -22.0,
          r: 5.4,
          c: Color(0xffa96cf7),
        ),
        (
          start: 0.56,
          end: 0.83,
          x: -38.0,
          y: 10.0,
          r: 4.5,
          c: Color(0xffffe57f),
        ),
      ];
      for (final s in stars) {
        final st = _seg(p, s.start, s.end);
        if (st <= 0 || st >= 1) continue;
        final alpha = st < 0.25
            ? st / 0.25
            : st > 0.72
            ? (1.0 - st) / 0.28
            : 1.0;
        final pop = st < 0.25
            ? Curves.easeOutBack.transform(st / 0.25)
            : 1.0 - 0.25 * st;
        final sy = s.y - 18.0 * Curves.easeOut.transform(st);
        final rot = st * 0.85;
        _drawFourPointStar(
          canvas,
          Offset(s.x, sy),
          s.r * pop,
          s.c.withValues(alpha: alpha.clamp(0.0, 1.0)),
          rotation: rot,
        );
      }
    }

    canvas.restore();
  }

  /// Exact chunky rounded GTA VI lowercase 'b' silhouette centered around bowl (6, 15).
  Path _buildBPath(double dx, double dy) {
    final path = Path();
    // Stem: x = -32..-10 (width 22, top semicircle centered at (-21, -38), r = 11)
    // Bowl: center (6, 15), radius 38 -> left tangent at (-32, 15), stem right meets bowl at (-10, -19.47)
    const stemLeft = -32.0;
    const stemRight = -10.0;
    const stemTopY = -38.0;
    const stemR = 11.0;
    const bowlCx = 6.0;
    const bowlCy = 15.0;
    const bowlR = 38.0;

    final startAngle = math.atan2(
      -34.47,
      -16.0,
    ); // intersection at (-10, -19.47)
    const endAngle = math.pi; // left tangent (-32, 15)
    final sweepAngle = endAngle - startAngle;

    path
      ..moveTo(stemLeft + dx, bowlCy + dy)
      ..lineTo(stemLeft + dx, stemTopY + dy)
      ..arcTo(
        Rect.fromCircle(
          center: Offset(stemLeft + stemR + dx, stemTopY + dy),
          radius: stemR,
        ),
        math.pi,
        math.pi,
        false,
      )
      ..lineTo(stemRight + dx, -19.47 + dy)
      ..arcTo(
        Rect.fromCircle(
          center: Offset(bowlCx + dx, bowlCy + dy),
          radius: bowlR,
        ),
        startAngle,
        sweepAngle,
        false,
      )
      ..close();
    return path;
  }

  void _drawHappyEye(
    Canvas canvas,
    Offset center,
    double eyeOpen,
    double gazeDx,
    double gazeDy,
  ) {
    canvas.save();
    canvas.translate(center.dx, center.dy);
    canvas.scale(1.0, eyeOpen.clamp(0.06, 1.0));

    // Arched happy eye white (rounder on top, gently flatter bottom from smiling cheek)
    final eyeRect = RRect.fromRectAndCorners(
      Rect.fromCenter(center: Offset.zero, width: 17.5, height: 18.0),
      topLeft: const Radius.circular(9.0),
      topRight: const Radius.circular(9.0),
      bottomLeft: const Radius.circular(4.5),
      bottomRight: const Radius.circular(4.5),
    );
    canvas.drawRRect(eyeRect, Paint()..color = Colors.white);

    if (eyeOpen > 0.25) {
      canvas.save();
      canvas.clipRRect(eyeRect);
      final pupilCenter = Offset(gazeDx, gazeDy);
      canvas.drawCircle(
        pupilCenter,
        4.3,
        Paint()..color = const Color(0xff42276d),
      );
      canvas.drawCircle(
        pupilCenter + const Offset(-1.5, -1.5),
        1.35,
        Paint()..color = Colors.white,
      );
      canvas.restore();
    }

    canvas.restore();
  }

  void _drawCoinStack(Canvas canvas, double p, double gaze) {
    const stackX = 39.0;
    const baseY = 50.0;
    const offsets = [0.0, 0.4, -0.5, 0.3, 0.9, 1.8, 3.0];

    // 7 stacked gleaming gold coins
    for (var i = 0; i < offsets.length; i++) {
      final cx = stackX + offsets[i];
      final cy = baseY - i * 4.5;
      _drawGoldCoin(canvas, Offset(cx, cy), isTop: i == offsets.length - 1);
    }

    // 1 loose flat gold coin lying in front-left of stack (just like GTA VI screenshot)
    _drawGoldCoin(canvas, const Offset(19.5, 53.5), isTop: true);

    // Shimmer gleam sweep across the coin stack (extra bright while mascot admires coins!)
    final shimmerActive = p >= 0.32 && p <= 0.80;
    final gleamCycles = shimmerActive ? ((p - 0.32) / 0.24) % 1.0 : -1.0;
    if (gleamCycles >= 0 && gleamCycles <= 0.85) {
      final gt = gleamCycles / 0.85;
      final sweepX = stackX - 18 + gt * 42;
      final sweepY = baseY - 26 + gt * 26;
      canvas.save();
      final stackClip = Path()
        ..addRRect(
          RRect.fromRectAndRadius(
            Rect.fromLTWH(stackX - 14, baseY - 32, 32, 38),
            const Radius.circular(8),
          ),
        )
        ..addOval(
          Rect.fromCenter(
            center: const Offset(19.5, 53.5),
            width: 22,
            height: 10,
          ),
        );
      canvas.clipPath(stackClip);
      final band = Path()
        ..moveTo(sweepX - 6, sweepY - 28)
        ..lineTo(sweepX + 4, sweepY - 28)
        ..lineTo(sweepX - 12, sweepY + 28)
        ..lineTo(sweepX - 22, sweepY + 28)
        ..close();
      canvas.drawPath(
        band,
        Paint()
          ..color = const Color(0xfffffde0).withValues(
            alpha: (0.65 * math.sin(gt * math.pi) * (0.6 + 0.4 * gaze)).clamp(
              0.0,
              0.85,
            ),
          ),
      );
      canvas.restore();
    }

    // Twinkling specular star glints on top coin & loose front coin
    if (shimmerActive) {
      final twinkle1 = math.sin(_seg(p, 0.36, 0.56) * math.pi).clamp(0.0, 1.0);
      final twinkle2 = math.sin(_seg(p, 0.54, 0.76) * math.pi).clamp(0.0, 1.0);
      if (twinkle1 > 0.02) {
        _drawFourPointStar(
          canvas,
          const Offset(stackX + 10, baseY - 31),
          6.5 * twinkle1,
          Colors.white.withValues(alpha: twinkle1),
          rotation: twinkle1 * 0.5,
        );
      }
      if (twinkle2 > 0.02) {
        _drawFourPointStar(
          canvas,
          const Offset(14.5, 50.5),
          5.2 * twinkle2,
          const Color(0xfffff8c9).withValues(alpha: twinkle2),
          rotation: -twinkle2 * 0.5,
        );
      }
    }
  }

  void _drawGoldCoin(Canvas canvas, Offset center, {required bool isTop}) {
    // 3D golden rim
    canvas.drawOval(
      Rect.fromCenter(
        center: center + const Offset(0, 2.6),
        width: 23,
        height: 9.2,
      ),
      Paint()..color = const Color(0xffcc7c0d),
    );
    // Top golden face
    canvas.drawOval(
      Rect.fromCenter(center: center, width: 23, height: 9.2),
      Paint()
        ..color = isTop ? const Color(0xffffd85a) : const Color(0xfff4be32),
    );
    // Subtle inner bevel ring on top face
    if (isTop) {
      canvas.drawOval(
        Rect.fromCenter(center: center, width: 16, height: 5.5),
        Paint()
          ..color = const Color(0xffe09618)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.0,
      );
    }
    // Crisp edge outline
    canvas.drawOval(
      Rect.fromCenter(center: center, width: 23, height: 9.2),
      Paint()
        ..color = const Color(0xffa86307)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.0,
    );
  }

  void _drawFourPointStar(
    Canvas canvas,
    Offset center,
    double radius,
    Color color, {
    double rotation = 0.0,
  }) {
    if (radius <= 0.3) return;
    final inner = radius * 0.28;
    final path = Path();
    for (var i = 0; i < 8; i++) {
      final r = i.isEven ? radius : inner;
      final a = i * math.pi / 4;
      final x = math.cos(a) * r;
      final y = math.sin(a) * r;
      if (i == 0) {
        path.moveTo(x, y);
      } else {
        path.lineTo(x, y);
      }
    }
    path.close();

    canvas.save();
    canvas.translate(center.dx, center.dy);
    canvas.rotate(rotation);
    canvas.drawPath(path, Paint()..color = color);
    canvas.restore();
  }

  @override
  bool shouldRepaint(_CoinMascotPainter oldDelegate) =>
      oldDelegate.loop != loop ||
      oldDelegate.dropShift != dropShift ||
      oldDelegate.squashX != squashX ||
      oldDelegate.reacting != reacting;
}
