import 'package:flutter/material.dart';
import 'package:keepgo/data/habits_db.dart';
import 'package:keepgo/utils/dates.dart';
import 'package:keepgo/utils/app_theme.dart';
import 'package:keepgo/widgets/animated_tab_view.dart';
import 'package:keepgo/widgets/app_tab_bar.dart';
import 'package:keepgo/widgets/fade_slide_in.dart';
import 'package:keepgo/widgets/screen_header.dart';
import 'package:keepgo/utils/refresh.dart';

// The color of a finished day. Change it to any color you like,
// for example the orange in your picture.
const Color doneColor = AppColors.primary;

const _months = [
  'January',
  'February',
  'March',
  'April',
  'May',
  'June',
  'July',
  'August',
  'September',
  'October',
  'November',
  'December',
];

class HabitsScreen extends StatefulWidget {
  const HabitsScreen({super.key});

  @override
  State<HabitsScreen> createState() => _HabitsScreenState();
}

class _HabitsScreenState extends State<HabitsScreen>
    with SingleTickerProviderStateMixin {
  late final TabController tab;
  final newHabitController = TextEditingController();

  DateTime month = DateTime(DateTime.now().year, DateTime.now().month);
  int year = DateTime.now().year;

  // month tab
  List<Habit> monthHabits = [];
  Map<int, Set<String>> monthChecks = {};

  // year tab: habit id -> 12 numbers (days done in each month)
  List<Habit> yearHabits = [];
  Map<int, List<int>> yearCounts = {};

  bool get isThisMonth =>
      month.year == DateTime.now().year && month.month == DateTime.now().month;
  bool get isThisYear => year == DateTime.now().year;

  @override
  void initState() {
    super.initState();
    tab = TabController(length: 2, vsync: this);
    dataVersion.addListener(onRefresh);
    loadMonth();
    loadYear();
  }

  @override
  void dispose() {
    dataVersion.removeListener(onRefresh);
    tab.dispose();
    newHabitController.dispose();
    super.dispose();
  }

  // ---- loading ----

  Future<void> loadMonth() async {
    final from = dayKey(month);
    final to = dayKey(DateTime(month.year, month.month + 1, 0));
    final habits = await HabitsDb.instance.habitsBetween(from, to);
    final checks = await HabitsDb.instance.checksBetween(from, to);
    if (!mounted) return;
    setState(() {
      monthHabits = habits;
      monthChecks = checks;
    });
  }

  Future<void> loadYear() async {
    final from = dayKey(DateTime(year, 1, 1));
    final to = dayKey(DateTime(year, 12, 31));
    final habits = await HabitsDb.instance.habitsBetween(from, to);
    final checks = await HabitsDb.instance.checksBetween(from, to);

    final counts = <int, List<int>>{};
    for (final h in habits) {
      final list = List<int>.filled(12, 0);
      for (final day in checks[h.id] ?? <String>{}) {
        list[int.parse(day.substring(5, 7)) - 1]++; // '2026-12-19' -> month 12
      }
      counts[h.id] = list;
    }
    if (!mounted) return;
    setState(() {
      yearHabits = habits;
      yearCounts = counts;
    });
  }

  // ---- actions ----

  void changeMonth(int delta) {
    final next = DateTime(month.year, month.month + delta);
    final now = DateTime.now();
    if (next.isAfter(DateTime(now.year, now.month))) return; // no future
    month = next;
    loadMonth();
  }

  void changeYear(int delta) {
    if (year + delta > DateTime.now().year) return;
    year += delta;
    loadYear();
  }

  // The check button only ever touches today
  Future<void> toggleToday(Habit habit) async {
    final today = dayKey(DateTime.now());
    final checks = monthChecks.putIfAbsent(habit.id, () => <String>{});
    final nowChecked = !checks.contains(today);
    setState(() {
      nowChecked ? checks.add(today) : checks.remove(today);
    });
    await HabitsDb.instance.setChecked(today, habit.id, nowChecked);
    loadYear();
  }

  Future<void> addHabit() async {
    final title = newHabitController.text.trim();
    if (title.isEmpty) return;
    await HabitsDb.instance.addHabit(title);
    newHabitController.clear();
    await loadMonth();
    loadYear();
  }

  Future<void> removeHabit(Habit habit) async {
    // remove it from the screen first, as Dismissible requires
    setState(() {
      monthHabits.remove(habit);
      yearHabits.remove(habit);
    });
    await HabitsDb.instance.archiveHabit(habit.id);
    loadYear();

    if (!mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text('"${habit.title}" removed'),
          duration: const Duration(seconds: 5),
          action: SnackBarAction(
            label: 'Undo',
            textColor: Colors.white,
            onPressed: () async {
              await HabitsDb.instance.unarchiveHabit(habit.id);
              await loadMonth();
              loadYear();
            },
          ),
        ),
      );
  }

  void onRefresh() {
    loadMonth();
    loadYear();
  }

  // ---- small building blocks ----

  Widget navRow(String label, VoidCallback onPrev, VoidCallback? onNext) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        IconButton(onPressed: onPrev, icon: const Icon(Icons.chevron_left)),
        Text(
          label,
          style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w600),
        ),
        IconButton(onPressed: onNext, icon: const Icon(Icons.chevron_right)),
      ],
    );
  }

  Widget card({required Widget child}) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.card,
        borderRadius: BorderRadius.circular(16),
      ),
      child: child,
    );
  }

  Widget swipeToRemove(Habit habit, Widget child) {
    return Dismissible(
      key: ValueKey('habit-${habit.id}'),
      direction: DismissDirection.endToStart,
      onDismissed: (_) => removeHabit(habit),
      background: Container(
        margin: const EdgeInsets.only(bottom: 12),
        padding: const EdgeInsets.only(right: 20),
        alignment: Alignment.centerRight,
        decoration: BoxDecoration(
          color: AppColors.primary,
          borderRadius: BorderRadius.circular(16),
        ),
        child: const Icon(Icons.delete_outline, color: Colors.white),
      ),
      child: child,
    );
  }

  // one box in the month grid
  Widget dayCell(Habit habit, int day, double size, Set<String> checks) {
    final key = dayKey(DateTime(month.year, month.month, day));
    final today = dayKey(DateTime.now());
    final done = checks.contains(key);
    final active = habit.activeOn(key);
    final isFuture = key.compareTo(today) > 0;
    final isToday = key == today;

    return Container(
      width: size,
      height: size,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: done ? doneColor : (active ? Colors.white : AppColors.soft),
        borderRadius: BorderRadius.circular(4),
        border: Border.all(
          color: isToday ? AppColors.primary : AppColors.line,
          width: isToday ? 2 : 1,
        ),
      ),
      child: Text(
        '$day',
        style: TextStyle(
          fontSize: 10,
          color: done
              ? Colors.white
              : (isFuture || !active ? AppColors.muted : AppColors.primary),
        ),
      ),
    );
  }

  Widget monthCard(Habit habit) {
    final checks = monthChecks[habit.id] ?? <String>{};
    final daysInMonth = DateTime(month.year, month.month + 1, 0).day;
    final today = dayKey(DateTime.now());
    final todayChecked = checks.contains(today);

    return swipeToRemove(
      habit,
      card(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    habit.title,
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
                Text(
                  '${checks.length} days',
                  style: const TextStyle(color: AppColors.muted),
                ),
                if (isThisMonth && habit.activeOn(today)) ...[
                  const SizedBox(width: 12),
                  GestureDetector(
                    onTap: () => toggleToday(habit),
                    child: Container(
                      width: 30,
                      height: 30,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: todayChecked ? doneColor : Colors.transparent,
                        border: Border.all(color: AppColors.primary, width: 2),
                      ),
                      child: todayChecked
                          ? const Icon(
                              Icons.check,
                              size: 18,
                              color: Colors.white,
                            )
                          : null,
                    ),
                  ),
                ],
              ],
            ),
            const SizedBox(height: 12),
            LayoutBuilder(
              builder: (context, constraints) {
                const gap = 4.0;
                const perRow = 11;
                final size =
                    (constraints.maxWidth - gap * (perRow - 1)) / perRow;
                return Wrap(
                  spacing: gap,
                  runSpacing: gap,
                  children: [
                    for (var d = 1; d <= daysInMonth; d++)
                      dayCell(habit, d, size, checks),
                  ],
                );
              },
            ),
          ],
        ),
      ),
    );
  }

  // one box in the year summary: a month, darker = more days done
  Widget yearCell(int index, int count, double width) {
    final daysInMonth = DateTime(year, index + 2, 0).day;
    final ratio = (count / daysInMonth).clamp(0.0, 1.0);
    final color = Color.lerp(AppColors.soft, doneColor, ratio)!;
    final textColor = ratio > 0.5 ? Colors.white : AppColors.primary;

    return Container(
      width: width,
      padding: const EdgeInsets.symmetric(vertical: 8),
      decoration: BoxDecoration(
        color: color,
        borderRadius: BorderRadius.circular(8),
      ),
      child: Column(
        children: [
          Text(
            _months[index].substring(0, 3),
            style: TextStyle(fontSize: 11, color: textColor),
          ),
          Text(
            '$count',
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w600,
              color: textColor,
            ),
          ),
        ],
      ),
    );
  }

  Widget yearCard(Habit habit) {
    final counts = yearCounts[habit.id] ?? List<int>.filled(12, 0);
    final total = counts.fold<int>(0, (a, b) => a + b);

    return card(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  habit.title,
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
              Text(
                '$total days',
                style: const TextStyle(color: AppColors.muted),
              ),
            ],
          ),
          const SizedBox(height: 12),
          LayoutBuilder(
            builder: (context, constraints) {
              const gap = 6.0;
              const perRow = 6;
              final width =
                  (constraints.maxWidth - gap * (perRow - 1)) / perRow;
              return Wrap(
                spacing: gap,
                runSpacing: gap,
                children: [
                  for (var i = 0; i < 12; i++) yearCell(i, counts[i], width),
                ],
              );
            },
          ),
        ],
      ),
    );
  }

  // ---- the two tabs ----

  Widget buildMonth() {
    return ListView(
      padding: const EdgeInsets.only(top: 8, bottom: 24),
      children: [
        navRow(
          '${_months[month.month - 1]} ${month.year}',
          () => changeMonth(-1),
          isThisMonth ? null : () => changeMonth(1),
        ),
        const SizedBox(height: 8),
        if (monthHabits.isEmpty)
          const Padding(
            padding: EdgeInsets.all(12),
            child: Text(
              'No habits yet.\nAdd your first one below.',
              style: TextStyle(color: AppColors.muted),
            ),
          ),
        for (var i = 0; i < monthHabits.length; i++)
          FadeSlideIn(
            key: ValueKey('m-${monthHabits[i].id}'),
            index: i,
            child: monthCard(monthHabits[i]),
          ),
        Row(
          children: [
            Expanded(
              child: TextField(
                controller: newHabitController,
                textInputAction: TextInputAction.done,
                onSubmitted: (_) => addHabit(),
                decoration: const InputDecoration(hintText: 'Add a habit'),
              ),
            ),
            IconButton(onPressed: addHabit, icon: const Icon(Icons.add)),
          ],
        ),
      ],
    );
  }

  Widget buildYear() {
    return ListView(
      padding: const EdgeInsets.only(top: 8, bottom: 24),
      children: [
        navRow(
          '$year',
          () => changeYear(-1),
          isThisYear ? null : () => changeYear(1),
        ),
        const SizedBox(height: 8),
        if (yearHabits.isEmpty)
          const Padding(
            padding: EdgeInsets.all(12),
            child: Text(
              'No habits in this year.',
              style: TextStyle(color: AppColors.muted),
            ),
          ),
        for (var i = 0; i < yearHabits.length; i++)
          FadeSlideIn(
            key: ValueKey('m-${yearHabits[i].id}'),
            index: i,
            child: yearCard(yearHabits[i]),
          ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const ScreenHeader(title: 'Habits'),
              AppTabBar(controller: tab, labels: const ['Month', 'Year']),
              Expanded(
                child: AnimatedTabView(
                  controller: tab,
                  children: [buildMonth(), buildYear()],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
