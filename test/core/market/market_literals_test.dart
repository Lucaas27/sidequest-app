import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

/// Acceptance rule for #101: no currency sign or "mi" unit is written in
/// `lib/` outside the market config. Those belong in `lib/core/market/`.
void main() {
  // A dollar sign that starts no Dart interpolation ($name, ${expr}) and is
  // not a record field access (.$1). Catches '$', r'$42' and '\$'.
  final literalDollar = RegExp(r'(?<![.\w])\$(?![A-Za-z_{])');
  final milesUnit = RegExp(r'\bmi\b');

  test('no dollar sign or mi literal in lib outside the market config', () {
    final hits = <String>[];
    for (final file in Directory('lib').listSync(recursive: true)) {
      if (file is! File || !file.path.endsWith('.dart')) continue;
      final path = file.path.replaceAll('\\', '/');
      if (path.endsWith('lib/core/market/market.dart')) continue;
      final lines = file.readAsLinesSync();
      for (var i = 0; i < lines.length; i++) {
        final line = lines[i];
        if (literalDollar.hasMatch(line) || milesUnit.hasMatch(line)) {
          hits.add('$path:${i + 1}: ${line.trim()}');
        }
      }
    }
    expect(hits, isEmpty, reason: hits.join('\n'));
  });
}
