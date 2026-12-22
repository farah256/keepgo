import 'package:flutter/material.dart';
import 'package:keepgo/data/work_log_db.dart';
import 'package:keepgo/utils/dates.dart';
import 'package:keepgo/utils/app_theme.dart';
import 'package:keepgo/widgets/animated_tab_view.dart';
import 'package:keepgo/widgets/app_tab_bar.dart';
import 'package:keepgo/widgets/screen_header.dart';
import 'package:keepgo/utils/refresh.dart';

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

String hoursText(double h) {
  final rounded = (h * 100).round() / 100;
  return rounded == rounded.roundToDouble()
      ? '${rounded.toInt()} h'
      : '$rounded h';
}

class Total {
  double hours = 0;
  int count = 0;
}

Map<String, Total> byCategory(List<WorkEntry> entries) {
  final map = <String, Total>{};
  for (final e in entries) {
    final t = map.putIfAbsent(e.category, () => Total());
    t.hours += e.hours;
    t.count++;
  }
  return map;
}

class StatsScreen extends StatefulWidget {
  const StatsScreen({super.key});

  @override
  State<StatsScreen> createState() => _StatsScreenState();
}

class _StatsScreenState extends State<StatsScreen>
    with SingleTickerProviderStateMixin {
  late final TabController tab;

  DateTime month = DateTime(DateTime.now().year, DateTime.now().month);
  int year = DateTime.now().year;
  List<WorkEntry> monthEntries = [];
  List<WorkEntry> yearEntries = [];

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
    super.dispose();
  }

  Future<void> loadMonth() async {
    final from = dayKey(month);
    final to = dayKey(DateTime(month.year, month.month + 1, 0));
    final list = await WorkLogDb.instance.entriesBetween(from, to);
    if (!mounted) return;
    setState(() {
      monthEntries = list;
    });
  }

  Future<void> loadYear() async {
    final from = dayKey(DateTime(year, 1, 1));
    final to = dayKey(DateTime(year, 12, 31));
    final list = await WorkLogDb.instance.entriesBetween(from, to);
    if (!mounted) return;
    setState(() {
      yearEntries = list;
    });
  }

  void changeMonth(int delta) {
    final next = DateTime(month.year, month.month + delta);
    final now = DateTime.now();
    if (next.isAfter(DateTime(now.year, now.month))) return;
    month = next;
    loadMonth();
  }

  void changeYear(int delta) {
    if (year + delta > DateTime.now().year) return;
    year += delta;
    loadYear();
  }

  void onRefresh() {
    loadMonth();
    loadYear();
  }

  // ---- building blocks ----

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
      width: double.infinity,
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.card,
        borderRadius: BorderRadius.circular(16),
      ),
      child: child,
    );
  }

  Widget summaryCard(List<WorkEntry> entries) {
    final hours = entries.fold<double>(0, (a, e) => a + e.hours);
    return card(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            hoursText(hours),
            style: const TextStyle(fontSize: 32, fontWeight: FontWeight.w300),
          ),
          Text(
            '${entries.length} tasks finished',
            style: const TextStyle(color: AppColors.muted),
          ),
        ],
      ),
    );
  }

  Widget categoriesCard(List<WorkEntry> entries) {
    final totals = byCategory(entries);
    if (totals.isEmpty) {
      return card(
        child: const Text(
          'Nothing finished yet.',
          style: TextStyle(color: AppColors.muted),
        ),
      );
    }
    final sorted = totals.entries.toList()
      ..sort((a, b) => b.value.hours.compareTo(a.value.hours));
    final maxHours = sorted.first.value.hours == 0
        ? 1.0
        : sorted.first.value.hours;

    return card(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('By category', style: TextStyle(color: AppColors.muted)),
          const SizedBox(height: 8),
          for (final e in sorted)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 6),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          e.key,
                          style: const TextStyle(fontWeight: FontWeight.w600),
                        ),
                      ),
                      Text(
                        '${hoursText(e.value.hours)}  ·  ${e.value.count} tasks',
                      ),
                    ],
                  ),
                  const SizedBox(height: 4),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(4),
                    child: LinearProgressIndicator(
                      value: e.value.hours / maxHours,
                      minHeight: 6,
                      color: AppColors.primary,
                      backgroundColor: AppColors.soft,
                    ),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }

  Widget tasksCard() {
    if (monthEntries.isEmpty) return const SizedBox.shrink();

    // total hours of each day
    final dayHours = <String, double>{};
    for (final e in monthEntries) {
      dayHours[e.day] = (dayHours[e.day] ?? 0) + e.hours;
    }

    final rows = <Widget>[];
    String? lastDay;
    for (final e in monthEntries) {
      // a new day starts: add its header
      if (e.day != lastDay) {
        lastDay = e.day;
        final d = DateTime.parse(e.day);
        rows.add(
          Padding(
            padding: const EdgeInsets.only(top: 10, bottom: 4),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    '${_months[d.month - 1].substring(0, 3)} ${d.day}',
                    style: const TextStyle(
                      fontWeight: FontWeight.w800,
                      color: AppColors.primary,
                    ),
                  ),
                ),
                Text(
                  hoursText(dayHours[e.day]!),
                  style: const TextStyle(color: AppColors.muted),
                ),
              ],
            ),
          ),
        );
      }
      rows.add(
        Padding(
          padding: const EdgeInsets.symmetric(vertical: 4),
          child: Row(
            children: [
              Expanded(child: Text(e.title)),
              Text(e.hours == 0 ? '-' : hoursText(e.hours)),
            ],
          ),
        ),
      );
    }

    return card(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('Tasks', style: TextStyle(color: AppColors.muted)),
          ...rows,
        ],
      ),
    );
  }

  // the 12 boxes of the year: darker = more hours
  Widget monthsCard() {
    final hours = List<double>.filled(12, 0);
    for (final e in yearEntries) {
      hours[int.parse(e.day.substring(5, 7)) - 1] += e.hours;
    }
    final maxHours = hours.reduce((a, b) => a > b ? a : b);

    return card(
      child: LayoutBuilder(
        builder: (context, constraints) {
          const gap = 6.0;
          const perRow = 6;
          final width = (constraints.maxWidth - gap * (perRow - 1)) / perRow;
          return Wrap(
            spacing: gap,
            runSpacing: gap,
            children: [
              for (var i = 0; i < 12; i++)
                Builder(
                  builder: (context) {
                    final ratio = maxHours == 0 ? 0.0 : hours[i] / maxHours;
                    final textColor = ratio > 0.5
                        ? Colors.white
                        : AppColors.primary;
                    return Container(
                      width: width,
                      padding: const EdgeInsets.symmetric(vertical: 8),
                      decoration: BoxDecoration(
                        color: Color.lerp(
                          AppColors.soft,
                          AppColors.primary,
                          ratio,
                        ),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Column(
                        children: [
                          Text(
                            _months[i].substring(0, 3),
                            style: TextStyle(fontSize: 11, color: textColor),
                          ),
                          Text(
                            hoursText(hours[i]),
                            style: TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w600,
                              color: textColor,
                            ),
                          ),
                        ],
                      ),
                    );
                  },
                ),
            ],
          );
        },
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
        summaryCard(monthEntries),
        categoriesCard(monthEntries),
        tasksCard(),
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
        summaryCard(yearEntries),
        monthsCard(),
        categoriesCard(yearEntries),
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
              const ScreenHeader(title: 'Statistics'),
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
