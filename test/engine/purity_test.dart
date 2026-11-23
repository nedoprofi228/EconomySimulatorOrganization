import 'dart:io';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test(
    'lib/engine/ must remain pure Dart without forbidden imports or APIs',
    () {
      final engineDir = Directory('lib/engine');
      expect(
        engineDir.existsSync(),
        isTrue,
        reason: 'Directory lib/engine must exist',
      );

      final forbiddenPatterns = <String>[
        'package:flutter',
        'dart:io',
        'dart:ui',
        'DateTime.now(',
        'Random(',
        'Stopwatch(',
        'Timer(',
      ];

      final dartFiles = engineDir
          .listSync(recursive: true)
          .whereType<File>()
          .where((file) => file.path.endsWith('.dart'))
          .toList();

      final violations = <String>[];

      for (final file in dartFiles) {
        final content = file.readAsStringSync();
        for (final pattern in forbiddenPatterns) {
          if (content.contains(pattern)) {
            violations.add(
              'Violation in ${file.path}: contains forbidden pattern "$pattern"',
            );
          }
        }
      }

      expect(
        violations,
        isEmpty,
        reason: 'Engine purity violated:\n${violations.join('\n')}',
      );
    },
  );

  test('lib/features/ must not contain direct ledger.post calls (F06)', () {
    final featuresDir = Directory('lib/features');
    expect(
      featuresDir.existsSync(),
      isTrue,
      reason: 'Directory lib/features must exist',
    );

    final dartFiles = featuresDir
        .listSync(recursive: true)
        .whereType<File>()
        .where((file) => file.path.endsWith('.dart'))
        .toList();

    final violations = <String>[];

    for (final file in dartFiles) {
      final lines = file.readAsLinesSync();
      for (var i = 0; i < lines.length; i++) {
        final line = lines[i];
        if (line.contains('.ledger.post(')) {
          violations.add(
            '${file.path}:${i + 1} contains direct ledger.post call',
          );
        }
      }
    }

    expect(
      violations,
      isEmpty,
      reason:
          'Direct ledger modifications found in lib/features:\n${violations.join('\n')}',
    );
  });
}
