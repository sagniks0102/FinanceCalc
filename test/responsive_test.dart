import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:emi_calculator/utils/responsive.dart';

void main() {
  group('Responsive scaling utilities', () {
    test('scaleForWidth clamps safely on small, normal, and tablet widths', () {
      expect(Responsive.scaleForWidth(320), equals(0.85));
      expect(Responsive.scaleForWidth(390), closeTo(1.0, 0.001));
      expect(Responsive.scaleForWidth(1200), equals(1.30));
    });

    test('fontScaleFor honors system text scale within safe bounds', () {
      expect(Responsive.fontScaleFor(390, 1.0), closeTo(1.0, 0.001));
      expect(Responsive.fontScaleFor(320, 0.8), equals(0.82));
      expect(Responsive.fontScaleFor(900, 1.5), equals(1.32));
    });

    test('iconScaleFor scales icons gently across device widths', () {
      expect(Responsive.iconScaleFor(320), equals(0.85));
      expect(Responsive.iconScaleFor(390), closeTo(1.0, 0.001));
      expect(Responsive.iconScaleFor(1024), equals(1.28));
    });

    testWidgets('applyGlobal wraps child with scaled MediaQuery and IconTheme',
        (tester) async {
      late TextScaler capturedScaler;
      double? capturedIconSize;

      await tester.pumpWidget(
        MaterialApp(
          home: MediaQuery(
            data: const MediaQueryData(size: Size(320, 640)),
            child: Builder(
              builder: (context) => Responsive.applyGlobal(
                context,
                Builder(
                  builder: (inner) {
                    capturedScaler = MediaQuery.textScalerOf(inner);
                    capturedIconSize = IconTheme.of(inner).size;
                    return const SizedBox.shrink();
                  },
                ),
              ),
            ),
          ),
        ),
      );

      expect(capturedScaler.scale(1.0), closeTo(0.895, 0.01));
      expect(capturedIconSize, closeTo(24.0 * 0.85, 0.01));
    });

    test('effectiveWidthFor uses shortestSide on landscape phones', () {
      expect(Responsive.effectiveWidthFor(const Size(390, 844)), equals(390));
      expect(Responsive.effectiveWidthFor(const Size(844, 390)), equals(390));
      expect(Responsive.effectiveWidthFor(const Size(1024, 768)), equals(780));
    });

    testWidgets('applyGlobal constrains MediaQuery width to maxContentWidth on tablets',
        (tester) async {
      late Size capturedSize;
      late double capturedScale;

      await tester.pumpWidget(
        MaterialApp(
          home: MediaQuery(
            data: const MediaQueryData(size: Size(1024, 768)),
            child: Builder(
              builder: (context) => Responsive.applyGlobal(
                context,
                Builder(
                  builder: (inner) {
                    capturedSize = MediaQuery.sizeOf(inner);
                    capturedScale = MediaQuery.textScalerOf(inner).scale(1.0);
                    return const SizedBox.shrink();
                  },
                ),
              ),
            ),
          ),
        ),
      );

      expect(capturedSize.width, equals(Responsive.maxContentWidth));
      expect(capturedScale, closeTo(Responsive.fontScaleFor(780, 1.0), 0.01));
    });
  });
}
