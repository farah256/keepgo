import 'dart:math';

final _random = Random();

// Category colors, taken from your mood boards.
// Add or change colors here as you like.
const List<int> _themePalette = [
  0xFF8FB8D8, // icy blue
  0xFF2C3E66, // midnight navy
  0xFF6F7C8E, // smoky slate
  0xFF6E3B62, // deep plum
  0xFF9A6B90, // dusty mauve
  0xFFE3A9B4, // blush pink
  0xFFB58F8A, // rose taupe
  0xFFC8794A, // copper orange
  0xFF8B2F45, // burgundy
  0xFFF0D98A, // butter
  0xFFD9A524, // mustard
  0xFF2E6B73, // deep teal
  0xFF6A4A3A, // espresso
  0xFFA9BED0, // washed blue-gray
];

// Picks a random theme color, preferring ones not in `used`
int randomThemeColor(List<int> used) {
  final free = _themePalette.where((c) => !used.contains(c)).toList();
  final pool = free.isEmpty ? _themePalette : free;
  return pool[_random.nextInt(pool.length)];
}