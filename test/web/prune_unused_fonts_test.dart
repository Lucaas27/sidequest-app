import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

void main() {
  test('app code never imports the Lucide weight icon sets', () {
    // The web build removes the Lucide100 to Lucide600 fonts
    // (scripts/web/prune_unused_fonts.mjs). Importing a weight set would need
    // them, so keep to lucide_icons.dart, which uses the plain "Lucide" font.
    final weightImport = RegExp(
      r'''lucide_icons_flutter/lucide_icons_(\d{3}|weights)\.dart''',
    );
    final offenders = [
      for (final file in Directory('lib').listSync(recursive: true))
        if (file is File &&
            file.path.endsWith('.dart') &&
            weightImport.hasMatch(file.readAsStringSync()))
          file.path,
    ];
    expect(offenders, isEmpty);
  });

  test('the prune script removes the unused fonts and --check passes', () {
    final dir = Directory.systemTemp.createTempSync('prune_fonts_');
    addTearDown(() => dir.deleteSync(recursive: true));
    const base = 'packages/lucide_icons_flutter';
    final fontDir = Directory('${dir.path}/assets/$base/assets/build_font')
      ..createSync(recursive: true);
    File('${dir.path}/main.dart.js').writeAsStringSync('// app');
    final families = <Map<String, Object>>[
      {
        'family': '$base/Lucide',
        'fonts': [
          {'asset': '$base/assets/lucide.ttf'},
        ],
      },
      for (final w in [100, 200, 300, 400, 500, 600])
        {
          'family': '$base/Lucide$w',
          'fonts': [
            {'asset': '$base/assets/build_font/LucideVariable-w$w.ttf'},
          ],
        },
    ];
    File('${dir.path}/assets/FontManifest.json')
        .writeAsStringSync(jsonEncode(families));
    for (final w in [100, 200, 300, 400, 500, 600]) {
      File('${fontDir.path}/LucideVariable-w$w.ttf').writeAsStringSync('x');
    }

    ProcessResult run(List<String> args) => Process.runSync('node', [
      'scripts/web/prune_unused_fonts.mjs',
      ...args,
      dir.path,
    ]);

    expect(run(['--check']).exitCode, 1, reason: 'weights present');
    final pruned = run([]);
    expect(pruned.exitCode, 0, reason: '${pruned.stderr}');
    expect(run(['--check']).exitCode, 0);
    final left = jsonDecode(
      File('${dir.path}/assets/FontManifest.json').readAsStringSync(),
    ) as List;
    expect(left.map((f) => (f as Map)['family']), ['$base/Lucide']);
    expect(fontDir.listSync(), isEmpty);
  });
}
