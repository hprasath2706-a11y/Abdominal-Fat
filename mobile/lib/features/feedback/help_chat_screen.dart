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

  static const List<String> _quickQuestions = [
    'How does photo calculation work?',
    'Are my photos uploaded?',
    'What do WHtR colours mean?',
    'How does Guest limit work?',
    'How to use Manual Tape Mode?',
    'What is in the PDF report?',
  ];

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
        _messages.add(const _ChatMsg(
          sender: 'bot',
          text:
              'Hi! I am the offline WHtR Help Assistant. Tap a quick question below or type your own question. (Chat history stays on your phone only.)',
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
    if (s.contains('photo') && (s.contains('upload') || s.contains('privacy') || s.contains('save') || s.contains('server'))) {
      return 'Photos NEVER leave your phone. They are processed on-device only and deleted automatically after sharing your PDF or ending the session.';
    }
    if (s.contains('calculat') || s.contains('formula') || s.contains('work') || s.contains('ellipse') || s.contains('pixel')) {
      return 'Front photo gives waist width (w_front) & body height (h_body) in pixels; Side photo gives waist depth (w_side). Using the oval (ellipse) perimeter formula, Waist (px) / Height (px) gives your WHtR—so camera distance cancels out! (Labeled as an unvalidated prototype.)';
    }
    if (s.contains('colour') || s.contains('color') || s.contains('band') || s.contains('mean') || s.contains('risk') || s.contains('nice')) {
      return 'NICE NG246 WHtR Bands:\n• < 0.40: Below range (Grey)\n• 0.40 to < 0.50: Healthy (Green)\n• 0.50 to < 0.60: Increased risk (Amber)\n• >= 0.60: High risk (Red)\n• BMI >= 35: Always advises consulting a doctor.';
    }
    if (s.contains('guest') || s.contains('limit') || s.contains('free') || s.contains('login')) {
      return 'Guests get 1 free check. To save your history and do more checks, sign in or register using Email & Password or Google Login.';
    }
    if (s.contains('tape') || s.contains('manual')) {
      return 'On the Participant Details screen, tap "Use Manual Tape Mode Instead". Measure waist midway between the lowest rib and hip bone (cm) plus standing height (cm).';
    }
    if (s.contains('pdf') || s.contains('report')) {
      return 'The on-device PDF report includes Name, Age, Gender, Category, Date/Time, Live Front Photo (if consented), WHtR, Colour & Band, Advice, Estimated Waist (if height), and BMI (if height & weight).';
    }
    return 'I can help with: photo calculation, privacy (zero photo uploads), NICE NG246 WHtR bands, Guest limit, Manual Tape Mode, and PDF reports. Try tapping one of the quick questions!';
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
            tooltip: 'Clear Local Chat',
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
                      decoration: const InputDecoration(
                        hintText: 'Ask about this app...',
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
