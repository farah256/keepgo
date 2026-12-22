import 'dart:math';
import 'package:keepgo/models/task.dart';
import 'package:keepgo/models/category.dart';

const int noCategoryPriority = 1; // a task with no category
const int maxBoostDays = 10; // time stops adding points after this

int daysSince(int millis, DateTime now) {
  final days = now
      .difference(DateTime.fromMillisecondsSinceEpoch(millis))
      .inDays;
  return max(0, min(maxBoostDays, days));
}

// Higher score = higher in Chaos
int taskScore(Task task, Category? category, DateTime now) {
  final priority = category?.priority ?? noCategoryPriority;

  // 1. How important is the category? (counts most)
  final importance = priority * 5;

  // 2. How long since this category was last worked on?
  //    Never worked on = the full boost.
  final lastDone = category?.lastDoneAt;
  final neglect = lastDone == null ? maxBoostDays : daysSince(lastDone, now);

  // 3. How long has this task been waiting?
  final waiting = daysSince(task.createdAt, now);

  return importance + neglect + waiting;
}

enum Importance { high, medium, low }

// The thresholds live here, change them if the pills feel too rare or too common
Importance importanceOf(int score) {
  if (score >= 50) return Importance.high;
  if (score >= 30) return Importance.medium;
  return Importance.low;
}
