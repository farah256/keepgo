import 'package:path/path.dart';
import 'package:sqflite/sqflite.dart';
import 'package:slothy/models/task.dart';
import 'package:slothy/models/category.dart';
import 'package:slothy/utils/colors.dart';
import 'package:slothy/utils/dates.dart';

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
      version: 8, // was 7
      // brand-new install: build the final shape directly
      onCreate: (db, version) async {
        await db.execute('''
          CREATE TABLE tasks (
            id INTEGER PRIMARY KEY AUTOINCREMENT,
            title TEXT NOT NULL,
            isDone INTEGER NOT NULL DEFAULT 0,
            focusPos INTEGER,
            focusDay TEXT,
            categoryId INTEGER,
            createdAt INTEGER NOT NULL
          )
        ''');
        await _createCategories(db);
        await _createRoutineTables(db);
        await _createWorkLog(db);
      },
      // existing install: renovate step by step, keeping the data
      onUpgrade: (db, oldVersion, newVersion) async {
        if (oldVersion < 2) {
          await db.execute('ALTER TABLE tasks ADD COLUMN categoryId INTEGER');
          await db.execute('ALTER TABLE tasks ADD COLUMN createdAt INTEGER');
          await db.update(
            'tasks',
            {'createdAt': DateTime.now().millisecondsSinceEpoch},
          );
          await _createCategories(db); // already has the newest shape
        }
        if (oldVersion < 3) {
          await db.execute('ALTER TABLE tasks ADD COLUMN focusDay TEXT');
          // tasks already on the desk count as "moved today"
          await db.update(
            'tasks',
            {'focusDay': dayKey(DateTime.now())},
            where: 'focusPos IS NOT NULL',
          );
          if (oldVersion >= 2) {
            // categories table exists without the star column: add it
            await db.execute(
              'ALTER TABLE categories ADD COLUMN mustDaily INTEGER NOT NULL DEFAULT 0',
            );
            await db.update(
              'categories',
              {'mustDaily': 1},
              where: 'name = ?',
              whereArgs: ['Work'],
            );
          }
        }
        if (oldVersion < 4) {
          await _createRoutineTables(db);
        }
        if (oldVersion < 5) {
          // the sleep tracker is gone, so its table goes too
          await db.execute('DROP TABLE IF EXISTS sleep_log');
        }
        if (oldVersion < 6) {
          await _createWorkLog(db);
        }

        if (oldVersion >= 2 && oldVersion < 7) {
          await db.execute('ALTER TABLE categories ADD COLUMN color INTEGER');
          final rows = await db.query('categories', orderBy: 'id');
          final used = <int>[];
          for (final r in rows) {
            final color = randomNudeColor(used);
            used.add(color);
            await db.update(
              'categories',
              {'color': color},
              where: 'id = ?',
              whereArgs: [r['id']],
            );
          }
        }
                if (oldVersion == 7) {
          // give the existing categories new nude colors
          final rows = await db.query('categories', orderBy: 'id');
          final used = <int>[];
          for (final r in rows) {
            final color = randomNudeColor(used);
            used.add(color);
            await db.update(
              'categories',
              {'color': color},
              where: 'id = ?',
              whereArgs: [r['id']],
            );
          }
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
        lastDoneAt INTEGER,
        mustDaily INTEGER NOT NULL DEFAULT 0,
        color INTEGER
      )
    ''');
    final used = <int>[];
    for (final c in [
      ['Work', 9],
      ['Health', 8],
      ['Family', 6],
      ['Hobbies', 3],
    ]) {
      final color = randomNudeColor(used);
      used.add(color);
      await db.insert('categories', {
        'name': c[0],
        'priority': c[1],
        'mustDaily': 0,
        'color': color,
      });
    }
  }
  Future<void> _createRoutineTables(Database db) async {
    await db.execute('''
      CREATE TABLE routine_items (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        title TEXT NOT NULL,
        createdDay TEXT NOT NULL,
        archivedDay TEXT
      )
    ''');
    await db.execute('''
      CREATE TABLE routine_checks (
        day TEXT NOT NULL,
        itemId INTEGER NOT NULL,
        PRIMARY KEY (day, itemId)
      )
    ''');
    
  }

    Future<void> _createWorkLog(Database db) async {
    await db.execute('''
      CREATE TABLE work_log (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        taskId INTEGER NOT NULL,
        title TEXT NOT NULL,
        categoryId INTEGER,
        categoryName TEXT NOT NULL,
        day TEXT NOT NULL,
        hours REAL NOT NULL DEFAULT 0
      )
    ''');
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
        'focusDay': task.focusDay,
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

  // Put a deleted task back, with its old id (for Undo)
  Future<void> restore(Task task) async {
    final db = await database;
    await db.insert(
      'tasks',
      task.toMap(),
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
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

    Future<void> insertCategory(String name, int priority, int color) async {
    final db = await database;
    await db.insert('categories', {
      'name': name,
      'priority': priority,
      'mustDaily': 0,
      'color': color,
    });
  }

  Future<void> saveCategory(Category c) async {
    final db = await database;
    await db.update(
      'categories',
      {
        'name': c.name,
        'priority': c.priority,
        'lastDoneAt': c.lastDoneAt,
        'mustDaily': c.mustDaily ? 1 : 0,
        'color': c.color,
      },
      where: 'id = ?',
      whereArgs: [c.id],
    );
  }

  Future<void> deleteCategory(Category c) async {
    final db = await database;
    await db.update(
      'tasks',
      {'categoryId': null},
      where: 'categoryId = ?',
      whereArgs: [c.id],
    );
    await db.delete('categories', where: 'id = ?', whereArgs: [c.id]);
  }
}