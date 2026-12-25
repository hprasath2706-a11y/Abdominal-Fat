import 'dart:io';
import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:uuid/uuid.dart';
import '../../core/theme.dart';
import '../../core/whtr_logic.dart';
import '../../data/screening_model.dart';
import '../../data/supabase_service.dart';
import '../auth/auth_screen.dart';
import '../results/result_screen.dart';
import '../../ml/waist_pose_detector.dart';

class WaistAdjustScreen extends StatefulWidget {
  final ScreeningDraft draft;
  final String userRole;

  const WaistAdjustScreen({
    super.key,
    required this.draft,
    required this.userRole,
  });

  @override
  State<WaistAdjustScreen> createState() => _WaistAdjustScreenState();
}

class _WaistAdjustScreenState extends State<WaistAdjustScreen> {
  bool _showSide = false;
  bool _saving = false;
  bool _detecting = true;
  bool _autoDetected = false;
  bool _showDebug = true;
  String? _rejectWarning;
  DetectedBodyLines? _frontLines;
  DetectedBodyLines? _sideLines;

  // Normalized 0..1 coordinates for Front & Side
  double _headY = 0.12;
  double _feetY = 0.88;
  double _waistY = 0.46;
  double _frontLeftX = 0.36;
  double _frontRightX = 0.64;
  double _sideHeadY = 0.12;
  double _sideFeetY = 0.88;
  double _sideLeftX = 0.41;
  double _sideRightX = 0.59;
  double _frontAspect = 0.75;
  double _sideAspect = 0.75;

  Offset? _dragPos;

  @override
  void initState() {
    super.initState();
    _runAutoDetection();
  }

  Future<void> _runAutoDetection() async {
    try {
      final frontPath = widget.draft.frontPhotoPath;
      final sidePath = widget.draft.sidePhotoPath;
      DetectedBodyLines? frontLines;
      DetectedBodyLines? sideLines;

      if (frontPath != null) {
        _frontAspect = await _readAspect(frontPath);
        frontLines = await WaistPoseDetector.detectFromFile(frontPath, isSide: false);
      }
      if (sidePath != null) {
        _sideAspect = await _readAspect(sidePath);
        sideLines = await WaistPoseDetector.detectFromFile(sidePath, isSide: true);
      }
      if (!mounted) return;
      setState(() {
        _frontLines = frontLines;
        _sideLines = sideLines;
        if (frontLines != null && frontLines.rejected) {
          _rejectWarning = frontLines.rejectReason;
        } else if (sideLines != null && sideLines.rejected) {
          _rejectWarning = sideLines.rejectReason;
        }
        if (frontLines != null && frontLines.autoDetected) {
          _headY = frontLines.headY;
          _feetY = frontLines.feetY;
          _waistY = frontLines.waistY;
          _frontLeftX = frontLines.waistLeftX;
          _frontRightX = frontLines.waistRightX;
          _autoDetected = true;
        }
        if (sideLines != null && sideLines.autoDetected) {
          _sideHeadY = sideLines.headY;
          _sideFeetY = sideLines.feetY;
          _sideLeftX = sideLines.waistLeftX;
          _sideRightX = sideLines.waistRightX;
        }
      });
    } finally {
      if (mounted) setState(() => _detecting = false);
    }
  }

  Future<double> _readAspect(String path) async {
    try {
      final bytes = await File(path).readAsBytes();
      final codec = await ui.instantiateImageCodec(bytes);
      final frame = await codec.getNextFrame();
      final aspect = frame.image.width / frame.image.height;
      frame.image.dispose();
      codec.dispose();
      return aspect;
    } catch (_) {
      return 0.75;
    }
  }

  Future<void> _calculateAndSave() async {
    setState(() => _saving = true);
    try {
      final whtr = WhtrCalculator.estimateWhtrFromNormalized(
        frontWaistNormX: (_frontRightX - _frontLeftX).abs().clamp(0.02, 0.9),
        frontBodyHeightNormY: (_feetY - _headY).abs().clamp(0.1, 0.98),
        frontAspectRatio: _frontAspect,
        sideWaistNormX: (_sideRightX - _sideLeftX).abs().clamp(0.02, 0.9),
        sideBodyHeightNormY: (_sideFeetY - _sideHeadY).abs().clamp(0.1, 0.98),
        sideAspectRatio: _sideAspect,
      );
      final band = WhtrCalculator.classify(whtr);
      final bmi = WhtrCalculator.calculateBmi(
          widget.draft.heightCm, widget.draft.weightKg);
      final waistEst =
          WhtrCalculator.estimateWaistCm(whtr, widget.draft.heightCm);

      final record = ScreeningRecord(
        clientUuid: const Uuid().v4(),
        subjectName: widget.draft.subjectName,
        age: widget.draft.age,
        gender: widget.draft.gender,
        category: widget.draft.category,
        heightCm: widget.draft.heightCm,
        weightKg: widget.draft.weightKg,
        bmi: bmi,
        whtr: whtr,
        waistCmEst: waistEst,
        band: band,
        measurementMode: 'camera_prototype',
        parentConsent: widget.draft.parentConsent,
        photoInReportConsent: widget.draft.photoInReportConsent,
        createdAt: DateTime.now(),
      );

      bool synced = false;
      try {
        synced = await SupabaseService.saveScreening(record);
      } catch (e) {
        if (e.toString().contains('GUEST_LIMIT_REACHED') && mounted) {
          final loggedIn = await Navigator.push<bool>(
            context,
            MaterialPageRoute(
                builder: (_) => const AuthScreen(fromGuestLimit: true)),
          );
          if (loggedIn == true) {
            synced = await SupabaseService.saveScreening(record);
          } else {
            return;
          }
        }
      }

      if (!mounted) return;
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(
          builder: (_) => ResultScreen(
            record: record.copyWithSynced(synced),
            draft: widget.draft,
            userRole: widget.userRole,
          ),
        ),
      );
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  Widget _buildDebugMetrics() {
    final activeLines = _showSide ? _sideLines : _frontLines;
    final imgW = activeLines?.imageWidth ?? 0;
    final imgH = activeLines?.imageHeight ?? 0;
    final maskW = activeLines?.maskWidth ?? 0;
    final maskH = activeLines?.maskHeight ?? 0;
    final fH = ((_feetY - _headY).abs() * (_frontLines?.imageHeight ?? 1000)).round();
    final fW = ((_frontRightX - _frontLeftX).abs() * (_frontLines?.imageWidth ?? 750)).round();
    final sD = ((_sideRightX - _sideLeftX).abs() * (_sideLines?.imageWidth ?? 750)).round();

    return Container(
      margin: const EdgeInsets.only(top: 6),
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: ClinicColors.secondaryBg,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: ClinicColors.border),
      ),
      child: Text(
        'Img: ${imgW}x$imgH | Mask: ${maskW}x$maskH | BodyH: ${fH}px | FrontW: ${fW}px | SideD: ${sD}px',
        style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w600),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final path =
        _showSide ? widget.draft.sidePhotoPath : widget.draft.frontPhotoPath;
    final leftX = _showSide ? _sideLeftX : _frontLeftX;
    final rightX = _showSide ? _sideRightX : _frontRightX;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Adjust Lines'),
        actions: [
          Container(
            margin: const EdgeInsets.only(right: 12),
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
            decoration: BoxDecoration(
              color: Colors.amber.shade100,
              borderRadius: BorderRadius.circular(12),
            ),
            child: const Text(
              'Unvalidated Prototype',
              style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                  color: Colors.brown),
            ),
          ),
        ],
      ),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Expanded(
                    child: SegmentedButton<bool>(
                      segments: const [
                        ButtonSegment(value: false, label: Text('Front')),
                        ButtonSegment(value: true, label: Text('Side')),
                      ],
                      selected: {_showSide},
                      onSelectionChanged: (s) =>
                          setState(() => _showSide = s.first),
                    ),
                  ),
                  const SizedBox(width: 8),
                  FilterChip(
                    label: const Text('Debug'),
                    selected: _showDebug,
                    onSelected: (v) => setState(() => _showDebug = v),
                  ),
                ],
              ),
              if (_rejectWarning != null)
                Container(
                  margin: const EdgeInsets.only(top: 6),
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: ClinicColors.highRisk.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(color: ClinicColors.highRisk),
                  ),
                  child: Text(
                    _rejectWarning!,
                    style: const TextStyle(
                        fontSize: 12,
                        color: ClinicColors.highRisk,
                        fontWeight: FontWeight.w600),
                  ),
                ),
              if (_showDebug) _buildDebugMetrics(),
              const SizedBox(height: 4),
              Text(
                _detecting
                    ? 'Detecting body & waist lines...'
                    : (_autoDetected
                        ? 'Auto-detected — drag handles to refine'
                        : 'Drag handles to align Head, Waist, and Feet'),
                style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
              ),
              const SizedBox(height: 8),
              Expanded(
                child: LayoutBuilder(
                  builder: (context, constraints) {
                    final w = constraints.maxWidth;
                    final h = constraints.maxHeight;
                    return ClipRRect(
                      borderRadius: BorderRadius.circular(16),
                      child: Stack(
                        fit: StackFit.expand,
                        children: [
                          if (path != null && File(path).existsSync())
                            Image.file(File(path), fit: BoxFit.contain)
                          else
                            Container(color: Colors.black12),
                          if (_showDebug)
                            IgnorePointer(
                              child: CustomPaint(
                                painter: _DebugMaskPainter(
                                  lines: _showSide ? _sideLines : _frontLines,
                                  waistY: _waistY,
                                  leftX: leftX,
                                  rightX: rightX,
                                ),
                              ),
                            ),
                          // Head Line
                          _HorizontalLineHandle(
                            y: _headY * h,
                            width: w,
                            color: Colors.lightBlue,
                            label: 'Head',
                            onDrag: (dy) => setState(() {
                              _headY =
                                  (_headY + dy / h).clamp(0.03, _waistY - 0.1);
                              _dragPos = Offset(w * 0.5, _headY * h);
                            }),
                            onEnd: () => setState(() => _dragPos = null),
                          ),
                          // Feet Line
                          _HorizontalLineHandle(
                            y: _feetY * h,
                            width: w,
                            color: Colors.green,
                            label: 'Feet',
                            onDrag: (dy) => setState(() {
                              _feetY =
                                  (_feetY + dy / h).clamp(_waistY + 0.1, 0.97);
                              _dragPos = Offset(w * 0.5, _feetY * h);
                            }),
                            onEnd: () => setState(() => _dragPos = null),
                          ),
                          // Waist Horizontal + Width Handles
                          Positioned(
                            top: _waistY * h - 18,
                            left: leftX * w,
                            width: (rightX - leftX) * w,
                            child: Container(
                              height: 3,
                              margin: const EdgeInsets.only(top: 17),
                              color: Colors.amber,
                            ),
                          ),
                          _CircleHandle(
                            x: leftX * w,
                            y: _waistY * h,
                            color: Colors.amber,
                            onPan: (d) => setState(() {
                              _waistY = (_waistY + d.dy / h)
                                  .clamp(_headY + 0.1, _feetY - 0.1);
                              if (_showSide) {
                                _sideLeftX = (_sideLeftX + d.dx / w)
                                    .clamp(0.1, _sideRightX - 0.05);
                              } else {
                                _frontLeftX = (_frontLeftX + d.dx / w)
                                    .clamp(0.1, _frontRightX - 0.05);
                              }
                              _dragPos = Offset(leftX * w, _waistY * h);
                            }),
                            onEnd: () => setState(() => _dragPos = null),
                          ),
                          _CircleHandle(
                            x: rightX * w,
                            y: _waistY * h,
                            color: Colors.amber,
                            onPan: (d) => setState(() {
                              _waistY = (_waistY + d.dy / h)
                                  .clamp(_headY + 0.1, _feetY - 0.1);
                              if (_showSide) {
                                _sideRightX = (_sideRightX + d.dx / w)
                                    .clamp(_sideLeftX + 0.05, 0.9);
                              } else {
                                _frontRightX = (_frontRightX + d.dx / w)
                                    .clamp(_frontLeftX + 0.05, 0.9);
                              }
                              _dragPos = Offset(rightX * w, _waistY * h);
                            }),
                            onEnd: () => setState(() => _dragPos = null),
                          ),
                          if (_dragPos != null)
                            const Positioned(
                              right: 12,
                              top: 12,
                              child: RawMagnifier(
                                size: Size(84, 84),
                                magnificationScale: 2.2,
                                decoration: MagnifierDecoration(
                                  shape: CircleBorder(
                                    side: BorderSide(
                                        color: ClinicColors.primary, width: 3),
                                  ),
                                ),
                              ),
                            ),
                        ],
                      ),
                    );
                  },
                ),
              ),
              const SizedBox(height: 12),
              ElevatedButton(
                onPressed: _saving ? null : _calculateAndSave,
                child: _saving
                    ? const CircularProgressIndicator(color: Colors.white)
                    : const Text('Calculate WHtR'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _HorizontalLineHandle extends StatelessWidget {
  final double y;
  final double width;
  final Color color;
  final String label;
  final ValueChanged<double> onDrag;
  final VoidCallback onEnd;

  const _HorizontalLineHandle({
    required this.y,
    required this.width,
    required this.color,
    required this.label,
    required this.onDrag,
    required this.onEnd,
  });

  @override
  Widget build(BuildContext context) {
    return Positioned(
      top: y - 20,
      left: 0,
      width: width,
      height: 40,
      child: GestureDetector(
        onVerticalDragUpdate: (d) => onDrag(d.delta.dy),
        onVerticalDragEnd: (_) => onEnd(),
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
              decoration: BoxDecoration(
                  color: color, borderRadius: BorderRadius.circular(6)),
              child: Text(label,
                  style: const TextStyle(
                      color: Colors.white,
                      fontSize: 12,
                      fontWeight: FontWeight.bold)),
            ),
            Expanded(child: Container(height: 2.5, color: color)),
            Container(
              width: 32,
              height: 32,
              decoration: BoxDecoration(
                color: color,
                shape: BoxShape.circle,
                border: Border.all(color: Colors.white, width: 2.5),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _CircleHandle extends StatelessWidget {
  final double x;
  final double y;
  final Color color;
  final ValueChanged<Offset> onPan;
  final VoidCallback onEnd;

  const _CircleHandle({
    required this.x,
    required this.y,
    required this.color,
    required this.onPan,
    required this.onEnd,
  });

  @override
  Widget build(BuildContext context) {
    return Positioned(
      left: x - 20,
      top: y - 20,
      child: GestureDetector(
        onPanUpdate: (d) => onPan(d.delta),
        onPanEnd: (_) => onEnd(),
        child: Container(
          width: 40,
          height: 40,
          alignment: Alignment.center,
          child: Container(
            width: 30,
            height: 30,
            decoration: BoxDecoration(
              color: color,
              shape: BoxShape.circle,
              border: Border.all(color: Colors.white, width: 3),
            ),
          ),
        ),
      ),
    );
  }
}

extension on ScreeningRecord {
  ScreeningRecord copyWithSynced(bool s) => ScreeningRecord(
        clientUuid: clientUuid,
        subjectName: subjectName,
        age: age,
        gender: gender,
        category: category,
        heightCm: heightCm,
        weightKg: weightKg,
        bmi: bmi,
        whtr: whtr,
        waistCmEst: waistCmEst,
        band: band,
        measurementMode: measurementMode,
        parentConsent: parentConsent,
        photoInReportConsent: photoInReportConsent,
        createdAt: createdAt,
        synced: s,
      );
}

class _DebugMaskPainter extends CustomPainter {
  final DetectedBodyLines? lines;
  final double waistY;
  final double leftX;
  final double rightX;

  _DebugMaskPainter({
    required this.lines,
    required this.waistY,
    required this.leftX,
    required this.rightX,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final l = lines;
    if (l != null &&
        l.maskConfidences != null &&
        l.maskWidth > 0 &&
        l.maskHeight > 0) {
      final mw = l.maskWidth;
      final mh = l.maskHeight;
      final conf = l.maskConfidences!;
      final cellW = size.width / mw;
      final cellH = size.height / mh;
      final maskPaint = Paint()..color = Colors.cyanAccent.withValues(alpha: 0.25);

      // Draw every 2nd pixel for fast rendering on low-memory devices
      for (int y = 0; y < mh; y += 2) {
        for (int x = 0; x < mw; x += 2) {
          if (conf[y * mw + x] >= 0.5) {
            canvas.drawRect(
              Rect.fromLTWH(x * cellW, y * cellH, cellW * 2, cellH * 2),
              maskPaint,
            );
          }
        }
      }
    }

    // Waist row & detected left/right edges
    final rowY = waistY * size.height;
    canvas.drawLine(
      Offset(0, rowY),
      Offset(size.width, rowY),
      Paint()
        ..color = Colors.yellowAccent
        ..strokeWidth = 1.5,
    );
    final edgePaint = Paint()
      ..color = Colors.redAccent
      ..strokeWidth = 2.5;
    canvas.drawLine(Offset(leftX * size.width, rowY - 18),
        Offset(leftX * size.width, rowY + 18), edgePaint);
    canvas.drawLine(Offset(rightX * size.width, rowY - 18),
        Offset(rightX * size.width, rowY + 18), edgePaint);
  }

  @override
  bool shouldRepaint(covariant _DebugMaskPainter oldDelegate) =>
      oldDelegate.lines != lines ||
      oldDelegate.waistY != waistY ||
      oldDelegate.leftX != leftX ||
      oldDelegate.rightX != rightX;
}
