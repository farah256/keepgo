import 'dart:math';
import 'package:flutter/material.dart';
import 'task_database.dart';

// The desk size. Change this one number to change the rule.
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
    with SingleTickerProviderStateMixin {
  late final TabController tabController;
  List<Task> tasks = [];

  @override
  void initState() {
    super.initState();
    tabController = TabController(length: 2, vsync: this);
    loadTasks();
  }

  @override
  void dispose() {
    tabController.dispose();
    super.dispose();
  }

  // ---- the two slices of the one list ----

  List<Task> get chaosTasks => tasks.where((t) => !t.inFocus).toList();

  // unfinished first (in the order you moved them), finished at the bottom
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

  Future<void> loadTasks() async {
    final loaded = await TaskDatabase.instance.getTasks();
    if (!mounted) return;
    setState(() {
      tasks = loaded;
    });
  }

  void showMessage(String text) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(text)));
  }

  Future<void> addTask(String title) async {
    final task = await TaskDatabase.instance.insert(title);
    setState(() {
      tasks.insert(0, task); // newest at the top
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
    });
    await TaskDatabase.instance.save(task);
  }

  Future<void> backToChaos(Task task) async {
    setState(() {
      task.focusPos = null;
      task.isDone = false;
    });
    await TaskDatabase.instance.save(task);
  }

  Future<void> toggleDone(Task task) async {
    // un-checking a finished task puts it back on the desk: is there room?
    if (task.isDone && activeFocusCount >= maxFocus) {
      showMessage('Your desk is full. Finish one first.');
      return;
    }
    setState(() {
      task.isDone = !task.isDone;
    });
    await TaskDatabase.instance.save(task);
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

  void openAddSheet() {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      builder: (context) => AddTaskSheet(onAdd: addTask),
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
                    'Nothing in focus.\nPick up to 3 from Chaos with the arrow.',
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
              const SizedBox(height: 16),
              const Text(
                'Slothy',
                style: TextStyle(fontSize: 28, fontWeight: FontWeight.w500),
              ),
              const SizedBox(height: 16),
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
  final void Function(String title) onAdd;

  const AddTaskSheet({super.key, required this.onAdd});

  @override
  State<AddTaskSheet> createState() => _AddTaskSheetState();
}

class _AddTaskSheetState extends State<AddTaskSheet> {
  final controller = TextEditingController();
  final focusNode = FocusNode();

  void submit(String text) {
    final title = text.trim();
    if (title.isEmpty) return;

    widget.onAdd(title);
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
      child: TextField(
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
    );
  }
}

// One card for both tabs. The right side (trailing) is the only difference:
// an arrow in Chaos, a checkbox in Focus.
class TaskCard extends StatelessWidget {
  final Task task;
  final Widget trailing;

  const TaskCard({super.key, required this.task, required this.trailing});

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
      decoration: BoxDecoration(
        color: const Color(0xFFF6F6F6),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Row(
        children: [
          Expanded(
            child: Text(
              task.title,
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w600,
                color: task.isDone ? Colors.grey : Colors.black,
                decoration: task.isDone ? TextDecoration.lineThrough : null,
              ),
            ),
          ),
          trailing,
        ],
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