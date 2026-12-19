import 'dart:convert';
import 'package:slothy/data/database.dart';


// Every table we want to save
const _tables = [
  'tasks',
  'categories',
  'routine_items',
  'routine_checks',
  'work_log',
];

class Backup {
  // All the rows of all the tables, as one piece of text
  static Future<String> export() async {
    final db = await TaskDatabase.instance.database;
    final data = <String, Object?>{'app': 'slothy', 'format': 1};
    for (final table in _tables) {
      data[table] = await db.query(table);
    }
    return jsonEncode(data);
  }

  // Returns an error message, or null when everything went well
  static Future<String?> restore(String text) async {
    dynamic decoded;
    try {
      decoded = jsonDecode(text);
    } catch (_) {
      return 'This is not a Slothy backup.';
    }
    if (decoded is! Map || decoded['app'] != 'slothy') {
      return 'This is not a Slothy backup.';
    }
    final data = Map<String, dynamic>.from(decoded);
    for (final table in _tables) {
      if (data[table] is! List) return 'The backup is incomplete.';
    }

    final db = await TaskDatabase.instance.database;
    // all or nothing: if anything fails, nothing changes
    await db.transaction((txn) async {
      for (final table in _tables) {
        await txn.delete(table); // empty the shelf
      }
      for (final table in _tables) {
        for (final row in data[table] as List) {
          await txn.insert(table, Map<String, Object?>.from(row as Map));
        }
      }
    });
    return null;
  }
}