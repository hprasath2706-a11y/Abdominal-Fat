import 'dart:io';
import 'dart:math' as math;
import 'dart:ui' as ui;
import 'package:google_mlkit_pose_detection/google_mlkit_pose_detection.dart';
import 'package:google_mlkit_selfie_segmentation/google_mlkit_selfie_segmentation.dart';

class DetectedBodyLines {
  final double headY;
  final double feetY;
  final double waistY;
  final double waistLeftX;
  final double waistRightX;
  final bool autoDetected;
  final bool rejected;
  final String? rejectReason;
  final int imageWidth;
  final int imageHeight;
  final int maskWidth;
  final int maskHeight;
  final List<double>? maskConfidences;

  const DetectedBodyLines({
    required this.headY,
    required this.feetY,
    required this.waistY,
    required this.waistLeftX,
    required this.waistRightX,
    required this.autoDetected,
    this.rejected = false,
    this.rejectReason,
    this.imageWidth = 0,
    this.imageHeight = 0,
    this.maskWidth = 0,
    this.maskHeight = 0,
    this.maskConfidences,
  });

  static DetectedBodyLines fallback({bool isSide = false}) => DetectedBodyLines(
        headY: 0.12,
        feetY: 0.88,
        waistY: 0.46,
        waistLeftX: isSide ? 0.41 : 0.36,
        waistRightX: isSide ? 0.59 : 0.64,
        autoDetected: false,
      );
}

class WaistPoseDetector {
  /// Pure math helper for unit testing and post-processing normalized landmarks & mask row.
  /// Rejects if the foreground edge touches the torso scan limit (clipped waist/arms).
  static DetectedBodyLines computeFromNormalized({
    required double noseY,
    required double shoulderY,
    required double hipY,
    required double ankleY,
    List<double>? waistRowConfidences,
    int? scanMinCol,
    int? scanMaxCol,
    bool isSide = false,
    int imageWidth = 0,
    int imageHeight = 0,
    int maskWidth = 0,
    int maskHeight = 0,
    List<double>? maskConfidences,
  }) {
    final torsoApprox = (hipY - shoulderY).abs().clamp(0.1, 0.6);
    final headY = (noseY - torsoApprox * 0.28).clamp(0.03, 0.40);
    final feetY = (ankleY + torsoApprox * 0.10).clamp(headY + 0.30, 0.97);
    final waistY =
        (shoulderY + (hipY - shoulderY) * 0.58).clamp(headY + 0.12, feetY - 0.12);

    double leftX = isSide ? 0.41 : 0.36;
    double rightX = isSide ? 0.59 : 0.64;
    bool rejected = false;
    String? rejectReason;

    if (waistRowConfidences != null && waistRowConfidences.isNotEmpty) {
      int firstFg = -1;
      int lastFg = -1;
      for (int i = 0; i < waistRowConfidences.length; i++) {
        if (waistRowConfidences[i] >= 0.5) {
          if (firstFg == -1) firstFg = i;
          lastFg = i;
        }
      }
      if (firstFg != -1 && lastFg > firstFg) {
        if ((scanMinCol != null && firstFg <= scanMinCol) ||
            (scanMaxCol != null && lastFg >= scanMaxCol)) {
          rejected = true;
          rejectReason =
              'Waist edge touched the scan limit. Keep arms away from waist or use Manual Tape Mode.';
        }
        leftX = (firstFg / waistRowConfidences.length).clamp(0.05, 0.85);
        rightX =
            ((lastFg + 1) / waistRowConfidences.length).clamp(leftX + 0.05, 0.95);
      }
    }

    return DetectedBodyLines(
      headY: headY,
      feetY: feetY,
      waistY: waistY,
      waistLeftX: leftX,
      waistRightX: rightX,
      autoDetected: !rejected,
      rejected: rejected,
      rejectReason: rejectReason,
      imageWidth: imageWidth,
      imageHeight: imageHeight,
      maskWidth: maskWidth,
      maskHeight: maskHeight,
      maskConfidences: maskConfidences,
    );
  }

  /// Runs on-device ML Kit Pose Detection + Selfie Segmentation.
  /// Always disposes detectors to support low-memory Android phones.
  static Future<DetectedBodyLines> detectFromFile(
    String imagePath, {
    bool isSide = false,
  }) async {
    final inputImage = InputImage.fromFilePath(imagePath);
    final poseDetector = PoseDetector(
      options: PoseDetectorOptions(mode: PoseDetectionMode.single),
    );
    final segmenter = SelfieSegmenter(
      mode: SegmenterMode.single,
      enableRawSizeMask: false,
    );

    try {
      final poses = await poseDetector.processImage(inputImage);
      if (poses.isEmpty) return DetectedBodyLines.fallback(isSide: isSide);

      final lm = poses.first.landmarks;
      final nose = lm[PoseLandmarkType.nose];
      final lShoulder = lm[PoseLandmarkType.leftShoulder];
      final rShoulder = lm[PoseLandmarkType.rightShoulder];
      final lHip = lm[PoseLandmarkType.leftHip];
      final rHip = lm[PoseLandmarkType.rightHip];
      final lAnkle = lm[PoseLandmarkType.leftAnkle];
      final rAnkle = lm[PoseLandmarkType.rightAnkle];

      if (lShoulder == null || rShoulder == null || lHip == null || rHip == null) {
        return DetectedBodyLines.fallback(isSide: isSide);
      }

      final bytes = await File(imagePath).readAsBytes();
      final codec = await ui.instantiateImageCodec(bytes);
      final frame = await codec.getNextFrame();
      final imgW = math.max(1, frame.image.width);
      final imgH = math.max(1, frame.image.height);
      frame.image.dispose();
      codec.dispose();

      final mask = await segmenter.processImage(inputImage);
      final maskW = mask?.width ?? 0;
      final maskH = mask?.height ?? 0;

      final shoulderY = ((lShoulder.y + rShoulder.y) / 2.0) / imgH;
      final hipY = ((lHip.y + rHip.y) / 2.0) / imgH;
      final noseY = nose != null ? (nose.y / imgH) : (shoulderY - 0.12);
      final ankleY = (lAnkle != null || rAnkle != null)
          ? math.max(lAnkle?.y ?? 0, rAnkle?.y ?? 0) / imgH
          : (hipY + 0.36);

      List<double>? waistRow;
      int? minCol;
      int? maxCol;
      if (mask != null && mask.confidences.length >= maskW * maskH && maskW > 0) {
        final estWaistY = (shoulderY + (hipY - shoulderY) * 0.58).clamp(0.05, 0.95);
        final rowIdx = (estWaistY * (maskH - 1)).round().clamp(0, maskH - 1);
        final start = rowIdx * maskW;
        final rawRow = mask.confidences.sublist(start, start + maskW);

        final torsoMinX = (math.min(lHip.x, rHip.x) / imgW - 0.08).clamp(0.0, 0.9);
        final torsoMaxX = (math.max(lHip.x, rHip.x) / imgW + 0.08).clamp(0.1, 1.0);
        minCol = (torsoMinX * maskW).floor().clamp(0, maskW - 1);
        maxCol = (torsoMaxX * maskW).ceil().clamp(0, maskW - 1);
        waistRow = List<double>.generate(
          rawRow.length,
          (i) => (i >= minCol! && i <= maxCol!) ? rawRow[i] : 0.0,
        );
      }

      return computeFromNormalized(
        noseY: noseY.clamp(0.02, 0.8),
        shoulderY: shoulderY.clamp(0.05, 0.8),
        hipY: hipY.clamp(0.1, 0.9),
        ankleY: ankleY.clamp(0.2, 0.98),
        waistRowConfidences: waistRow,
        scanMinCol: minCol,
        scanMaxCol: maxCol,
        isSide: isSide,
        imageWidth: imgW,
        imageHeight: imgH,
        maskWidth: maskW,
        maskHeight: maskH,
        maskConfidences: mask?.confidences,
      );
    } catch (_) {
      return DetectedBodyLines.fallback(isSide: isSide);
    } finally {
      await poseDetector.close();
      await segmenter.close();
    }
  }
}
