import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:keepgo/screens/app_shell.dart';

class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});
  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen> {
  bool _navigated = false;

  void _goHome() {
    if (_navigated || !mounted) return;
    _navigated = true;

    Navigator.of(context).pushReplacement(
      PageRouteBuilder(
        transitionDuration: const Duration(milliseconds: 600),
        pageBuilder: (_, __, ___) => const AppShell(),
        transitionsBuilder: (_, anim, __, child) {
        final curved = CurvedAnimation(parent: anim, curve: Curves.easeOutCubic);
        return FadeTransition(
          opacity: curved,
          child: ScaleTransition(
            scale: Tween<double>(begin: 1.02, end: 1.0).animate(curved),
            child: child,
          ),
        );
      },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final logoWidth = MediaQuery.of(context).size.width * 0.78;

    return Scaffold(
      backgroundColor: const Color(0xFFF2F7FB),
      body: Center(
        child: Image.asset(
          'assets/images/splash_logo.png',
          width: logoWidth,
        )
            .animate()
            .fadeIn(duration: 600.ms, curve: Curves.easeOut)
            .blurXY(
              begin: 18,
              end: 0,
              duration: 800.ms,
              curve: Curves.easeOutCubic,
            )
            .scale(
              begin: const Offset(0.72, 0.72),
              end: const Offset(1, 1),
              duration: 1100.ms,
              curve: Curves.easeOutBack,
            )
            .shimmer(
              delay: 900.ms,
              duration: 900.ms,
              color: Colors.white.withOpacity(0.5),
            )
            .then()
            // no fadeOut — keep the logo fully visible
            .callback(callback: (_) => _goHome()),
      ),
    );
  }
}