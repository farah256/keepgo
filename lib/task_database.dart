import 'package:path/path.dart';
import 'package:sqflite/sqflite.dart';

class Task {
  final int? id; // the database gives each task its number
  final String title;
  bool isDone;

  Task({this.id, required this.title, this.isDone = false});

  // SQLite stores 0/1, not true/false
  factory Task.fromMap(Map<String, Object?> map) {
    return Task(
      id: map['id'] as int,
      title: map['title'] as String,
      isDone: map['isDone'] == 1,
    );
  }
}

class TaskDatabase {
  // One single cabinet for the whole app
  static final TaskDatabase instance = TaskDatabase._();
  TaskDatabase._();

  Database? _db;

  Future<Database> get database async {
    _db ??= await _open();
    return _db!;
  }

  Future<Database> _open() async {
    final path = join(await getDatabasesPath(), 'slothy.db');
    return openDatabase(
      path,
      version: 1,
      onCreate: (db, version) {
        return db.execute('''
          CREATE TABLE tasks (
            id INTEGER PRIMARY KEY AUTOINCREMENT,
            title TEXT NOT NULL,
            isDone INTEGER NOT NULL DEFAULT 0
          )
        ''');
      },
    );
  }

  // READ everything
  Future<List<Task>> getTasks() async {
    final db = await database;
    final rows = await db.query('tasks', orderBy: 'id');
    return rows.map(Task.fromMap).toList();
  }

  // WRITE a new task, and return it with its new id
  Future<Task> insert(String title) async {
    final db = await database;
    final id = await db.insert('tasks', {'title': title, 'isDone': 0});
    return Task(id: id, title: title);
  }

  // WRITE a change
  Future<void> updateDone(Task task) async {
    final db = await database;
    await db.update(
      'tasks',
      {'isDone': task.isDone ? 1 : 0},
      where: 'id = ?',
      whereArgs: [task.id],
    );
  }
}