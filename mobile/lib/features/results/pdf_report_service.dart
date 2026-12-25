import 'dart:io';
import 'dart:typed_data';
import 'package:intl/intl.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:share_plus/share_plus.dart';
import '../../core/whtr_logic.dart';
import '../../data/screening_model.dart';

class PdfReportService {
  static const String requiredFooter =
      'Keep your waist less than half your height. This is a screening estimate, not a medical diagnosis.';

  static PdfColor _pdfBandColor(WhtrBand band) {
    switch (band) {
      case WhtrBand.belowRange:
        return PdfColor.fromHex('#64748B');
      case WhtrBand.healthy:
        return PdfColor.fromHex('#15803D');
      case WhtrBand.increasedRisk:
        return PdfColor.fromHex('#D97706');
      case WhtrBand.highRisk:
        return PdfColor.fromHex('#DC2626');
    }
  }

  static Future<Uint8List> buildReportBytes({
    required ScreeningRecord record,
    String? frontPhotoPath,
  }) async {
    final doc = pw.Document();
    final teal = PdfColor.fromHex('#0F6E6A');
    final bandColor = _pdfBandColor(record.band);
    final advice = WhtrCalculator.adviceFor(
      band: record.band,
      age: record.age,
      bmi: record.bmi,
    );

    pw.MemoryImage? photoImage;
    if (record.photoInReportConsent && frontPhotoPath != null) {
      final f = File(frontPhotoPath);
      if (await f.exists()) {
        final bytes = await f.readAsBytes();
        photoImage = pw.MemoryImage(bytes);
      }
    }

    final formattedDate =
        DateFormat('dd MMM yyyy, hh:mm a').format(record.createdAt.toLocal());

    doc.addPage(
      pw.Page(
        pageFormat: PdfPageFormat.a4,
        margin: const pw.EdgeInsets.all(28),
        build: (ctx) => pw.Column(
          crossAxisAlignment: pw.CrossAxisAlignment.stretch,
          children: [
            pw.Container(
              padding: const pw.EdgeInsets.all(14),
              decoration: pw.BoxDecoration(
                color: teal,
                borderRadius: pw.BorderRadius.circular(8),
              ),
              child: pw.Row(
                mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                children: [
                  pw.Text(
                    'Identify the Abdominal Fat',
                    style: pw.TextStyle(
                      color: PdfColors.white,
                      fontSize: 18,
                      fontWeight: pw.FontWeight.bold,
                    ),
                  ),
                  pw.Text(
                    'ANJAC · Try-It-Studio',
                    style: const pw.TextStyle(color: PdfColors.white, fontSize: 10),
                  ),
                ],
              ),
            ),
            pw.SizedBox(height: 16),
            pw.Row(
              crossAxisAlignment: pw.CrossAxisAlignment.start,
              children: [
                pw.Expanded(
                  child: pw.Column(
                    crossAxisAlignment: pw.CrossAxisAlignment.start,
                    children: [
                      _row('Name', record.subjectName),
                      _row('Age', '${record.age} years'),
                      _row('Gender', record.gender),
                      _row('Category', record.category),
                      _row('Date & Time', formattedDate),
                      if (record.waistCmEst != null)
                        _row('Estimated Waist', '${record.waistCmEst!.toStringAsFixed(1)} cm'),
                      if (record.bmi != null)
                        _row('BMI', record.bmi!.toStringAsFixed(1)),
                    ],
                  ),
                ),
                if (photoImage != null) ...[
                  pw.SizedBox(width: 16),
                  pw.Container(
                    width: 120,
                    height: 160,
                    decoration: pw.BoxDecoration(
                      border: pw.Border.all(color: teal, width: 1.5),
                      borderRadius: pw.BorderRadius.circular(6),
                    ),
                    child: pw.Image(photoImage, fit: pw.BoxFit.cover),
                  ),
                ],
              ],
            ),
            pw.SizedBox(height: 18),
            pw.Container(
              padding: const pw.EdgeInsets.all(16),
              decoration: pw.BoxDecoration(
                border: pw.Border.all(color: bandColor, width: 2),
                borderRadius: pw.BorderRadius.circular(8),
              ),
              child: pw.Column(
                crossAxisAlignment: pw.CrossAxisAlignment.start,
                children: [
                  pw.Row(
                    mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                    children: [
                      pw.Text(
                        'WHtR: ${record.whtr.toStringAsFixed(2)}',
                        style: pw.TextStyle(
                          fontSize: 24,
                          fontWeight: pw.FontWeight.bold,
                        ),
                      ),
                      pw.Container(
                        padding: const pw.EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                        decoration: pw.BoxDecoration(
                          color: bandColor,
                          borderRadius: pw.BorderRadius.circular(12),
                        ),
                        child: pw.Text(
                          record.band.label,
                          style: pw.TextStyle(
                            color: PdfColors.white,
                            fontWeight: pw.FontWeight.bold,
                          ),
                        ),
                      ),
                    ],
                  ),
                  pw.SizedBox(height: 10),
                  pw.Text(advice, style: const pw.TextStyle(fontSize: 12)),
                  if (record.measurementMode == 'camera_prototype') ...[
                    pw.SizedBox(height: 8),
                    pw.Text(
                      'Note: Photo estimation is an unvalidated prototype.',
                      style: pw.TextStyle(
                        fontSize: 10,
                        fontStyle: pw.FontStyle.italic,
                        color: PdfColors.grey700,
                      ),
                    ),
                  ],
                ],
              ),
            ),
            pw.Spacer(),
            pw.Divider(color: PdfColors.grey400),
            pw.Text(
              requiredFooter,
              textAlign: pw.TextAlign.center,
              style: pw.TextStyle(
                fontSize: 10,
                fontWeight: pw.FontWeight.bold,
                color: PdfColors.grey700,
              ),
            ),
          ],
        ),
      ),
    );

    return doc.save();
  }

  static pw.Widget _row(String label, String value) => pw.Padding(
        padding: const pw.EdgeInsets.only(bottom: 5),
        child: pw.Row(
          children: [
            pw.SizedBox(
              width: 110,
              child: pw.Text(
                '$label:',
                style: pw.TextStyle(fontWeight: pw.FontWeight.bold, fontSize: 12),
              ),
            ),
            pw.Expanded(child: pw.Text(value, style: const pw.TextStyle(fontSize: 12))),
          ],
        ),
      );

  /// Generates a temporary PDF, shares it, and deletes the local PDF copy afterwards.
  static Future<void> generateShareAndCleanup({
    required ScreeningRecord record,
    required ScreeningDraft draft,
  }) async {
    final tmpDir = await getTemporaryDirectory();
    final pdfFile = File(p.join(tmpDir.path, 'whtr_report_${record.clientUuid}.pdf'));
    try {
      final bytes = await buildReportBytes(
        record: record,
        frontPhotoPath: draft.frontPhotoPath,
      );
      await pdfFile.writeAsBytes(bytes, flush: true);
      await Share.shareXFiles(
        [XFile(pdfFile.path, mimeType: 'application/pdf')],
        subject: 'WHtR Screening Report - ${record.subjectName}',
      );
    } finally {
      if (await pdfFile.exists()) {
        await pdfFile.delete();
      }
    }
  }
}
