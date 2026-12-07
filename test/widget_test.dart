import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:calculator/main.dart';

String textOf(WidgetTester tester, String key) =>
    tester.widget<Text>(find.byKey(Key(key))).data!;

Finder button(String label) =>
    find.byWidgetPredicate((w) => w is CalculatorKey && w.label == label);

Future<void> tapAll(WidgetTester tester, List<String> labels) async {
  for (final label in labels) {
    await tester.tap(button(label));
    await tester.pumpAndSettle();
  }
}

void main() {
  testWidgets('tapping keys calculates a result', (tester) async {
    await tester.pumpWidget(const CalculatorApp());

    await tapAll(tester, ['7', '×', '6']);
    expect(textOf(tester, 'preview'), '= 42');

    await tapAll(tester, ['=']);
    expect(textOf(tester, 'expression'), '42');

    await tester.tap(find.byTooltip('History'));
    await tester.pumpAndSettle();
    expect(find.text('7 × 6'), findsOneWidget);
  });

  testWidgets('theme can be switched', (tester) async {
    await tester.pumpWidget(const CalculatorApp());

    await tester.tap(find.byTooltip('Light mode'));
    await tester.pumpAndSettle();

    expect(find.byTooltip('Dark mode'), findsOneWidget);
  });

  testWidgets('scientific keys can be shown and used', (tester) async {
    await tester.pumpWidget(const CalculatorApp());
    expect(button('√'), findsNothing);

    await tester.tap(find.byTooltip('Scientific keys'));
    await tester.pumpAndSettle();

    await tapAll(tester, ['2', 'xʸ', '1', '0', '=']);
    expect(textOf(tester, 'expression'), '1,024');
  });

  testWidgets('long-pressing the display copies the result', (tester) async {
    String? copied;
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
      SystemChannels.platform,
      (call) async {
        if (call.method == 'Clipboard.setData') {
          copied = (call.arguments as Map)['text'] as String;
        }
        return null;
      },
    );
    await tester.pumpWidget(const CalculatorApp());

    await tapAll(tester, ['1', '2', '3', '4']);
    await tester.longPress(find.byKey(const Key('expression')));
    await tester.pumpAndSettle();

    expect(copied, '1234');
  });

  testWidgets('settings and history are remembered', (tester) async {
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();

    await tester.pumpWidget(CalculatorApp(prefs: prefs));
    await tester.tap(find.byTooltip('Light mode'));
    await tester.pumpAndSettle();
    await tapAll(tester, ['3', '+', '4', '=']);

    // Start the app again from the saved settings.
    await tester.pumpWidget(const SizedBox());
    await tester.pumpWidget(CalculatorApp(prefs: prefs));
    await tester.pumpAndSettle();

    expect(find.byTooltip('Dark mode'), findsOneWidget);
    await tester.tap(find.byTooltip('History'));
    await tester.pumpAndSettle();
    expect(find.text('3 + 4'), findsOneWidget);
  });

  testWidgets('accent color can be changed', (tester) async {
    await tester.pumpWidget(const CalculatorApp());

    await tester.tap(find.byTooltip('Theme color'));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Mint'));
    await tester.pumpAndSettle();

    await tester.tap(find.byTooltip('Theme color'));
    await tester.pumpAndSettle();
    final mint = find.descendant(
      of: find.byTooltip('Mint'),
      matching: find.byIcon(Icons.check),
    );
    expect(mint, findsOneWidget);
  });

  testWidgets('info button shows developer info', (tester) async {
    await tester.pumpWidget(const CalculatorApp());

    await tester.tap(find.byTooltip('Developer info'));
    await tester.pumpAndSettle();
    expect(find.text(DeveloperInfo.name), findsOneWidget);

    await tester.tap(find.text('Close'));
    await tester.pumpAndSettle();
    expect(find.text(DeveloperInfo.name), findsNothing);
  });

  testWidgets('fits a small landscape screen', (tester) async {
    tester.view.physicalSize = const Size(640, 360);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(const CalculatorApp());
    await tester.tap(find.byTooltip('Scientific keys'));
    await tester.pumpAndSettle();

    expect(tester.takeException(), isNull);
  });
}
