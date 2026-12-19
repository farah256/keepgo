import 'package:flutter/material.dart';
import 'package:slothy/screens/home_screen.dart';

void main() => runApp(const SlothyApp());

class SlothyApp extends StatelessWidget {
  const SlothyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      theme: ThemeData(scaffoldBackgroundColor: const Color(0xFFEAEAEA)),
      home: const HomeScreen(),
    );
  }
}