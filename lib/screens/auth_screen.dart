import 'dart:async';
import 'package:flutter/material.dart';
import 'package:font_awesome_flutter/font_awesome_flutter.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../services/auth_service.dart';
import 'home_screen.dart';

class AuthScreen extends StatefulWidget {
  const AuthScreen({super.key});

  @override
  State<AuthScreen> createState() => _AuthScreenState();
}

class _AuthScreenState extends State<AuthScreen>
    with SingleTickerProviderStateMixin {
  // ── Mode ───────────────────────────────────────────────────────────────────
  bool _isLogin = true;

  // ── Controllers ────────────────────────────────────────────────────────────
  final _nameCtrl     = TextEditingController();
  final _emailCtrl    = TextEditingController();
  final _passCtrl     = TextEditingController();
  final _formKey      = GlobalKey<FormState>();

  // ── State ──────────────────────────────────────────────────────────────────
  bool   _loading      = false;
  bool   _showPassword = false;
  String? _errorMsg;

  // ── Animation ──────────────────────────────────────────────────────────────
  late final AnimationController _animCtrl;
  late final Animation<double>   _fadeAnim;

  // ── Auth state listener ────────────────────────────────────────────────────
  late final StreamSubscription<User?> _authSub;

  static const Color _primary = Color(0xFF003B36);
  static const Color _accent  = Color(0xFF4DB6AC);

  @override
  void initState() {
    super.initState();
    _animCtrl = AnimationController(
        vsync: this, duration: const Duration(milliseconds: 400));
    _fadeAnim = CurvedAnimation(parent: _animCtrl, curve: Curves.easeIn);
    _animCtrl.forward();

    // Listen to Firebase auth state — navigate as soon as login is confirmed,
    // even if reCAPTCHA takes longer than our timeout (WiFi slow networks).
    // NOTE: Do NOT clearCache here — it wipes the name saved during signup
    // before the Profile screen has a chance to read it. Cache is cleared
    // on logout (in drawer / profile screen).
    _authSub = FirebaseAuth.instance.authStateChanges().listen((user) {
      if (user != null && mounted) {
        Navigator.of(context).pushReplacement(
          PageRouteBuilder(
            pageBuilder:        (_, __, ___) => const HomeScreen(),
            transitionsBuilder: (_, anim, __, child) =>
                FadeTransition(opacity: anim, child: child),
            transitionDuration: const Duration(milliseconds: 500),
          ),
        );
      }
    });
  }

  @override
  void dispose() {
    _authSub.cancel();
    _nameCtrl.dispose();
    _emailCtrl.dispose();
    _passCtrl.dispose();
    _animCtrl.dispose();
    super.dispose();
  }

  // ── Toggle between Login / Sign Up ────────────────────────────────────────
  void _toggle() {
    setState(() {
      _isLogin  = !_isLogin;
      _errorMsg = null;
    });
    _animCtrl.forward(from: 0);
  }

  // ── Submit ────────────────────────────────────────────────────────────────
  Future<void> _submit() async {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    setState(() { _loading = true; _errorMsg = null; });

    String? error;
    if (_isLogin) {
      error = await AuthService.signIn(
        email:    _emailCtrl.text,
        password: _passCtrl.text,
      );
    } else {
      error = await AuthService.signUp(
        name:     _nameCtrl.text,
        email:    _emailCtrl.text,
        password: _passCtrl.text,
      );
    }

    if (!mounted) return;

    if (error != null) {
      setState(() { _loading = false; _errorMsg = error; });
    } else {
      Navigator.of(context).pushReplacement(
        PageRouteBuilder(
          pageBuilder:        (_, __, ___) => const HomeScreen(),
          transitionsBuilder: (_, anim, __, child) =>
              FadeTransition(opacity: anim, child: child),
          transitionDuration: const Duration(milliseconds: 500),
        ),
      );
    }
  }

  // ── Forgot Password ───────────────────────────────────────────────────────
  Future<void> _forgotPassword() async {
    if (_emailCtrl.text.trim().isEmpty) {
      setState(() => _errorMsg = 'Enter your email above first.');
      return;
    }
    // Show loading while waiting
    setState(() { _loading = true; _errorMsg = null; });
    final error = await AuthService.sendPasswordReset(_emailCtrl.text);
    if (!mounted) return;
    setState(() => _loading = false);
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(error ?? 'Password reset email sent! Check your inbox.'),
        backgroundColor: error != null ? Colors.red : _primary,
        behavior: SnackBarBehavior.floating,
        duration: const Duration(seconds: 4),
      ),
    );
  }

  // ── Build ─────────────────────────────────────────────────────────────────
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _primary,
      resizeToAvoidBottomInset: false, // keyboard won't crush the layout
      body: Column(
        children: [
          // ── Header (dark teal) ─────────────────────────────────────────────
          Expanded(
            flex: 2,
            child: SafeArea(
              child: Center(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Container(
                      width: 80,
                      height: 80,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: Colors.white.withOpacity(0.12),
                        border: Border.all(
                          color: _accent.withOpacity(0.6), width: 2),
                        boxShadow: [BoxShadow(
                          color: _accent.withOpacity(0.3),
                          blurRadius: 24, spreadRadius: 2,
                        )],
                      ),
                      child: const FaIcon(
                        FontAwesomeIcons.bus,
                        size: 36, color: Colors.white,
                      ),
                    ),
                    const SizedBox(height: 16),
                    RichText(
                      text: const TextSpan(children: [
                        TextSpan(
                          text: 'BusEase',
                          style: TextStyle(
                            fontSize: 30, fontWeight: FontWeight.w900,
                            color: Colors.white, letterSpacing: 0.5),
                        ),
                        TextSpan(
                          text: 'PK',
                          style: TextStyle(
                            fontSize: 30, fontWeight: FontWeight.w900,
                            color: _accent, letterSpacing: 0.5),
                        ),
                      ]),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      'LAHORE TRANSIT PLANNER',
                      style: TextStyle(
                        fontSize: 10, letterSpacing: 3,
                        color: Colors.white.withOpacity(0.55),
                        fontWeight: FontWeight.w500),
                    ),
                  ],
                ),
              ),
            ),
          ),

          // ── Form card (white) ──────────────────────────────────────────────
          Expanded(
            flex: 5,
            child: Container(
              width: double.infinity,
              decoration: const BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.vertical(top: Radius.circular(32)),
              ),
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(24, 32, 24, 24),
                child: FadeTransition(
                  opacity: _fadeAnim,
                  child: Form(
                    key: _formKey,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        // Title
                        Text(
                          _isLogin ? 'Welcome Back!' : 'Create Account',
                          style: const TextStyle(
                            fontSize: 24, fontWeight: FontWeight.w800,
                            color: _primary),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          _isLogin
                              ? 'Sign in to access your saved journeys'
                              : 'Join BusEasePK to save your favourite routes',
                          style: TextStyle(
                            fontSize: 13, color: Colors.grey[600]),
                        ),
                        const SizedBox(height: 28),

                        // ── Name (sign up only) ────────────────────────────
                        if (!_isLogin) ...[
                          _field(
                            controller: _nameCtrl,
                            label: 'Full Name',
                            icon: Icons.person_outline,
                            validator: (v) => (v?.trim().isEmpty ?? true)
                                ? 'Please enter your name' : null,
                          ),
                          const SizedBox(height: 16),
                        ],

                        // ── Email ──────────────────────────────────────────
                        _field(
                          controller: _emailCtrl,
                          label: 'Email Address',
                          icon: Icons.email_outlined,
                          keyboardType: TextInputType.emailAddress,
                          validator: (v) {
                            if (v == null || v.trim().isEmpty) {
                              return 'Please enter your email';
                            }
                            if (!v.contains('@') || !v.contains('.')) {
                              return 'Please enter a valid email';
                            }
                            return null;
                          },
                        ),
                        const SizedBox(height: 16),

                        // ── Password ───────────────────────────────────────
                        _field(
                          controller: _passCtrl,
                          label: 'Password',
                          icon: Icons.lock_outline,
                          obscure: !_showPassword,
                          suffix: IconButton(
                            icon: Icon(
                              _showPassword
                                  ? Icons.visibility_off_outlined
                                  : Icons.visibility_outlined,
                              color: Colors.grey[500], size: 20,
                            ),
                            onPressed: () =>
                                setState(() => _showPassword = !_showPassword),
                          ),
                          validator: (v) {
                            if (v == null || v.isEmpty) {
                              return 'Please enter your password';
                            }
                            if (!_isLogin && v.length < 6) {
                              return 'Password must be at least 6 characters';
                            }
                            return null;
                          },
                        ),

                        // ── Forgot password ────────────────────────────────
                        if (_isLogin) ...[
                          Align(
                            alignment: Alignment.centerRight,
                            child: TextButton(
                              onPressed: _forgotPassword,
                              style: TextButton.styleFrom(
                                  padding: EdgeInsets.zero),
                              child: const Text(
                                'Forgot Password?',
                                style: TextStyle(
                                    color: _accent, fontSize: 13),
                              ),
                            ),
                          ),
                        ] else
                          const SizedBox(height: 20),

                        // ── Error message ──────────────────────────────────
                        if (_errorMsg != null) ...[
                          Container(
                            width: double.infinity,
                            padding: const EdgeInsets.symmetric(
                                horizontal: 14, vertical: 10),
                            decoration: BoxDecoration(
                              color: Colors.red[50],
                              borderRadius: BorderRadius.circular(10),
                              border: Border.all(color: Colors.red[200]!),
                            ),
                            child: Row(children: [
                              const Icon(Icons.error_outline,
                                  color: Colors.red, size: 18),
                              const SizedBox(width: 8),
                              Expanded(
                                child: Text(
                                  _errorMsg!,
                                  style: const TextStyle(
                                      color: Colors.red, fontSize: 13),
                                ),
                              ),
                            ]),
                          ),
                          const SizedBox(height: 16),
                        ],

                        // ── Submit button ──────────────────────────────────
                        SizedBox(
                          width: double.infinity,
                          height: 52,
                          child: ElevatedButton(
                            onPressed: _loading ? () {} : _submit,
                            style: ElevatedButton.styleFrom(
                              backgroundColor: _primary,
                              disabledBackgroundColor: _primary,
                              foregroundColor: Colors.white,
                              disabledForegroundColor: Colors.white,
                              shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(14)),
                              elevation: 2,
                            ),
                            child: _loading
                                ? Row(
                                    mainAxisAlignment: MainAxisAlignment.center,
                                    children: [
                                      const SizedBox(
                                        width: 18, height: 18,
                                        child: CircularProgressIndicator(
                                          strokeWidth: 2.5,
                                          valueColor: AlwaysStoppedAnimation(
                                              Colors.white),
                                        ),
                                      ),
                                      const SizedBox(width: 12),
                                      Text(
                                        _isLogin ? 'Signing in…' : 'Creating account…',
                                        style: const TextStyle(
                                            fontSize: 16,
                                            fontWeight: FontWeight.w700,
                                            color: Colors.white),
                                      ),
                                    ],
                                  )
                                : Text(
                                    _isLogin ? 'Sign In' : 'Create Account',
                                    style: const TextStyle(
                                        fontSize: 16,
                                        fontWeight: FontWeight.w700),
                                  ),
                          ),
                        ),

                        const SizedBox(height: 24),

                        // ── Toggle mode ────────────────────────────────────
                        Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Text(
                              _isLogin
                                  ? "Don't have an account? "
                                  : "Already have an account? ",
                              style: TextStyle(
                                  color: Colors.grey[600], fontSize: 14),
                            ),
                            GestureDetector(
                              onTap: _toggle,
                              child: Text(
                                _isLogin ? 'Sign Up' : 'Sign In',
                                style: const TextStyle(
                                  color: _primary,
                                  fontSize: 14,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  // ── Reusable field widget ─────────────────────────────────────────────────
  Widget _field({
    required TextEditingController controller,
    required String label,
    required IconData icon,
    bool obscure = false,
    TextInputType? keyboardType,
    Widget? suffix,
    String? Function(String?)? validator,
  }) {
    return TextFormField(
      controller:   controller,
      obscureText:  obscure,
      keyboardType: keyboardType,
      validator:    validator,
      style: const TextStyle(fontSize: 15),
      decoration: InputDecoration(
        labelText:     label,
        labelStyle:    TextStyle(color: Colors.grey[600], fontSize: 14),
        prefixIcon:    Icon(icon, color: _accent, size: 20),
        suffixIcon:    suffix,
        filled:        true,
        fillColor:     const Color(0xFFF5F7F7),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide:   BorderSide.none,
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide:   const BorderSide(color: Color(0xFFE0ECEB), width: 1),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide:   const BorderSide(color: _accent, width: 1.5),
        ),
        errorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide:   const BorderSide(color: Colors.red, width: 1),
        ),
        focusedErrorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide:   const BorderSide(color: Colors.red, width: 1.5),
        ),
        contentPadding: const EdgeInsets.symmetric(
            horizontal: 16, vertical: 14),
      ),
    );
  }
}
