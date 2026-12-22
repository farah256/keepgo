import 'package:flutter/foundation.dart';

// A shared number. When it changes, every screen that is listening reloads
// its data. The menu bumps it each time you switch rooms.
final ValueNotifier<int> dataVersion = ValueNotifier<int>(0);