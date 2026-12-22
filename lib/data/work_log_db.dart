import 'package:keepgo/data/database.dart';
import 'package:keepgo/models/task.dart';
import 'package:keepgo/utils/dates.dart';
import 'package:sqflite/sqflite.dart';

class WorkEntry {
  final String day;
  final String title;
  final String category;
  final double hours;

  WorkEntry({
    required this.day,
    required this.title,
    required this.category,
    required this.hours,
  });
}

class WorkLogDb {
  static final WorkLogDb instance = WorkLogDb._();
  WorkLogDb._();

  Future<Database> get _db => TaskDatabase.instance.database;

  // Print the receipt. One receipt per task, so we replace an old one.
  Future<void> log(Task task, String? categoryName, double hours) async {
    final db = await _db;
    await db.delete('work_log', where: 'taskId = ?', whereArgs: [task.id]);
    await db.insert('work_log', {
      'taskId': task.id,
      'title': task.title,
      'categoryId': task.categoryId,
      // the NAME is copied, so deleting a category later doesn't erase history
      'categoryName': categoryName ?? 'No category',
      'day': dayKey(DateTime.now()),
      'hours': hours,
    });
  }

  // Un-checking a task: tear up its receipt
  Future<void> remove(Task task) async {
    final db = await _db;
    await db.delete('work_log', where: 'taskId = ?', whereArgs: [task.id]);
  }

  // Newest first
  Future<List<WorkEntry>> entriesBetween(String from, String to) async {
    final db = await _db;
    final rows = await db.query(
      'work_log',
      where: 'day >= ? AND day <= ?',
      whereArgs: [from, to],
      orderBy: 'day DESC, id DESC',
    );
    return rows
        .map(
          (r) => WorkEntry(
            day: r['day'] as String,
            title: r['title'] as String,
            category: r['categoryName'] as String,
            hours: (r['hours'] as num).toDouble(),
          ),
        )
        .toList();
  }
}
