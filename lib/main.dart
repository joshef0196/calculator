import 'dart:convert';

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'calculator_engine.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final prefs = await SharedPreferences.getInstance();
  runApp(CalculatorApp(prefs: prefs));
}

/// Shown when the info button is tapped. Edit these with your own details.
class DeveloperInfo {
  static const name = 'Josef Mia';
  static const role = 'Flutter Developer';
  static const email = 'hossainjoshef@gmail.com';
  static const github = 'github.com/joshef0196';
  static const appVersion = '1.0.0';
}

/// Accent colors the user can pick from.
const accentColors = <(String, Color)>[
  ('Violet', Color(0xFF7C5CFF)),
  ('Ocean', Color(0xFF2F80ED)),
  ('Mint', Color(0xFF12B886)),
  ('Sunset', Color(0xFFFF7A45)),
  ('Rose', Color(0xFFE64980)),
];

/// Every color the screen uses, worked out from the accent and dark/light.
class Palette {
  factory Palette(Color accent, {required bool isDark}) {
    final digitKey = isDark ? const Color(0xFF242736) : Colors.white;
    return Palette._(
      isDark: isDark,
      background: isDark
          ? const [Color(0xFF1B1D2A), Color(0xFF0D0E14)]
          : const [Color(0xFFF8F9FD), Color(0xFFE7E9F4)],
      panel: isDark ? const Color(0xFF171925) : Colors.white,
      digitKey: digitKey,
      functionKey: isDark ? const Color(0xFF353A50) : const Color(0xFFDDE0EE),
      operatorKey: Color.lerp(digitKey, accent, isDark ? 0.25 : 0.14)!,
      text: isDark ? const Color(0xFFF4F5FA) : const Color(0xFF1C1E2B),
      mutedText: isDark ? const Color(0xFF8C90A6) : const Color(0xFF6C7086),
      accent: accent,
      accentText: isDark
          ? Color.lerp(accent, Colors.white, 0.4)!
          : Color.lerp(accent, Colors.black, 0.1)!,
      equalsColors: [
        Color.lerp(accent, Colors.white, 0.22)!,
        Color.lerp(accent, Colors.black, 0.18)!,
      ],
      equalsEdge: Color.lerp(accent, Colors.black, 0.5)!,
    );
  }

  const Palette._({
    required this.isDark,
    required this.background,
    required this.panel,
    required this.digitKey,
    required this.functionKey,
    required this.operatorKey,
    required this.text,
    required this.mutedText,
    required this.accent,
    required this.accentText,
    required this.equalsColors,
    required this.equalsEdge,
  });

  final bool isDark;
  final List<Color> background;
  final Color panel;
  final Color digitKey;
  final Color functionKey;
  final Color operatorKey;
  final Color text;
  final Color mutedText;

  /// The picked accent as is, for glows and fills.
  final Color accent;

  /// The accent adjusted to read well as text on keys.
  final Color accentText;
  final List<Color> equalsColors;
  final Color equalsEdge;
}

class CalculatorApp extends StatefulWidget {
  const CalculatorApp({super.key, this.prefs});

  /// Where settings and history are saved. Nothing is saved when null.
  final SharedPreferences? prefs;

  @override
  State<CalculatorApp> createState() => _CalculatorAppState();
}

class _CalculatorAppState extends State<CalculatorApp> {
  late bool _isDark = widget.prefs?.getBool('isDark') ?? true;
  late int _accentIndex = (widget.prefs?.getInt('accent') ?? 0).clamp(
    0,
    accentColors.length - 1,
  );

  void _toggleTheme() {
    setState(() => _isDark = !_isDark);
    widget.prefs?.setBool('isDark', _isDark);
  }

  void _setAccent(int index) {
    setState(() => _accentIndex = index);
    widget.prefs?.setInt('accent', index);
  }

  @override
  Widget build(BuildContext context) {
    final accent = accentColors[_accentIndex].$2;
    return MaterialApp(
      title: 'Calculator',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        colorScheme: .fromSeed(
          seedColor: accent,
          brightness: _isDark ? .dark : .light,
        ),
      ),
      home: CalculatorScreen(
        palette: Palette(accent, isDark: _isDark),
        accentIndex: _accentIndex,
        prefs: widget.prefs,
        onToggleTheme: _toggleTheme,
        onAccentChanged: _setAccent,
      ),
    );
  }
}

class CalculatorScreen extends StatefulWidget {
  const CalculatorScreen({
    super.key,
    required this.palette,
    required this.accentIndex,
    required this.prefs,
    required this.onToggleTheme,
    required this.onAccentChanged,
  });

  final Palette palette;
  final int accentIndex;
  final SharedPreferences? prefs;
  final VoidCallback onToggleTheme;
  final ValueChanged<int> onAccentChanged;

  @override
  State<CalculatorScreen> createState() => _CalculatorScreenState();
}

class _CalculatorScreenState extends State<CalculatorScreen> {
  static const _scientificRow = ['√', 'x²', 'xʸ', '1/x', 'π'];
  static const _rows = [
    ['AC', '⌫', '%', '÷'],
    ['7', '8', '9', '×'],
    ['4', '5', '6', '−'],
    ['1', '2', '3', '+'],
    ['±', '0', '.', '='],
  ];

  /// Key labels that send something different to the engine.
  static const _engineKeys = {'xʸ': '^'};

  final _engine = CalculatorEngine();
  late bool _scientific = widget.prefs?.getBool('scientific') ?? false;

  Palette get _palette => widget.palette;

  @override
  void initState() {
    super.initState();
    final saved = widget.prefs?.getStringList('history') ?? const [];
    try {
      _engine.restoreHistory(
        saved.map(
          (e) => HistoryEntry.fromJson(jsonDecode(e) as Map<String, dynamic>),
        ),
      );
    } on Object {
      // Ignore history saved in an older or broken format.
    }
  }

  void _saveHistory() {
    widget.prefs?.setStringList('history', [
      for (final entry in _engine.history) jsonEncode(entry.toJson()),
    ]);
  }

  void _press(String label) {
    final historyLength = _engine.history.length;
    setState(() => _engine.press(_engineKeys[label] ?? label));
    if (_engine.history.length != historyLength || label == '=') {
      _saveHistory();
    }
  }

  void _toggleScientific() {
    setState(() => _scientific = !_scientific);
    widget.prefs?.setBool('scientific', _scientific);
  }

  void _copyResult() {
    final value = _engine.copyableValue;
    if (value.isEmpty) return;
    Clipboard.setData(ClipboardData(text: value));
    HapticFeedback.mediumImpact();
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          behavior: .floating,
          duration: const Duration(milliseconds: 1500),
          content: Text('Copied $value'),
        ),
      );
  }

  KeyEventResult _onKeyEvent(FocusNode node, KeyEvent event) {
    if (event is KeyUpEvent) return .ignored;
    final keyboard = HardwareKeyboard.instance;
    if (keyboard.isControlPressed || keyboard.isMetaPressed) {
      if (event.logicalKey == LogicalKeyboardKey.keyC) {
        _copyResult();
        return .handled;
      }
      return .ignored;
    }

    final key = switch (event.logicalKey) {
      LogicalKeyboardKey.enter || LogicalKeyboardKey.numpadEnter => '=',
      LogicalKeyboardKey.backspace => '⌫',
      LogicalKeyboardKey.escape || LogicalKeyboardKey.delete => 'AC',
      _ => switch (event.character) {
        '*' => '×',
        '/' => '÷',
        '-' => '−',
        ',' => '.',
        '^' => 'xʸ',
        final c? when '0123456789.+%='.contains(c) => c,
        _ => null,
      },
    };
    if (key == null) return .ignored;
    _press(key);
    return .handled;
  }

  void _showHistory() {
    final palette = _palette;
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: palette.panel,
      showDragHandle: true,
      builder: (sheetContext) {
        final history = _engine.history;
        if (history.isEmpty) {
          return SizedBox(
            height: 180,
            child: Center(
              child: Column(
                mainAxisSize: .min,
                children: [
                  Icon(Icons.history, size: 40, color: palette.mutedText),
                  const SizedBox(height: 8),
                  Text(
                    'No history yet',
                    style: TextStyle(color: palette.mutedText),
                  ),
                ],
              ),
            ),
          );
        }
        return Column(
          children: [
            Expanded(
              child: ListView.separated(
                itemCount: history.length,
                separatorBuilder: (_, _) => Divider(
                  indent: 24,
                  endIndent: 24,
                  height: 1,
                  color: palette.mutedText.withValues(alpha: 0.15),
                ),
                itemBuilder: (_, index) {
                  final entry = history[index];
                  return ListTile(
                    title: Text(
                      entry.expression,
                      textAlign: .end,
                      style: TextStyle(color: palette.mutedText),
                    ),
                    subtitle: Text(
                      '= ${entry.displayResult}',
                      textAlign: .end,
                      style: TextStyle(color: palette.text, fontSize: 24),
                    ),
                    onTap: () {
                      setState(() => _engine.recall(entry));
                      Navigator.pop(sheetContext);
                    },
                  );
                },
              ),
            ),
            TextButton.icon(
              onPressed: () {
                setState(_engine.clearHistory);
                _saveHistory();
                Navigator.pop(sheetContext);
              },
              icon: const Icon(Icons.delete_outline),
              label: const Text('Clear history'),
            ),
            const SizedBox(height: 8),
          ],
        );
      },
    );
  }

  void _showAccentPicker() {
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: _palette.panel,
      showDragHandle: true,
      builder: (sheetContext) => Padding(
        padding: const .fromLTRB(24, 0, 24, 32),
        child: Column(
          mainAxisSize: .min,
          children: [
            Text(
              'Theme color',
              style: TextStyle(
                color: _palette.text,
                fontSize: 18,
                fontWeight: .w600,
              ),
            ),
            const SizedBox(height: 20),
            Wrap(
              spacing: 16,
              runSpacing: 16,
              alignment: .center,
              children: [
                for (final (index, (name, color)) in accentColors.indexed)
                  Tooltip(
                    message: name,
                    child: GestureDetector(
                      onTap: () {
                        widget.onAccentChanged(index);
                        Navigator.pop(sheetContext);
                      },
                      child: Container(
                        width: 52,
                        height: 52,
                        decoration: BoxDecoration(
                          shape: .circle,
                          gradient: LinearGradient(
                            begin: .topLeft,
                            end: .bottomRight,
                            colors: [
                              Color.lerp(color, Colors.white, 0.25)!,
                              color,
                            ],
                          ),
                          boxShadow: [
                            BoxShadow(
                              color: color.withValues(alpha: 0.45),
                              blurRadius: 12,
                              offset: const Offset(0, 4),
                            ),
                          ],
                        ),
                        child: index == widget.accentIndex
                            ? const Icon(Icons.check, color: Colors.white)
                            : null,
                      ),
                    ),
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  void _showDeveloperInfo() {
    final palette = _palette;
    showDialog<void>(
      context: context,
      builder: (dialogContext) {
        Widget detail(IconData icon, String text) => Padding(
          padding: const .symmetric(vertical: 6),
          child: Row(
            children: [
              Icon(icon, size: 20, color: palette.accentText),
              const SizedBox(width: 12),
              Expanded(
                child: SelectableText(
                  text,
                  style: TextStyle(color: palette.text, fontSize: 15),
                ),
              ),
            ],
          ),
        );

        return Dialog(
          backgroundColor: palette.panel,
          shape: RoundedRectangleBorder(borderRadius: .circular(28)),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 360),
            child: SingleChildScrollView(
              padding: const .fromLTRB(24, 28, 24, 16),
              child: Column(
                mainAxisSize: .min,
                children: [
                  Container(
                    width: 84,
                    height: 84,
                    decoration: BoxDecoration(
                      shape: .circle,
                      gradient: LinearGradient(
                        begin: .topLeft,
                        end: .bottomRight,
                        colors: palette.equalsColors,
                      ),
                      boxShadow: [
                        BoxShadow(
                          color: palette.accent.withValues(alpha: 0.4),
                          blurRadius: 20,
                          offset: const Offset(0, 6),
                        ),
                      ],
                    ),
                    child: const Icon(
                      Icons.code_rounded,
                      size: 40,
                      color: Colors.white,
                    ),
                  ),
                  const SizedBox(height: 16),
                  Text(
                    DeveloperInfo.name,
                    style: TextStyle(
                      color: palette.text,
                      fontSize: 22,
                      fontWeight: .w600,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    DeveloperInfo.role,
                    style: TextStyle(color: palette.mutedText),
                  ),
                  const SizedBox(height: 20),
                  detail(Icons.email_outlined, DeveloperInfo.email),
                  detail(Icons.link_rounded, DeveloperInfo.github),
                  detail(
                    Icons.calculate_outlined,
                    'Calculator v${DeveloperInfo.appVersion}',
                  ),
                  const SizedBox(height: 12),
                  Align(
                    alignment: .centerRight,
                    child: TextButton(
                      onPressed: () => Navigator.pop(dialogContext),
                      child: const Text('Close'),
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final palette = _palette;
    return Scaffold(
      body: Focus(
        autofocus: true,
        onKeyEvent: _onKeyEvent,
        child: Stack(
          children: [
            Positioned.fill(
              child: DecoratedBox(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: .topCenter,
                    end: .bottomCenter,
                    colors: palette.background,
                  ),
                ),
              ),
            ),
            // Soft colored light behind the display and the keys.
            _GlowSpot(
              color: palette.accent.withValues(
                alpha: palette.isDark ? 0.35 : 0.22,
              ),
              size: 360,
              top: -140,
              right: -120,
            ),
            _GlowSpot(
              color: palette.accent.withValues(
                alpha: palette.isDark ? 0.18 : 0.12,
              ),
              size: 420,
              bottom: -200,
              left: -160,
            ),
            SafeArea(
              child: Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 440),
                  child: Padding(
                    padding: const .all(14),
                    child: Column(
                      children: [
                        _buildToolbar(palette),
                        Expanded(flex: 3, child: _buildDisplay(palette)),
                        const SizedBox(height: 14),
                        Expanded(
                          flex: _scientific ? 8 : 7,
                          child: _buildKeypad(palette),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildToolbar(Palette palette) {
    Widget button(
      String tooltip,
      IconData icon,
      VoidCallback onPressed, {
      bool active = false,
    }) => IconButton(
      tooltip: tooltip,
      color: active ? palette.accentText : palette.mutedText,
      style: active
          ? IconButton.styleFrom(
              backgroundColor: palette.accent.withValues(alpha: 0.18),
            )
          : null,
      onPressed: onPressed,
      icon: Icon(icon),
    );

    return Row(
      children: [
        button('History', Icons.history, _showHistory),
        button(
          'Scientific keys',
          Icons.functions,
          _toggleScientific,
          active: _scientific,
        ),
        const Spacer(),
        button('Theme color', Icons.palette_outlined, _showAccentPicker),
        button('Developer info', Icons.info_outline, _showDeveloperInfo),
        button(
          palette.isDark ? 'Light mode' : 'Dark mode',
          palette.isDark ? Icons.light_mode_outlined : Icons.dark_mode_outlined,
          widget.onToggleTheme,
        ),
      ],
    );
  }

  Widget _buildDisplay(Palette palette) {
    final preview = _engine.preview;
    final showingResult = _engine.showingResult;
    return GestureDetector(
      onLongPress: _copyResult,
      onHorizontalDragEnd: (details) {
        if ((details.primaryVelocity ?? 0).abs() > 150) _press('⌫');
      },
      child: Container(
        margin: const .only(top: 8),
        padding: const .fromLTRB(20, 14, 20, 12),
        decoration: BoxDecoration(
          color: palette.panel.withValues(alpha: palette.isDark ? 0.6 : 0.75),
          borderRadius: .circular(28),
          border: Border.all(color: palette.accent.withValues(alpha: 0.22)),
          boxShadow: [
            BoxShadow(
              color: palette.accent.withValues(alpha: 0.12),
              blurRadius: 30,
              offset: const Offset(0, 10),
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: .stretch,
          children: [
            Row(
              children: [
                Container(
                  width: 8,
                  height: 8,
                  decoration: BoxDecoration(
                    shape: .circle,
                    color: palette.accent,
                  ),
                ),
                const SizedBox(width: 8),
                Text(
                  _scientific ? 'SCIENTIFIC' : 'STANDARD',
                  style: TextStyle(
                    color: palette.mutedText,
                    fontSize: 11,
                    letterSpacing: 1.6,
                    fontWeight: .w600,
                  ),
                ),
              ],
            ),
            Expanded(
              flex: 2,
              child: AnimatedSwitcher(
                duration: const Duration(milliseconds: 240),
                switchInCurve: Curves.easeOutCubic,
                transitionBuilder: (child, animation) => FadeTransition(
                  opacity: animation,
                  child: SlideTransition(
                    position: Tween(
                      begin: const Offset(0, 0.2),
                      end: Offset.zero,
                    ).animate(animation),
                    child: child,
                  ),
                ),
                layoutBuilder: (current, previous) =>
                    Stack(fit: .expand, children: [...previous, ?current]),
                child: KeyedSubtree(
                  // Typing changes the text in place; a new result slides in.
                  key: ValueKey(
                    showingResult ? 'result ${_engine.expression}' : 'typing',
                  ),
                  child: FittedBox(
                    fit: .scaleDown,
                    alignment: .bottomRight,
                    child: Text(
                      _engine.expression,
                      key: const Key('expression'),
                      maxLines: 1,
                      style: TextStyle(
                        color: palette.text,
                        fontSize: 64,
                        fontWeight: showingResult ? .w400 : .w300,
                      ),
                    ),
                  ),
                ),
              ),
            ),
            Expanded(
              child: FittedBox(
                fit: .scaleDown,
                alignment: .centerRight,
                child: Text(
                  preview.isEmpty ? ' ' : '= $preview',
                  key: const Key('preview'),
                  style: TextStyle(color: palette.accentText, fontSize: 28),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildKeypad(Palette palette) {
    Widget row(List<String> labels, {int flex = 1}) => Expanded(
      flex: flex,
      child: Row(
        crossAxisAlignment: .stretch,
        children: [
          for (final label in labels)
            Expanded(
              child: Padding(
                padding: const .all(5),
                child: CalculatorKey(
                  label: label,
                  palette: palette,
                  onPressed: () => _press(label),
                ),
              ),
            ),
        ],
      ),
    );

    return Column(
      children: [
        if (_scientific) row(_scientificRow, flex: 3),
        for (final labels in _rows) row(labels, flex: 4),
      ],
    );
  }
}

/// A blurry circle of colored light for the background.
class _GlowSpot extends StatelessWidget {
  const _GlowSpot({
    required this.color,
    required this.size,
    this.top,
    this.right,
    this.bottom,
    this.left,
  });

  final Color color;
  final double size;
  final double? top;
  final double? right;
  final double? bottom;
  final double? left;

  @override
  Widget build(BuildContext context) {
    return Positioned(
      top: top,
      right: right,
      bottom: bottom,
      left: left,
      child: IgnorePointer(
        child: Container(
          width: size,
          height: size,
          decoration: BoxDecoration(
            shape: .circle,
            gradient: RadialGradient(
              colors: [color, color.withValues(alpha: 0)],
            ),
          ),
        ),
      ),
    );
  }
}

/// A 3D key: a top face on a darker edge that presses down when tapped.
class CalculatorKey extends StatefulWidget {
  const CalculatorKey({
    super.key,
    required this.label,
    required this.palette,
    required this.onPressed,
  });

  static const _functionKeys = ['AC', '⌫', '%'];
  static const _scientificKeys = ['√', 'x²', 'xʸ', '1/x', 'π'];

  final String label;
  final Palette palette;
  final VoidCallback onPressed;

  @override
  State<CalculatorKey> createState() => _CalculatorKeyState();
}

class _CalculatorKeyState extends State<CalculatorKey> {
  bool _pressed = false;

  @override
  Widget build(BuildContext context) {
    final label = widget.label;
    final palette = widget.palette;
    final isEquals = label == '=';
    final isOperator = CalculatorEngine.operators.contains(label);
    final isScientific = CalculatorKey._scientificKeys.contains(label);
    final isFunction =
        isScientific || CalculatorKey._functionKeys.contains(label);

    final background = isOperator
        ? palette.operatorKey
        : isFunction
        ? palette.functionKey
        : palette.digitKey;
    final foreground = isEquals
        ? Colors.white
        : isOperator || isScientific
        ? palette.accentText
        : palette.text;
    final radius = BorderRadius.circular(20);

    final faceColors = isEquals
        ? palette.equalsColors
        : [Color.lerp(background, Colors.white, 0.12)!, background];
    final edgeColor = isEquals
        ? palette.equalsEdge
        : Color.lerp(background, Colors.black, palette.isDark ? 0.45 : 0.18)!;
    const depth = 6.0;
    const duration = Duration(milliseconds: 70);

    return Semantics(
      button: true,
      child: GestureDetector(
        behavior: .opaque,
        onTapDown: (_) => setState(() => _pressed = true),
        onTapCancel: () => setState(() => _pressed = false),
        onTapUp: (_) => setState(() => _pressed = false),
        onTap: () {
          HapticFeedback.lightImpact();
          widget.onPressed();
        },
        child: Stack(
          children: [
            // Edge and drop shadow.
            Positioned.fill(
              top: depth,
              child: AnimatedContainer(
                duration: duration,
                decoration: BoxDecoration(
                  color: edgeColor,
                  borderRadius: radius,
                  boxShadow: [
                    BoxShadow(
                      color: isEquals
                          ? palette.accent.withValues(alpha: 0.45)
                          : const Color(0x33000000),
                      blurRadius: _pressed ? 4 : 12,
                      offset: Offset(0, _pressed ? 2 : 6),
                    ),
                  ],
                ),
              ),
            ),
            // Top face.
            AnimatedPositioned(
              duration: duration,
              left: 0,
              right: 0,
              top: _pressed ? depth : 0,
              bottom: _pressed ? 0 : depth,
              child: DecoratedBox(
                decoration: BoxDecoration(
                  borderRadius: radius,
                  gradient: LinearGradient(
                    begin: .topCenter,
                    end: .bottomCenter,
                    colors: faceColors,
                  ),
                  border: Border(
                    top: BorderSide(
                      color: Colors.white.withValues(
                        alpha: isEquals ? 0.35 : 0.12,
                      ),
                    ),
                  ),
                ),
                child: Center(
                  child: FittedBox(
                    fit: .scaleDown,
                    child: label == '⌫'
                        ? Icon(
                            Icons.backspace_outlined,
                            color: foreground,
                            semanticLabel: 'Backspace',
                          )
                        : Text.rich(
                            label == 'xʸ'
                                // Many fonts have no superscript y, so raise
                                // a normal one instead.
                                ? TextSpan(
                                    text: 'x',
                                    children: [
                                      WidgetSpan(
                                        alignment: .top,
                                        child: Transform.translate(
                                          offset: const Offset(1, -6),
                                          child: Text(
                                            'y',
                                            style: TextStyle(
                                              color: foreground,
                                              fontSize: 13,
                                              fontWeight: .w600,
                                            ),
                                          ),
                                        ),
                                      ),
                                    ],
                                  )
                                : TextSpan(text: label),
                            semanticsLabel: label == 'xʸ'
                                ? 'x to the power y'
                                : null,
                            style: TextStyle(
                              color: foreground,
                              fontSize: isScientific
                                  ? 20
                                  : isOperator || isEquals
                                  ? 34
                                  : 26,
                              fontWeight: .w500,
                              shadows: const [
                                Shadow(
                                  color: Color(0x33000000),
                                  offset: Offset(0, 1),
                                  blurRadius: 2,
                                ),
                              ],
                            ),
                          ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
