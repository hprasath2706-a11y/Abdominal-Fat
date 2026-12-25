import 'package:flutter/material.dart';
import '../../core/app_locale.dart';
import '../../core/theme.dart';
import '../../data/screening_model.dart';
import 'details_screen.dart';

class ConsentScreen extends StatefulWidget {
  final ScreeningDraft draft;
  final String userRole;

  const ConsentScreen({
    super.key,
    required this.draft,
    required this.userRole,
  });

  @override
  State<ConsentScreen> createState() => _ConsentScreenState();
}

class _ConsentScreenState extends State<ConsentScreen> {
  bool _screeningConsent = false;
  bool _isUnder18 = false;
  bool _parentConsent = false;
  bool _photoInReport = true;

  bool get _canContinue => _screeningConsent && (!_isUnder18 || _parentConsent);

  @override
  Widget build(BuildContext context) {
    final s = AppStrings.current();
    return Scaffold(
      appBar: AppBar(title: Text(s.consentTitle)),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(s.step1Of5,
                  style: const TextStyle(
                      fontWeight: FontWeight.w700,
                      color: ClinicColors.primary)),
              const SizedBox(height: 6),
              LinearProgressIndicator(
                value: 0.2,
                backgroundColor: ClinicColors.primary.withValues(alpha: 0.15),
                color: ClinicColors.primary,
                minHeight: 8,
                borderRadius: BorderRadius.circular(8),
              ),
              const SizedBox(height: 20),
              Expanded(
                child: ListView(
                  children: [
                    Text(
                      s.beforeWeBegin,
                      style: Theme.of(context).textTheme.titleLarge,
                    ),
                    const SizedBox(height: 8),
                    Text(s.consentNotice),
                    const SizedBox(height: 16),
                    CheckboxListTile(
                      value: _screeningConsent,
                      onChanged: (v) =>
                          setState(() => _screeningConsent = v ?? false),
                      activeColor: ClinicColors.primary,
                      tileColor: ClinicColors.card,
                      shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12)),
                      title: Text(s.iConsent),
                    ),
                    const SizedBox(height: 10),
                    SwitchListTile(
                      value: _isUnder18,
                      onChanged: (v) => setState(() {
                        _isUnder18 = v;
                        if (!v) _parentConsent = false;
                      }),
                      activeThumbColor: ClinicColors.primary,
                      tileColor: ClinicColors.card,
                      shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12)),
                      title: Text(s.under18Label),
                    ),
                    if (_isUnder18) ...[
                      const SizedBox(height: 10),
                      CheckboxListTile(
                        value: _parentConsent,
                        onChanged: (v) =>
                            setState(() => _parentConsent = v ?? false),
                        activeColor: ClinicColors.primary,
                        tileColor: ClinicColors.card,
                        shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12)),
                        title: Text(s.parentConsentLabel),
                      ),
                    ],
                    const SizedBox(height: 10),
                    CheckboxListTile(
                      value: _photoInReport,
                      onChanged: (v) =>
                          setState(() => _photoInReport = v ?? true),
                      activeColor: ClinicColors.primary,
                      tileColor: ClinicColors.card,
                      shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12)),
                      title: Text(s.includePhotoPdf),
                    ),
                  ],
                ),
              ),
              ElevatedButton(
                onPressed: () {
                  if (!_canContinue) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                        content: Text(_isUnder18 && !_parentConsent
                            ? (s.ta
                                ? 'பரிசோதனை மற்றும் பெற்றோர் சம்மதத்தை உறுதிப்படுத்தவும்.'
                                : 'Please confirm both screening and parent/guardian consent.')
                            : (s.ta
                                ? 'தொடர பரிசோதனை சம்மதப் பெட்டியைத் தேர்ந்தெடுக்கவும்.'
                                : 'Please tick the screening consent box to continue.')),
                      ),
                    );
                    return;
                  }
                  widget.draft.consentAccepted = true;
                  widget.draft.parentConsent =
                      _isUnder18 ? _parentConsent : false;
                  widget.draft.photoInReportConsent = _photoInReport;
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => DetailsScreen(
                        draft: widget.draft,
                        userRole: widget.userRole,
                        forceMinor: _isUnder18,
                      ),
                    ),
                  );
                },
                child: Text(s.agreeAndContinue),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
