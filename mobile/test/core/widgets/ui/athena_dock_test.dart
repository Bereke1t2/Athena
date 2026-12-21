import 'package:athena/core/theme/app_theme.dart';
import 'package:athena/core/widgets/ui/ui.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('docked surfaces share gutter and stack without overlap',
      (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.dark(),
        home: const Scaffold(
          body: Align(
            alignment: Alignment.bottomCenter,
            child: AthenaDock(
              children: [
                AthenaDockSurface(child: SizedBox(key: Key('a'), height: 48)),
                AthenaDockSurface(child: SizedBox(key: Key('b'), height: 48)),
              ],
            ),
          ),
        ),
      ),
    );

    final a = tester.getRect(find.byKey(const Key('a')));
    final b = tester.getRect(find.byKey(const Key('b')));
    expect(a.left, b.left);
    expect(a.width, b.width);
    expect(a.bottom <= b.top, isTrue);
    expect(a.left, AthenaSpace.md);
  });
}
