import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../../core/theme.dart';
import '../../data/supabase_service.dart';
import 'welcome_screen.dart';

enum _AuthView { signIn, register, forgotEmail, forgotOtp, forgotNewPass }

class AuthScreen extends StatefulWidget {
  final bool fromGuestLimit;
  const AuthScreen({super.key, this.fromGuestLimit = false});

  @override
  State<AuthScreen> createState() => _AuthScreenState();
}

class _AuthScreenState extends State<AuthScreen> {
  final _firstNameCtrl = TextEditingController();
  final _lastNameCtrl = TextEditingController();
  final _emailCtrl = TextEditingController();
  final _passCtrl = TextEditingController();
  final _confirmCtrl = TextEditingController();
  final _otpCtrl = TextEditingController();

  // Profile fields when signed in
  final _ageCtrl = TextEditingController();
  final _heightCtrl = TextEditingController();
  final _weightCtrl = TextEditingController();
  String _gender = 'male';
  String _category = 'student';
  bool _profileLoaded = false;

  _AuthView _view = _AuthView.signIn;
  bool _obscure = true;
  bool _busy = false;
  bool _awaitingOAuth = false;
  String? _error;
  StreamSubscription<AuthState>? _authSub;

  @override
  void initState() {
    super.initState();
    _syncProfileControllers();
    _authSub = SupabaseService.client.auth.onAuthStateChange.listen((data) {
      final u = data.session?.user;
      if (_awaitingOAuth &&
          data.event == AuthChangeEvent.signedIn &&
          u != null &&
          !u.isAnonymous &&
          mounted) {
        _awaitingOAuth = false;
        _finishAuth();
      }
    });
  }

  void _syncProfileControllers() {
    if (_profileLoaded) return;
    final user = SupabaseService.currentUser;
    if (user == null || user.isAnonymous) return;
    final meta = user.userMetadata ?? {};
    _firstNameCtrl.text = (meta['first_name'] as String?)?.trim() ?? '';
    _lastNameCtrl.text = (meta['last_name'] as String?)?.trim() ?? '';
    _emailCtrl.text = user.email ?? '';
    if (meta['age'] != null) _ageCtrl.text = '${meta['age']}';
    if (meta['gender'] is String) _gender = meta['gender'] as String;
    if (meta['category'] is String) _category = meta['category'] as String;
    if (meta['height_cm'] != null) _heightCtrl.text = '${meta['height_cm']}';
    if (meta['weight_kg'] != null) _weightCtrl.text = '${meta['weight_kg']}';
    _profileLoaded = true;
  }

  @override
  void dispose() {
    _authSub?.cancel();
    _firstNameCtrl.dispose();
    _lastNameCtrl.dispose();
    _emailCtrl.dispose();
    _passCtrl.dispose();
    _confirmCtrl.dispose();
    _otpCtrl.dispose();
    _ageCtrl.dispose();
    _heightCtrl.dispose();
    _weightCtrl.dispose();
    super.dispose();
  }

  Future<void> _saveProfile() async {
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await SupabaseService.saveProfileDetails(
        firstName: _firstNameCtrl.text,
        lastName: _lastNameCtrl.text,
        age: int.tryParse(_ageCtrl.text.trim()),
        gender: _gender,
        category: _category,
        heightCm: double.tryParse(_heightCtrl.text.trim()),
        weightKg: double.tryParse(_weightCtrl.text.trim()),
      );
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Profile saved!')),
        );
      }
    } catch (e) {
      setState(() => _error = 'Could not update profile: $e');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _handleEmailAuth() async {
    final email = _emailCtrl.text.trim();
    final pass = _passCtrl.text;

    if (_view == _AuthView.register && _firstNameCtrl.text.trim().isEmpty) {
      setState(() => _error = 'Please enter your first name.');
      return;
    }
    if (email.isEmpty || !email.contains('@')) {
      setState(() => _error = 'Please enter a valid email address.');
      return;
    }
    if (pass.length < 6) {
      setState(() => _error = 'Password must be at least 6 characters.');
      return;
    }
    if (_view == _AuthView.register && pass != _confirmCtrl.text) {
      setState(() => _error = 'Passwords do not match.');
      return;
    }

    setState(() {
      _busy = true;
      _error = null;
    });

    try {
      if (_view == _AuthView.register) {
        await SupabaseService.signUpWithPassword(
          email,
          pass,
          firstName: _firstNameCtrl.text,
          lastName: _lastNameCtrl.text,
        );
      } else {
        await SupabaseService.signInWithPassword(email, pass);
      }
      if (mounted) _finishAuth();
    } catch (e) {
      setState(() => _error = e.toString().replaceAll('Exception: ', ''));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _handleForgotStep() async {
    final email = _emailCtrl.text.trim();
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      if (_view == _AuthView.forgotEmail) {
        if (email.isEmpty || !email.contains('@')) {
          throw Exception('Enter a valid email address.');
        }
        await SupabaseService.sendPasswordResetOtp(email);
        setState(() => _view = _AuthView.forgotOtp);
      } else if (_view == _AuthView.forgotOtp) {
        if (_otpCtrl.text.trim().length < 6) {
          throw Exception('Enter the 6-digit code sent to your email.');
        }
        await SupabaseService.verifyRecoveryOtp(email, _otpCtrl.text);
        _passCtrl.clear();
        _confirmCtrl.clear();
        setState(() => _view = _AuthView.forgotNewPass);
      } else if (_view == _AuthView.forgotNewPass) {
        if (_passCtrl.text.length < 6) {
          throw Exception('Password must be at least 6 characters.');
        }
        if (_passCtrl.text != _confirmCtrl.text) {
          throw Exception('Passwords do not match.');
        }
        await SupabaseService.updatePassword(_passCtrl.text);
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Password updated successfully!')),
          );
          _finishAuth();
        }
      }
    } catch (e) {
      setState(() => _error = e.toString().replaceAll('Exception: ', ''));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _handleGoogleSignIn() async {
    setState(() {
      _busy = true;
      _awaitingOAuth = true;
      _error = null;
    });
    try {
      await SupabaseService.signInWithGoogle();
    } catch (e) {
      _awaitingOAuth = false;
      if (mounted) setState(() => _error = 'Google sign-in failed: $e');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  void _finishAuth() {
    if (widget.fromGuestLimit) {
      Navigator.pop(context, true);
      return;
    }
    Navigator.pushAndRemoveUntil(
      context,
      MaterialPageRoute(builder: (_) => const WelcomeScreen()),
      (route) => false,
    );
  }

  Future<void> _confirmDeleteAccount() async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Delete Account & Data?'),
        content: const Text(
          'This permanently deletes your account, screening history, and feedback. This cannot be undone.',
        ),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text('Cancel')),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            style: TextButton.styleFrom(foregroundColor: ClinicColors.highRisk),
            child: const Text('Delete Permanently'),
          ),
        ],
      ),
    );

    if (ok == true) {
      setState(() => _busy = true);
      try {
        await SupabaseService.deleteAccount();
        if (mounted) Navigator.pop(context, true);
      } catch (e) {
        setState(() => _error = e.toString());
      } finally {
        if (mounted) setState(() => _busy = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final user = SupabaseService.currentUser;
    final isSignedIn =
        user != null && !user.isAnonymous && _view != _AuthView.forgotNewPass;
    if (isSignedIn) _syncProfileControllers();

    final firstName = _firstNameCtrl.text.trim();
    final emailStr = (user?.email ?? '').trim();
    final displayLetter = firstName.isNotEmpty
        ? firstName[0].toUpperCase()
        : (emailStr.isNotEmpty ? emailStr[0].toUpperCase() : 'U');

    String title = 'Sign In';
    if (isSignedIn) {
      title = 'Account & Profile';
    } else if (_view == _AuthView.register) {
      title = 'Create Account';
    } else if (_view == _AuthView.forgotEmail ||
        _view == _AuthView.forgotOtp ||
        _view == _AuthView.forgotNewPass) {
      title = 'Reset Password';
    }

    return Scaffold(
      backgroundColor: Colors.transparent,
      appBar: AppBar(title: Text(title)),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(20),
          child: isSignedIn
              ? _buildProfileSettings(user, displayLetter)
              : _buildAuthCard(context),
        ),
      ),
    );
  }

  Widget _buildProfileSettings(dynamic user, String displayLetter) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Container(
          padding: const EdgeInsets.all(18),
          decoration: BoxDecoration(
            color: ClinicColors.card,
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: ClinicColors.border),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  CircleAvatar(
                    radius: 26,
                    backgroundColor: ClinicColors.primary,
                    child: Text(
                      displayLetter,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 20,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          '${_firstNameCtrl.text} ${_lastNameCtrl.text}'
                                  .trim()
                                  .isEmpty
                              ? 'My Profile'
                              : '${_firstNameCtrl.text} ${_lastNameCtrl.text}'
                                  .trim(),
                          style: const TextStyle(
                              fontWeight: FontWeight.w700, fontSize: 17),
                        ),
                        Text(
                          user.email ?? '',
                          style: const TextStyle(
                              fontSize: 13.5, color: ClinicColors.textMuted),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const Divider(height: 24),
              Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: _firstNameCtrl,
                      decoration: const InputDecoration(labelText: 'First Name'),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: TextField(
                      controller: _lastNameCtrl,
                      decoration: const InputDecoration(labelText: 'Last Name'),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              TextField(
                controller: _emailCtrl,
                enabled: false,
                decoration: const InputDecoration(
                  labelText: 'Email (cannot be changed)',
                  prefixIcon: Icon(Icons.lock_outline, size: 18),
                ),
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    flex: 2,
                    child: TextField(
                      controller: _ageCtrl,
                      keyboardType: TextInputType.number,
                      inputFormatters: [
                        FilteringTextInputFormatter.digitsOnly,
                        LengthLimitingTextInputFormatter(3),
                      ],
                      decoration: const InputDecoration(
                        labelText: 'Age',
                        suffixText: 'yrs',
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    flex: 3,
                    child: DropdownButtonFormField<String>(
                      value: _gender,
                      isExpanded: true,
                      decoration: const InputDecoration(labelText: 'Gender'),
                      items: const [
                        DropdownMenuItem(value: 'male', child: Text('Male')),
                        DropdownMenuItem(value: 'female', child: Text('Female')),
                        DropdownMenuItem(value: 'other', child: Text('Other')),
                        DropdownMenuItem(
                            value: 'prefer_not_to_say',
                            child: Text('Prefer not to say',
                                overflow: TextOverflow.ellipsis)),
                      ],
                      onChanged: (v) => setState(() => _gender = v ?? 'male'),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              DropdownButtonFormField<String>(
                value: _category,
                isExpanded: true,
                decoration: const InputDecoration(labelText: 'Category'),
                items: const [
                  DropdownMenuItem(value: 'student', child: Text('Student')),
                  DropdownMenuItem(value: 'staff', child: Text('Staff')),
                  DropdownMenuItem(value: 'visitor', child: Text('Visitor')),
                ],
                onChanged: (v) => setState(() => _category = v ?? 'student'),
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: _heightCtrl,
                      keyboardType:
                          const TextInputType.numberWithOptions(decimal: true),
                      inputFormatters: [
                        FilteringTextInputFormatter.allow(
                            RegExp(r'^\d{0,3}(\.\d{0,1})?')),
                      ],
                      decoration: const InputDecoration(
                        labelText: 'Height',
                        suffixText: 'cm',
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: TextField(
                      controller: _weightCtrl,
                      keyboardType:
                          const TextInputType.numberWithOptions(decimal: true),
                      inputFormatters: [
                        FilteringTextInputFormatter.allow(
                            RegExp(r'^\d{0,3}(\.\d{0,1})?')),
                      ],
                      decoration: const InputDecoration(
                        labelText: 'Weight',
                        suffixText: 'kg',
                      ),
                    ),
                  ),
                ],
              ),
              if (_error != null) ...[
                const SizedBox(height: 10),
                Text(_error!,
                    style: const TextStyle(color: ClinicColors.highRisk)),
              ],
              const SizedBox(height: 16),
              ElevatedButton(
                onPressed: _busy ? null : _saveProfile,
                child: _busy
                    ? const SizedBox(
                        height: 22,
                        width: 22,
                        child: CircularProgressIndicator(
                            color: Colors.white, strokeWidth: 2),
                      )
                    : const Text('Save Profile'),
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),
        OutlinedButton(
          onPressed: _busy
              ? null
              : () async {
                  await SupabaseService.signOut();
                  if (mounted) Navigator.pop(context);
                },
          style: OutlinedButton.styleFrom(
            minimumSize: const Size(double.infinity, 48),
            shape:
                RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
          ),
          child: const Text('Sign Out'),
        ),
        const SizedBox(height: 12),
        OutlinedButton(
          onPressed: _busy ? null : _confirmDeleteAccount,
          style: OutlinedButton.styleFrom(
            minimumSize: const Size(double.infinity, 48),
            shape:
                RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
            foregroundColor: ClinicColors.highRisk,
            side: const BorderSide(color: ClinicColors.highRisk),
          ),
          child: const Text('Delete My Account & Data'),
        ),
      ],
    );
  }

  Widget _buildAuthCard(BuildContext context) {
    final isForgot = _view == _AuthView.forgotEmail ||
        _view == _AuthView.forgotOtp ||
        _view == _AuthView.forgotNewPass;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (widget.fromGuestLimit && !isForgot)
          Container(
            margin: const EdgeInsets.only(bottom: 16),
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: ClinicColors.secondaryBg,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: ClinicColors.accent),
            ),
            child: const Text(
              'You used your 1 free guest check. Sign in or create an account to save your result.',
            ),
          ),
        Container(
          padding: const EdgeInsets.all(22),
          decoration: BoxDecoration(
            color: ClinicColors.card,
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: ClinicColors.border),
          ),
          child: isForgot ? _buildForgotContent() : _buildLoginOrRegister(),
        ),
        const SizedBox(height: 14),
        TextButton(
          onPressed: () => setState(() {
            if (isForgot) {
              _view = _AuthView.signIn;
            } else {
              _view = _view == _AuthView.register
                  ? _AuthView.signIn
                  : _AuthView.register;
            }
            _error = null;
          }),
          child: Text(
            isForgot
                ? 'Back to Sign In'
                : (_view == _AuthView.register
                    ? 'Already have an account? Sign In'
                    : "Don't have an account? Register"),
            style: const TextStyle(fontWeight: FontWeight.w700),
          ),
        ),
      ],
    );
  }

  Widget _buildLoginOrRegister() {
    final isRegister = _view == _AuthView.register;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          isRegister ? 'Register a New Account' : 'Welcome Back',
          style: Theme.of(context).textTheme.titleLarge,
        ),
        const SizedBox(height: 4),
        Text(
          isRegister
              ? 'Save your screenings and view your WHtR trend.'
              : 'Sign in to access your history or Team Mode.',
          style: const TextStyle(fontSize: 14, color: ClinicColors.textMuted),
        ),
        const SizedBox(height: 18),
        if (isRegister) ...[
          Row(
            children: [
              Expanded(
                child: TextField(
                  controller: _firstNameCtrl,
                  decoration: const InputDecoration(labelText: 'First Name'),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: TextField(
                  controller: _lastNameCtrl,
                  decoration: const InputDecoration(labelText: 'Last Name'),
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
        ],
        TextField(
          controller: _emailCtrl,
          keyboardType: TextInputType.emailAddress,
          decoration: const InputDecoration(
            labelText: 'Email Address',
            prefixIcon: Icon(Icons.email_outlined),
          ),
        ),
        const SizedBox(height: 14),
        TextField(
          controller: _passCtrl,
          obscureText: _obscure,
          decoration: InputDecoration(
            labelText: 'Password',
            prefixIcon: const Icon(Icons.lock_outline),
            suffixIcon: IconButton(
              icon: Icon(_obscure ? Icons.visibility_off : Icons.visibility),
              onPressed: () => setState(() => _obscure = !_obscure),
            ),
          ),
        ),
        if (!isRegister)
          Align(
            alignment: Alignment.centerRight,
            child: TextButton(
              onPressed: () => setState(() {
                _view = _AuthView.forgotEmail;
                _error = null;
              }),
              child: const Text('Forgot Password?'),
            ),
          ),
        if (isRegister) ...[
          const SizedBox(height: 14),
          TextField(
            controller: _confirmCtrl,
            obscureText: _obscure,
            decoration: const InputDecoration(
              labelText: 'Confirm Password',
              prefixIcon: Icon(Icons.lock_reset),
            ),
          ),
          const SizedBox(height: 14),
        ],
        if (_error != null) ...[
          const SizedBox(height: 6),
          Text(_error!,
              style: const TextStyle(color: ClinicColors.highRisk, fontSize: 14)),
          const SizedBox(height: 8),
        ],
        ElevatedButton(
          onPressed: _busy ? null : _handleEmailAuth,
          child: _busy
              ? const SizedBox(
                  height: 22,
                  width: 22,
                  child: CircularProgressIndicator(
                      color: Colors.white, strokeWidth: 2),
                )
              : Text(isRegister ? 'Create Account' : 'Sign In'),
        ),
        const SizedBox(height: 14),
        const Row(
          children: [
            Expanded(child: Divider()),
            Padding(
              padding: EdgeInsets.symmetric(horizontal: 10),
              child: Text('OR', style: TextStyle(fontSize: 13)),
            ),
            Expanded(child: Divider()),
          ],
        ),
        const SizedBox(height: 14),
        OutlinedButton.icon(
          onPressed: _busy ? null : _handleGoogleSignIn,
          style: OutlinedButton.styleFrom(
            backgroundColor: Colors.white,
            foregroundColor: const Color(0xFF1F1F1F),
            minimumSize: const Size(double.infinity, 50),
            shape:
                RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
            side: const BorderSide(color: Color(0xFFDADCE0)),
          ),
          icon: SizedBox(
            width: 22,
            height: 22,
            child: CustomPaint(painter: _GoogleLogoPainter()),
          ),
          label: const Text(
            'Continue with Google',
            style: TextStyle(
              fontWeight: FontWeight.w600,
              color: Color(0xFF1F1F1F),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildForgotContent() {
    String subtitle = 'Enter your registered email to receive a 6-digit code.';
    String btnText = 'Send Verification Code';
    if (_view == _AuthView.forgotOtp) {
      subtitle = 'Enter the 6-digit code sent to ${_emailCtrl.text.trim()}.';
      btnText = 'Verify Code';
    } else if (_view == _AuthView.forgotNewPass) {
      subtitle = 'Enter your new password below.';
      btnText = 'Update Password';
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text('Forgot Password', style: Theme.of(context).textTheme.titleLarge),
        const SizedBox(height: 6),
        Text(subtitle,
            style: const TextStyle(fontSize: 14, color: ClinicColors.textMuted)),
        const SizedBox(height: 16),
        if (_view == _AuthView.forgotEmail)
          TextField(
            controller: _emailCtrl,
            keyboardType: TextInputType.emailAddress,
            decoration: const InputDecoration(
              labelText: 'Email Address',
              prefixIcon: Icon(Icons.email_outlined),
            ),
          ),
        if (_view == _AuthView.forgotOtp)
          TextField(
            controller: _otpCtrl,
            keyboardType: TextInputType.number,
            inputFormatters: [
              FilteringTextInputFormatter.digitsOnly,
              LengthLimitingTextInputFormatter(6),
            ],
            decoration: const InputDecoration(
              labelText: '6-Digit Verification Code',
              prefixIcon: Icon(Icons.verified_outlined),
            ),
          ),
        if (_view == _AuthView.forgotNewPass) ...[
          TextField(
            controller: _passCtrl,
            obscureText: _obscure,
            decoration: InputDecoration(
              labelText: 'New Password',
              prefixIcon: const Icon(Icons.lock_outline),
              suffixIcon: IconButton(
                icon: Icon(_obscure ? Icons.visibility_off : Icons.visibility),
                onPressed: () => setState(() => _obscure = !_obscure),
              ),
            ),
          ),
          const SizedBox(height: 14),
          TextField(
            controller: _confirmCtrl,
            obscureText: _obscure,
            decoration: const InputDecoration(
              labelText: 'Confirm New Password',
              prefixIcon: Icon(Icons.lock_reset),
            ),
          ),
        ],
        if (_error != null) ...[
          const SizedBox(height: 12),
          Text(_error!,
              style: const TextStyle(color: ClinicColors.highRisk, fontSize: 14)),
        ],
        const SizedBox(height: 18),
        ElevatedButton(
          onPressed: _busy ? null : _handleForgotStep,
          child: _busy
              ? const SizedBox(
                  height: 22,
                  width: 22,
                  child: CircularProgressIndicator(
                      color: Colors.white, strokeWidth: 2),
                )
              : Text(btnText),
        ),
      ],
    );
  }
}

class _GoogleLogoPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    final rect = Rect.fromLTWH(w * 0.08, h * 0.08, w * 0.84, h * 0.84);
    final stroke = w * 0.2;

    Paint arcPaint(Color c) => Paint()
      ..color = c
      ..style = PaintingStyle.stroke
      ..strokeWidth = stroke
      ..strokeCap = StrokeCap.butt;

    canvas.drawArc(rect, -2.55, 1.85, false, arcPaint(const Color(0xFFEA4335)));
    canvas.drawArc(rect, 2.55, 1.25, false, arcPaint(const Color(0xFFFBBC05)));
    canvas.drawArc(rect, 0.72, 1.85, false, arcPaint(const Color(0xFF34A853)));
    canvas.drawArc(rect, -0.15, 0.92, false, arcPaint(const Color(0xFF4285F4)));

    canvas.drawLine(
      Offset(w * 0.50, h * 0.50),
      Offset(w * 0.90, h * 0.50),
      Paint()
        ..color = const Color(0xFF4285F4)
        ..strokeWidth = stroke
        ..strokeCap = StrokeCap.butt,
    );
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
