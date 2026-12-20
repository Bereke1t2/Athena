import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

List<String> _scan(Pattern pattern, {Set<String> allow = const {}}) {
  final offenders = <String>[];
  for (final entity in Directory('lib/features').listSync(recursive: true)) {
    if (entity is! File || !entity.path.endsWith('.dart')) continue;
    if (allow.contains(entity.path)) continue;
    final lines = entity.readAsLinesSync();
    for (var i = 0; i < lines.length; i++) {
      if (lines[i].contains(pattern)) {
        offenders.add('${entity.path}:${i + 1}');
      }
    }
  }
  return offenders;
}

void main() {
  test('feature screens use design tokens instead of raw color literals', () {
    final offenders = _scan('Color(0x');
    expect(offenders, isEmpty, reason: offenders.join('\n'));
  });

  test('feature screens use the type scale instead of fontSize literals', () {
    // The brand mark takes its size as a widget parameter, not a text style.
    final offenders = _scan(
      'fontSize:',
      allow: {'lib/features/ai/presentation/chat/chat_top_bar.dart'},
    );
    expect(offenders, isEmpty, reason: offenders.join('\n'));
  });

  test('feature screens do not branch colors on dark mode', () {
    final offenders = _scan(RegExp(r'isDark\s*\?'));
    expect(offenders, isEmpty, reason: offenders.join('\n'));
  });
}
