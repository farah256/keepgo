import 'dart:math';

final _random = Random();

// Soft, earthy "nude" tones. Add or change colors here as you like.
const List<int> _nudePalette = [
  0xFFE3B5A4, // blush
  0xFFD8B79A, // sand
  0xFFC9967A, // clay
  0xFFB98B6C, // caramel
  0xFFA67B5B, // mocha
  0xFFCFA3A3, // dusty rose
  0xFFB8A396, // taupe
  0xFFE5A98F, // apricot
  0xFFB5A8B8, // dusty mauve
  0xFFA9B29A, // sage
  0xFFC9B79C, // oat
  0xFFB07C70, // terracotta
];

// Picks a random nude color, preferring ones not in `used`
int randomNudeColor(List<int> used) {
  final free = _nudePalette.where((c) => !used.contains(c)).toList();
  final pool = free.isEmpty ? _nudePalette : free;
  return pool[_random.nextInt(pool.length)];
}