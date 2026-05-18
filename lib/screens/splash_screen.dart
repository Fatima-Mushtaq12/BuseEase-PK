import 'package:flutter/material.dart';
import 'package:font_awesome_flutter/font_awesome_flutter.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter_native_splash/flutter_native_splash.dart';
import 'home_screen.dart';
import 'auth_screen.dart';

class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen>
    with TickerProviderStateMixin {
  // ── Animation controllers ──────────────────────────────────────────────────
  late final AnimationController _busCtrl;   // bus slides in from left
  late final AnimationController _textCtrl;  // name + tagline fade/rise
  late final AnimationController _pulseCtrl; // glow ring breathes
  late final AnimationController _dotsCtrl;  // loading dots

  // ── Animations ─────────────────────────────────────────────────────────────
  late final Animation<Offset> _busSlide;
  late final Animation<double>  _busFade;
  late final Animation<double>  _textFade;
  late final Animation<Offset>  _textSlide;
  late final Animation<double>  _pulse;
  late final Animation<double>  _dotsFade;

  // Colours
  static const Color _bg      = Color(0xFF003B36);
  static const Color _accent  = Color(0xFF4DB6AC);
  static const Color _accentD = Color(0xFF00796B);

  @override
  void initState() {
    super.initState();
    // Remove native splash only after the first frame is fully painted —
    // addPostFrameCallback guarantees no gap between native splash and Flutter UI
    WidgetsBinding.instance.addPostFrameCallback((_) {
      FlutterNativeSplash.remove();
    });

    // Bus: slides in from left over 900 ms
    _busCtrl = AnimationController(
        vsync: this, duration: const Duration(milliseconds: 900));
    _busSlide = Tween<Offset>(
            begin: const Offset(-2.5, 0), end: Offset.zero)
        .animate(
            CurvedAnimation(parent: _busCtrl, curve: Curves.easeOutCubic));
    _busFade = CurvedAnimation(parent: _busCtrl, curve: Curves.easeIn);

    // Text: fades + rises 700 ms, starts after bus lands
    _textCtrl = AnimationController(
        vsync: this, duration: const Duration(milliseconds: 700));
    _textFade  = CurvedAnimation(parent: _textCtrl, curve: Curves.easeIn);
    _textSlide = Tween<Offset>(
            begin: const Offset(0, 0.35), end: Offset.zero)
        .animate(
            CurvedAnimation(parent: _textCtrl, curve: Curves.easeOutCubic));

    // Glow ring pulses forever
    _pulseCtrl = AnimationController(
        vsync: this, duration: const Duration(milliseconds: 1600))
      ..repeat(reverse: true);
    _pulse = Tween<double>(begin: 1.0, end: 1.12).animate(
        CurvedAnimation(parent: _pulseCtrl, curve: Curves.easeInOut));

    // Dots fade in after text
    _dotsCtrl = AnimationController(
        vsync: this, duration: const Duration(milliseconds: 400));
    _dotsFade = CurvedAnimation(parent: _dotsCtrl, curve: Curves.easeIn);

    // ── Sequence ──────────────────────────────────────────────────────────────
    _busCtrl.forward().then((_) {
      if (!mounted) return;
      _textCtrl.forward().then((_) {
        if (!mounted) return;
        _dotsCtrl.forward();
      });
    });

    // Navigate based on auth state after 3.2 s
    Future.delayed(const Duration(milliseconds: 3200), () {
      if (!mounted) return;
      final isLoggedIn = FirebaseAuth.instance.currentUser != null;
      Navigator.of(context).pushReplacement(
        PageRouteBuilder(
          pageBuilder:        (_, __, ___) =>
              isLoggedIn ? const HomeScreen() : const AuthScreen(),
          transitionsBuilder: (_, anim, __, child) =>
              FadeTransition(opacity: anim, child: child),
          transitionDuration: const Duration(milliseconds: 600),
        ),
      );
    });
  }

  @override
  void dispose() {
    _busCtrl.dispose();
    _textCtrl.dispose();
    _pulseCtrl.dispose();
    _dotsCtrl.dispose();
    super.dispose();
  }

  // ── Build ──────────────────────────────────────────────────────────────────
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _bg,
      body: Stack(
        children: [
          // ── Decorative background ──────────────────────────────────────────
          const Positioned.fill(child: _BackgroundPainterWidget()),

          // ── Main centred content ───────────────────────────────────────────
          Center(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                // ── Bus icon ─────────────────────────────────────────────────
                FadeTransition(
                  opacity: _busFade,
                  child: SlideTransition(
                    position: _busSlide,
                    child: ScaleTransition(
                      scale: _pulse,
                      child: Container(
                        width: 116,
                        height: 116,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          gradient: RadialGradient(colors: [
                            _accent.withOpacity(0.18),
                            _bg.withOpacity(0.0),
                          ]),
                          border: Border.all(
                            color: _accent.withOpacity(0.55),
                            width: 2.5,
                          ),
                          boxShadow: [
                            BoxShadow(
                              color: _accent.withOpacity(0.35),
                              blurRadius: 36,
                              spreadRadius: 4,
                            ),
                          ],
                        ),
                        child: const FaIcon(
                          FontAwesomeIcons.bus,
                          size: 52,
                          color: Colors.white,
                        ),
                      ),
                    ),
                  ),
                ),

                const SizedBox(height: 36),

                // ── App name + tagline ────────────────────────────────────────
                FadeTransition(
                  opacity: _textFade,
                  child: SlideTransition(
                    position: _textSlide,
                    child: Column(
                      children: [
                        // "BusEase" white + "PK" teal
                        RichText(
                          text: const TextSpan(
                            children: [
                              TextSpan(
                                text: 'BusEase',
                                style: TextStyle(
                                  fontSize: 44,
                                  fontWeight: FontWeight.w900,
                                  color: Colors.white,
                                  letterSpacing: 0.5,
                                  height: 1,
                                ),
                              ),
                              TextSpan(
                                text: 'PK',
                                style: TextStyle(
                                  fontSize: 44,
                                  fontWeight: FontWeight.w900,
                                  color: _accent,
                                  letterSpacing: 0.5,
                                  height: 1,
                                ),
                              ),
                            ],
                          ),
                        ),

                        const SizedBox(height: 10),

                        // Divider line with dots
                        Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Container(
                              width: 24,
                              height: 1.5,
                              color: _accent.withOpacity(0.5),
                            ),
                            const SizedBox(width: 8),
                            Container(
                              width: 6,
                              height: 6,
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                color: _accent.withOpacity(0.7),
                              ),
                            ),
                            const SizedBox(width: 8),
                            Container(
                              width: 24,
                              height: 1.5,
                              color: _accent.withOpacity(0.5),
                            ),
                          ],
                        ),

                        const SizedBox(height: 10),

                        // Tagline
                        Text(
                          'LAHORE TRANSIT PLANNER',
                          style: TextStyle(
                            fontSize: 11,
                            color: Colors.white.withOpacity(0.55),
                            letterSpacing: 3.5,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),

                const SizedBox(height: 72),

                // ── Loading indicator ─────────────────────────────────────────
                FadeTransition(
                  opacity: _dotsFade,
                  child: Column(
                    children: [
                      SizedBox(
                        width: 32,
                        height: 32,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          valueColor: AlwaysStoppedAnimation<Color>(
                            _accent.withOpacity(0.55),
                          ),
                        ),
                      ),
                      const SizedBox(height: 14),
                      Text(
                        'Loading routes…',
                        style: TextStyle(
                          fontSize: 12,
                          color: Colors.white.withOpacity(0.35),
                          letterSpacing: 1.2,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

// ── Decorative background: faint diagonal bus-route lines + station dots ──────
class _BackgroundPainterWidget extends StatelessWidget {
  const _BackgroundPainterWidget();

  @override
  Widget build(BuildContext context) {
    return CustomPaint(painter: _BgPainter());
  }
}

class _BgPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final linePaint = Paint()
      ..color = Colors.white.withOpacity(0.035)
      ..strokeWidth = 1.5
      ..style = PaintingStyle.stroke;

    final dotPaint = Paint()
      ..color = Colors.white.withOpacity(0.07)
      ..style = PaintingStyle.fill;

    // Diagonal route lines
    for (int i = -3; i <= 10; i++) {
      final x = size.width * i / 7;
      canvas.drawLine(
        Offset(x, 0),
        Offset(x + size.height * 0.45, size.height),
        linePaint,
      );
    }

    // Station dots at intersections (deterministic positions)
    final positions = [
      Offset(size.width * 0.15, size.height * 0.18),
      Offset(size.width * 0.72, size.height * 0.12),
      Offset(size.width * 0.40, size.height * 0.30),
      Offset(size.width * 0.88, size.height * 0.42),
      Offset(size.width * 0.25, size.height * 0.65),
      Offset(size.width * 0.60, size.height * 0.72),
      Offset(size.width * 0.10, size.height * 0.88),
      Offset(size.width * 0.82, size.height * 0.85),
      Offset(size.width * 0.50, size.height * 0.55),
      Offset(size.width * 0.35, size.height * 0.45),
    ];
    for (final pos in positions) {
      canvas.drawCircle(pos, 3.5, dotPaint);
      canvas.drawCircle(pos, 6.0, dotPaint..color = Colors.white.withOpacity(0.03));
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
