import 'package:flutter/services.dart';

enum HapticLevel { l1, l2, l3 }

abstract final class AppHaptics {
  static final _clock = Stopwatch()..start();
  static final _last = <HapticLevel, int>{};
  static void pulse(HapticLevel level) {
    final now = _clock.elapsedMilliseconds;
    if (now - (_last[level] ?? -300) < 95) return;
    _last[level] = now;
    switch (level) {
      case HapticLevel.l1:
        HapticFeedback.selectionClick();
      case HapticLevel.l2:
        HapticFeedback.lightImpact();
      case HapticLevel.l3:
        HapticFeedback.mediumImpact();
    }
  }

  static void l1() => pulse(HapticLevel.l1);
  static void l2() => pulse(HapticLevel.l2);
  static void l3() => pulse(HapticLevel.l3);
}
