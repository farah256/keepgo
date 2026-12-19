import 'dart:math';
import 'package:flutter/material.dart';
import 'package:slothy/models/task.dart';
import 'package:slothy/models/category.dart';
import 'package:slothy/data/database.dart';
import 'package:slothy/data/work_log_db.dart';
import 'package:slothy/logic/ranking.dart';
import 'package:slothy/utils/dates.dart';
import 'package:slothy/widgets/task_card.dart';
import 'package:slothy/widgets/check_mark.dart';
import 'package:slothy/widgets/add_task_sheet.dart';
import 'package:slothy/widgets/hours_sheet.dart';
import 'package:slothy/screens/categories_screen.dart';
import 'package:slothy/screens/habits_screen.dart';
import 'package:slothy/screens/stats_screen.dart';
import 'package:slothy/screens/backup_screen.dart';

// The desk size. Change this one number to change the rule.
const int maxFocus = 3;

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen>
    with SingleTickerProviderStateMixin, WidgetsBindingObserver {
  late final TabController tabController;
  List<Task> tasks = [];
  List<Category> categories = [];

  @override
  void initState() {
    super.initState();
    tabController = TabController(length: 2, vsync: this);
    WidgetsBinding.instance.addObserver(this);
    loadAll();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    tabController.dispose();
    super.dispose();
  }

  // called when you return to the app, e.g. the next morning
  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) loadAll();
  }

  // ---- helpers ----

  Category? categoryOf(Task task) {
    for (final c in categories) {
      if (c.id == task.categoryId) return c;
    }
    return null;
  }

  Color stripeOf(Task task) {
    final c = categoryOf(task);
    return c == null ? const Color(0xFFCFCFCF) : Color(c.color);
  }

  // Chaos: highest score first. On a tie, the newest first.
  List<Task> get chaosTasks {
    final now = DateTime.now();
    final list = tasks.where((t) => !t.inFocus).toList();
    list.sort((a, b) {
      final scoreA = taskScore(a, categoryOf(a), now);
      final scoreB = taskScore(b, categoryOf(b), now);
      if (scoreA != scoreB) return scoreB.compareTo(scoreA);
      return b.createdAt.compareTo(a.createdAt);
    });
    return list;
  }

  // Focus: in the order you moved them. Finished ones at the bottom.
  List<Task> get focusTasks {
    final list = tasks.where((t) => t.inFocus).toList();
    list.sort((a, b) {
      if (a.isDone != b.isDone) return a.isDone ? 1 : -1;
      return a.focusPos!.compareTo(b.focusPos!);
    });
    return list;
  }

  int get activeFocusCount =>
      tasks.where((t) => t.inFocus && !t.isDone).length;

  int get nextFocusPos =>
      tasks.where((t) => t.inFocus).fold<int>(-1, (m, t) => max(m, t.focusPos!)) + 1;

  // ---- messages ----

  void showMessage(String text) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(text)));
  }

  // A message with an Undo button. `onUndo` remembers what was removed.
  void showUndo(String text, VoidCallback onUndo) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(text),
          duration: const Duration(seconds: 5),
          action: SnackBarAction(
            label: 'Undo',
            textColor: Colors.white,
            onPressed: onUndo,
          ),
        ),
      );
  }

  // ---- actions ----

  Future<void> loadAll() async {
    final loadedTasks = await TaskDatabase.instance.getTasks();
    final loadedCategories = await TaskDatabase.instance.getCategories();
    if (!mounted) return;
    setState(() {
      tasks = loadedTasks;
      categories = loadedCategories;
    });
    await startNewDayIfNeeded();
  }

  Future<void> addTask(String title, int? categoryId) async {
    final task = await TaskDatabase.instance.insert(title, categoryId);
    setState(() {
      tasks.insert(0, task);
    });
    if (tabController.index != 0) tabController.animateTo(0);
  }

  Future<void> moveToFocus(Task task) async {
    if (activeFocusCount >= maxFocus) {
      showMessage('Your desk is full. Finish one, or send one back.');
      return;
    }
    setState(() {
      task.focusPos = nextFocusPos;
      task.focusDay = dayKey(DateTime.now());
    });
    await TaskDatabase.instance.save(task);
  }

  Future<void> backToChaos(Task task) async {
    setState(() {
      task.focusPos = null;
      task.focusDay = null;
      task.isDone = false;
    });
    await TaskDatabase.instance.save(task);
  }

  Future<void> toggleDone(Task task) async {
    // un-checking: the task goes back on the desk. Is there room?
    if (task.isDone) {
      if (activeFocusCount >= maxFocus) {
        showMessage('Your desk is full. Finish one first.');
        return;
      }
      setState(() {
        task.isDone = false;
      });
      await TaskDatabase.instance.save(task);
      await WorkLogDb.instance.remove(task); // tear up the receipt
      return;
    }

    // checking: ask how long it took
    final hours = await showModalBottomSheet<double>(
      context: context,
      isScrollControlled: true,
      builder: (context) => HoursSheet(title: task.title),
    );
    if (hours == null) return; // closed the sheet: nothing changes

    setState(() {
      task.isDone = true;
    });
    await TaskDatabase.instance.save(task);

    final category = categoryOf(task);
    if (category != null) {
      category.lastDoneAt = DateTime.now().millisecondsSinceEpoch;
      await TaskDatabase.instance.saveCategory(category);
    }
    await WorkLogDb.instance.log(task, category?.name, hours); // the receipt
  }

  // Delete, with Undo: the Undo button keeps the removed task in its hand
  Future<void> deleteTask(Task task) async {
    setState(() {
      tasks.remove(task);
    });
    await TaskDatabase.instance.delete(task);

    if (!mounted) return;
    showUndo('Task deleted', () async {
      await TaskDatabase.instance.restore(task);
      if (!mounted) return;
      setState(() {
        tasks.add(task);
      });
    });
  }

  Future<void> clearDone() async {
    final removed = tasks.where((t) => t.inFocus && t.isDone).toList();
    if (removed.isEmpty) return;

    setState(() {
      tasks.removeWhere((t) => removed.contains(t));
    });
    await TaskDatabase.instance.deleteDone();

    if (!mounted) return;
    showUndo('${removed.length} finished tasks cleared', () async {
      for (final t in removed) {
        await TaskDatabase.instance.restore(t);
      }
      if (!mounted) return;
      setState(() {
        tasks.addAll(removed);
      });
    });
  }

  // Cleaning the desk: runs when the app opens or comes back
  Future<void> startNewDayIfNeeded() async {
    final today = dayKey(DateTime.now());
    for (final task in List<Task>.of(tasks)) {
      if (!task.inFocus || task.focusDay == today) continue;
      if (task.isDone) {
        tasks.remove(task); // finished on an earlier day: into the bin
        await TaskDatabase.instance.delete(task);
      } else {
        task.focusPos = null; // unfinished: back to the storage room
        task.focusDay = null;
        await TaskDatabase.instance.save(task);
      }
    }
    if (mounted) setState(() {});
  }

  Future<void> pickForMe() async {
    final free = maxFocus - activeFocusCount;
    if (free <= 0) {
      showMessage('Your desk is full.');
      return;
    }
    final candidates = chaosTasks; // sorted, best score first
    if (candidates.isEmpty) {
      showMessage('Chaos is empty. Dump some tasks first.');
      return;
    }

    final picked = <Task>[];
    final usedCategories = <int?>{
      for (final t in tasks.where((t) => t.inFocus && !t.isDone)) t.categoryId,
    };

    // best score first, one task per category
    for (final t in candidates) {
      if (picked.length >= free) break;
      if (usedCategories.contains(t.categoryId)) continue;
      picked.add(t);
      usedCategories.add(t.categoryId);
    }

    for (final t in picked) {
      setState(() {
        t.focusPos = nextFocusPos;
        t.focusDay = dayKey(DateTime.now());
      });
      await TaskDatabase.instance.save(t);
    }
  }

  Future<void> chooseCategory(Task task) async {
    // -1 means "no category". null means the sheet was closed without a choice.
    final choice = await showModalBottomSheet<int>(
      context: context,
      builder: (context) => SafeArea(
        child: ListView(
          shrinkWrap: true,
          children: [
            for (final c in categories)
              ListTile(
                leading: CircleAvatar(
                  radius: 8,
                  backgroundColor: Color(c.color),
                ),
                title: Text(c.name),
                trailing:
                    task.categoryId == c.id ? const Icon(Icons.check) : null,
                onTap: () => Navigator.pop(context, c.id),
              ),
            ListTile(
              title: const Text('No category'),
              onTap: () => Navigator.pop(context, -1),
            ),
          ],
        ),
      ),
    );
    if (choice == null) return;
    setState(() {
      task.categoryId = choice == -1 ? null : choice;
    });
    await TaskDatabase.instance.save(task);
  }

  // ---- opening the other screens ----

  Future<void> openCategories() async {
    await Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => const CategoriesScreen()),
    );
    await loadAll(); // categories may have changed
  }

  void openHabits() {
    Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => const HabitsScreen()),
    );
  }

  void openStats() {
    Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => const StatsScreen()),
    );
  }

  Future<void> openBackup() async {
    await Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => const BackupScreen()),
    );
    await loadAll(); // a restore may have replaced the data
  }

  void openAddSheet() {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      builder: (context) => AddTaskSheet(
        categories: categories,
        onAdd: addTask,
      ),
    );
  }

  // ---- screens ----

  Widget swipeBackground({
    required Alignment alignment,
    required IconData icon,
  }) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.symmetric(horizontal: 20),
      alignment: alignment,
      decoration: BoxDecoration(
        color: Colors.black,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Icon(icon, color: Colors.white),
    );
  }

  Widget buildChaos() {
    final list = chaosTasks;
    if (list.isEmpty) {
      return const Center(
        child: Text(
          'Your head is clear.\nTap + to dump what is on your mind.',
          textAlign: TextAlign.center,
          style: TextStyle(color: Colors.grey),
        ),
      );
    }
    return ListView.builder(
      padding: const EdgeInsets.only(top: 16, bottom: 90),
      itemCount: list.length,
      itemBuilder: (context, index) {
        final task = list[index];
        return Dismissible(
          key: ValueKey(task.id),
          direction: DismissDirection.endToStart,
          onDismissed: (_) => deleteTask(task),
          background: swipeBackground(
            alignment: Alignment.centerRight,
            icon: Icons.delete_outline,
          ),
          child: TaskCard(
            task: task,
            stripe: stripeOf(task),
            importance: importanceOf(
              taskScore(task, categoryOf(task), DateTime.now()),
            ),
            subtitle: categoryOf(task)?.name ?? 'No category',
            onTap: () => chooseCategory(task),
            trailing: IconButton(
              tooltip: 'Move to Focus',
              visualDensity: VisualDensity.compact,
              onPressed: () => moveToFocus(task),
              icon: const Icon(Icons.arrow_circle_right_outlined),
            ),
          ),
        );
      },
    );
  }

  Widget buildFocus() {
    final list = focusTasks;
    final hasDone = list.any((t) => t.isDone);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.only(top: 12),
          child: Row(
            children: [
              Expanded(
                child: Text(
                  '$activeFocusCount of $maxFocus on your desk',
                  style: const TextStyle(color: Colors.grey),
                ),
              ),
              TextButton(
                onPressed: pickForMe,
                child: const Text(
                  'Pick for me',
                  style: TextStyle(color: Colors.black),
                ),
              ),
              if (hasDone)
                TextButton(
                  onPressed: clearDone,
                  child: const Text(
                    'Clear done',
                    style: TextStyle(color: Colors.black),
                  ),
                ),
            ],
          ),
        ),
        Expanded(
          child: list.isEmpty
              ? const Center(
                  child: Text(
                    'Nothing in focus.\nTap "Pick for me", or use the arrow in Chaos.',
                    textAlign: TextAlign.center,
                    style: TextStyle(color: Colors.grey),
                  ),
                )
              : ListView.builder(
                  padding: const EdgeInsets.only(top: 8, bottom: 90),
                  itemCount: list.length,
                  itemBuilder: (context, index) {
                    final task = list[index];
                    return Dismissible(
                      key: ValueKey(task.id),
                      onDismissed: (direction) {
                        if (direction == DismissDirection.startToEnd) {
                          backToChaos(task);
                        } else {
                          deleteTask(task);
                        }
                      },
                      background: swipeBackground(
                        alignment: Alignment.centerLeft,
                        icon: Icons.undo,
                      ),
                      secondaryBackground: swipeBackground(
                        alignment: Alignment.centerRight,
                        icon: Icons.delete_outline,
                      ),
                      child: TaskCard(
                        task: task,
                        stripe: stripeOf(task),
                        subtitle: categoryOf(task)?.name,
                        trailing: CheckMark(
                          done: task.isDone,
                          onTap: () => toggleDone(task),
                        ),
                      ),
                    );
                  },
                ),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      floatingActionButton: FloatingActionButton(
        onPressed: openAddSheet,
        backgroundColor: Colors.black,
        foregroundColor: Colors.white,
        shape: const CircleBorder(),
        child: const Icon(Icons.add),
      ),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const SizedBox(height: 8),
              Row(
                children: [
                  const Expanded(
                    child: Text(
                      'Slothy',
                      style: TextStyle(
                        fontSize: 28,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ),
                  IconButton(
                    tooltip: 'Categories',
                    onPressed: openCategories,
                    icon: const Icon(Icons.category_outlined),
                  ),
                  IconButton(
                    tooltip: 'Habits',
                    onPressed: openHabits,
                    icon: const Icon(Icons.checklist),
                  ),
                  IconButton(
                    tooltip: 'Stats',
                    onPressed: openStats,
                    icon: const Icon(Icons.bar_chart),
                  ),
                  IconButton(
                    tooltip: 'Backup',
                    onPressed: openBackup,
                    icon: const Icon(Icons.backup_outlined),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              TabBar(
                controller: tabController,
                labelColor: Colors.black,
                unselectedLabelColor: Colors.grey,
                indicatorColor: Colors.black,
                indicatorSize: TabBarIndicatorSize.tab,
                dividerColor: Colors.transparent,
                tabs: const [Tab(text: 'Chaos'), Tab(text: 'Focus')],
              ),
              Expanded(
                child: TabBarView(
                  controller: tabController,
                  children: [buildChaos(), buildFocus()],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}