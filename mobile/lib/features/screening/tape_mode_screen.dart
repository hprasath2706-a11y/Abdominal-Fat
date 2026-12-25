import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:uuid/uuid.dart';
import '../../core/theme.dart';
import '../../core/whtr_logic.dart';
import '../../data/screening_model.dart';
import '../../data/supabase_service.dart';
import '../auth/auth_screen.dart';
import '../results/result_screen.dart';

class TapeModeScreen extends StatefulWidget {
  final ScreeningDraft draft;
  final String userRole;

  const TapeModeScreen({
    super.key,
    required this.draft,
    required this.userRole,
  });

  @override
  State<TapeModeScreen> createState() => _TapeModeScreenState();
}

class _TapeModeScreenState extends State<TapeModeScreen> {
  final _waistCtrl = TextEditingController();
  final _heightCtrl = TextEditingController();
  bool _saving = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    if (widget.draft.heightCm != null) {
      _heightCtrl.text = widget.draft.heightCm!.toStringAsFixed(1);
    }
  }

  @override
  void dispose() {
    _waistCtrl.dispose();
    _heightCtrl.dispose();
    super.dispose();
  }

  double? get _previewWhtr {
    final w = double.tryParse(_waistCtrl.text.trim());
    final h = double.tryParse(_heightCtrl.text.trim());
    if (w == null || h == null || w <= 20 || h <= 50) return null;
    return double.parse((w / h).toStringAsFixed(3));
  }

  Future<void> _save() async {
    final w = double.tryParse(_waistCtrl.text.trim());
    final h = double.tryParse(_heightCtrl.text.trim());
    if (w == null || h == null || w < 30 || w > 250 || h < 50 || h > 260) {
      setState(() =>
          _error = 'Enter valid waist (30–250 cm) and height (50–260 cm).');
      return;
    }

    setState(() {
      _saving = true;
      _error = null;
    });

    try {
      final whtr = double.parse((w / h).toStringAsFixed(3));
      final band = WhtrCalculator.classify(whtr);
      final bmi = WhtrCalculator.calculateBmi(h, widget.draft.weightKg);

      final record = ScreeningRecord(
        clientUuid: const Uuid().v4(),
        subjectName: widget.draft.subjectName,
        age: widget.draft.age,
        gender: widget.draft.gender,
        category: widget.draft.category,
        heightCm: h,
        weightKg: widget.draft.weightKg,
        bmi: bmi,
        whtr: whtr,
        waistCmEst: w,
        band: band,
        measurementMode: 'manual_tape',
        parentConsent: widget.draft.parentConsent,
        photoInReportConsent: false,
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
            record: ScreeningRecord(
              clientUuid: record.clientUuid,
              subjectName: record.subjectName,
              age: record.age,
              gender: record.gender,
              category: record.category,
              heightCm: record.heightCm,
              weightKg: record.weightKg,
              bmi: record.bmi,
              whtr: record.whtr,
              waistCmEst: record.waistCmEst,
              band: record.band,
              measurementMode: record.measurementMode,
              parentConsent: record.parentConsent,
              photoInReportConsent: record.photoInReportConsent,
              createdAt: record.createdAt,
              synced: synced,
            ),
            draft: widget.draft,
            userRole: widget.userRole,
          ),
        ),
      );
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final preview = _previewWhtr;
    final previewBand =
        preview != null ? WhtrCalculator.classify(preview) : null;

    return Scaffold(
      appBar: AppBar(title: const Text('Manual Tape Mode')),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Text(
                'Measure waist midway between the lowest rib and top of the hip bone.',
              ),
              const SizedBox(height: 16),
              TextField(
                controller: _waistCtrl,
                keyboardType:
                    const TextInputType.numberWithOptions(decimal: true),
                textInputAction: TextInputAction.next,
                inputFormatters: [
                  FilteringTextInputFormatter.allow(
                      RegExp(r'^\d{0,3}(\.\d{0,1})?')),
                ],
                decoration: const InputDecoration(
                  labelText: 'Waist Circumference',
                  suffixText: 'cm',
                  prefixIcon: Icon(Icons.straighten),
                ),
                onChanged: (_) => setState(() {}),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: _heightCtrl,
                keyboardType:
                    const TextInputType.numberWithOptions(decimal: true),
                textInputAction: TextInputAction.done,
                inputFormatters: [
                  FilteringTextInputFormatter.allow(
                      RegExp(r'^\d{0,3}(\.\d{0,1})?')),
                ],
                decoration: const InputDecoration(
                  labelText: 'Standing Height',
                  suffixText: 'cm',
                  prefixIcon: Icon(Icons.height),
                ),
                onChanged: (_) => setState(() {}),
              ),
              if (preview != null && previewBand != null) ...[
                const SizedBox(height: 16),
                Container(
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: ClinicColors.card,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: previewBand.color, width: 2),
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text('Preview: ${preview.toStringAsFixed(2)}',
                          style: const TextStyle(fontWeight: FontWeight.bold)),
                      Text(previewBand.label,
                          style: TextStyle(
                              color: previewBand.color,
                              fontWeight: FontWeight.bold)),
                    ],
                  ),
                ),
              ],
              if (_error != null) ...[
                const SizedBox(height: 12),
                Text(_error!,
                    style: const TextStyle(color: ClinicColors.highRisk)),
              ],
              const Spacer(),
              ElevatedButton(
                onPressed: _saving ? null : _save,
                child: _saving
                    ? const CircularProgressIndicator(color: Colors.white)
                    : const Text('Save & View Result'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
