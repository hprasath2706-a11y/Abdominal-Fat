import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../data/local_db.dart';
import '../data/screening_model.dart';
import '../data/supabase_service.dart';
import '../features/auth/about_screen.dart';
import '../features/auth/auth_screen.dart';
import '../features/auth/welcome_screen.dart';
import '../features/feedback/feedback_screen.dart';
import '../features/feedback/help_chat_screen.dart';
import '../features/history/history_screen.dart';
import '../features/screening/consent_screen.dart';
import 'app_locale.dart';
import 'theme.dart';

enum ClinicTab { home, history, chat, about }

Future<void> launchScreeningFlow(
  BuildContext context, {
  VoidCallback? onRefresh,
}) async {
  final user = SupabaseService.currentUser;
  final role = await SupabaseService.getCurrentRole();
  final isGuest = user == null || user.isAnonymous || role == 'guest';
  if (isGuest) {
    final localCount = (await LocalScreeningDb.getAllLocal()).length;
    if (localCount >= 1 && context.mounted) {
      final loggedIn = await Navigator.push<bool>(
        context,
        MaterialPageRoute(
          builder: (_) => const AuthScreen(fromGuestLimit: true),
        ),
      );
      onRefresh?.call();
      if (loggedIn != true || !context.mounted) return;
    }
  }
  if (!context.mounted) return;
  final draft = ScreeningDraft();
  await Navigator.push(
    context,
    MaterialPageRoute(
      builder: (_) => ConsentScreen(draft: draft, userRole: role),
    ),
  );
  await draft.clearAll();
  onRefresh?.call();
}

void navigateClinicTab(BuildContext context, ClinicTab target) {
  Widget page;
  switch (target) {
    case ClinicTab.home:
      page = const WelcomeScreen();
      break;
    case ClinicTab.history:
      page = const HistoryScreen();
      break;
    case ClinicTab.chat:
      page = const HelpChatScreen();
      break;
    case ClinicTab.about:
      page = const AboutScreen();
      break;
  }
  Navigator.pushReplacement(
    context,
    PageRouteBuilder(
      opaque: true,
      transitionDuration: const Duration(milliseconds: 180),
      reverseTransitionDuration: const Duration(milliseconds: 120),
      pageBuilder: (_, __, ___) => DecoratedBox(
        decoration: const BoxDecoration(
          color: ClinicColors.background,
          image: DecorationImage(
            image: AssetImage('assets/bg_clinic.png'),
            fit: BoxFit.cover,
          ),
        ),
        child: page,
      ),
      transitionsBuilder: (_, animation, __, child) {
        return FadeTransition(
          opacity: CurvedAnimation(
            parent: animation,
            curve: Curves.easeOutCubic,
          ),
          child: child,
        );
      },
    ),
  );
}

class ClinicTopBar extends StatelessWidget implements PreferredSizeWidget {
  final String title;
  final VoidCallback? onRefresh;
  final List<Widget>? extraActions;

  const ClinicTopBar({
    super.key,
    required this.title,
    this.onRefresh,
    this.extraActions,
  });

  @override
  Size get preferredSize => const Size.fromHeight(kToolbarHeight);

  @override
  Widget build(BuildContext context) {
    final s = AppStrings.current();

    return StreamBuilder<AuthState>(
      stream: SupabaseService.client.auth.onAuthStateChange,
      builder: (context, _) {
        final user = SupabaseService.currentUser;
        final isLoggedIn = user != null && !user.isAnonymous;
        final meta = user?.userMetadata ?? {};
        final firstName = (meta['first_name'] as String?)?.trim() ?? '';
        final emailStr = (user?.email ?? '').trim();
        final firstLetter = firstName.isNotEmpty
            ? firstName[0].toUpperCase()
            : (emailStr.isNotEmpty ? emailStr[0].toUpperCase() : 'U');

        return AppBar(
          centerTitle: false,
          title: Text(
            title,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
          actions: [
            if (extraActions != null) ...extraActions!,
            Padding(
              padding: const EdgeInsets.only(right: 12),
              child: isLoggedIn
                  ? InkWell(
                      borderRadius: BorderRadius.circular(20),
                      onTap: () async {
                        await Navigator.push(
                          context,
                          MaterialPageRoute(builder: (_) => const AuthScreen()),
                        );
                        onRefresh?.call();
                      },
                      child: CircleAvatar(
                        radius: 17,
                        backgroundColor: ClinicColors.primary,
                        child: Text(
                          firstLetter,
                          style: const TextStyle(
                            color: Colors.white,
                            fontWeight: FontWeight.w700,
                            fontSize: 15,
                          ),
                        ),
                      ),
                    )
                  : TextButton.icon(
                      onPressed: () async {
                        await Navigator.push(
                          context,
                          MaterialPageRoute(builder: (_) => const AuthScreen()),
                        );
                        onRefresh?.call();
                      },
                      icon: const Icon(Icons.login, size: 17),
                      label: Text(s.signIn),
                      style: TextButton.styleFrom(
                        backgroundColor: ClinicColors.secondaryBg,
                        foregroundColor: ClinicColors.primary,
                        shape: const StadiumBorder(),
                        padding: const EdgeInsets.symmetric(
                            horizontal: 10, vertical: 6),
                      ),
                    ),
            ),
          ],
        );
      },
    );
  }
}

class ClinicDrawer extends StatelessWidget {
  final ClinicTab activeTab;
  final VoidCallback? onRefresh;

  const ClinicDrawer({
    super.key,
    required this.activeTab,
    this.onRefresh,
  });

  @override
  Widget build(BuildContext context) {
    final user = SupabaseService.currentUser;
    final isLoggedIn = user != null && !user.isAnonymous;

    return Drawer(
      backgroundColor: ClinicColors.card,
      child: SafeArea(
        child: Column(
          children: [
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(20),
              decoration: const BoxDecoration(
                color: ClinicColors.secondaryBg,
                border: Border(bottom: BorderSide(color: ClinicColors.border)),
              ),
              child: Row(
                children: [
                  ClipRRect(
                    borderRadius: BorderRadius.circular(12),
                    child: Image.asset('assets/app_logo.png',
                        width: 46, height: 46, fit: BoxFit.cover),
                  ),
                  const SizedBox(width: 12),
                  const Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Identify the Abdominal Fat',
                          style: TextStyle(
                            fontWeight: FontWeight.w700,
                            fontSize: 14.5,
                            color: ClinicColors.text,
                          ),
                        ),
                        SizedBox(height: 2),
                        Text(
                          'ANJAC · Try-It-Studio',
                          style: TextStyle(
                            fontSize: 12,
                            color: ClinicColors.textMuted,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            Expanded(
              child: ListView(
                padding: const EdgeInsets.symmetric(vertical: 8),
                children: [
                  ListTile(
                    leading: const Icon(Icons.home_rounded),
                    title: Text(AppStrings.current().navHome),
                    selected: activeTab == ClinicTab.home,
                    selectedColor: ClinicColors.primary,
                    onTap: () {
                      Navigator.pop(context);
                      if (activeTab != ClinicTab.home) {
                        navigateClinicTab(context, ClinicTab.home);
                      }
                    },
                  ),
                  ListTile(
                    leading: const Icon(Icons.center_focus_strong),
                    title: Text(AppStrings.current().startScreening),
                    onTap: () {
                      Navigator.pop(context);
                      launchScreeningFlow(context, onRefresh: onRefresh);
                    },
                  ),
                  ListTile(
                    leading: const Icon(Icons.history_rounded),
                    title: Text(AppStrings.current().navHistory),
                    selected: activeTab == ClinicTab.history,
                    selectedColor: ClinicColors.primary,
                    onTap: () {
                      Navigator.pop(context);
                      if (activeTab != ClinicTab.history) {
                        navigateClinicTab(context, ClinicTab.history);
                      }
                    },
                  ),
                  ListTile(
                    leading: const Icon(Icons.smart_toy_outlined),
                    title: Text(AppStrings.current().helpTitle),
                    selected: activeTab == ClinicTab.chat,
                    selectedColor: ClinicColors.primary,
                    onTap: () {
                      Navigator.pop(context);
                      if (activeTab != ClinicTab.chat) {
                        navigateClinicTab(context, ClinicTab.chat);
                      }
                    },
                  ),
                  ListTile(
                    leading: const Icon(Icons.feedback_outlined),
                    title: Text(AppStrings.current().sendFeedback),
                    onTap: () {
                      Navigator.pop(context);
                      Navigator.push(
                        context,
                        MaterialPageRoute(builder: (_) => const FeedbackScreen()),
                      );
                    },
                  ),
                  ListTile(
                    leading: const Icon(Icons.info_outline_rounded),
                    title: Text(AppStrings.current().aboutTitle),
                    selected: activeTab == ClinicTab.about,
                    selectedColor: ClinicColors.primary,
                    onTap: () {
                      Navigator.pop(context);
                      if (activeTab != ClinicTab.about) {
                        navigateClinicTab(context, ClinicTab.about);
                      }
                    },
                  ),
                  ListTile(
                    leading: const Icon(Icons.person_outline),
                    title: Text(isLoggedIn
                        ? AppStrings.current().profileAccount
                        : AppStrings.current().signIn),
                    onTap: () async {
                      Navigator.pop(context);
                      await Navigator.push(
                        context,
                        MaterialPageRoute(builder: (_) => const AuthScreen()),
                      );
                      onRefresh?.call();
                    },
                  ),
                  const Divider(height: 16),
                  ListTile(
                    leading: const Icon(Icons.translate_rounded,
                        color: ClinicColors.primary),
                    title: Text(
                      AppLocale.isTamil ? 'மொழி: தமிழ்' : 'Language: English',
                      style: const TextStyle(fontWeight: FontWeight.w600),
                    ),
                    trailing: Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 10, vertical: 5),
                      decoration: BoxDecoration(
                        color: ClinicColors.secondaryBg,
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(color: ClinicColors.border),
                      ),
                      child: Text(
                        AppLocale.isTamil ? 'English' : 'தமிழ்',
                        style: const TextStyle(
                          color: ClinicColors.primary,
                          fontWeight: FontWeight.w700,
                          fontSize: 12.5,
                        ),
                      ),
                    ),
                    onTap: () async {
                      Navigator.pop(context);
                      await AppLocale.toggle();
                      onRefresh?.call();
                    },
                  ),
                ],
              ),
            ),
            if (isLoggedIn)
              Container(
                decoration: const BoxDecoration(
                  border: Border(top: BorderSide(color: ClinicColors.border)),
                ),
                child: ListTile(
                  leading: const Icon(Icons.logout, color: ClinicColors.highRisk),
                  title: Text(
                    AppStrings.current().signOut,
                    style: const TextStyle(
                      color: ClinicColors.highRisk,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  onTap: () async {
                    Navigator.pop(context);
                    await SupabaseService.signOut();
                    onRefresh?.call();
                  },
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class ClinicBottomNav extends StatelessWidget {
  final ClinicTab activeTab;
  final VoidCallback? onRefresh;

  const ClinicBottomNav({
    super.key,
    required this.activeTab,
    this.onRefresh,
  });

  @override
  Widget build(BuildContext context) {
    final s = AppStrings.current();
    return Container(
      decoration: const BoxDecoration(
        color: ClinicColors.card,
        border: Border(top: BorderSide(color: ClinicColors.border)),
      ),
      padding: const EdgeInsets.fromLTRB(4, 6, 4, 10),
      child: SafeArea(
        top: false,
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceAround,
          children: [
            Expanded(
              child: _NavItem(
                icon: Icons.home_rounded,
                label: s.navHome,
                active: activeTab == ClinicTab.home,
                onTap: () {
                  if (activeTab != ClinicTab.home) {
                    navigateClinicTab(context, ClinicTab.home);
                  }
                },
              ),
            ),
            Expanded(
              child: _NavItem(
                icon: Icons.history_rounded,
                label: s.navHistory,
                active: activeTab == ClinicTab.history,
                onTap: () {
                  if (activeTab != ClinicTab.history) {
                    navigateClinicTab(context, ClinicTab.history);
                  }
                },
              ),
            ),
            GestureDetector(
              onTap: () => launchScreeningFlow(context, onRefresh: onRefresh),
              child: Container(
                width: 54,
                height: 54,
                decoration: BoxDecoration(
                  color: ClinicColors.primary,
                  shape: BoxShape.circle,
                  border: Border.all(color: ClinicColors.accent, width: 2),
                  boxShadow: [
                    BoxShadow(
                      color: ClinicColors.primary.withValues(alpha: 0.25),
                      blurRadius: 10,
                      offset: const Offset(0, 3),
                    ),
                  ],
                ),
                child: const Icon(
                  Icons.center_focus_strong,
                  color: Colors.white,
                  size: 26,
                ),
              ),
            ),
            Expanded(
              child: _NavItem(
                icon: Icons.smart_toy_outlined,
                label: s.navHelp,
                active: activeTab == ClinicTab.chat,
                onTap: () {
                  if (activeTab != ClinicTab.chat) {
                    navigateClinicTab(context, ClinicTab.chat);
                  }
                },
              ),
            ),
            Expanded(
              child: _NavItem(
                icon: Icons.info_outline_rounded,
                label: s.navAbout,
                active: activeTab == ClinicTab.about,
                onTap: () {
                  if (activeTab != ClinicTab.about) {
                    navigateClinicTab(context, ClinicTab.about);
                  }
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _NavItem extends StatelessWidget {
  final IconData icon;
  final String label;
  final bool active;
  final VoidCallback onTap;

  const _NavItem({
    required this.icon,
    required this.label,
    this.active = false,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final color = active ? ClinicColors.primary : ClinicColors.textMuted;
    return InkWell(
      borderRadius: BorderRadius.circular(12),
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, color: color, size: 24),
            const SizedBox(height: 2),
            Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              textAlign: TextAlign.center,
              style: GoogleFonts.inter(
                fontSize: 11,
                fontWeight: active ? FontWeight.w700 : FontWeight.w600,
                color: color,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
