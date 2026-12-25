import 'package:flutter/material.dart';
import '../../core/app_locale.dart';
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
    final s = AppStrings.current();
    final band = record.band;
    final outOfRange = WhtrCalculator.isOutOfRange(record.whtr);
    final advice = outOfRange
        ? (s.ta
            ? 'இந்த விகிதம் (${record.whtr.toStringAsFixed(2)}) சரியான 0.30–0.80 பரிசோதனை வரம்பிற்கு வெளியே உள்ளது. நல்ல வெளிச்சத்தில் மீண்டும் ஸ்கேன் செய்யவும் அல்லது டேப் அளவீட்டைப் பயன்படுத்தவும்.'
            : 'This ratio (${record.whtr.toStringAsFixed(2)}) is outside the valid 0.30–0.80 screening range. Please rescan in good lighting or verify with Manual Tape Mode.')
        : WhtrCalculator.adviceFor(
            band: band,
            age: record.age,
            bmi: record.bmi,
            tamil: s.ta,
          );
    final isPrototype = record.measurementMode == 'camera_prototype';
    final isMinor = record.age < 18;

    return PopScope(
      onPopInvokedWithResult: (didPop, _) async {
        if (didPop) await draft.clearAll();
      },
      child: Scaffold(
        appBar: AppBar(title: Text(s.screeningResult)),
        body: SafeArea(
          child: Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Expanded(
                  child: SingleChildScrollView(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            if (isPrototype)
                              Flexible(
                                child: Container(
                                  padding: const EdgeInsets.symmetric(
                                      horizontal: 10, vertical: 4),
                                  decoration: BoxDecoration(
                                    color: Colors.amber.shade100,
                                    borderRadius: BorderRadius.circular(10),
                                  ),
                                  child: Text(
                                    s.ta
                                        ? 'சரிபார்க்கப்படாத முன்மாதிரி'
                                        : 'Unvalidated Prototype',
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(
                                        fontSize: 12,
                                        fontWeight: FontWeight.w700,
                                        color: Colors.brown),
                                  ),
                                ),
                              )
                            else
                              const SizedBox(),
                            const SizedBox(width: 8),
                            Text(
                              record.synced ? '${s.synced} ✓' : s.pendingSync,
                              style: TextStyle(
                                fontWeight: FontWeight.w700,
                                color: record.synced
                                    ? ClinicColors.healthy
                                    : ClinicColors.increasedRisk,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 14),
                        Container(
                          padding: const EdgeInsets.all(20),
                          decoration: BoxDecoration(
                            color: ClinicColors.card,
                            borderRadius: BorderRadius.circular(20),
                            border: Border.all(
                              color: outOfRange
                                  ? ClinicColors.belowRange
                                  : band.color,
                              width: 2,
                            ),
                          ),
                          child: Column(
                            children: [
                              Text(
                                s.ta
                                    ? 'இடுப்பு-உயர விகிதம் (WHtR)'
                                    : 'WAIST-TO-HEIGHT RATIO',
                                style: const TextStyle(
                                    fontSize: 13, fontWeight: FontWeight.w600),
                              ),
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
                                  color: (outOfRange
                                          ? ClinicColors.belowRange
                                          : band.color)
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
                                    Flexible(
                                      child: Text(
                                        outOfRange
                                            ? (s.ta
                                                ? 'வரம்பிற்கு வெளியே — மீண்டும் ஸ்கேன் செய்க'
                                                : 'Out of range — Rescan or Tape')
                                            : _bandLabel(band, s),
                                        style: TextStyle(
                                            color: outOfRange
                                                ? ClinicColors.belowRange
                                                : band.color,
                                            fontWeight: FontWeight.w800),
                                      ),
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
                                        margin: const EdgeInsets.symmetric(
                                            horizontal: 2),
                                        decoration: BoxDecoration(
                                          color: b.color.withValues(
                                              alpha: active ? 1 : 0.35),
                                          borderRadius:
                                              BorderRadius.circular(4),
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
                            border: Border.all(
                                color: band.color.withValues(alpha: 0.25)),
                          ),
                          child: Text(advice, style: const TextStyle(height: 1.4)),
                        ),
                        if (record.waistCmEst != null || record.bmi != null) ...[
                          const SizedBox(height: 12),
                          Row(
                            children: [
                              if (record.waistCmEst != null)
                                Expanded(
                                  child: _StatBox(
                                      label: s.estimatedWaist,
                                      value:
                                          '${record.waistCmEst!.toStringAsFixed(1)} cm'),
                                ),
                              if (record.waistCmEst != null &&
                                  record.bmi != null)
                                const SizedBox(width: 10),
                              if (record.bmi != null)
                                Expanded(
                                  child: _StatBox(
                                    label: isMinor
                                        ? (s.ta ? 'BMI (வயது < 18)' : 'BMI (Under 18)')
                                        : s.bmiLabel,
                                    value: record.bmi!.toStringAsFixed(1),
                                    note: isMinor
                                        ? (s.ta
                                            ? 'பெரியவர் BMI பிரிவுகள் பொருந்தாது'
                                            : 'Adult BMI categories not applied')
                                        : null,
                                  ),
                                ),
                            ],
                          ),
                        ],
                        const SizedBox(height: 12),
                        Container(
                          padding: const EdgeInsets.all(10),
                          decoration: BoxDecoration(
                            color: ClinicColors.secondaryBg,
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(color: ClinicColors.border),
                          ),
                          child: Text(
                            s.disclaimer,
                            textAlign: TextAlign.center,
                            style: const TextStyle(
                              fontSize: 12,
                              color: ClinicColors.textMuted,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 12),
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
                    label: Text(s.verifyWithTape),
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
                    label: Text(s.sharePdf),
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
                      child: Text(s.sendFeedback),
                    ),
                    TextButton(
                      onPressed: () => _finishSession(context),
                      child: Text(userRole == 'team'
                          ? (s.ta ? 'அடுத்த நபர்' : 'Next Person')
                          : s.doneHome),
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

  String _bandLabel(WhtrBand band, AppStrings s) {
    switch (band) {
      case WhtrBand.belowRange:
        return s.bandBelowRange;
      case WhtrBand.healthy:
        return s.bandHealthy;
      case WhtrBand.increasedRisk:
        return s.bandIncreased;
      case WhtrBand.highRisk:
        return s.bandHigh;
    }
  }
}

class _StatBox extends StatelessWidget {
  final String label;
  final String value;
  final String? note;
  const _StatBox({required this.label, required this.value, this.note});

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
          if (note != null) ...[
            const SizedBox(height: 2),
            Text(
              note!,
              style: const TextStyle(
                fontSize: 11,
                color: ClinicColors.textMuted,
              ),
            ),
          ],
        ],
      ),
    );
  }
}
