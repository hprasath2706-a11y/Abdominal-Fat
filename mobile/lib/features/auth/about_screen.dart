import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../core/app_locale.dart';
import '../../core/clinic_bottom_nav.dart';
import '../../core/theme.dart';

class AboutScreen extends StatelessWidget {
  const AboutScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final s = AppStrings.current();
    return Scaffold(
      backgroundColor: Colors.transparent,
      appBar: ClinicTopBar(title: s.aboutTitle),
      drawer: const ClinicDrawer(activeTab: ClinicTab.about),
      bottomNavigationBar: const ClinicBottomNav(activeTab: ClinicTab.about),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(20),
          children: [
            // Project & College Card
            Container(
              padding: const EdgeInsets.all(18),
              decoration: BoxDecoration(
                color: ClinicColors.card,
                borderRadius: BorderRadius.circular(18),
                border: Border.all(color: ClinicColors.border),
              ),
              child: Column(
                children: [
                  ClipRRect(
                    borderRadius: BorderRadius.circular(16),
                    child: Image.asset(
                      'assets/app_logo.png',
                      width: 72,
                      height: 72,
                      fit: BoxFit.cover,
                    ),
                  ),
                  const SizedBox(height: 12),
                  Text(
                    s.ta ? 'வயிற்றுக் கொழுப்புப் பரிசோதனை' : 'Identify the Abdominal Fat',
                    textAlign: TextAlign.center,
                    style: GoogleFonts.poppins(
                      fontSize: 19,
                      fontWeight: FontWeight.w700,
                      color: ClinicColors.text,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    '${s.collegeName}\n${s.deptLine}',
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      fontSize: 13.5,
                      color: ClinicColors.textMuted,
                      height: 1.4,
                    ),
                  ),
                  const SizedBox(height: 10),
                  Container(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 12, vertical: 5),
                    decoration: BoxDecoration(
                      color: ClinicColors.secondaryBg,
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Text(
                      s.poweredBy,
                      style: const TextStyle(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w700,
                        color: ClinicColors.primary,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),
            _SectionCard(
              title: s.ta
                  ? '1. ஏன் இரண்டு புகைப்படங்கள் (முன் + பக்கவாட்டு)'
                  : '1. Why Two Photos (Front + Side)',
              body: s.ta
                  ? 'முன் புகைப்படம் இடுப்பு அகலத்தையும் (w_front) முழு உடல் உயரத்தையும் (h_body) பிக்சல்களில் அளவிடும். பக்கவாட்டு புகைப்படம் இடுப்பு ஆழத்தை (w_side) அளவிடும். இரண்டும் ஒரே புகைப்படத்தில் பிக்சல்களில் அளவிடப்படுவதால் கேமரா தூரம் பாதிப்பை ஏற்படுத்தாது.'
                  : 'The Front photo measures waist width (w_front) and full body height (h_body) in pixels. The Side photo measures waist depth (w_side). Because both waist and height are measured in pixels on the same photo, camera distance cancels out.',
            ),
            const SizedBox(height: 12),
            _SectionCard(
              title: s.ta
                  ? '2. நீள்வட்ட (Ellipse) இடுப்பு சூத்திரம்'
                  : '2. Oval (Ellipse) Waist Formula',
              body: s.ta
                  ? 'மனித இடுப்பு நீள்வட்ட வடிவில் இருக்கும்:\n'
                      '• a = w_front / 2,  b = w_side / 2\n'
                      '• இடுப்பு (px) = pi × [3(a + b) − sqrt((3a + b)(a + 3b))]\n'
                      '• WHtR = இடுப்பு (px) ÷ உடல் உயரம் (px)'
                  : 'A human waist is shaped like an oval:\n'
                      '• a = w_front / 2,  b = w_side / 2\n'
                      '• Waist (px) = pi × [3(a + b) − sqrt((3a + b)(a + 3b))]\n'
                      '• WHtR = Waist (px) ÷ Body Height (px)',
            ),
            const SizedBox(height: 12),
            _SectionCard(
              title: s.ta
                  ? '3. NICE வழிகாட்டி NG246 பட்டைகள்'
                  : '3. NICE Guideline NG246 Bands',
              body: s.ta
                  ? '• < 0.40: வரம்பிற்குக் கீழ் (சாம்பல்)\n'
                      '• 0.40 முதல் < 0.50: ஆரோக்கியமானது (பச்சை)\n'
                      '• 0.50 முதல் < 0.60: அதிகரித்த அபாயம் (மஞ்சள்)\n'
                      '• ≥ 0.60: அதிக அபாயம் (சிவப்பு)\n'
                      '• பெரியவர்களில் BMI ≥ 35 இருந்தால் மருத்துவரை அணுக பரிந்துரைக்கப்படும்.'
                  : '• < 0.40: Below range (Grey)\n'
                      '• 0.40 to < 0.50: Healthy (Green)\n'
                      '• 0.50 to < 0.60: Increased risk (Amber)\n'
                      '• >= 0.60: High risk (Red)\n'
                      '• BMI >= 35 (adults): Always advises consulting a doctor.',
            ),
            const SizedBox(height: 12),
            _SectionCard(
              title: s.ta
                  ? '4. விருப்ப உயரம் & எடை'
                  : '4. Optional Height & Weight',
              body: s.ta
                  ? '• மதிப்பிடப்பட்ட இடுப்பு (செ.மீ) = WHtR × உயரம் (செ.மீ)\n'
                      '• BMI = எடை (கி.கி) ÷ உயரம் (மீ)²\n\n'
                      'குறிப்பு: புகைப்பட மதிப்பீடு சரிபார்க்கப்படாத முன்மாதிரி மட்டுமே, மருத்துவ நோயறிதல் அல்ல.'
                  : '• Estimated Waist (cm) = WHtR × Height (cm)\n'
                      '• BMI = Weight (kg) ÷ Height (m)²\n\n'
                      'Note: Photo estimation is an unvalidated prototype, not a medical diagnosis.',
            ),
          ],
        ),
      ),
    );
  }
}

class _SectionCard extends StatelessWidget {
  final String title;
  final String body;
  const _SectionCard({required this.title, required this.body});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: ClinicColors.card,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: ClinicColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: GoogleFonts.poppins(
              fontWeight: FontWeight.w700,
              fontSize: 15,
              color: ClinicColors.primary,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            body,
            style: const TextStyle(
              fontSize: 14,
              color: ClinicColors.textMuted,
              height: 1.45,
            ),
          ),
        ],
      ),
    );
  }
}
