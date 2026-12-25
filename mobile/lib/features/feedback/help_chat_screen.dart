import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../core/app_locale.dart';
import '../../core/clinic_bottom_nav.dart';
import '../../core/theme.dart';
import '../../data/local_db.dart';

class HelpChatScreen extends StatefulWidget {
  const HelpChatScreen({super.key});

  @override
  State<HelpChatScreen> createState() => _HelpChatScreenState();
}

class _HelpChatScreenState extends State<HelpChatScreen> {
  final _inputCtrl = TextEditingController();
  final _scrollCtrl = ScrollController();
  final List<_ChatMsg> _messages = [];

  static const List<String> _quickQuestionsEn = [
    'How does photo calculation work?',
    'Are my photos uploaded?',
    'What do WHtR colours mean?',
    'How does Guest limit work?',
    'How to use Manual Tape Mode?',
    'What is in the PDF report?',
  ];

  static const List<String> _quickQuestionsTa = [
    'புகைப்படக் கணக்கீடு எப்படிச் செயல்படுகிறது?',
    'என் புகைப்படங்கள் பதிவேற்றப்படுமா?',
    'WHtR வண்ணங்களின் அர்த்தம் என்ன?',
    'விருந்தினர் வரம்பு எப்படி வேலை செய்கிறது?',
    'டேப் அளவீட்டு முறையைப் பயன்படுத்துவது எப்படி?',
    'PDF அறிக்கையில் என்ன இருக்கும்?',
  ];

  List<String> get _quickQuestions =>
      AppLocale.isTamil ? _quickQuestionsTa : _quickQuestionsEn;

  @override
  void initState() {
    super.initState();
    _loadHistory();
  }

  @override
  void dispose() {
    _inputCtrl.dispose();
    _scrollCtrl.dispose();
    super.dispose();
  }

  Future<void> _loadHistory() async {
    final rows = await LocalScreeningDb.getChatHistory();
    if (!mounted) return;
    setState(() {
      _messages.clear();
      if (rows.isEmpty) {
        _messages.add(_ChatMsg(
          sender: 'bot',
          text: AppLocale.isTamil
              ? 'வணக்கம்! நான் ஆஃப்லைன் WHtR உதவி முகவர். கீழே உள்ள விரைவுக் கேள்வியைத் தட்டவும் அல்லது உங்கள் கேள்வியை தட்டச்சு செய்யவும். (அரட்டை வரலாறு உங்கள் போனில் மட்டுமே சேமிக்கப்படும்.)'
              : 'Hi! I am the offline WHtR Help Assistant. Tap a quick question below or type your own question. (Chat history stays on your phone only.)',
        ));
      } else {
        for (final r in rows) {
          _messages.add(_ChatMsg(
            sender: r['sender'] as String,
            text: r['message'] as String,
          ));
        }
      }
    });
    _scrollToBottom();
  }

  String _answerFor(String q) {
    final s = q.toLowerCase();
    final ta = AppLocale.isTamil;

    if ((s.contains('photo') || s.contains('புகைப்பட')) &&
        (s.contains('upload') ||
            s.contains('privacy') ||
            s.contains('save') ||
            s.contains('server') ||
            s.contains('பதிவேற்ற') ||
            s.contains('பாதுகாப்பு'))) {
      return ta
          ? 'புகைப்படங்கள் ஒருபோதும் உங்கள் போனை விட்டு வெளியேறாது. அவை உங்கள் போனில் மட்டுமே செயலாக்கப்பட்டு, PDF பகிர்ந்த பிறகு அல்லது அமர்வு முடிந்ததும் தானாக நீக்கப்படும்.'
          : 'Photos NEVER leave your phone. They are processed on-device only and deleted automatically after sharing your PDF or ending the session.';
    }
    if (s.contains('calculat') ||
        s.contains('formula') ||
        s.contains('work') ||
        s.contains('ellipse') ||
        s.contains('pixel') ||
        s.contains('கணக்கீ') ||
        s.contains('செயல்படுகிறது')) {
      return ta
          ? 'முன் புகைப்படம் இடுப்பு அகலத்தையும் (w_front) முழு உடல் உயரத்தையும் (h_body) பிக்சல்களில் அளவிடும்; பக்கவாட்டு புகைப்படம் இடுப்பு ஆழத்தை (w_side) அளவிடும். நீள்வட்ட (ellipse) சூத்திரம் மூலம் Waist (px) ÷ Height (px) கணக்கிடப்படுவதால் கேமரா தூரம் பாதிப்பை ஏற்படுத்தாது.'
          : 'Front photo gives waist width (w_front) & body height (h_body) in pixels; Side photo gives waist depth (w_side). Using the oval (ellipse) perimeter formula, Waist (px) / Height (px) gives your WHtR—so camera distance cancels out! (Labeled as an unvalidated prototype.)';
    }
    if (s.contains('colour') ||
        s.contains('color') ||
        s.contains('band') ||
        s.contains('mean') ||
        s.contains('risk') ||
        s.contains('nice') ||
        s.contains('வண்ண') ||
        s.contains('அர்த்தம்')) {
      return ta
          ? 'NICE NG246 WHtR வண்ணப் பட்டைகள்:\n• < 0.40: வரம்பிற்குக் கீழ் (சாம்பல்)\n• 0.40 முதல் < 0.50: ஆரோக்கியமானது (பச்சை)\n• 0.50 முதல் < 0.60: அதிகரித்த அபாயம் (மஞ்சள்)\n• ≥ 0.60: அதிக அபாயம் (சிவப்பு)\n• பெரியவர்களில் BMI ≥ 35 இருந்தால் மருத்துவ ஆலோசனை பரிந்துரைக்கப்படும்.'
          : 'NICE NG246 WHtR Bands:\n• < 0.40: Below range (Grey)\n• 0.40 to < 0.50: Healthy (Green)\n• 0.50 to < 0.60: Increased risk (Amber)\n• >= 0.60: High risk (Red)\n• For adults, BMI >= 35 always advises consulting a doctor.';
    }
    if (s.contains('guest') ||
        s.contains('limit') ||
        s.contains('free') ||
        s.contains('login') ||
        s.contains('விருந்தினர்') ||
        s.contains('வரம்பு')) {
      return ta
          ? 'விருந்தினர்களுக்கு 1 இலவச பரிசோதனை கிடைக்கும். உங்கள் வரலாற்றைச் சேமிக்கவும் கூடுதல் பரிசோதனைகள் செய்யவும் மின்னஞ்சல் அல்லது Google மூலம் உள்நுழையவும்.'
          : 'Guests get 1 free check. To save your history and do more checks, sign in or register using Email & Password or Google Login.';
    }
    if (s.contains('tape') ||
        s.contains('manual') ||
        s.contains('டேப்') ||
        s.contains('அளவீடு')) {
      return ta
          ? 'பங்கேற்பாளர் விவரங்கள் திரையில் "டேப் அளவீட்டு முறையைப் பயன்படுத்தவும்" என்பதைத் தட்டவும். கீழ் விலா எலும்பு மற்றும் இடுப்பு எலும்புக்கு நடுவே இடுப்பையும் (செ.மீ), நிற்கும் உயரத்தையும் (செ.மீ) உள்ளிடவும்.'
          : 'On the Participant Details screen, tap "Use Manual Tape Mode Instead". Measure waist midway between the lowest rib and hip bone (cm) plus standing height (cm).';
    }
    if (s.contains('pdf') || s.contains('report') || s.contains('அறிக்கை')) {
      return ta
          ? 'PDF அறிக்கையில் பெயர், வயது, பாலினம், பிரிவு, தேதி/நேரம், நேரடி முன் புகைப்படம் (சம்மதித்தால்), WHtR, வண்ணம் & பட்டை, ஆலோசனை, மதிப்பிடப்பட்ட இடுப்பு மற்றும் BMI ஆகியவை இருக்கும்.'
          : 'The on-device PDF report includes Name, Age, Gender, Category, Date/Time, Live Front Photo (if consented), WHtR, Colour & Band, Advice, Estimated Waist (if height), and BMI (if height & weight).';
    }
    return ta
        ? 'புகைப்படக் கணக்கீடு, தனியுரிமை, NICE NG246 வண்ணப் பட்டைகள், விருந்தினர் வரம்பு, டேப் அளவீடு மற்றும் PDF அறிக்கை பற்றி நான் உதவ முடியும். மேலே உள்ள விரைவுக் கேள்விகளைத் தட்டிப் பாருங்கள்!'
        : 'I can help with: photo calculation, privacy (zero photo uploads), NICE NG246 WHtR bands, Guest limit, Manual Tape Mode, and PDF reports. Try tapping one of the quick questions!';
  }

  Future<void> _send(String text) async {
    final q = text.trim();
    if (q.isEmpty) return;
    _inputCtrl.clear();

    final reply = _answerFor(q);
    await LocalScreeningDb.saveChatMessage('user', q);
    await LocalScreeningDb.saveChatMessage('bot', reply);

    if (!mounted) return;
    setState(() {
      _messages.add(_ChatMsg(sender: 'user', text: q));
      _messages.add(_ChatMsg(sender: 'bot', text: reply));
    });
    _scrollToBottom();
  }

  void _scrollToBottom() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_scrollCtrl.hasClients) {
        _scrollCtrl.animateTo(
          _scrollCtrl.position.maxScrollExtent,
          duration: const Duration(milliseconds: 220),
          curve: Curves.easeOut,
        );
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final s = AppStrings.current();
    return Scaffold(
      backgroundColor: Colors.transparent,
      appBar: ClinicTopBar(
        title: s.helpTitle,
        extraActions: [
          IconButton(
            tooltip: s.ta ? 'உள்ளூர் அரட்டையை அழி' : 'Clear Local Chat',
            icon: const Icon(Icons.delete_outline),
            onPressed: () async {
              await LocalScreeningDb.clearChatHistory();
              _loadHistory();
            },
          ),
        ],
      ),
      drawer: const ClinicDrawer(activeTab: ClinicTab.chat),
      bottomNavigationBar: const ClinicBottomNav(activeTab: ClinicTab.chat),
      body: SafeArea(
        child: Column(
          children: [
            // Quick Question Chips
            SizedBox(
              height: 46,
              child: ListView.separated(
                padding: const EdgeInsets.symmetric(horizontal: 14),
                scrollDirection: Axis.horizontal,
                itemCount: _quickQuestions.length,
                separatorBuilder: (_, __) => const SizedBox(width: 8),
                itemBuilder: (_, i) => ActionChip(
                  backgroundColor: ClinicColors.secondaryBg,
                  side: const BorderSide(color: ClinicColors.border),
                  label: Text(
                    _quickQuestions[i],
                    style: const TextStyle(
                      fontSize: 12.5,
                      fontWeight: FontWeight.w600,
                      color: ClinicColors.text,
                    ),
                  ),
                  onPressed: () => _send(_quickQuestions[i]),
                ),
              ),
            ),
            const Divider(height: 12, color: ClinicColors.border),
            // Chat Messages
            Expanded(
              child: ListView.builder(
                controller: _scrollCtrl,
                padding: const EdgeInsets.all(14),
                itemCount: _messages.length,
                itemBuilder: (_, i) {
                  final m = _messages[i];
                  final isUser = m.sender == 'user';
                  return Align(
                    alignment:
                        isUser ? Alignment.centerRight : Alignment.centerLeft,
                    child: Container(
                      margin: const EdgeInsets.only(bottom: 10),
                      padding: const EdgeInsets.all(13),
                      constraints: BoxConstraints(
                        maxWidth: MediaQuery.of(context).size.width * 0.80,
                      ),
                      decoration: BoxDecoration(
                        color: isUser ? ClinicColors.primary : ClinicColors.card,
                        borderRadius: BorderRadius.circular(16),
                        border: isUser
                            ? null
                            : Border.all(color: ClinicColors.border),
                      ),
                      child: Text(
                        m.text,
                        style: GoogleFonts.inter(
                          fontSize: 14,
                          height: 1.4,
                          color: isUser ? Colors.white : ClinicColors.text,
                        ),
                      ),
                    ),
                  );
                },
              ),
            ),
            // Input bar
            Container(
              padding: const EdgeInsets.fromLTRB(12, 8, 12, 10),
              color: ClinicColors.card,
              child: Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: _inputCtrl,
                      onSubmitted: _send,
                      decoration: InputDecoration(
                        hintText: s.ta
                            ? 'இந்த செயலியைப் பற்றிக் கேளுங்கள்...'
                            : 'Ask about this app...',
                        isDense: true,
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  IconButton.filled(
                    style: IconButton.styleFrom(
                      backgroundColor: ClinicColors.primary,
                      foregroundColor: Colors.white,
                    ),
                    onPressed: () => _send(_inputCtrl.text),
                    icon: const Icon(Icons.send),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ChatMsg {
  final String sender;
  final String text;
  const _ChatMsg({required this.sender, required this.text});
}
