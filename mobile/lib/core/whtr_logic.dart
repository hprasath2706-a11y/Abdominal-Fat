import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'theme.dart';

enum WhtrBand { belowRange, healthy, increasedRisk, highRisk }

extension WhtrBandX on WhtrBand {
  String get dbValue {
    switch (this) {
      case WhtrBand.belowRange:
        return 'below_range';
      case WhtrBand.healthy:
        return 'healthy';
      case WhtrBand.increasedRisk:
        return 'increased_risk';
      case WhtrBand.highRisk:
        return 'high_risk';
    }
  }

  String get label {
    switch (this) {
      case WhtrBand.belowRange:
        return 'Below range';
      case WhtrBand.healthy:
        return 'Healthy';
      case WhtrBand.increasedRisk:
        return 'Increased risk';
      case WhtrBand.highRisk:
        return 'High risk';
    }
  }

  Color get color {
    switch (this) {
      case WhtrBand.belowRange:
        return ClinicColors.belowRange;
      case WhtrBand.healthy:
        return ClinicColors.healthy;
      case WhtrBand.increasedRisk:
        return ClinicColors.increasedRisk;
      case WhtrBand.highRisk:
        return ClinicColors.highRisk;
    }
  }

  static WhtrBand fromDb(String value) {
    switch (value) {
      case 'below_range':
        return WhtrBand.belowRange;
      case 'healthy':
        return WhtrBand.healthy;
      case 'increased_risk':
        return WhtrBand.increasedRisk;
      case 'high_risk':
        return WhtrBand.highRisk;
      default:
        return WhtrBand.healthy;
    }
  }
}

class WhtrCalculator {
  static bool isOutOfRange(double whtr) => whtr < 0.30 || whtr > 0.80;

  /// NICE Guideline NG246 WHtR bands
  static WhtrBand classify(double whtr) {
    if (whtr < 0.40) return WhtrBand.belowRange;
    if (whtr < 0.50) return WhtrBand.healthy;
    if (whtr < 0.60) return WhtrBand.increasedRisk;
    return WhtrBand.highRisk;
  }

  /// Ramanujan ellipse perimeter estimate from front waist width (px) and side waist depth (px),
  /// divided by body height (px).
  static double estimateWhtrFromPixels({
    required double frontWaistPx,
    required double sideWaistPx,
    required double bodyHeightPx,
  }) {
    if (frontWaistPx <= 0 || sideWaistPx <= 0 || bodyHeightPx <= 0) {
      throw ArgumentError('Pixel measurements must be positive.');
    }
    final a = frontWaistPx / 2.0;
    final b = sideWaistPx / 2.0;
    final perimeterPx =
        math.pi * (3 * (a + b) - math.sqrt((3 * a + b) * (a + 3 * b)));
    return double.parse((perimeterPx / bodyHeightPx).toStringAsFixed(3));
  }

  /// Aspect-ratio-aware WHtR from normalized (0..1) image coordinates.
  /// Normalizes front and side waist by each photo's own body height and aspect ratio.
  static double estimateWhtrFromNormalized({
    required double frontWaistNormX,
    required double frontBodyHeightNormY,
    required double frontAspectRatio, // width / height
    required double sideWaistNormX,
    required double sideBodyHeightNormY,
    required double sideAspectRatio, // width / height
  }) {
    if (frontWaistNormX <= 0 ||
        frontBodyHeightNormY <= 0 ||
        frontAspectRatio <= 0 ||
        sideWaistNormX <= 0 ||
        sideBodyHeightNormY <= 0 ||
        sideAspectRatio <= 0) {
      throw ArgumentError('Normalized dimensions and aspect ratios must be positive.');
    }
    final frontRatio = (frontWaistNormX * frontAspectRatio) / frontBodyHeightNormY;
    final sideRatio = (sideWaistNormX * sideAspectRatio) / sideBodyHeightNormY;
    final a = frontRatio / 2.0;
    final b = sideRatio / 2.0;
    final whtr = math.pi * (3 * (a + b) - math.sqrt((3 * a + b) * (a + 3 * b)));
    return double.parse(whtr.toStringAsFixed(3));
  }

  static double? calculateBmi(double? heightCm, double? weightKg) {
    if (heightCm == null ||
        weightKg == null ||
        heightCm <= 0 ||
        weightKg <= 0) {
      return null;
    }
    final heightM = heightCm / 100.0;
    return double.parse((weightKg / (heightM * heightM)).toStringAsFixed(1));
  }

  static double? estimateWaistCm(double whtr, double? heightCm) {
    if (heightCm == null || heightCm <= 0) return null;
    return double.parse((whtr * heightCm).toStringAsFixed(1));
  }

  /// Gentle, supportive advice — extra gentle for children (ages 5–17).
  static String adviceFor({
    required WhtrBand band,
    required int age,
    double? bmi,
  }) {
    final isChild = age < 18;
    String base;
    switch (band) {
      case WhtrBand.belowRange:
        base = isChild
            ? 'Your measurement is below the typical range. Try rechecking calmly, and speak with a parent or doctor if you have questions.'
            : 'Below typical range. Please recheck your measurement and ask a doctor if concerned.';
        break;
      case WhtrBand.healthy:
        base = isChild
            ? 'Great job! Keep enjoying active play and balanced, colourful meals.'
            : 'Great! Stay active and eat balanced meals.';
        break;
      case WhtrBand.increasedRisk:
        base = isChild
            ? 'Your ratio is slightly above half your height. A parent or guardian can help plan fun daily movement and a routine check-up.'
            : 'Your ratio suggests increased risk. Consider a routine health check.';
        break;
      case WhtrBand.highRisk:
        base = isChild
            ? 'Please share this screening with a parent or guardian so a doctor can give personalised, supportive advice.'
            : 'High risk range. Please consult a doctor for guidance.';
        break;
    }

    if (bmi != null && bmi >= 35.0) {
      return '$base\n\nImportant: With a BMI of ${bmi.toStringAsFixed(1)} (35 or more), we strongly advise consulting a doctor regardless of your waist-to-height ratio.';
    }
    return base;
  }
}
