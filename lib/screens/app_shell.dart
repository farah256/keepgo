import 'package:flutter/material.dart';
import 'package:keepgo/utils/refresh.dart';
import 'package:keepgo/widgets/floating_nav_bar.dart';
import 'package:keepgo/screens/home_screen.dart';
import 'package:keepgo/screens/habits_screen.dart';
import 'package:keepgo/screens/stats_screen.dart';
import 'package:keepgo/screens/categories_screen.dart';
import 'package:keepgo/screens/backup_screen.dart';

class AppShell extends StatefulWidget {
  const AppShell({super.key});

  @override
  State<AppShell> createState() => _AppShellState();
}

class _AppShellState extends State<AppShell>
    with SingleTickerProviderStateMixin {
  int index = 0;

  // plays a short fade and slide each time you change room
  late final AnimationController transition = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 280),
    value: 1,
  );
  late final Animation<double> opacity = CurvedAnimation(
    parent: transition,
    curve: Curves.easeOut,
  );
  late final Animation<Offset> slide = Tween<Offset>(
    begin: const Offset(0.04, 0),
    end: Offset.zero,
  ).animate(CurvedAnimation(parent: transition, curve: Curves.easeOutCubic));

  // all five rooms stay alive, so each one remembers where you were
  final pages = const [
    HomeScreen(),
    HabitsScreen(),
    StatsScreen(),
    CategoriesScreen(),
    BackupScreen(),
  ];

  void select(int i) {
    if (i == index) return;
    setState(() => index = i);
    transition.forward(from: 0);
    dataVersion.value++; // "everyone, reload your data"
  }

  @override
  void dispose() {
    transition.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: FadeTransition(
        opacity: opacity,
        child: SlideTransition(
          position: slide,
          child: IndexedStack(index: index, children: pages),
        ),
      ),
      bottomNavigationBar: FloatingNavBar(index: index, onSelect: select),
    );
  }
}
