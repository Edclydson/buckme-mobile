import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

class BuckMeSplashMark extends StatelessWidget {
  const BuckMeSplashMark({
    super.key,
    required this.glyphSize,
    required this.wordmarkHeight,
  });

  final double glyphSize;
  final double wordmarkHeight;

  @override
  Widget build(BuildContext context) => Semantics(
    image: true,
    label: 'BuckMe',
    child: Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        CustomPaint(
          key: const ValueKey('startup-glyph'),
          size: Size.square(glyphSize),
          painter: const _GlyphPainter(),
        ),
        const SizedBox(height: 8),
        CustomPaint(
          key: const ValueKey('startup-wordmark'),
          size: Size(wordmarkHeight * 350 / 76, wordmarkHeight),
          painter: const _WordmarkPainter(),
        ),
      ],
    ),
  );
}

class _GlyphPainter extends CustomPainter {
  const _GlyphPainter();

  static Path _rounded(double x, double y, double w, double h, double radius) =>
      Path()..addRRect(
        RRect.fromRectAndRadius(
          Rect.fromLTWH(x, y, w, h),
          Radius.circular(radius),
        ),
      );

  static Path _bowl(double x, double y) {
    final radians = -math.pi / 18;
    final c = math.cos(radians);
    final s = math.sin(radians);
    final unrotated = Path()
      ..addOval(
        Rect.fromCenter(center: Offset.zero, width: 2 * x, height: 2 * y),
      );
    final matrix = Matrix4.identity()
      ..setEntry(0, 0, c)
      ..setEntry(0, 1, -s)
      ..setEntry(1, 0, s)
      ..setEntry(1, 1, c)
      ..setEntry(0, 3, 113)
      ..setEntry(1, 3, 120);
    return unrotated.transform(matrix.storage);
  }

  static final _glyph = _makeGlyph();

  static Path _makeGlyph() {
    final outer = Path.combine(
      PathOperation.union,
      Path()
        ..moveTo(84, 20)
        ..lineTo(98, 20)
        ..quadraticBezierTo(109, 20, 106, 32)
        ..lineTo(87, 108)
        ..lineTo(63, 108)
        ..close()
        ..addPath(_rounded(62, 20, 42, 11, 5.5), Offset.zero)
        ..addPath(_rounded(58, 63, 34, 11, 5.5), Offset.zero)
        ..addPath(_rounded(42, 108, 36, 11, 5.5), Offset.zero)
        ..addPath(_rounded(63, 157, 49, 11, 5.5), Offset.zero),
      _bowl(50, 48),
    );
    var cutout = Path.combine(
      PathOperation.difference,
      _bowl(29, 27.5),
      _rounded(123, 111, 37, 10, 5),
    );
    // Union the grooves so overlaps with the bowl stay cut out.
    for (final groove in [
      _rounded(127, 121, 22, 9, 4.5),
      _rounded(52, 31, 39, 9.5, 4.75),
      _rounded(46, 74, 41, 9.5, 4.75),
      _rounded(34, 119, 38, 9.5, 4.75),
    ]) {
      cutout = Path.combine(PathOperation.union, cutout, groove);
    }
    return Path.combine(PathOperation.difference, outer, cutout);
  }

  @override
  void paint(Canvas canvas, Size size) {
    canvas.save();
    canvas.scale(size.width / 200, size.height / 200);
    canvas.translate(0, 4);
    canvas.drawPath(_glyph, Paint()..color = Colors.white);
    canvas.restore();
  }

  @override
  bool shouldRepaint(_GlyphPainter oldDelegate) => false;
}

class _WordmarkPainter extends CustomPainter {
  const _WordmarkPainter();

  static final _wordmark = Path()
    ..moveTo(14, 12)
    ..lineTo(14, 46)
    ..arcToPoint(
      const Offset(34, 26),
      radius: const Radius.circular(20),
      largeArc: true,
      clockwise: false,
    )
    ..arcToPoint(
      const Offset(14, 46),
      radius: const Radius.circular(20),
      clockwise: false,
    )
    ..moveTo(71, 28)
    ..lineTo(71, 47)
    ..arcToPoint(
      const Offset(105, 47),
      radius: const Radius.circular(17),
      clockwise: false,
    )
    ..lineTo(105, 28)
    ..moveTo(155, 34)
    ..arcToPoint(
      const Offset(155, 58),
      radius: const Radius.circular(19.5),
      largeArc: true,
      clockwise: false,
    )
    ..moveTo(174, 12)
    ..lineTo(174, 65)
    ..moveTo(203, 28)
    ..lineTo(178, 48)
    ..lineTo(205, 65)
    ..moveTo(222, 30)
    ..lineTo(222, 65)
    ..moveTo(222, 44)
    ..arcToPoint(const Offset(252, 44), radius: const Radius.circular(15))
    ..lineTo(252, 65)
    ..moveTo(252, 44)
    ..arcToPoint(const Offset(282, 44), radius: const Radius.circular(15))
    ..lineTo(282, 65)
    ..moveTo(308, 46)
    ..lineTo(338, 46)
    ..arcToPoint(
      const Offset(331, 61),
      radius: const Radius.circular(19),
      largeArc: true,
      clockwise: false,
    );

  @override
  void paint(Canvas canvas, Size size) {
    canvas.save();
    canvas.scale(size.width / 350, size.height / 76);
    canvas.drawPath(
      _wordmark,
      Paint()
        ..color = Colors.white
        ..style = PaintingStyle.stroke
        ..strokeWidth = 11
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round,
    );
    canvas.restore();
  }

  @override
  bool shouldRepaint(_WordmarkPainter oldDelegate) => false;
}
