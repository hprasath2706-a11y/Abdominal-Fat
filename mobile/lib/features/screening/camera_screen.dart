import 'dart:io';
import 'package:camera/camera.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_mlkit_pose_detection/google_mlkit_pose_detection.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:uuid/uuid.dart';
import '../../core/theme.dart';
import '../../data/screening_model.dart';
import 'tape_mode_screen.dart';
import 'waist_adjust_screen.dart';

class CameraCaptureScreen extends StatefulWidget {
  final ScreeningDraft draft;
  final String userRole;

  const CameraCaptureScreen({
    super.key,
    required this.draft,
    required this.userRole,
  });

  @override
  State<CameraCaptureScreen> createState() => _CameraCaptureScreenState();
}

class _CameraCaptureScreenState extends State<CameraCaptureScreen> {
  CameraController? _controller;
  PoseDetector? _streamPoseDetector;
  bool _initializing = true;
  String? _error;
  bool _capturingSide = false;
  bool _takingPhoto = false;
  bool _processingFrame = false;
  DateTime _lastCheck = DateTime.fromMillisecondsSinceEpoch(0);

  // Live visibility flags for Head, Body, Hands, Legs
  bool _hasHead = false;
  bool _hasBody = false;
  bool _hasHands = false;
  bool _hasLegs = false;

  bool get _allVisible => _hasHead && _hasBody && _hasHands && _hasLegs;

  @override
  void initState() {
    super.initState();
    _initCamera();
  }

  Future<void> _initCamera() async {
    try {
      final cameras = await availableCameras();
      if (cameras.isEmpty) {
        setState(() {
          _error = 'No camera found on this device.';
          _initializing = false;
        });
        return;
      }
      final back = cameras.firstWhere(
        (c) => c.lensDirection == CameraLensDirection.back,
        orElse: () => cameras.first,
      );
      final ctrl = CameraController(
        back,
        ResolutionPreset.medium,
        enableAudio: false,
        imageFormatGroup: ImageFormatGroup.nv21,
      );
      await ctrl.initialize();
      _streamPoseDetector = PoseDetector(
        options: PoseDetectorOptions(mode: PoseDetectionMode.stream),
      );

      await ctrl.startImageStream((image) => _onCameraFrame(image, back));

      if (!mounted) {
        await ctrl.dispose();
        return;
      }
      setState(() {
        _controller = ctrl;
        _initializing = false;
      });
    } catch (e) {
      setState(() {
        _error = 'Camera unavailable ($e). You can use Manual Tape Mode.';
        _initializing = false;
      });
    }
  }

  Future<void> _onCameraFrame(
      CameraImage image, CameraDescription camera) async {
    final now = DateTime.now();
    if (_processingFrame ||
        _takingPhoto ||
        now.difference(_lastCheck).inMilliseconds < 450) {
      return;
    }
    _processingFrame = true;
    _lastCheck = now;

    try {
      final inputImage = _toInputImage(image, camera);
      if (inputImage == null || _streamPoseDetector == null) return;
      final poses = await _streamPoseDetector!.processImage(inputImage);

      bool head = false, body = false, hands = false, legs = false;
      if (poses.isNotEmpty) {
        final lm = poses.first.landmarks;
        bool ok(PoseLandmarkType t) =>
            lm[t] != null && (lm[t]!.likelihood >= 0.45);

        head = ok(PoseLandmarkType.nose) ||
            ok(PoseLandmarkType.leftEye) ||
            ok(PoseLandmarkType.rightEye);
        body = (ok(PoseLandmarkType.leftShoulder) ||
                ok(PoseLandmarkType.rightShoulder)) &&
            (ok(PoseLandmarkType.leftHip) || ok(PoseLandmarkType.rightHip));
        hands = _capturingSide
            ? (ok(PoseLandmarkType.leftWrist) ||
                ok(PoseLandmarkType.rightWrist))
            : (ok(PoseLandmarkType.leftWrist) &&
                ok(PoseLandmarkType.rightWrist));
        legs = _capturingSide
            ? (ok(PoseLandmarkType.leftAnkle) ||
                ok(PoseLandmarkType.rightAnkle))
            : (ok(PoseLandmarkType.leftAnkle) &&
                ok(PoseLandmarkType.rightAnkle));
      }

      if (mounted) {
        setState(() {
          _hasHead = head;
          _hasBody = body;
          _hasHands = hands;
          _hasLegs = legs;
        });
      }
    } catch (_) {
      // Ignore transient frame conversion issues
    } finally {
      _processingFrame = false;
    }
  }

  InputImage? _toInputImage(CameraImage image, CameraDescription camera) {
    final rotation =
        InputImageRotationValue.fromRawValue(camera.sensorOrientation);
    if (rotation == null) return null;
    final format = InputImageFormatValue.fromRawValue(image.format.raw);
    if (format == null) return null;

    final allBytes = WriteBuffer();
    for (final plane in image.planes) {
      allBytes.putUint8List(plane.bytes);
    }
    final bytes = allBytes.done().buffer.asUint8List();

    return InputImage.fromBytes(
      bytes: bytes,
      metadata: InputImageMetadata(
        size: Size(image.width.toDouble(), image.height.toDouble()),
        rotation: rotation,
        format: format,
        bytesPerRow: image.planes.first.bytesPerRow,
      ),
    );
  }

  @override
  void dispose() {
    _controller?.stopImageStream().catchError((_) {});
    _controller?.dispose();
    _streamPoseDetector?.close();
    super.dispose();
  }

  Future<void> _capturePhoto() async {
    final ctrl = _controller;
    if (ctrl == null || !ctrl.value.isInitialized || _takingPhoto) return;
    setState(() => _takingPhoto = true);
    try {
      await ctrl.stopImageStream().catchError((_) {});
      SystemSound.play(SystemSoundType.alert);
      HapticFeedback.mediumImpact();

      final xfile = await ctrl.takePicture();
      final tmpDir = await getTemporaryDirectory();
      final prefix = _capturingSide ? 'whtr_side_' : 'whtr_front_';
      final dest = p.join(tmpDir.path, '$prefix${const Uuid().v4()}.jpg');
      await File(xfile.path).copy(dest);
      final orig = File(xfile.path);
      if (await orig.exists()) await orig.delete();

      if (!_capturingSide) {
        widget.draft.frontPhotoPath = dest;
        setState(() {
          _capturingSide = true;
          _hasHead = false;
          _hasBody = false;
          _hasHands = false;
          _hasLegs = false;
        });
        await ctrl.startImageStream(
            (img) => _onCameraFrame(img, ctrl.description));
      } else {
        widget.draft.sidePhotoPath = dest;
        await _controller?.dispose();
        _controller = null;
        await _streamPoseDetector?.close();
        _streamPoseDetector = null;
        if (!mounted) return;
        Navigator.pushReplacement(
          context,
          MaterialPageRoute(
            builder: (_) => WaistAdjustScreen(
              draft: widget.draft,
              userRole: widget.userRole,
            ),
          ),
        );
      }
    } catch (e) {
      setState(() => _error = 'Capture failed: $e');
    } finally {
      if (mounted) setState(() => _takingPhoto = false);
    }
  }

  String _missingText() {
    final missing = <String>[];
    if (!_hasHead) missing.add('Head');
    if (!_hasBody) missing.add('Body');
    if (!_hasHands) missing.add('Hands');
    if (!_hasLegs) missing.add('Legs');
    return missing.isEmpty
        ? 'All visible — ready!'
        : 'Missing: ${missing.join(', ')}';
  }

  @override
  Widget build(BuildContext context) {
    if (_initializing) {
      return const Scaffold(
        backgroundColor: ClinicColors.text,
        body: Center(child: CircularProgressIndicator(color: Colors.white)),
      );
    }

    if (_error != null) {
      return Scaffold(
        appBar: AppBar(title: const Text('Camera')),
        body: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Text(_error!, textAlign: TextAlign.center),
              const SizedBox(height: 20),
              ElevatedButton(
                onPressed: () => Navigator.pushReplacement(
                  context,
                  MaterialPageRoute(
                    builder: (_) => TapeModeScreen(
                      draft: widget.draft,
                      userRole: widget.userRole,
                    ),
                  ),
                ),
                child: const Text('Switch to Manual Tape Mode'),
              ),
            ],
          ),
        ),
      );
    }

    return Scaffold(
      backgroundColor: Colors.black,
      body: Stack(
        fit: StackFit.expand,
        children: [
          CameraPreview(_controller!),
          CustomPaint(
            painter: _HumanOutlinePainter(
              isSide: _capturingSide,
              hasHead: _hasHead,
              hasBody: _hasBody,
              hasHands: _hasHands,
              hasLegs: _hasLegs,
            ),
          ),
          SafeArea(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Column(
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          IconButton(
                            onPressed: () => Navigator.pop(context),
                            icon: const Icon(Icons.close, color: Colors.white),
                          ),
                          Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 14, vertical: 8),
                            decoration: BoxDecoration(
                              color: Colors.black.withValues(alpha: 0.65),
                              borderRadius: BorderRadius.circular(20),
                            ),
                            child: Text(
                              _capturingSide
                                  ? 'SIDE PHOTO (2/2)'
                                  : 'FRONT PHOTO (1/2)',
                              style: const TextStyle(
                                  color: Colors.white,
                                  fontWeight: FontWeight.w700),
                            ),
                          ),
                          const SizedBox(width: 48),
                        ],
                      ),
                      const SizedBox(height: 10),
                      Wrap(
                        spacing: 6,
                        runSpacing: 6,
                        alignment: WrapAlignment.center,
                        children: [
                          _PartChip(label: 'Head', ok: _hasHead),
                          _PartChip(label: 'Body', ok: _hasBody),
                          _PartChip(label: 'Hands', ok: _hasHands),
                          _PartChip(label: 'Legs', ok: _hasLegs),
                        ],
                      ),
                    ],
                  ),
                  ElevatedButton.icon(
                    onPressed: _takingPhoto ? null : _capturePhoto,
                    icon: const Icon(Icons.camera_alt),
                    label: Text(
                      _takingPhoto
                          ? 'Capturing...'
                          : (_capturingSide
                              ? 'Take Side Photo'
                              : 'Take Front Photo'),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _PartChip extends StatelessWidget {
  final String label;
  final bool ok;
  const _PartChip({required this.label, required this.ok});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: (ok ? ClinicColors.healthy : ClinicColors.highRisk)
            .withValues(alpha: 0.88),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.white.withValues(alpha: 0.7)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(ok ? Icons.check_circle : Icons.error,
              size: 14, color: Colors.white),
          const SizedBox(width: 4),
          Text(
            label,
            style: const TextStyle(
                color: Colors.white, fontSize: 12, fontWeight: FontWeight.w700),
          ),
        ],
      ),
    );
  }
}

class _HumanOutlinePainter extends CustomPainter {
  final bool isSide;
  final bool hasHead;
  final bool hasBody;
  final bool hasHands;
  final bool hasLegs;

  _HumanOutlinePainter({
    required this.isSide,
    required this.hasHead,
    required this.hasBody,
    required this.hasHands,
    required this.hasLegs,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final allOk = hasHead && hasBody && hasHands && hasLegs;
    final framePaint = Paint()
      ..color = (allOk ? Colors.greenAccent : Colors.redAccent)
          .withValues(alpha: 0.9)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 4.0
      ..strokeCap = StrokeCap.round;

    final left = size.width * 0.14;
    final right = size.width * 0.86;
    final top = size.height * 0.17;
    final bottom = size.height * 0.83;
    const corner = 28.0;

    // Top-left bracket
    canvas.drawPath(
      Path()
        ..moveTo(left, top + corner)
        ..lineTo(left, top)
        ..lineTo(left + corner, top),
      framePaint,
    );
    // Top-right bracket
    canvas.drawPath(
      Path()
        ..moveTo(right - corner, top)
        ..lineTo(right, top)
        ..lineTo(right, top + corner),
      framePaint,
    );
    // Bottom-left bracket
    canvas.drawPath(
      Path()
        ..moveTo(left, bottom - corner)
        ..lineTo(left, bottom)
        ..lineTo(left + corner, bottom),
      framePaint,
    );
    // Bottom-right bracket
    canvas.drawPath(
      Path()
        ..moveTo(right - corner, bottom)
        ..lineTo(right, bottom)
        ..lineTo(right, bottom - corner),
      framePaint,
    );
  }

  @override
  bool shouldRepaint(covariant _HumanOutlinePainter oldDelegate) =>
      oldDelegate.isSide != isSide ||
      oldDelegate.hasHead != hasHead ||
      oldDelegate.hasBody != hasBody ||
      oldDelegate.hasHands != hasHands ||
      oldDelegate.hasLegs != hasLegs;
}
