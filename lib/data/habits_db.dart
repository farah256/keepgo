import 'package:keepgo/data/database.dart';
import 'package:keepgo/utils/dates.dart';
import 'package:sqflite/sqflite.dart';

class Habit {
  final int id;
  final String title;
  final String createdDay;
  final String? archivedDay;

  Habit({
    required this.id,
    required this.title,
    required this.createdDay,
    this.archivedDay,
  });

  // Did this habit exist on that day?
  bool activeOn(String day) {
    return createdDay.compareTo(day) <= 0 &&
        (archivedDay == null || day.compareTo(archivedDay!) < 0);
  }
}

class HabitsDb {
  static final HabitsDb instance = HabitsDb._();
  HabitsDb._();

  Future<Database> get _db => TaskDatabase.instance.database;

  // Habits that existed at some point between two days (inclusive)
  Future<List<Habit>> habitsBetween(String from, String to) async {
    final db = await _db;
    final rows = await db.query(
      'routine_items',
      where: 'createdDay <= ? AND (archivedDay IS NULL OR archivedDay > ?)',
      whereArgs: [to, from],
      orderBy: 'id',
    );
    return rows
        .map(
          (r) => Habit(
            id: r['id'] as int,
            title: r['title'] as String,
            createdDay: r['createdDay'] as String,
            archivedDay: r['archivedDay'] as String?,
          ),
        )
        .toList();
  }

  // habit id -> the days it was checked, inside the range
  Future<Map<int, Set<String>>> checksBetween(String from, String to) async {
    final db = await _db;
    final rows = await db.query(
      'routine_checks',
      where: 'day >= ? AND day <= ?',
      whereArgs: [from, to],
    );
    final map = <int, Set<String>>{};
    for (final r in rows) {
      map
          .putIfAbsent(r['itemId'] as int, () => <String>{})
          .add(r['day'] as String);
    }
    return map;
  }

  // "A row exists = checked"
  Future<void> setChecked(String day, int habitId, bool checked) async {
    final db = await _db;
    if (checked) {
      await db.insert('routine_checks', {
        'day': day,
        'itemId': habitId,
      }, conflictAlgorithm: ConflictAlgorithm.ignore);
    } else {
      await db.delete(
        'routine_checks',
        where: 'day = ? AND itemId = ?',
        whereArgs: [day, habitId],
      );
    }
  }

  Future<void> addHabit(String title) async {
    final db = await _db;
    await db.insert('routine_items', {
      'title': title,
      'createdDay': dayKey(DateTime.now()),
    });
  }

  // "Delete" = retire from today onward. The past stays as it was.
  Future<void> archiveHabit(int id) async {
    final db = await _db;
    final today = dayKey(DateTime.now());
    await db.update(
      'routine_items',
      {'archivedDay': today},
      where: 'id = ?',
      whereArgs: [id],
    );
    await db.delete(
      'routine_checks',
      where: 'itemId = ? AND day >= ?',
      whereArgs: [id, today],
    );
  }

  // Undo a removal. (Today's check of that habit is not brought back.)
  Future<void> unarchiveHabit(int id) async {
    final db = await _db;
    await db.update(
      'routine_items',
      {'archivedDay': null},
      where: 'id = ?',
      whereArgs: [id],
    );
  }
}
