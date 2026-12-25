import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../core/app_locale.dart';
import '../../core/theme.dart';
import '../../data/supabase_service.dart';

class FeedbackScreen extends StatefulWidget {
  const FeedbackScreen({super.key});

  @override
  State<FeedbackScreen> createState() => _FeedbackScreenState();
}

class _FeedbackScreenState extends State<FeedbackScreen> {
  int _rating = 5;
  String _category = 'feature';
  final _featureCtrl = TextEditingController();
  final _issueCtrl = TextEditingController();
  final _commentCtrl = TextEditingController();
  bool _submitting = false;
  String? _error;

  @override
  void dispose() {
    _featureCtrl.dispose();
    _issueCtrl.dispose();
    _commentCtrl.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    final ta = AppLocale.isTamil;
    final feature = _featureCtrl.text.trim();
    final issue = _issueCtrl.text.trim();
    final extra = _commentCtrl.text.trim();

    if (feature.isEmpty && issue.isEmpty && extra.isEmpty) {
      setState(() => _error = ta
          ? 'தயவுசெய்து குறைந்தது ஒரு கருத்தையாவது உள்ளிடவும்.'
          : 'Please enter at least one suggestion, issue, or comment.');
      return;
    }

    setState(() {
      _submitting = true;
      _error = null;
    });

    final parts = <String>['[Type: $_category]'];
    if (feature.isNotEmpty) parts.add('Future Update: $feature');
    if (issue.isNotEmpty) parts.add('Issue/Fault: $issue');
    if (extra.isNotEmpty) parts.add('Notes: $extra');

    try {
      await SupabaseService.submitFeedback(
        rating: _rating,
        comment: parts.join(' | '),
      );
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(ta
              ? 'உங்கள் கருத்துக்கு நன்றி!'
              : 'Thank you for your feedback!'),
        ),
      );
      Navigator.pop(context);
    } catch (e) {
      setState(() => _error = 'Could not send feedback: $e');
    } finally {
      if (mounted) setState(() => _submitting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final ta = AppLocale.isTamil;

    return Scaffold(
      backgroundColor: ClinicColors.background,
      appBar: AppBar(
        title: Text(ta ? 'கருத்து & மேம்பாடு' : 'Feedback & Suggestions'),
      ),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Expanded(
                child: ListView(
                  children: [
                    // 1. Experience Rating Card
                    Container(
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: ClinicColors.card,
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(color: ClinicColors.border),
                      ),
                      child: Column(
                        children: [
                          Text(
                            ta
                                ? 'உங்கள் பரிசோதனை அனுபவம் எப்படி இருந்தது?'
                                : 'How was your screening experience?',
                            textAlign: TextAlign.center,
                            style: GoogleFonts.poppins(
                              fontWeight: FontWeight.w700,
                              fontSize: 15,
                              color: ClinicColors.text,
                            ),
                          ),
                          const SizedBox(height: 8),
                          Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: List.generate(5, (i) {
                              final star = i + 1;
                              return IconButton(
                                iconSize: 34,
                                onPressed: () => setState(() => _rating = star),
                                icon: Icon(
                                  star <= _rating
                                      ? Icons.star_rounded
                                      : Icons.star_outline_rounded,
                                  color: ClinicColors.accent,
                                ),
                              );
                            }),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 14),

                    // 2. Feedback Type Selector
                    Text(
                      ta ? 'கருத்து வகை' : 'Feedback Type',
                      style: GoogleFonts.poppins(
                        fontWeight: FontWeight.w700,
                        fontSize: 14,
                        color: ClinicColors.text,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Row(
                      children: [
                        for (final item in [
                          ('feature', ta ? 'புதிய அம்சம்' : 'Future Update'),
                          ('issue', ta ? 'சிக்கல் / பிழை' : 'Issue / Fault'),
                          ('general', ta ? 'பொது' : 'General'),
                        ])
                          Expanded(
                            child: Padding(
                              padding:
                                  const EdgeInsets.symmetric(horizontal: 3),
                              child: ChoiceChip(
                                label: SizedBox(
                                  width: double.infinity,
                                  child: FittedBox(
                                    fit: BoxFit.scaleDown,
                                    child: Text(
                                      item.$2,
                                      maxLines: 1,
                                      textAlign: TextAlign.center,
                                      style: TextStyle(
                                        fontWeight: FontWeight.w600,
                                        color: _category == item.$1
                                            ? Colors.white
                                            : ClinicColors.text,
                                      ),
                                    ),
                                  ),
                                ),
                                selected: _category == item.$1,
                                selectedColor: ClinicColors.primary,
                                backgroundColor: ClinicColors.secondaryBg,
                                showCheckmark: false,
                                onSelected: (_) =>
                                    setState(() => _category = item.$1),
                              ),
                            ),
                          ),
                      ],
                    ),
                    const SizedBox(height: 14),

                    // 3. Future Updates / Features Question
                    TextField(
                      controller: _featureCtrl,
                      maxLines: 3,
                      decoration: InputDecoration(
                        labelText: ta
                            ? 'எதிர்கால மேம்பாடுகள் / புதிய அம்சங்கள்'
                            : 'Future Updates / Features Wanted',
                        hintText: ta
                            ? 'இந்த செயலியில் என்ன புதிய வசதி அல்லது மாற்றம் வேண்டும்?'
                            : 'What new feature or update would improve this app?',
                        prefixIcon: const Icon(Icons.auto_awesome_outlined),
                        alignLabelWithHint: true,
                      ),
                    ),
                    const SizedBox(height: 12),

                    // 4. Issues / Faults Question
                    TextField(
                      controller: _issueCtrl,
                      maxLines: 3,
                      decoration: InputDecoration(
                        labelText: ta
                            ? 'செயலியில் உள்ள சிக்கல் அல்லது பிழை'
                            : 'Any Issue or Fault in This App?',
                        hintText: ta
                            ? 'ஏதேனும் பிழை, மெதுவான இயக்கம் அல்லது வடிவமைப்புச் சிக்கல் உள்ளதா?'
                            : 'Describe any bug, crash, measurement fault, or UI issue...',
                        prefixIcon: const Icon(Icons.bug_report_outlined),
                        alignLabelWithHint: true,
                      ),
                    ),
                    const SizedBox(height: 12),

                    // 5. Additional Comments
                    TextField(
                      controller: _commentCtrl,
                      maxLines: 2,
                      decoration: InputDecoration(
                        labelText: ta
                            ? 'கூடுதல் கருத்துகள் (விருப்பம்)'
                            : 'Other Comments (Optional)',
                        prefixIcon: const Icon(Icons.chat_bubble_outline),
                        alignLabelWithHint: true,
                      ),
                    ),
                    if (_error != null) ...[
                      const SizedBox(height: 10),
                      Text(
                        _error!,
                        style: const TextStyle(
                          color: ClinicColors.highRisk,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              const SizedBox(height: 12),
              ElevatedButton(
                onPressed: _submitting ? null : _submit,
                child: _submitting
                    ? const SizedBox(
                        width: 22,
                        height: 22,
                        child: CircularProgressIndicator(
                          color: Colors.white,
                          strokeWidth: 2.5,
                        ),
                      )
                    : Text(ta ? 'கருத்தைச் சமர்ப்பிக்கவும்' : 'Submit Feedback'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
