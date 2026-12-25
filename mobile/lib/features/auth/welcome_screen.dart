import 'dart:async';
import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../../core/app_locale.dart';
import '../../core/clinic_bottom_nav.dart';
import '../../core/shimmer_loader.dart';
import '../../core/theme.dart';
import '../../data/supabase_service.dart';

class WelcomeScreen extends StatefulWidget {
  const WelcomeScreen({super.key});

  @override
  State<WelcomeScreen> createState() => _WelcomeScreenState();
}

class _WelcomeScreenState extends State<WelcomeScreen> {
  bool _offline = false;
  bool _syncing = false;
  StreamSubscription<AuthState>? _authSub;

  @override
  void initState() {
    super.initState();
    _initSessionInBackground();
    _authSub = SupabaseService.client.auth.onAuthStateChange.listen((data) {
      if (!mounted) return;
      setState(() {});
      if (data.event == AuthChangeEvent.signedIn) {
        SupabaseService.syncPendingScreenings().catchError((_) => 0);
      }
    });
  }

  @override
  void dispose() {
    _authSub?.cancel();
    super.dispose();
  }

  Future<void> _initSessionInBackground() async {
    setState(() => _syncing = true);
    try {
      final conn = await Connectivity()
          .checkConnectivity()
          .timeout(const Duration(seconds: 3));
      final isOffline = conn.contains(ConnectivityResult.none);
      if (mounted) setState(() => _offline = isOffline);

      if (!isOffline) {
        if (SupabaseService.currentUser == null) {
          await SupabaseService.signInAsGuest()
              .timeout(const Duration(seconds: 5));
        }
        await SupabaseService.syncPendingScreenings()
            .timeout(const Duration(seconds: 5));
      }
    } catch (_) {
      if (mounted) setState(() => _offline = true);
    } finally {
      if (mounted) setState(() => _syncing = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final user = SupabaseService.currentUser;
    final isLoggedIn = user != null && !user.isAnonymous;
    final s = AppStrings.current();

    return Scaffold(
      backgroundColor: Colors.transparent,
      appBar: ClinicTopBar(
        title: s.dashboard,
        onRefresh: _initSessionInBackground,
      ),
      drawer: ClinicDrawer(
        activeTab: ClinicTab.home,
        onRefresh: _initSessionInBackground,
      ),
      body: SafeArea(
        child: _syncing
            ? const DashboardSkeletonLoader()
            : SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(18, 10, 18, 18),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    // 1. Clean College Header Card
                    Container(
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        color: ClinicColors.card,
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(color: ClinicColors.border),
                      ),
                      child: Row(
                        children: [
                          ClipRRect(
                            borderRadius: BorderRadius.circular(12),
                            child: Image.asset(
                              'assets/app_logo.png',
                              width: 46,
                              height: 46,
                              fit: BoxFit.cover,
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                FittedBox(
                                  fit: BoxFit.scaleDown,
                                  alignment: Alignment.centerLeft,
                                  child: Text(
                                    s.collegeName,
                                    maxLines: 1,
                                    style: GoogleFonts.poppins(
                                      fontSize: 14.5,
                                      fontWeight: FontWeight.w700,
                                      color: ClinicColors.text,
                                    ),
                                  ),
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  s.deptLine,
                                  style: GoogleFonts.inter(
                                    fontSize: 11.5,
                                    color: ClinicColors.textMuted,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                    if (_offline) ...[
                      const SizedBox(height: 10),
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 12, vertical: 8),
                        decoration: BoxDecoration(
                          color: ClinicColors.secondaryBg,
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(color: ClinicColors.accent),
                        ),
                        child: Row(
                          children: [
                            const Icon(Icons.cloud_off,
                                size: 17, color: ClinicColors.accent),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                s.ta
                                    ? 'ஆஃப்லைன் முறை: போனில் சேமிக்கப்பட்டு பின்னர் ஒத்திசைக்கப்படும்.'
                                    : 'Offline mode: saves locally & syncs later.',
                                style: const TextStyle(
                                    fontSize: 13, color: ClinicColors.text),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                    const SizedBox(height: 14),
                    // 2. Hero Banner
                    Container(
                      padding: const EdgeInsets.all(20),
                      decoration: BoxDecoration(
                        color: ClinicColors.secondaryBg,
                        borderRadius: BorderRadius.circular(20),
                        border: Border.all(color: ClinicColors.border),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 10, vertical: 4),
                            decoration: BoxDecoration(
                              color: ClinicColors.primary,
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: const Text(
                              'WHtR Screening',
                              style: TextStyle(
                                color: Colors.white,
                                fontSize: 11.5,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                          const SizedBox(height: 10),
                          Text(
                            s.heroHeadline,
                            style: GoogleFonts.poppins(
                              fontSize: s.ta ? 19 : 22,
                              fontWeight: FontWeight.w800,
                              height: 1.25,
                              color: ClinicColors.text,
                            ),
                          ),
                          const SizedBox(height: 6),
                          Text(
                            s.heroSub,
                            style: GoogleFonts.inter(
                              fontSize: 13.5,
                              color: ClinicColors.textMuted,
                              height: 1.4,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 14),
                    // 3. Two Balanced Side-by-Side Feature Tiles
                    Row(
                      children: [
                        Expanded(
                          child: _FeatureTile(
                            icon: Icons.verified_user,
                            title: s.ta ? '100% போனில்' : '100% On-Device',
                            subtitle: s.privacyBadge,
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: _FeatureTile(
                            icon: Icons.picture_as_pdf_outlined,
                            title: 'NICE NG246',
                            subtitle: s.ta
                                ? 'உடனடி வண்ணப் பட்டை & PDF அறிக்கை.'
                                : 'Instant colour band & PDF report.',
                          ),
                        ),
                      ],
                    ),
                    if (!isLoggedIn) ...[
                      const SizedBox(height: 14),
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 14, vertical: 12),
                        decoration: BoxDecoration(
                          color: ClinicColors.card,
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(color: ClinicColors.accent),
                        ),
                        child: Row(
                          children: [
                            const Icon(Icons.card_giftcard_rounded,
                                color: ClinicColors.accent, size: 22),
                            const SizedBox(width: 10),
                            Expanded(
                              child: Text(
                                s.freeGuestSubtitle,
                                style: const TextStyle(
                                  fontSize: 13,
                                  color: ClinicColors.text,
                                  fontWeight: FontWeight.w500,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                    const SizedBox(height: 14),
                    // 4. Compact 3-Step "How it works" + Colour Band Guide + Scan Tips
                    Container(
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        color: ClinicColors.card,
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(color: ClinicColors.border),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            s.howItWorks,
                            style: GoogleFonts.poppins(
                              fontWeight: FontWeight.w700,
                              fontSize: 14,
                              color: ClinicColors.primary,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            s.ta
                                ? '1. விவரங்கள் → 2. இடுப்பு ஸ்கேன் → 3. முடிவு'
                                : '1. Enter details  →  2. Scan waist  →  3. Get result',
                            style: GoogleFonts.inter(
                              fontSize: 13,
                              fontWeight: FontWeight.w600,
                              color: ClinicColors.text,
                            ),
                          ),
                          const Divider(height: 18, color: ClinicColors.border),
                          Text(
                            s.ta ? 'WHtR வண்ணப் பட்டைகள்' : 'WHtR Colour Bands',
                            style: GoogleFonts.poppins(
                              fontWeight: FontWeight.w700,
                              fontSize: 13.5,
                              color: ClinicColors.text,
                            ),
                          ),
                          const SizedBox(height: 6),
                          Wrap(
                            spacing: 6,
                            runSpacing: 6,
                            children: [
                              _BandChip(
                                  color: ClinicColors.belowRange,
                                  text: '<0.40 ${s.bandBelowRange}'),
                              _BandChip(
                                  color: ClinicColors.healthy,
                                  text: '0.40–0.49 ${s.bandHealthy}'),
                              _BandChip(
                                  color: ClinicColors.increasedRisk,
                                  text: '0.50–0.59 ${s.bandIncreased}'),
                              _BandChip(
                                  color: ClinicColors.highRisk,
                                  text: '≥0.60 ${s.bandHigh}'),
                            ],
                          ),
                          const Divider(height: 18, color: ClinicColors.border),
                          Text(
                            s.scanTips,
                            style: GoogleFonts.inter(
                              fontSize: 12.5,
                              color: ClinicColors.textMuted,
                              height: 1.35,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            s.whoIsItFor,
                            style: GoogleFonts.inter(
                              fontSize: 12.5,
                              color: ClinicColors.textMuted,
                              height: 1.35,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 10),
                    Text(
                      s.disclaimer,
                      textAlign: TextAlign.center,
                      style: GoogleFonts.inter(
                        fontSize: 11.5,
                        color: ClinicColors.textMuted,
                      ),
                    ),
                  ],
                ),
              ),
      ),
      bottomNavigationBar: ClinicBottomNav(
        activeTab: ClinicTab.home,
        onRefresh: _initSessionInBackground,
      ),
    );
  }
}

class _BandChip extends StatelessWidget {
  final Color color;
  final String text;
  const _BandChip({required this.color, required this.text});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(10),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 8,
            height: 8,
            decoration: BoxDecoration(color: color, shape: BoxShape.circle),
          ),
          const SizedBox(width: 5),
          Text(
            text,
            style: TextStyle(
              fontSize: 11.5,
              fontWeight: FontWeight.w700,
              color: color,
            ),
          ),
        ],
      ),
    );
  }
}

class _FeatureTile extends StatelessWidget {
  final IconData icon;
  final String title;
  final String subtitle;

  const _FeatureTile({
    required this.icon,
    required this.title,
    required this.subtitle,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: ClinicColors.card,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: ClinicColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          CircleAvatar(
            radius: 19,
            backgroundColor: ClinicColors.secondaryBg,
            child: Icon(icon, color: ClinicColors.primary, size: 20),
          ),
          const SizedBox(height: 10),
          Text(
            title,
            style: GoogleFonts.poppins(
              fontWeight: FontWeight.w700,
              fontSize: 14,
              color: ClinicColors.text,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            subtitle,
            style: GoogleFonts.inter(
              fontSize: 12.5,
              color: ClinicColors.textMuted,
              height: 1.35,
            ),
          ),
        ],
      ),
    );
  }
}
