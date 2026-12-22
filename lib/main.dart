import 'package:flutter/material.dart';
import 'package:keepgo/screens/splash_screen.dart';
import 'package:keepgo/utils/app_theme.dart';

void main() => runApp(const keepgoApp());

class keepgoApp extends StatelessWidget {
  const keepgoApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      theme: buildTheme(),
      home: const SplashScreen(),
    );
  }
}
