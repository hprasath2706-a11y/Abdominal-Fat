import 'package:flutter_test/flutter_test.dart';
import 'package:whtr_screening/core/whtr_logic.dart';

void main() {
  group('NICE NG246 WHtR classification', () {
    test('classifies all 4 bands accurately', () {
      expect(WhtrCalculator.classify(0.39), WhtrBand.belowRange);
      expect(WhtrCalculator.classify(0.40), WhtrBand.healthy);
      expect(WhtrCalculator.classify(0.499), WhtrBand.healthy);
      expect(WhtrCalculator.classify(0.50), WhtrBand.increasedRisk);
      expect(WhtrCalculator.classify(0.599), WhtrBand.increasedRisk);
      expect(WhtrCalculator.classify(0.60), WhtrBand.highRisk);
    });

    test('calculates ellipse WHtR from pixel dimensions', () {
      final ratio = WhtrCalculator.estimateWhtrFromPixels(
        frontWaistPx: 140,
        sideWaistPx: 100,
        bodyHeightPx: 800,
      );
      expect(ratio, closeTo(0.475, 0.01));
    });

    test('includes BMI >= 35 doctor advisory regardless of WHtR', () {
      final msg = WhtrCalculator.adviceFor(
        band: WhtrBand.healthy,
        age: 30,
        bmi: 36.2,
      );
      expect(msg.toLowerCase(), contains('bmi'));
      expect(msg.toLowerCase(), contains('doctor'));
    });

    test('uses gentle wording for children under 18', () {
      final msg = WhtrCalculator.adviceFor(band: WhtrBand.increasedRisk, age: 12);
      expect(msg.toLowerCase(), contains('parent or guardian'));
    });

    test('does not apply adult BMI >= 35 rule to under-18s', () {
      final msg = WhtrCalculator.adviceFor(
        band: WhtrBand.healthy,
        age: 15,
        bmi: 36.5,
      );
      expect(msg.toLowerCase(), isNot(contains('bmi')));
    });

    test('returns Tamil advice when tamil is true', () {
      final msg = WhtrCalculator.adviceFor(
        band: WhtrBand.healthy,
        age: 25,
        tamil: true,
      );
      expect(msg, contains('நன்று'));
    });

    test('normalizes aspect ratio for portrait photos accurately', () {
      // 172 cm tall person, 3:4 portrait photo (aspect = 0.75)
      // Body spans 76% of image height; front waist = 18.5% of width, side waist = 13.5% of width
      final whtr = WhtrCalculator.estimateWhtrFromNormalized(
        frontWaistNormX: 0.185,
        frontBodyHeightNormY: 0.76,
        frontAspectRatio: 0.75,
        sideWaistNormX: 0.135,
        sideBodyHeightNormY: 0.76,
        sideAspectRatio: 0.75,
      );
      final waistCm = WhtrCalculator.estimateWaistCm(whtr, 172);
      expect(whtr, inInclusiveRange(0.44, 0.52));
      expect(waistCm, inInclusiveRange(75.0, 90.0));
    });

    test('flags out-of-range WHtR below 0.30 or above 0.80', () {
      expect(WhtrCalculator.isOutOfRange(0.29), isTrue);
      expect(WhtrCalculator.isOutOfRange(0.81), isTrue);
      expect(WhtrCalculator.isOutOfRange(0.30), isFalse);
      expect(WhtrCalculator.isOutOfRange(0.80), isFalse);
    });
  });
}
