import 'package:path/path.dart';
import 'package:sqflite/sqflite.dart';

class Task {
  final int? id;
  final String title;
  bool isDone;
  int? focusPos; // null = still in Chaos; a number = in Focus, and its order

  Task({this.id, required this.title, this.isDone = false, this.focusPos});

  bool get inFocus => focusPos != null;

  factory Task.fromMap(Map<String, Object?> map) {
    return Task(
      id: map['id'] as int,
      title: map['title'] as String,
      isDone: map['isDone'] == 1,
      focusPos: map['focusPos'] as int?,
    );
  }
}

class TaskDatabase {
  static final TaskDatabase instance = TaskDatabase._();
  TaskDatabase._();

  Database? _db;

  Future<Database> get database async {
    _db ??= await _open();
    return _db!;
  }

  Future<Database> _open() async {
    // new file name = a fresh cabinet, so the old test tasks are left behind
    final path = join(await getDatabasesPath(), 'slothy2.db');
    return openDatabase(
      path,
      version: 1,
      onCreate: (db, version) {
        return db.execute('''
          CREATE TABLE tasks (
            id INTEGER PRIMARY KEY AUTOINCREMENT,
            title TEXT NOT NULL,
            isDone INTEGER NOT NULL DEFAULT 0,
            focusPos INTEGER
          )
        ''');
      },
    );
  }

  // newest first, so what you just wrote is at the top
  Future<List<Task>> getTasks() async {
    final db = await database;
    final rows = await db.query('tasks', orderBy: 'id DESC');
    return rows.map(Task.fromMap).toList();
  }

  Future<Task> insert(String title) async {
    final db = await database;
    final id = await db.insert('tasks', {'title': title, 'isDone': 0});
    return Task(id: id, title: title);
  }

  // saves both things that can change: done and focus position
  Future<void> save(Task task) async {
    final db = await database;
    await db.update(
      'tasks',
      {'isDone': task.isDone ? 1 : 0, 'focusPos': task.focusPos},
      where: 'id = ?',
      whereArgs: [task.id],
    );
  }

  Future<void> delete(Task task) async {
    final db = await database;
    await db.delete('tasks', where: 'id = ?', whereArgs: [task.id]);
  }

  // remove every finished task that sits in Focus
  Future<void> deleteDone() async {
    final db = await database;
    await db.delete('tasks', where: 'isDone = 1');
  }
}