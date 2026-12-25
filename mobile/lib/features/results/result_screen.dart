import 'package:flutter/material.dart';
import '../../core/theme.dart';
import '../../core/whtr_logic.dart';
import '../../data/screening_model.dart';
import '../feedback/feedback_screen.dart';
import '../screening/tape_mode_screen.dart';
import 'pdf_report_service.dart';

class ResultScreen extends StatelessWidget {
  final ScreeningRecord record;
  final ScreeningDraft draft;
  final String userRole;

  const ResultScreen({
    super.key,
    required this.record,
    required this.draft,
    required this.userRole,
  });

  Future<void> _finishSession(BuildContext context) async {
    await draft.clearAll();
    if (context.mounted) {
      Navigator.popUntil(context, (route) => route.isFirst);
    }
  }

  @override
  Widget build(BuildContext context) {
    final band = record.band;
    final outOfRange = WhtrCalculator.isOutOfRange(record.whtr);
    final advice = outOfRange
        ? 'This ratio (${record.whtr.toStringAsFixed(2)}) is outside the valid 0.30–0.80 screening range. Please rescan in good lighting or verify with Manual Tape Mode.'
        : WhtrCalculator.adviceFor(
            band: band,
            age: record.age,
            bmi: record.bmi,
          );
    final isPrototype = record.measurementMode == 'camera_prototype';

    return PopScope(
      onPopInvokedWithResult: (didPop, _) async {
        if (didPop) await draft.clearAll();
      },
      child: Scaffold(
        appBar: AppBar(title: const Text('Your Result')),
        body: SafeArea(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    if (isPrototype)
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 10, vertical: 4),
                        decoration: BoxDecoration(
                          color: Colors.amber.shade100,
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: const Text(
                          'Unvalidated Prototype',
                          style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w700,
                              color: Colors.brown),
                        ),
                      )
                    else
                      const SizedBox(),
                    Text(
                      record.synced ? 'Synced ✓' : 'Saved Offline',
                      style: TextStyle(
                        fontWeight: FontWeight.w700,
                        color: record.synced
                            ? ClinicColors.healthy
                            : ClinicColors.increasedRisk,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                Container(
                  padding: const EdgeInsets.all(20),
                  decoration: BoxDecoration(
                    color: ClinicColors.card,
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(
                      color: outOfRange ? ClinicColors.belowRange : band.color,
                      width: 2,
                    ),
                  ),
                  child: Column(
                    children: [
                      const Text('WAIST-TO-HEIGHT RATIO',
                          style: TextStyle(
                              fontSize: 13, fontWeight: FontWeight.w600)),
                      const SizedBox(height: 6),
                      Text(
                        record.whtr.toStringAsFixed(2),
                        style: const TextStyle(
                            fontSize: 48, fontWeight: FontWeight.w800),
                      ),
                      const SizedBox(height: 6),
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 14, vertical: 6),
                        decoration: BoxDecoration(
                          color: (outOfRange ? ClinicColors.belowRange : band.color)
                              .withValues(alpha: 0.14),
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Container(
                              width: 10,
                              height: 10,
                              decoration: BoxDecoration(
                                  color: outOfRange
                                      ? ClinicColors.belowRange
                                      : band.color,
                                  shape: BoxShape.circle),
                            ),
                            const SizedBox(width: 8),
                            Text(
                              outOfRange
                                  ? 'Out of range — Rescan or Tape'
                                  : band.label,
                              style: TextStyle(
                                  color: outOfRange
                                      ? ClinicColors.belowRange
                                      : band.color,
                                  fontWeight: FontWeight.w800),
                            ),
                          ],
                        ),
                      ),
                      if (!outOfRange) ...[
                        const SizedBox(height: 14),
                        Row(
                          children: WhtrBand.values.map((b) {
                            final active = b == band;
                            return Expanded(
                              child: Container(
                                height: active ? 10 : 6,
                                margin:
                                    const EdgeInsets.symmetric(horizontal: 2),
                                decoration: BoxDecoration(
                                  color: b.color
                                      .withValues(alpha: active ? 1 : 0.35),
                                  borderRadius: BorderRadius.circular(4),
                                ),
                              ),
                            );
                          }).toList(),
                        ),
                      ],
                    ],
                  ),
                ),
                const SizedBox(height: 14),
                Container(
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: band.color.withValues(alpha: 0.08),
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: Text(advice),
                ),
                if (record.waistCmEst != null || record.bmi != null) ...[
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      if (record.waistCmEst != null)
                        Expanded(
                          child: _StatBox(
                              label: 'Est. Waist',
                              value:
                                  '${record.waistCmEst!.toStringAsFixed(1)} cm'),
                        ),
                      if (record.waistCmEst != null && record.bmi != null)
                        const SizedBox(width: 10),
                      if (record.bmi != null)
                        Expanded(
                          child: _StatBox(
                              label: 'BMI',
                              value: record.bmi!.toStringAsFixed(1)),
                        ),
                    ],
                  ),
                ],
                const Spacer(),
                if (outOfRange)
                  ElevatedButton.icon(
                    onPressed: () => Navigator.pushReplacement(
                      context,
                      MaterialPageRoute(
                        builder: (_) =>
                            TapeModeScreen(draft: draft, userRole: userRole),
                      ),
                    ),
                    icon: const Icon(Icons.straighten),
                    label: const Text('Verify with Manual Tape'),
                  )
                else
                  ElevatedButton.icon(
                    onPressed: () async {
                      await PdfReportService.generateShareAndCleanup(
                        record: record,
                        draft: draft,
                      );
                      await draft.deleteTempPhotos();
                    },
                    icon: const Icon(Icons.picture_as_pdf),
                    label: const Text('Share PDF Report'),
                  ),
                const SizedBox(height: 8),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    TextButton(
                      onPressed: () => Navigator.push(
                        context,
                        MaterialPageRoute(builder: (_) => const FeedbackScreen()),
                      ),
                      child: const Text('Give Feedback'),
                    ),
                    TextButton(
                      onPressed: () => _finishSession(context),
                      child: Text(userRole == 'team' ? 'Next Person' : 'Done & Clear'),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _StatBox extends StatelessWidget {
  final String label;
  final String value;
  const _StatBox({required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, style: const TextStyle(fontSize: 13)),
          Text(value,
              style:
                  const TextStyle(fontWeight: FontWeight.w700, fontSize: 18)),
        ],
      ),
    );
  }
}
