import 'dart:io';
import '../core/whtr_logic.dart';

class ScreeningRecord {
  final String clientUuid;
  final String subjectName;
  final int age;
  final String gender; // male, female, other, prefer_not_to_say
  final String category; // student, staff, visitor
  final double? heightCm;
  final double? weightKg;
  final double? bmi;
  final double whtr;
  final double? waistCmEst;
  final WhtrBand band;
  final String measurementMode; // camera_prototype, manual_tape
  final bool parentConsent;
  final bool photoInReportConsent;
  final DateTime createdAt;
  final bool synced;

  const ScreeningRecord({
    required this.clientUuid,
    required this.subjectName,
    required this.age,
    required this.gender,
    required this.category,
    this.heightCm,
    this.weightKg,
    this.bmi,
    required this.whtr,
    this.waistCmEst,
    required this.band,
    required this.measurementMode,
    required this.parentConsent,
    required this.photoInReportConsent,
    required this.createdAt,
    this.synced = false,
  });

  Map<String, dynamic> toSupabaseJson() => {
        'client_uuid': clientUuid,
        'subject_name': subjectName,
        'age': age,
        'gender': gender,
        'category': category,
        'height_cm': heightCm,
        'weight_kg': weightKg,
        'whtr': whtr,
        'waist_cm_est': waistCmEst,
        'band': band.dbValue,
        'measurement_mode': measurementMode,
        'parent_consent': parentConsent,
        'photo_in_report_consent': photoInReportConsent,
      };

  Map<String, dynamic> toLocalMap() => {
        'client_uuid': clientUuid,
        'subject_name': subjectName,
        'age': age,
        'gender': gender,
        'category': category,
        'height_cm': heightCm,
        'weight_kg': weightKg,
        'bmi': bmi,
        'whtr': whtr,
        'waist_cm_est': waistCmEst,
        'band': band.dbValue,
        'measurement_mode': measurementMode,
        'parent_consent': parentConsent ? 1 : 0,
        'photo_in_report_consent': photoInReportConsent ? 1 : 0,
        'created_at': createdAt.toIso8601String(),
        'synced': synced ? 1 : 0,
      };

  factory ScreeningRecord.fromMap(Map<String, dynamic> map) => ScreeningRecord(
        clientUuid: map['client_uuid'] as String,
        subjectName: map['subject_name'] as String,
        age: (map['age'] as num).toInt(),
        gender: map['gender'] as String,
        category: map['category'] as String,
        heightCm: (map['height_cm'] as num?)?.toDouble(),
        weightKg: (map['weight_kg'] as num?)?.toDouble(),
        bmi: (map['bmi'] as num?)?.toDouble(),
        whtr: (map['whtr'] as num).toDouble(),
        waistCmEst: (map['waist_cm_est'] as num?)?.toDouble(),
        band: WhtrBandX.fromDb(map['band'] as String),
        measurementMode: map['measurement_mode'] as String,
        parentConsent: (map['parent_consent'] == true || map['parent_consent'] == 1),
        photoInReportConsent:
            (map['photo_in_report_consent'] == true || map['photo_in_report_consent'] == 1),
        createdAt: DateTime.parse(map['created_at'] as String),
        synced: (map['synced'] == null || map['synced'] == 1 || map['synced'] == true),
      );
}

/// Holds ephemeral in-memory session state, including temporary photo paths
/// that MUST be deleted as soon as the session ends.
class ScreeningDraft {
  bool consentAccepted = false;
  bool parentConsent = false;
  bool photoInReportConsent = true;
  String subjectName = '';
  int age = 20;
  String gender = 'male';
  String category = 'student';
  double? heightCm;
  double? weightKg;
  String? frontPhotoPath;
  String? sidePhotoPath;

  Future<void> deleteTempPhotos() async {
    for (final p in [frontPhotoPath, sidePhotoPath]) {
      if (p != null) {
        final f = File(p);
        if (await f.exists()) {
          await f.delete();
        }
      }
    }
    frontPhotoPath = null;
    sidePhotoPath = null;
  }

  Future<void> clearAll() async {
    await deleteTempPhotos();
    consentAccepted = false;
    parentConsent = false;
    photoInReportConsent = true;
    subjectName = '';
    age = 20;
    gender = 'male';
    category = 'student';
    heightCm = null;
    weightKg = null;
  }
}
