import 'package:calculator/calculator_engine.dart';
import 'package:flutter_test/flutter_test.dart';

CalculatorEngine press(String keys) {
  final engine = CalculatorEngine();
  for (final key in keys.split(' ')) {
    engine.press(key);
  }
  return engine;
}

void main() {
  test('starts at 0', () {
    expect(CalculatorEngine().expression, '0');
  });

  test('multiplication and division come before + and −', () {
    expect(press('2 + 3 × 4 =').expression, '14');
    expect(press('1 0 − 8 ÷ 2 =').expression, '6');
  });

  test('hides floating point noise', () {
    expect(press('0 . 1 + 0 . 2 =').expression, '0.3');
  });

  test('shows a live preview before =', () {
    expect(press('7 × 6').preview, '42');
    expect(press('7 × 6 +').preview, '42');
    expect(press('7').preview, '');
  });

  test('percent', () {
    expect(press('5 0 % =').expression, '0.5');
    expect(press('2 0 0 + 1 0 % =').expression, '220');
    expect(press('2 0 0 − 1 0 % =').expression, '180');
    expect(press('2 0 0 × 1 0 % =').expression, '20');
  });

  test('sign toggle', () {
    expect(press('5 ± × 3 =').expression, '−15');
    expect(press('8 + ± 3 =').expression, '5');
    expect(press('5 ± ±').expression, '5');
  });

  test('a second operator replaces the first', () {
    expect(press('6 + × 2 =').expression, '12');
  });

  test('only one decimal point per number, no leading zeros', () {
    expect(press('1 . 2 . 3').expression, '1.23');
    expect(press('0 0 7').expression, '7');
  });

  test('backspace and clear', () {
    expect(press('1 2 + ⌫ ⌫').expression, '1');
    expect(press('5 ⌫').expression, '0');
    expect(press('9 + 9 AC').expression, '0');
  });

  test('divide by zero shows an error and typing recovers', () {
    expect(press('5 ÷ 0 =').expression, CalculatorEngine.error);
    expect(press('5 ÷ 0 = 3').expression, '3');
    expect(press('5 ÷ 0 = +').expression, '0 +');
  });

  test('after =, a digit starts over and an operator continues', () {
    expect(press('2 + 2 = 9').expression, '9');
    expect(press('2 + 2 = × 3 =').expression, '12');
  });

  test('power binds tighter than × and is right-associative', () {
    expect(press('2 × 3 ^ 2 =').expression, '18');
    expect(press('2 ^ 3 ^ 2 =').expression, '512');
  });

  test('square root, square and reciprocal act on the current number', () {
    expect(press('9 √').expression, '3');
    expect(press('1 + 4 x² =').expression, '17');
    expect(press('4 1/x').expression, '0.25');
    expect(press('9 ± √').expression, CalculatorEngine.error);
    expect(press('0 1/x').expression, CalculatorEngine.error);
  });

  test('π', () {
    expect(press('π').expression, '3.14159265359');
    expect(press('2 × π =').expression, '6.28318530718');
  });

  test('groups thousands with commas', () {
    expect(press('1 2 3 4 5 6 7').expression, '1,234,567');
    expect(press('9 9 9 + 1 =').expression, '1,000');
    expect(press('1 2 3 4 . 5 6').expression, '1,234.56');
  });

  test('copyable value is the plain number', () {
    expect(press('1 2 × 3').copyableValue, '36');
    expect(press('1 0 0 0 ± =').copyableValue, '-1000');
  });

  test('recalled history results can be edited further', () {
    final engine = press('9 9 9 + 1 =');
    engine.recall(engine.history.first);
    engine.press('±');
    expect(engine.expression, '−1,000');
  });

  test('history survives a JSON round trip', () {
    final engine = press('5 × 5 =');
    final copy = CalculatorEngine()
      ..restoreHistory(
        engine.history.map((e) => HistoryEntry.fromJson(e.toJson())),
      );
    expect(copy.history.single.expression, '5 × 5');
    expect(copy.history.single.result, '25');
  });

  test('keeps history, newest first', () {
    final engine = press('1 + 1 = AC 3 × 3 =');
    expect(engine.history.map((e) => '${e.expression}=${e.result}'), [
      '3 × 3=9',
      '1 + 1=2',
    ]);
  });
}
