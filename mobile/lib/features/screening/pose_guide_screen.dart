import 'package:flutter/material.dart';
import '../../core/theme.dart';
import '../../data/screening_model.dart';
import 'camera_screen.dart';

class PoseGuideScreen extends StatelessWidget {
  final ScreeningDraft draft;
  final String userRole;

  const PoseGuideScreen({
    super.key,
    required this.draft,
    required this.userRole,
  });

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Photo Pose Guide')),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Text('STEP 3 OF 5',
                  style: TextStyle(
                      fontWeight: FontWeight.w700,
                      color: ClinicColors.primary)),
              const SizedBox(height: 6),
              LinearProgressIndicator(
                value: 0.6,
                backgroundColor: ClinicColors.primary.withValues(alpha: 0.15),
                color: ClinicColors.primary,
                minHeight: 8,
                borderRadius: BorderRadius.circular(8),
              ),
              const SizedBox(height: 16),
              const Text(
                'Stand ~2 metres away against a plain wall. Live camera only (no gallery uploads).',
              ),
              const SizedBox(height: 16),
              Expanded(
                child: Row(
                  children: [
                    Expanded(
                      child: _GuideCard(
                        title: 'CORRECT',
                        color: ClinicColors.healthy,
                        bgColor: ClinicColors.card,
                        icon: Icons.accessibility_new,
                        bullets: const [
                          'Full body head-to-toe',
                          'Arms slightly away from waist',
                          'Fitted clothing',
                        ],
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: _GuideCard(
                        title: 'WRONG',
                        color: ClinicColors.highRisk,
                        bgColor: ClinicColors.card,
                        icon: Icons.do_not_disturb_on,
                        bullets: const [
                          'Cut-off feet or head',
                          'Arms covering waist',
                          'Baggy coat or jacket',
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 12),
              Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: ClinicColors.card,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(
                      color: ClinicColors.primary.withValues(alpha: 0.25)),
                ),
                child: const Row(
                  children: [
                    Icon(Icons.volume_up, color: ClinicColors.primary),
                    SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        'Live camera checks Head, Body, Hands, and Legs (turns green when ready), then tap Take Photo.',
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),
              ElevatedButton(
                onPressed: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) =>
                          CameraCaptureScreen(draft: draft, userRole: userRole),
                    ),
                  );
                },
                child: const Text('Open Live Camera'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _GuideCard extends StatelessWidget {
  final String title;
  final Color color;
  final Color bgColor;
  final IconData icon;
  final List<String> bullets;

  const _GuideCard({
    required this.title,
    required this.color,
    required this.bgColor,
    required this.icon,
    required this.bullets,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: bgColor,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: color, width: 2),
      ),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Text(title,
              style: TextStyle(color: color, fontWeight: FontWeight.w800)),
          const SizedBox(height: 12),
          Icon(icon, size: 64, color: color),
          const SizedBox(height: 12),
          for (final b in bullets)
            Padding(
              padding: const EdgeInsets.only(bottom: 4),
              child: Text('• $b',
                  textAlign: TextAlign.center,
                  style: const TextStyle(fontSize: 14)),
            ),
        ],
      ),
    );
  }
}
