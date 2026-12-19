import 'dart:math';
import 'package:flutter/material.dart';
import 'task_database.dart';
import 'ranking.dart';
import 'categories_screen.dart';
import 'habits_screen.dart';
import 'work_log_db.dart';
import 'hours_sheet.dart';
import 'stats_screen.dart';
import 'backup_screen.dart';


const int maxFocus = 3;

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

  void showMessage(String text) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(text)));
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

  Future<void> deleteTask(Task task) async {
    setState(() {
      tasks.remove(task);
    });
    await TaskDatabase.instance.delete(task);
  }

  Future<void> clearDone() async {
    setState(() {
      tasks.removeWhere((t) => t.inFocus && t.isDone);
    });
    await TaskDatabase.instance.deleteDone();
  }

    // Cleaning the desk: runs when the app opens or comes back
  Future<void> startNewDayIfNeeded() async {
    final today = dayKey(DateTime.now());
    for (final task in List<Task>.of(tasks)) {
      if (!task.inFocus || task.focusDay == today) continue;
      if (task.isDone) {
        tasks.remove(task); // finished yesterday: into the bin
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

  Future<void> openCategories() async {
    await Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => const CategoriesScreen()),
    );
    // categories may have changed: reload everything
    await loadAll();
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

class AddTaskSheet extends StatefulWidget {
  final List<Category> categories;
  final void Function(String title, int? categoryId) onAdd;

  const AddTaskSheet({
    super.key,
    required this.categories,
    required this.onAdd,
  });

  @override
  State<AddTaskSheet> createState() => _AddTaskSheetState();
}

class _AddTaskSheetState extends State<AddTaskSheet> {
  final controller = TextEditingController();
  final focusNode = FocusNode();
  int? selectedCategoryId; // optional. Stays selected for the next task.

  void submit(String text) {
    final title = text.trim();
    if (title.isEmpty) return;

    widget.onAdd(title, selectedCategoryId);
    controller.clear();
    focusNode.requestFocus();
  }

  @override
  void dispose() {
    controller.dispose();
    focusNode.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.fromLTRB(
        16,
        16,
        16,
        MediaQuery.of(context).viewInsets.bottom + 16,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          TextField(
            controller: controller,
            focusNode: focusNode,
            autofocus: true,
            textInputAction: TextInputAction.done,
            decoration: const InputDecoration(
              hintText: 'What is on your mind?',
              border: InputBorder.none,
            ),
            onSubmitted: submit,
          ),
          Wrap(
            spacing: 8,
            children: [
              for (final c in widget.categories)
                ChoiceChip(
                  label: Text(c.name),
                    avatar: CircleAvatar(
                    radius: 6,
                    backgroundColor: Color(c.color),
                  ),
                  selected: selectedCategoryId == c.id,
                  selectedColor: Colors.black,
                  labelStyle: TextStyle(
                    color: selectedCategoryId == c.id
                        ? Colors.white
                        : Colors.black,
                  ),
                  showCheckmark: false,
                  onSelected: (picked) {
                    setState(() {
                      selectedCategoryId = picked ? c.id : null;
                    });
                    focusNode.requestFocus();
                  },
                ),
            ],
          ),
        ],
      ),
    );
  }
}

class TaskCard extends StatelessWidget {
  final Task task;
  final Widget trailing;
  final Color stripe;
  final String? subtitle;
  final Importance? importance;
  final VoidCallback? onTap;

  const TaskCard({
    super.key,
    required this.task,
    required this.trailing,
    required this.stripe,
    this.subtitle,
    this.importance,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final showPill = importance != null && importance != Importance.low;

    return GestureDetector(
      onTap: onTap,
      child: Container(
        margin: const EdgeInsets.only(bottom: 12),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(16),
          child: Container(
            color: const Color(0xFFF6F6F6),
            child: IntrinsicHeight(
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Container(width: 8, color: stripe), // the category color
                  Expanded(
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(14, 14, 16, 14),
                      child: Row(
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  task.title,
                                  style: TextStyle(
                                    fontSize: 16,
                                    fontWeight: FontWeight.w600,
                                    color: task.isDone
                                        ? Colors.grey
                                        : Colors.black,
                                    decoration: task.isDone
                                        ? TextDecoration.lineThrough
                                        : null,
                                  ),
                                ),
                                if (subtitle != null || showPill)
                                  Padding(
                                    padding: const EdgeInsets.only(top: 4),
                                    child: Row(
                                      children: [
                                        if (subtitle != null)
                                          Text(
                                            subtitle!,
                                            style: const TextStyle(
                                              fontSize: 12,
                                              color: Colors.grey,
                                            ),
                                          ),
                                        if (subtitle != null && showPill)
                                          const SizedBox(width: 8),
                                        if (showPill)
                                          ImportancePill(level: importance!),
                                      ],
                                    ),
                                  ),
                              ],
                            ),
                          ),
                          trailing,
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class ImportancePill extends StatelessWidget {
  final Importance level;

  const ImportancePill({super.key, required this.level});

  @override
  Widget build(BuildContext context) {
    final high = level == Importance.high;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
      decoration: BoxDecoration(
        color: high ? Colors.black : Colors.transparent,
        border: Border.all(color: Colors.black),
        borderRadius: BorderRadius.circular(10),
      ),
      child: Text(
        high ? 'Important' : 'Medium',
        style: TextStyle(
          fontSize: 11,
          fontWeight: FontWeight.w600,
          color: high ? Colors.white : Colors.black,
        ),
      ),
    );
  }
}
class CheckMark extends StatelessWidget {
  final bool done;
  final VoidCallback onTap;

  const CheckMark({super.key, required this.done, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: 24,
        height: 24,
        decoration: BoxDecoration(
          color: done ? Colors.black : Colors.transparent,
          border: Border.all(color: Colors.black, width: 2),
          borderRadius: BorderRadius.circular(6),
        ),
        child: done
            ? const Icon(Icons.check, size: 16, color: Colors.white)
            : null,
      ),
    );
  }
}