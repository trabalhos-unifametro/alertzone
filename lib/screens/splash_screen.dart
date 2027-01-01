import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../components/terms_acceptance_footer.dart';
import '../theme/app_colors.dart';
import '../theme/app_theme.dart';
import '../theme/theme_controller.dart';

class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});

  static bool hasCompletedInitialSplash = false;

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen>
    with SingleTickerProviderStateMixin {
  bool _termsAccepted = false;
  final String _termsAcceptedKey = 'terms_accepted';
  bool _isChecking = true;

  late final AnimationController _controller;
  late final Animation<double> _fadeAnimation;
  late final Animation<double> _scaleAnimation;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 700),
    );
    _fadeAnimation = CurvedAnimation(
      parent: _controller,
      curve: Curves.easeOutCubic,
    );
    _scaleAnimation = Tween<double>(begin: 0.90, end: 1.0).animate(
      CurvedAnimation(parent: _controller, curve: Curves.easeOutCubic),
    );
    _controller.forward();
    _bootstrapApp();
  }

  Future<void> _bootstrapApp() async {
    final results = await Future.wait([
      _checkTermsStatus(),
      themeController.load(),
      Future<void>.delayed(const Duration(milliseconds: 1350)),
    ]);

    if (!mounted) return;
    final bool accepted = results[0] as bool;

    setState(() {
      _termsAccepted = accepted;
      _isChecking = false;
    });

    if (accepted) {
      SplashScreen.hasCompletedInitialSplash = true;
      _startAppFlow();
    }
  }

  Future<bool> _checkTermsStatus() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      return prefs.getBool(_termsAcceptedKey) ?? false;
    } catch (_) {
      return false;
    }
  }

  Future<void> _acceptAndNavigate() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_termsAcceptedKey, true);
    if (!mounted) return;
    SplashScreen.hasCompletedInitialSplash = true;
    setState(() {
      _termsAccepted = true;
    });
    _startAppFlow();
  }

  void _startAppFlow() {
    context.goNamed('home');
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final Brightness brightness = Theme.of(context).brightness;
    final bool isDark = brightness == Brightness.dark;
    final Color bgColor = isDark
        ? const Color(0xFF1A2742)
        : const Color(0xFF4268B3);
    final SystemUiOverlayStyle overlayStyle =
        AppTheme.overlayStyleFor(brightness);

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: overlayStyle,
      child: Title(
        title: 'Alert Zone - Carregando...',
        color: AppColors.primary500,
        child: Scaffold(
          backgroundColor: bgColor,
          body: Stack(
            children: <Widget>[
              Center(
                child: FadeTransition(
                  opacity: _fadeAnimation,
                  child: ScaleTransition(
                    scale: _scaleAnimation,
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      mainAxisSize: MainAxisSize.min,
                      children: <Widget>[
                        Image.asset(
                          'assets/images/splash-logo.png',
                          width: 170,
                          height: 170,
                          fit: BoxFit.contain,
                        ),
                        if (_isChecking)
                          const Padding(
                            padding: EdgeInsets.only(top: 24.0),
                            child: SizedBox(
                              width: 24,
                              height: 24,
                              child: CircularProgressIndicator(
                                strokeWidth: 2.2,
                                color: Colors.white,
                              ),
                            ),
                          ),
                      ],
                    ),
                  ),
                ),
              ),
              if (!_termsAccepted && !_isChecking)
                Align(
                  alignment: Alignment.bottomCenter,
                  child: TermsAcceptanceFooter(
                    onAccept: _acceptAndNavigate,
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}
