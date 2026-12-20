import 'package:athena/core/theme/app_theme.dart';
import 'package:athena/core/widgets/ui/ui.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

Widget _wrap(Widget child, {Brightness brightness = Brightness.light}) => MaterialApp(
      theme: brightness == Brightness.dark ? AppTheme.dark() : AppTheme.light(),
      home: Scaffold(body: Center(child: child)),
    );

void main() {
  testWidgets('AthenaButton variants render and fire callbacks', (tester) async {
    var taps = 0;
    for (final v in AthenaButtonVariant.values) {
      await tester.pumpWidget(_wrap(AthenaButton(label: 'Go', variant: v, onPressed: () => taps++)));
      await tester.tap(find.text('Go'));
    }
    expect(taps, AthenaButtonVariant.values.length);
  });

  testWidgets('AthenaButton loading disables taps', (tester) async {
    var taps = 0;
    await tester.pumpWidget(_wrap(AthenaButton(label: 'Go', loading: true, onPressed: () => taps++)));
    await tester.tap(find.byType(FilledButton));
    expect(taps, 0);
    expect(find.byType(CircularProgressIndicator), findsOneWidget);
  });

  testWidgets('AthenaBadge renders every tone in both brightness modes', (tester) async {
    for (final b in Brightness.values) {
      for (final tone in AthenaBadgeTone.values) {
        await tester.pumpWidget(_wrap(AthenaBadge(label: tone.name, tone: tone), brightness: b));
        expect(find.text(tone.name), findsOneWidget);
      }
    }
  });

  testWidgets('AthenaCard forwards taps', (tester) async {
    var tapped = false;
    await tester.pumpWidget(_wrap(AthenaCard(onTap: () => tapped = true, child: const Text('card'))));
    await tester.tap(find.text('card'));
    expect(tapped, isTrue);
  });

  testWidgets('AthenaSegmented changes value', (tester) async {
    String? picked;
    await tester.pumpWidget(_wrap(AthenaSegmented<String>(
      options: const {'a': 'Alpha', 'b': 'Beta'},
      value: 'a',
      onChanged: (v) => picked = v,
    )));
    await tester.tap(find.text('Beta'));
    expect(picked, 'b');
  });

  testWidgets('showAthenaSheet shows title and body', (tester) async {
    await tester.pumpWidget(_wrap(Builder(
      builder: (ctx) => TextButton(
        onPressed: () => showAthenaSheet<void>(
          context: ctx,
          title: 'Sheet title',
          builder: (_) => const Text('sheet body'),
        ),
        child: const Text('open'),
      ),
    )));
    await tester.tap(find.text('open'));
    await tester.pumpAndSettle();
    expect(find.text('Sheet title'), findsOneWidget);
    expect(find.text('sheet body'), findsOneWidget);
  });
}
