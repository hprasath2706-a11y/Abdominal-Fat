import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Persisted Tamil / English language controller for the WHtR app.
class AppLocale {
  static const String _prefKey = 'app_locale_code';
  static final ValueNotifier<String> notifier = ValueNotifier<String>('en');
  static final ValueNotifier<bool> switching = ValueNotifier<bool>(false);

  static String get current => notifier.value;
  static bool get isTamil => notifier.value == 'ta';

  /// Load saved language ('en' or 'ta') at app startup.
  static Future<void> load() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final saved = prefs.getString(_prefKey);
      if (saved == 'ta' || saved == 'en') {
        notifier.value = saved!;
      }
    } catch (_) {
      // Fall back to English if SharedPreferences is unavailable (e.g. unit tests).
    }
  }

  /// Toggle between English ('en') and Tamil ('ta') and persist the selection.
  static Future<void> toggle() async {
    await setLocale(isTamil ? 'en' : 'ta');
  }

  /// Set and persist a specific language code ('en' or 'ta') with brief loading state.
  static Future<void> setLocale(String code) async {
    if (code != 'en' && code != 'ta') return;
    switching.value = true;
    notifier.value = code;
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_prefKey, code);
    } catch (_) {
      // Ignore persistence errors in non-platform test environments.
    }
    await Future.delayed(const Duration(milliseconds: 260));
    switching.value = false;
  }
}

/// Bilingual strings (English / Tamil) keeping labels concise so they never overflow.
class AppStrings {
  final bool ta;
  const AppStrings(this.ta);

  factory AppStrings.current() => AppStrings(AppLocale.isTamil);

  // Navigation & Top Bar
  String get dashboard => ta ? 'முகப்பு' : 'Dashboard';
  String get navHome => ta ? 'முகப்பு' : 'Home';
  String get navHistory => ta ? 'வரலாறு' : 'History';
  String get navScan => ta ? 'ஸ்கேன்' : 'Scan';
  String get navHelp => ta ? 'உதவி' : 'Help';
  String get navAbout => ta ? 'பற்றி' : 'About';
  String get signIn => ta ? 'உள்நுழை' : 'Sign In';
  String get signOut => ta ? 'வெளியேறு' : 'Sign Out';
  String get profileAccount => ta ? 'சுயவிவரம் & கணக்கு' : 'Profile & Account';
  String get signedInAs => ta ? 'உள்நுழைந்தவர்' : 'Signed in';
  String get guestMode => ta ? 'விருந்தினர் முறை' : 'Guest mode';
  String get sendFeedback => ta ? 'கருத்து அனுப்பு' : 'Send Feedback';
  String get poweredBy => ta ? 'உருவாக்கம்: Try-It-Studio' : 'Powered by Try-It-Studio';

  // Welcome / Dashboard Screen
  String get collegeName => ta
      ? 'அய்ய நாடார் ஜானகி அம்மாள் கல்லூரி'
      : 'Ayya Nadar Janaki Ammal College';
  String get deptLine => ta
      ? 'உடற்கல்வித் துறை & கணினி பயன்பாட்டியல் துறை (UG & PG)'
      : 'Dept. of Physical Education & Dept. of Computer Applications (UG & PG)';
  String get heroHeadline => ta
      ? 'உங்கள் வயிற்றுக் கொழுப்பு\nஅபாயத்தைச் சரிபார்க்கவும்'
      : 'Check Your Abdominal\nFat Risk';
  String get heroSub => ta
      ? 'இடுப்பு-உயர விகிதம் (WHtR) உடலில் சேரும்\nவயிற்றுக் கொழுப்பு அபாயத்தைக் காட்டும்.'
      : 'Waist-to-Height Ratio (WHtR) estimates risk from central body fat.';
  String get startScreening => ta ? 'பரிசோதனை தொடங்கு' : 'Start Screening';
  String get tapeMode => ta ? 'டேப் அளவீடு' : 'Tape Mode';
  String get freeGuestTitle => ta ? 'இலவச விருந்தினர் சோதனை' : 'Free Guest Screening';
  String get freeGuestSubtitle => ta
      ? '1 இலவச சோதனை கிடைக்கும். முடிவைச் சேமிக்க உள்நுழையவும்.'
      : '1 free check included. Sign in to save results & view history.';
  String get howItWorks => ta ? 'எப்படிச் செயல்படுகிறது' : 'How it works';
  String get step1Height => ta ? '1. உயரம்\nஉள்ளிடவும்' : '1. Enter\nheight';
  String get step2Scan => ta ? '2. இடுப்பை\nஸ்கேன் செய்க' : '2. Scan\nwaist';
  String get step3Result => ta ? '3. முடிவைப்\nபெறுக' : '3. Get\nresult';
  String get scanTips => ta
      ? 'ஸ்கேன் குறிப்பு: பொருத்தமான உடை அணியவும், நேராக நிற்கவும், நல்ல வெளிச்சத்தில் எடுக்கவும்.'
      : 'Scan tips: Wear fitted clothing, stand straight and use good lighting.';
  String get whoIsItFor => ta
      ? 'வயது 5+ (கர்ப்ப காலத்தில் பயன்படுத்த வேண்டாம்).'
      : 'For ages 5+ (not for use during pregnancy).';
  String get disclaimer => ta
      ? 'இது ஒரு ஆரம்பப் பரிசோதனை கருவி மட்டுமே, மருத்துவ நோயறிதல் அல்ல. ஆலோசனைக்கு மருத்துவரை அணுகவும்.'
      : 'This is a screening tool, not a medical diagnosis. Consult a doctor for advice.';
  String get privacyBadge => ta
      ? 'புகைப்படங்கள் உங்கள் போனை விட்டு வெளியேறாது'
      : 'Photos never leave your phone';

  // Risk Bands
  String get bandBelowRange => ta ? 'வரம்பிற்குக் கீழ்' : 'Below range';
  String get bandHealthy => ta ? 'ஆரோக்கியமானது' : 'Healthy';
  String get bandIncreased => ta ? 'அதிகரித்த அபாயம்' : 'Increased risk';
  String get bandHigh => ta ? 'அதிக அபாயம்' : 'High risk';
  String get bandOutOfRange => ta ? 'வரம்பிற்கு வெளியே' : 'Out of range';

  // Consent Screen
  String get consentTitle => ta ? 'சம்மதம் & தனியுரிமை' : 'Consent & Privacy';
  String get step1Of5 => ta ? 'படி 1 / 5' : 'STEP 1 OF 5';
  String get beforeWeBegin => ta ? 'தொடங்கும் முன்' : 'Before We Begin';
  String get consentNotice => ta
      ? 'இது ஒரு ஆரம்பப் பரிசோதனை மதிப்பீடு மட்டுமே, மருத்துவ நோயறிதல் அல்ல. புகைப்படங்கள் உங்கள் போனில் மட்டுமே செயலாக்கப்பட்டு அமர்வு முடிந்ததும் நீக்கப்படும்.'
      : 'This is a screening estimate, not a medical diagnosis. Photos are processed on-device only and deleted after your session.';
  String get iConsent => ta
      ? 'இந்த WHtR பரிசோதனையில் பங்கேற்க சம்மதிக்கிறேன்.'
      : 'I consent to participate in this WHtR screening.';
  String get under18Label => ta ? 'பங்கேற்பாளர் 18 வயதுக்குட்பட்டவர்.' : 'Participant is under 18 years old.';
  String get parentConsentLabel => ta
      ? '18 வயதுக்குட்பட்ட பங்கேற்பாளருக்கு பெற்றோர் / பாதுகாவலர் சம்மதம் உள்ளது.'
      : 'Parent / guardian consent is given for this minor.';
  String get includePhotoPdf => ta
      ? 'எனது உள்ளூர் PDF அறிக்கையில் நேரடி முன் புகைப்படத்தைச் சேர்க்கவும் (மேகத்தில் பதிவேற்றப்படாது).'
      : 'Include live front photo in my local PDF report. Photo is never uploaded to the cloud.';
  String get agreeAndContinue => ta ? 'சம்மதித்து தொடரவும்' : 'I Agree & Continue';

  // Details Screen
  String get detailsTitle => ta ? 'பங்கேற்பாளர் விவரங்கள்' : 'Participant Details';
  String get step2Of5 => ta ? 'படி 2 / 5' : 'STEP 2 OF 5';
  String get fullName => ta ? 'முழுப் பெயர்' : 'Full Name';
  String get ageLabel => ta ? 'வயது (5+)' : 'Age (5+)';
  String get genderLabel => ta ? 'பாலினம்' : 'Gender';
  String get male => ta ? 'ஆண்' : 'Male';
  String get female => ta ? 'பெண்' : 'Female';
  String get other => ta ? 'மற்றவை' : 'Other';
  String get categoryLabel => ta ? 'பிரிவு' : 'Category';
  String get student => ta ? 'மாணவர்' : 'Student';
  String get staff => ta ? 'ஊழியர்' : 'Staff';
  String get visitor => ta ? 'பார்வையாளர்' : 'Visitor';
  String get heightCm => ta ? 'உயரம் (செ.மீ)' : 'Height (cm)';
  String get weightKg => ta ? 'எடை (கி.கி)' : 'Weight (kg)';
  String get continuePoseGuide => ta ? 'நிற்கும் முறைக்குத் தொடரவும்' : 'Continue to Pose Guide';
  String get useTapeInstead => ta ? 'டேப் அளவீட்டு முறையைப் பயன்படுத்தவும்' : 'Use Manual Tape Mode Instead';

  // History Screen
  String get myHistory => ta ? 'எனது வரலாறு' : 'My History';
  String get whtrTrend => ta ? 'WHtR போக்கு' : 'WHtR Trend';
  String get targetBelowHalf => ta ? 'இலக்கு < 0.50' : 'Target < 0.50';
  String get noScreeningsYet => ta ? 'பரிசோதனைகள் எதுவும் இல்லை' : 'No screenings yet';
  String get synced => ta ? 'ஒத்திசைக்கப்பட்டது' : 'Synced';
  String get pendingSync => ta ? 'ஒத்திசைவு நிலுவையில்' : 'Pending sync';

  // Result Screen
  String get screeningResult => ta ? 'பரிசோதனை முடிவு' : 'Screening Result';
  String get estimatedWaist => ta ? 'மதிப்பிடப்பட்ட இடுப்பு' : 'Estimated Waist';
  String get bmiLabel => ta ? 'BMI' : 'BMI';
  String get sharePdf => ta ? 'PDF அறிக்கையைப் பகிர்' : 'Share PDF Report';
  String get verifyWithTape => ta ? 'டேப் அளவீட்டுடன் சரிபார்' : 'Verify with Tape';
  String get doneHome => ta ? 'முடிந்தது / முகப்பு' : 'Done / Home';
  String get unvalidatedPrototype => ta
      ? 'சரிபார்க்கப்படாத முன்மாதிரி • ஆரம்பப் பரிசோதனை மட்டுமே'
      : 'Unvalidated Prototype • Screening Estimate Only';

  // About & Help
  String get aboutTitle => ta ? 'பற்றி & கணக்கீடு' : 'About & Calculation';
  String get helpTitle => ta ? 'உதவி & கேள்விகள்' : 'Help & FAQ';
}
