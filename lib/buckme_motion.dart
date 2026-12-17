import 'dart:math' as math;

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import 'buckme_branding.dart';
import 'buckme_sound.dart';
import 'buckme_splash_mark.dart';

class BuckMeSplash extends StatefulWidget {
  const BuckMeSplash({super.key, required this.child});

  final Widget child;

  @override
  State<BuckMeSplash> createState() => _BuckMeSplashState();
}

class _BuckMeSplashState extends State<BuckMeSplash>
    with SingleTickerProviderStateMixin {
  late final _timeline = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1650),
    animationBehavior: AnimationBehavior.preserve,
  );

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_timeline.value == 0 && !_timeline.isAnimating) {
      if (MediaQuery.disableAnimationsOf(context)) {
        _timeline.animateTo(1, duration: const Duration(milliseconds: 700));
      } else {
        _timeline.forward();
      }
    }
  }

  @override
  void dispose() {
    _timeline.dispose();
    super.dispose();
  }

  void _dismiss() {
    BuckMeSound.tap.play();
    if (_timeline.value < .76) _timeline.value = .76;
    _timeline.animateTo(1, duration: const Duration(milliseconds: 260));
  }

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
    animation: _timeline,
    child: widget.child,
    builder: (context, child) {
      final show = !_timeline.isCompleted;
      final reduceMotion = MediaQuery.disableAnimationsOf(context);
      final entrance = const Interval(
        0,
        .33,
        curve: Curves.easeOutCubic,
      ).transform(_timeline.value);
      final exit = const Interval(
        .76,
        1,
        curve: Curves.easeOut,
      ).transform(_timeline.value);

      return Stack(
        fit: StackFit.expand,
        children: [
          ExcludeSemantics(
            excluding: show,
            child: IgnorePointer(ignoring: show, child: child),
          ),
          if (show)
            GestureDetector(
              key: const ValueKey('buckme-splash'),
              onTap: _dismiss,
              child: Opacity(
                opacity: reduceMotion ? 1 : 1 - exit,
                child: BuckMeLoading(
                  reveal: reduceMotion ? 1 : entrance,
                  exit: reduceMotion ? 0 : exit,
                ),
              ),
            ),
        ],
      );
    },
  );
}

class BuckMeLoading extends StatelessWidget {
  const BuckMeLoading({
    super.key,
    this.message,
    this.reveal = 1,
    this.exit = 0,
  });

  final String? message;
  final double reveal;
  final double exit;

  @override
  Widget build(BuildContext context) {
    final reduceMotion = MediaQuery.disableAnimationsOf(context);
    final status = message;
    return BuckMeBackdrop(
      child: SafeArea(
        child: LayoutBuilder(
          builder: (context, bounds) {
            final glyphSize = math.min(
              208.0,
              math.min(bounds.maxWidth * .56, bounds.maxHeight * .43),
            );
            final wordmarkHeight = math.min(
              56.0,
              math.min(bounds.maxWidth * .145, bounds.maxHeight * .12),
            );
            return Align(
              alignment: const Alignment(0, -.14),
              child: Transform.translate(
                offset: Offset(0, 8 * (1 - reveal)),
                child: Transform.scale(
                  scale: .84 + .16 * reveal + .03 * exit,
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      BuckMeSplashMark(
                        glyphSize: glyphSize,
                        wordmarkHeight: wordmarkHeight,
                      ),
                      ValueListenableBuilder<bool>(
                        valueListenable: BuckMeBranding.isPremium,
                        builder: (_, premium, _) => premium
                            ? const Padding(
                                padding: EdgeInsets.only(top: 10),
                                child: Text(
                                  'PREMIUM',
                                  style: TextStyle(
                                    color: Color(0xc8ffffff),
                                    fontSize: 12,
                                    fontWeight: FontWeight.w700,
                                    letterSpacing: 4.2,
                                  ),
                                ),
                              )
                            : const SizedBox.shrink(),
                      ),
                      if (status != null) ...[
                        if (!reduceMotion) ...[
                          const SizedBox(height: 24),
                          const SizedBox.square(
                            dimension: 20,
                            child: CircularProgressIndicator(
                              color: Colors.white,
                              strokeWidth: 2,
                            ),
                          ),
                        ],
                        const SizedBox(height: 12),
                        Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 24),
                          child: Semantics(
                            liveRegion: true,
                            child: Text(
                              status,
                              textAlign: TextAlign.center,
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 14,
                              ),
                            ),
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ),
            );
          },
        ),
      ),
    );
  }
}

class BuckMeBackdrop extends StatelessWidget {
  const BuckMeBackdrop({super.key, required this.child, this.premium});

  final Widget child;
  final bool? premium;

  @override
  Widget build(BuildContext context) => ValueListenableBuilder<bool>(
    valueListenable: BuckMeBranding.isPremium,
    builder: (context, savedPremium, _) {
      final isPremium = premium ?? savedPremium;
      return AnnotatedRegion<SystemUiOverlayStyle>(
        value: SystemUiOverlayStyle.light,
        child: Material(
          color: isPremium ? const Color(0xff140c24) : const Color(0xff7534e6),
          child: DecoratedBox(
            decoration: isPremium
                ? const BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                      colors: [
                        Color(0xff09080d),
                        Color(0xff1a0f2c),
                        Color(0xff3a1256),
                        Color(0xff5e1778),
                      ],
                    ),
                  )
                : const BoxDecoration(color: Color(0xff7135e5)),
            child: Stack(
              fit: StackFit.expand,
              children: [
                if (isPremium)
                  const DecoratedBox(
                    decoration: BoxDecoration(
                      gradient: RadialGradient(
                        center: Alignment(0.45, 0.55),
                        radius: 1.05,
                        colors: [Color(0x428820ab), Color(0x0009080d)],
                      ),
                    ),
                  ),
                const _SplashPattern(),
                child,
              ],
            ),
          ),
        ),
      );
    },
  );
}

class _SplashPattern extends StatelessWidget {
  const _SplashPattern();

  @override
  Widget build(BuildContext context) => ClipRect(
    child: ExcludeSemantics(
      child: Opacity(
        opacity: .075,
        child: Transform.rotate(
          angle: -.17,
          child: Transform.scale(
            scale: 1.5,
            child: const DecoratedBox(
              decoration: BoxDecoration(
                image: DecorationImage(
                  image: ResizeImage(
                    AssetImage('assets/brand/glyph.png'),
                    width: 36,
                  ),
                  repeat: ImageRepeat.repeat,
                  alignment: Alignment.topLeft,
                ),
              ),
            ),
          ),
        ),
      ),
    ),
  );
}

class BuckMeEntrance extends StatelessWidget {
  const BuckMeEntrance({
    super.key,
    required this.child,
    this.duration = const Duration(milliseconds: 200),
  });

  final Widget child;
  final Duration duration;

  @override
  Widget build(BuildContext context) {
    if (MediaQuery.disableAnimationsOf(context)) return child;

    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0.0, end: 1.0),
      duration: duration,
      curve: Curves.easeOut,
      child: child,
      builder: (context, value, child) => Opacity(
        opacity: value,
        child: Transform.translate(
          offset: Offset(0, -8 * (1 - value)),
          child: child,
        ),
      ),
    );
  }
}
