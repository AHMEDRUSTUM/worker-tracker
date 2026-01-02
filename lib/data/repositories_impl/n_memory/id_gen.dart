import 'dart:math';

class IdGen {
  static final _rand = Random();
  static String make([String prefix = 'id']) {
    final n = _rand.nextInt(0xFFFFFFFF);
    return '$prefix-${DateTime.now().millisecondsSinceEpoch}-$n';
    }
}
