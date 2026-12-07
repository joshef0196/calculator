/// Calculator logic, kept free of Flutter so it is easy to test.
library;

import 'dart:math' as math;

class HistoryEntry {
  const HistoryEntry(this.expression, this.result);

  factory HistoryEntry.fromJson(Map<String, dynamic> json) =>
      HistoryEntry(json['expression'] as String, json['result'] as String);

  /// What was typed, formatted for display.
  final String expression;

  /// The plain result, e.g. `-1234.5`.
  final String result;

  String get displayResult => CalculatorEngine.formatForDisplay(result);

  Map<String, String> toJson() => {'expression': expression, 'result': result};
}

class CalculatorEngine {
  static const error = 'Error';
  static const operators = ['+', '−', '×', '÷', '^'];
  static const _maxDigits = 15;
  static const _maxHistory = 50;

  /// Numbers and operators in order, e.g. `['200', '+', '10%']`.
  final List<String> _tokens = [];
  final List<HistoryEntry> _history = [];

  /// True right after `=`, while the display holds the result.
  bool _showingResult = false;
  bool _failed = false;

  /// Newest first.
  List<HistoryEntry> get history => List.unmodifiable(_history);

  bool get showingResult => _showingResult;

  String get expression {
    if (_failed) return error;
    if (_tokens.isEmpty) return '0';
    return _displayTokens(_tokens);
  }

  /// Result of what has been typed so far, or `''` if there is nothing to show.
  String get preview {
    if (_failed || _showingResult) return '';
    final tokens = _completeTokens();
    if (tokens.length < 2 && !(tokens.length == 1 && tokens[0].endsWith('%'))) {
      return '';
    }
    final value = _evaluate(tokens);
    return value.isFinite ? formatForDisplay(_format(value)) : '';
  }

  /// The current value as a plain number, for copying.
  String get copyableValue {
    if (_failed) return '';
    final tokens = _completeTokens();
    if (tokens.isEmpty) return '0';
    final value = _evaluate(tokens);
    return value.isFinite ? _format(value) : '';
  }

  void press(String key) {
    switch (key) {
      case 'AC':
        _reset();
      case '⌫':
        _backspace();
      case '=':
        _equals();
      case '±':
        _toggleSign();
      case '%':
        _percent();
      case '.':
        _decimalPoint();
      case '√':
        _unary(math.sqrt);
      case 'x²':
        _unary((v) => v * v);
      case '1/x':
        _unary((v) => 1 / v);
      case 'π':
        _pi();
      case _ when operators.contains(key):
        _operator(key);
      case _:
        _digit(key);
    }
  }

  void clearHistory() => _history.clear();

  void restoreHistory(Iterable<HistoryEntry> entries) {
    _history
      ..clear()
      ..addAll(entries.take(_maxHistory));
  }

  /// Puts an earlier result on the display.
  void recall(HistoryEntry entry) {
    _reset();
    _tokens.add(entry.result);
    _showingResult = true;
  }

  /// `-1234.5` → `−1,234.5`.
  static String formatForDisplay(String raw) {
    if (raw.contains('e')) return raw.replaceAll('-', '−');
    var body = raw;
    var sign = '';
    var suffix = '';
    if (body.startsWith('-')) {
      sign = '−';
      body = body.substring(1);
    }
    if (body.endsWith('%')) {
      suffix = '%';
      body = body.substring(0, body.length - 1);
    }
    final dot = body.indexOf('.');
    final whole = dot < 0 ? body : body.substring(0, dot);
    final fraction = dot < 0 ? '' : body.substring(dot);
    final grouped = whole.replaceAllMapped(
      RegExp(r'\B(?=(\d{3})+(?!\d))'),
      (_) => ',',
    );
    return '$sign$grouped$fraction$suffix';
  }

  static String _displayTokens(List<String> tokens) => tokens
      .map((t) => operators.contains(t) ? t : formatForDisplay(t))
      .join(' ');

  void _reset() {
    _tokens.clear();
    _showingResult = false;
    _failed = false;
  }

  void _fail() {
    _reset();
    _failed = true;
  }

  bool get _endsWithNumber =>
      _tokens.isNotEmpty && !operators.contains(_tokens.last);

  void _digit(String digit) {
    if (_failed || _showingResult) _reset();
    if (!_endsWithNumber) {
      _tokens.add(digit);
      return;
    }
    final number = _tokens.last;
    if (number.endsWith('%')) return;
    if (number == '0' || number == '-0') {
      _tokens.last = number.startsWith('-') ? '-$digit' : digit;
    } else if (number.replaceAll(RegExp('[-.]'), '').length < _maxDigits) {
      _tokens.last = '$number$digit';
    }
  }

  void _decimalPoint() {
    if (_failed || _showingResult) _reset();
    if (!_endsWithNumber) {
      _tokens.add('0.');
    } else if (!_tokens.last.contains(RegExp('[.%e]'))) {
      _tokens.last = '${_tokens.last}.';
    }
  }

  void _operator(String operator) {
    if (_failed) _reset();
    _showingResult = false;
    if (_tokens.isEmpty) _tokens.add('0');
    if (_endsWithNumber) {
      _tokens.add(operator);
    } else {
      _tokens.last = operator;
    }
  }

  void _percent() {
    if (!_endsWithNumber || _tokens.last.endsWith('%')) return;
    _showingResult = false;
    _tokens.last = '${_tokens.last}%';
  }

  void _unary(double Function(double) function) {
    if (_failed || !_endsWithNumber) return;
    final value = function(_parse(_tokens.last));
    if (!value.isFinite) return _fail();
    _tokens.last = _format(value);
  }

  void _pi() {
    if (_failed || _showingResult) _reset();
    final pi = _format(math.pi);
    if (_endsWithNumber) {
      _tokens.last = pi;
    } else {
      _tokens.add(pi);
    }
  }

  void _toggleSign() {
    if (_failed) return;
    _showingResult = false;
    if (!_endsWithNumber) {
      _tokens.add('-0');
      return;
    }
    final number = _tokens.last;
    _tokens.last = number.startsWith('-') ? number.substring(1) : '-$number';
  }

  void _backspace() {
    // A result is not something the user typed, so remove it whole.
    if (_failed || _showingResult) return _reset();
    if (_tokens.isEmpty) return;
    final last = _tokens.removeLast();
    final shorter = last.substring(0, last.length - 1);
    if (shorter.isNotEmpty && shorter != '-') _tokens.add(shorter);
  }

  void _equals() {
    if (_failed || _showingResult) return;
    final tokens = _completeTokens();
    if (tokens.isEmpty) return;
    final typed = _displayTokens(tokens);
    final value = _evaluate(tokens);
    if (!value.isFinite) return _fail();
    _reset();
    final result = _format(value);
    _tokens.add(result);
    _showingResult = true;
    _history.insert(0, HistoryEntry(typed, result));
    if (_history.length > _maxHistory) _history.removeLast();
  }

  /// The typed tokens without a trailing operator.
  List<String> _completeTokens() => _endsWithNumber || _tokens.isEmpty
      ? List.of(_tokens)
      : _tokens.sublist(0, _tokens.length - 1);

  /// `^` binds tightest, then `×` and `÷`, then `+` and `−`.
  static double _evaluate(List<String> tokens) {
    var total = 0.0;
    var sign = 1;
    var start = 0;
    for (var i = 0; i <= tokens.length; i++) {
      final atEnd = i == tokens.length;
      if (!atEnd && tokens[i] != '+' && tokens[i] != '−') continue;

      final term = tokens.sublist(start, i);
      // `200 + 10%` means "add 10% of 200".
      final percentOfTotal =
          start > 0 && term.length == 1 && term[0].endsWith('%');
      var value = _evaluateProduct(term);
      if (percentOfTotal) value *= total;
      total += sign * value;

      if (!atEnd) sign = tokens[i] == '+' ? 1 : -1;
      start = i + 1;
    }
    return total;
  }

  static double _evaluateProduct(List<String> term) {
    final factors = <double>[];
    final operators = <String>[];
    var powers = [_parse(term[0])];
    for (var i = 1; i + 1 < term.length; i += 2) {
      final next = _parse(term[i + 1]);
      if (term[i] == '^') {
        powers.add(next);
      } else {
        factors.add(_power(powers));
        operators.add(term[i]);
        powers = [next];
      }
    }
    factors.add(_power(powers));

    var value = factors.first;
    for (var i = 0; i < operators.length; i++) {
      value = operators[i] == '×'
          ? value * factors[i + 1]
          : value / factors[i + 1];
    }
    return value;
  }

  /// `[2, 3, 2]` → 2^(3^2).
  static double _power(List<double> chain) => chain.reversed.reduce(
    (exponent, base) => math.pow(base, exponent).toDouble(),
  );

  static double _parse(String number) {
    var text = number;
    final percent = text.endsWith('%');
    if (percent) text = text.substring(0, text.length - 1);
    if (text.endsWith('.')) text = text.substring(0, text.length - 1);
    final value = double.parse(text);
    return percent ? value / 100 : value;
  }

  /// Rounds to 12 significant digits to hide floating point noise.
  static String _format(double value) {
    if (value == 0) return '0';
    final rounded = double.parse(value.toStringAsPrecision(12));
    final text = rounded.toString();
    return text.endsWith('.0') ? text.substring(0, text.length - 2) : text;
  }
}
