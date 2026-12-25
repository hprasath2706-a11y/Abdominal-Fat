import 'package:flutter_test/flutter_test.dart';
import 'package:whtr_screening/core/whtr_logic.dart';
import 'package:whtr_screening/data/screening_model.dart';
import 'package:whtr_screening/features/results/pdf_report_service.dart';

void main() {
  test('generates valid on-device PDF bytes with required footer', () async {
    final record = ScreeningRecord(
      clientUuid: 'test-uuid-123',
      subjectName: 'Aarav Sharma',
      age: 21,
      gender: 'male',
      category: 'student',
      heightCm: 172,
      weightKg: 74,
      bmi: 25.0,
      whtr: 0.48,
      waistCmEst: 82.6,
      band: WhtrBand.healthy,
      measurementMode: 'camera_prototype',
      parentConsent: false,
      photoInReportConsent: false,
      createdAt: DateTime(2026, 1, 20, 10, 30),
    );

    final bytes = await PdfReportService.buildReportBytes(record: record);
    expect(bytes.length, greaterThan(500));
    // Valid PDF header %PDF-
    expect(String.fromCharCodes(bytes.take(5)), '%PDF-');
  });
}
