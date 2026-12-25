import 'package:flutter_test/flutter_test.dart';
import 'package:whtr_screening/ml/waist_pose_detector.dart';

void main() {
  test('computes head, waist, feet, and segmentation width from landmarks', () {
    // 10-pixel row with foreground from index 3..7 (0.3 to 0.8)
    final row = [0.0, 0.1, 0.2, 0.8, 0.9, 0.95, 0.9, 0.7, 0.1, 0.0];
    final lines = WaistPoseDetector.computeFromNormalized(
      noseY: 0.18,
      shoulderY: 0.28,
      hipY: 0.55,
      ankleY: 0.86,
      waistRowConfidences: row,
    );

    expect(lines.autoDetected, isTrue);
    expect(lines.headY, lessThan(0.18));
    expect(lines.waistY, greaterThan(0.28));
    expect(lines.waistY, lessThan(0.55));
    expect(lines.feetY, greaterThan(0.86));
    expect(lines.waistLeftX, closeTo(0.3, 0.01));
    expect(lines.waistRightX, closeTo(0.8, 0.01));
    expect(lines.rejected, isFalse);
  });

  test('rejects scan when foreground edge touches ±0.08 scan limit', () {
    final row = [0.0, 0.0, 0.9, 0.9, 0.9, 0.9, 0.9, 0.9, 0.0, 0.0];
    final lines = WaistPoseDetector.computeFromNormalized(
      noseY: 0.18,
      shoulderY: 0.28,
      hipY: 0.55,
      ankleY: 0.86,
      waistRowConfidences: row,
      scanMinCol: 2,
      scanMaxCol: 7,
    );
    expect(lines.rejected, isTrue);
    expect(lines.autoDetected, isFalse);
  });
}
