import 'package:flutter/material.dart';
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
    return Scaffold(
      appBar: AppBar(title: const Text('Consent & Privacy')),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Text('STEP 1 OF 5',
                  style: TextStyle(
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
                      'Before We Begin',
                      style: Theme.of(context).textTheme.titleLarge,
                    ),
                    const SizedBox(height: 8),
                    const Text(
                      'This is a screening estimate, not a medical diagnosis. Photos are processed on-device only and deleted after your session.',
                    ),
                    const SizedBox(height: 16),
                    CheckboxListTile(
                      value: _screeningConsent,
                      onChanged: (v) =>
                          setState(() => _screeningConsent = v ?? false),
                      activeColor: ClinicColors.primary,
                      tileColor: ClinicColors.card,
                      shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12)),
                      title: const Text(
                          'I consent to participate in this WHtR screening.'),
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
                      title: const Text('Participant is under 18 years old'),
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
                        title: const Text(
                          'Parent or guardian consent is confirmed for this minor (age 5–17).',
                        ),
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
                      title: const Text(
                          'Include live front photo in my local PDF report'),
                      subtitle:
                          const Text('Photo is never uploaded to the cloud.'),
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
                            ? 'Please confirm both screening and parent/guardian consent.'
                            : 'Please tick the screening consent box to continue.'),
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
                child: const Text('I Agree & Continue'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
