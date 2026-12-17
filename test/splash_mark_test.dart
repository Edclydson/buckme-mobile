import 'dart:ui' as ui;

import 'package:buckme/buckme_splash_mark.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  testWidgets('keeps the inner groove cut out in the loading glyph', (
    tester,
  ) async {
    final capture = GlobalKey();
    await tester.pumpWidget(
      MaterialApp(
        home: Center(
          child: RepaintBoundary(
            key: capture,
            child: const BuckMeSplashMark(glyphSize: 240, wordmarkHeight: 76),
          ),
        ),
      ),
    );

    final boundary =
        capture.currentContext!.findRenderObject()! as RenderRepaintBoundary;
    await tester.runAsync(() async {
      final image = await boundary.toImage();
      try {
        final pixels = (await image.toByteData(
          format: ui.ImageByteFormat.rawRgba,
        ))!;
        int alphaAt(int x, int y) =>
            pixels.getUint8((y * image.width + x) * 4 + 3);

        expect(alphaAt(218, 144), 255); // The horizontal bar stays white.
        expect(alphaAt(218, 154), 0); // The groove below stays transparent.
      } finally {
        image.dispose();
      }
    });
  });
}
