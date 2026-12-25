import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../core/clinic_bottom_nav.dart';
import '../../core/theme.dart';

class AboutScreen extends StatelessWidget {
  const AboutScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.transparent,
      appBar: const ClinicTopBar(title: 'About & Calculation'),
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
                    'Identify the Abdominal Fat',
                    textAlign: TextAlign.center,
                    style: GoogleFonts.poppins(
                      fontSize: 19,
                      fontWeight: FontWeight.w700,
                      color: ClinicColors.text,
                    ),
                  ),
                  const SizedBox(height: 6),
                  const Text(
                    'Ayya Nadar Janaki Ammal College\n'
                    'Department of Physical Education &\n'
                    'Department of Computer Applications (UG and PG)',
                    textAlign: TextAlign.center,
                    style: TextStyle(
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
                    child: const Text(
                      'Powered by Try-It-Studio',
                      style: TextStyle(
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
              title: '1. Why Two Photos (Front + Side)',
              body:
                  'The Front photo measures waist width (w_front) and full body height (h_body) in pixels. The Side photo measures waist depth (w_side). Because both waist and height are measured in pixels on the same photo, camera distance cancels out.',
            ),
            const SizedBox(height: 12),
            _SectionCard(
              title: '2. Oval (Ellipse) Waist Formula',
              body:
                  'A human waist is shaped like an oval:\n'
                  '• a = w_front / 2,  b = w_side / 2\n'
                  '• Waist (px) = pi × [3(a + b) − sqrt((3a + b)(a + 3b))]\n'
                  '• WHtR = Waist (px) ÷ Body Height (px)',
            ),
            const SizedBox(height: 12),
            _SectionCard(
              title: '3. NICE Guideline NG246 Bands',
              body:
                  '• < 0.40: Below range (Grey)\n'
                  '• 0.40 to < 0.50: Healthy (Green)\n'
                  '• 0.50 to < 0.60: Increased risk (Amber)\n'
                  '• >= 0.60: High risk (Red)\n'
                  '• BMI >= 35: Always advises consulting a doctor.',
            ),
            const SizedBox(height: 12),
            _SectionCard(
              title: '4. Optional Height & Weight',
              body:
                  '• Estimated Waist (cm) = WHtR × Height (cm)\n'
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
