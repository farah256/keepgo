class Category {
  final int? id;
  String name;
  int priority; // 1 (low) to 10 (high)
  int? lastDoneAt;
  bool mustDaily; // no longer used, kept in the database
  int color; // the color as one number (ARGB)

  Category({
    this.id,
    required this.name,
    required this.priority,
    this.lastDoneAt,
    this.mustDaily = false,
    required this.color,
  });

  factory Category.fromMap(Map<String, Object?> map) {
    return Category(
      id: map['id'] as int,
      name: map['name'] as String,
      priority: map['priority'] as int,
      lastDoneAt: map['lastDoneAt'] as int?,
      mustDaily: map['mustDaily'] == 1,
      color: (map['color'] as int?) ?? 0xFFCFCFCF,
    );
  }
}