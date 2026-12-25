import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'core/app_locale.dart';
import 'core/config.dart';
import 'core/theme.dart';
import 'data/local_db.dart';
import 'features/auth/welcome_screen.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  SystemChrome.setSystemUIOverlayStyle(SystemUiOverlayStyle.dark);
  await AppLocale.load();
  await LocalScreeningDb.sweepTempFiles();

  await Supabase.initialize(
    url: AppConfig.supabaseUrl,
    publishableKey: AppConfig.supabasePublishableKey,
  );

  runApp(const WhtrScreeningApp());
}

class WhtrScreeningApp extends StatelessWidget {
  const WhtrScreeningApp({super.key});

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<String>(
      valueListenable: AppLocale.notifier,
      builder: (context, lang, _) {
        return MaterialApp(
          title: 'Identify the Abdominal Fat',
          debugShowCheckedModeBanner: false,
          theme: ClinicTheme.build(),
          builder: (context, child) => Container(
            decoration: const BoxDecoration(
              color: ClinicColors.background,
              image: DecorationImage(
                image: AssetImage('assets/bg_clinic.png'),
                fit: BoxFit.cover,
              ),
            ),
            child: child,
          ),
          home: const WelcomeScreen(),
        );
      },
    );
  }
}
