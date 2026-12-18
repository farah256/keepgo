import 'package:path/path.dart';
import 'package:sqflite/sqflite.dart';

class Category {
  final int? id;
  String name;
  int priority; // 1 (low) to 5 (high)
  int? lastDoneAt; // when a task of this category was last finished

  Category({
    this.id,
    required this.name,
    required this.priority,
    this.lastDoneAt,
  });

  factory Category.fromMap(Map<String, Object?> map) {
    return Category(
      id: map['id'] as int,
      name: map['name'] as String,
      priority: map['priority'] as int,
      lastDoneAt: map['lastDoneAt'] as int?,
    );
  }
}

class Task {
  final int? id;
  final String title;
  bool isDone;
  int? focusPos; // null = Chaos; a number = Focus, and its order
  int? categoryId; // null = no category
  final int createdAt; // milliseconds, so we know how long it has waited

  Task({
    this.id,
    required this.title,
    this.isDone = false,
    this.focusPos,
    this.categoryId,
    required this.createdAt,
  });

  bool get inFocus => focusPos != null;

  factory Task.fromMap(Map<String, Object?> map) {
    return Task(
      id: map['id'] as int,
      title: map['title'] as String,
      isDone: map['isDone'] == 1,
      focusPos: map['focusPos'] as int?,
      categoryId: map['categoryId'] as int?,
      createdAt:
          (map['createdAt'] as int?) ?? DateTime.now().millisecondsSinceEpoch,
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
    final path = join(await getDatabasesPath(), 'slothy2.db');
    return openDatabase(
      path,
      version: 2, // was 1
      // brand-new install: build the final shape directly
      onCreate: (db, version) async {
        await db.execute('''
          CREATE TABLE tasks (
            id INTEGER PRIMARY KEY AUTOINCREMENT,
            title TEXT NOT NULL,
            isDone INTEGER NOT NULL DEFAULT 0,
            focusPos INTEGER,
            categoryId INTEGER,
            createdAt INTEGER NOT NULL
          )
        ''');
        await _createCategories(db);
      },
      // existing install (version 1): renovate with the tasks still inside
      onUpgrade: (db, oldVersion, newVersion) async {
        if (oldVersion < 2) {
          await db.execute('ALTER TABLE tasks ADD COLUMN categoryId INTEGER');
          await db.execute('ALTER TABLE tasks ADD COLUMN createdAt INTEGER');
          await db.update(
            'tasks',
            {'createdAt': DateTime.now().millisecondsSinceEpoch},
          );
          await _createCategories(db);
        }
      },
    );
  }

  Future<void> _createCategories(Database db) async {
    await db.execute('''
      CREATE TABLE categories (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        name TEXT NOT NULL,
        priority INTEGER NOT NULL,
        lastDoneAt INTEGER
      )
    ''');
    // starting categories: you can change or delete them in the app
    for (final c in [
      ['Work', 5],
      ['Health', 4],
      ['Family', 3],
      ['Hobbies', 2],
    ]) {
      await db.insert('categories', {'name': c[0], 'priority': c[1]});
    }
  }

  // ---- tasks ----

  Future<List<Task>> getTasks() async {
    final db = await database;
    final rows = await db.query('tasks', orderBy: 'id DESC');
    return rows.map(Task.fromMap).toList();
  }

  Future<Task> insert(String title, int? categoryId) async {
    final db = await database;
    final now = DateTime.now().millisecondsSinceEpoch;
    final id = await db.insert('tasks', {
      'title': title,
      'isDone': 0,
      'categoryId': categoryId,
      'createdAt': now,
    });
    return Task(id: id, title: title, categoryId: categoryId, createdAt: now);
  }

  Future<void> save(Task task) async {
    final db = await database;
    await db.update(
      'tasks',
      {
        'isDone': task.isDone ? 1 : 0,
        'focusPos': task.focusPos,
        'categoryId': task.categoryId,
      },
      where: 'id = ?',
      whereArgs: [task.id],
    );
  }

  Future<void> delete(Task task) async {
    final db = await database;
    await db.delete('tasks', where: 'id = ?', whereArgs: [task.id]);
  }

  Future<void> deleteDone() async {
    final db = await database;
    await db.delete('tasks', where: 'isDone = 1');
  }

  // ---- categories ----

  Future<List<Category>> getCategories() async {
    final db = await database;
    final rows = await db.query('categories', orderBy: 'priority DESC, name');
    return rows.map(Category.fromMap).toList();
  }

  Future<void> insertCategory(String name, int priority) async {
    final db = await database;
    await db.insert('categories', {'name': name, 'priority': priority});
  }

  Future<void> saveCategory(Category c) async {
    final db = await database;
    await db.update(
      'categories',
      {'name': c.name, 'priority': c.priority, 'lastDoneAt': c.lastDoneAt},
      where: 'id = ?',
      whereArgs: [c.id],
    );
  }

  Future<void> deleteCategory(Category c) async {
    final db = await database;
    // tasks of this category become "no category"
    await db.update(
      'tasks',
      {'categoryId': null},
      where: 'categoryId = ?',
      whereArgs: [c.id],
    );
    await db.delete('categories', where: 'id = ?', whereArgs: [c.id]);
  }
}