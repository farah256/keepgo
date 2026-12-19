class Task {
  final int? id;
  final String title;
  bool isDone;
  int? focusPos; // null = Chaos; a number = Focus, and its order
  String? focusDay;
  int? categoryId;
  final int createdAt;

  Task({
    this.id,
    required this.title,
    this.isDone = false,
    this.focusPos,
    this.focusDay,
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
      focusDay: map['focusDay'] as String?,
      categoryId: map['categoryId'] as int?,
      createdAt:
          (map['createdAt'] as int?) ?? DateTime.now().millisecondsSinceEpoch,
    );
  }

  // the opposite of fromMap: needed to put a task back (undo)
  Map<String, Object?> toMap() => {
        'id': id,
        'title': title,
        'isDone': isDone ? 1 : 0,
        'focusPos': focusPos,
        'focusDay': focusDay,
        'categoryId': categoryId,
        'createdAt': createdAt,
      };
}