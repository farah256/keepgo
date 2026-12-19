// '2026-12-19': one text per day. In this format, alphabetical order = date order.
String dayKey(DateTime d) =>
    '${d.year}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';