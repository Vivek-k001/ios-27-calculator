import 'dart:convert';
import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'basic_pad.dart';
import 'converter_screen.dart';
import 'evaluator.dart';
import 'history_drawer.dart';
import 'jelly_button.dart';
import 'mode_menu.dart';
import 'scientific_pad.dart';
import 'settings_sheet.dart';
import 'theme.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const CalculatorApp());
  WidgetsBinding.instance.addPostFrameCallback((_) {
    SystemChrome.setPreferredOrientations([
      DeviceOrientation.portraitUp,
      DeviceOrientation.landscapeLeft,
      DeviceOrientation.landscapeRight,
    ]);
  });
}

class CalculatorApp extends StatelessWidget {
  const CalculatorApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'Calculator',
      theme: ThemeData.dark().copyWith(
        scaffoldBackgroundColor: AppColors.black,
      ),
      home: const CalculatorHome(),
    );
  }
}

class CalculatorHome extends StatefulWidget {
  const CalculatorHome({super.key});

  @override
  State<CalculatorHome> createState() => _CalculatorHomeState();
}

class _CalculatorHomeState extends State<CalculatorHome> {
  String _inputText = '';
  String _liveResult = '';
  String _lastExpression = '';
  bool _justEvaluated = false;
  bool _editingNegParen = false;

  String _mode = 'Basic';
  bool _modeMenuOpen = false;
  bool _animateMenuClose = true;
  bool _historyOpen = false;

  bool _isDeg = true;
  bool _isSecond = false;
  double _memory = 0;
  bool _hasMemory = false;

  bool _thousandsSeparator = true;
  bool _isLightMode = false;
  bool _isDisplay2 = false;

  final List<HistoryEntry> _history = [];
  final math.Random _rng = math.Random();

  static const _storageChannel = MethodChannel('com.vkr.calculator/storage');
  static const int _maxPersistedHistory = 500;

  bool _hasLoadedInitialState = false;
  bool _pendingSaveAfterLoad = false;
  bool _clearedHistoryBeforeLoad = false;
  bool _touchedLightMode = false;
  bool _touchedDisplay2 = false;
  bool _touchedThousands = false;
  bool _touchedDeg = false;
  bool _touchedMemory = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _loadSavedState());
  }

  Future<void> _loadSavedState() async {
    String? raw;
    try {
      raw = await _storageChannel.invokeMethod<String>('load');
    } on PlatformException {
      raw = null;
    } on MissingPluginException {
      raw = null;
    }

    if (!mounted) return;
    if (raw != null && raw.isNotEmpty) {
      try {
        final decoded = jsonDecode(raw);
        if (decoded is Map) {
          final loadedEntries = <HistoryEntry>[];
          final rawHistory = decoded['history'];
          if (rawHistory is List) {
            for (final item in rawHistory) {
              final entry = HistoryEntry.fromJson(item);
              if (entry != null) loadedEntries.add(entry);
            }
          }
          setState(() {
            if (loadedEntries.isNotEmpty && !_clearedHistoryBeforeLoad) {
              _history.insertAll(0, loadedEntries);
            }
            if (!_touchedLightMode && decoded['isLightMode'] is bool) {
              _isLightMode = decoded['isLightMode'] as bool;
            }
            if (!_touchedDisplay2 && decoded['isDisplay2'] is bool) {
              _isDisplay2 = decoded['isDisplay2'] as bool;
            }
            if (!_touchedThousands && decoded['thousandsSeparator'] is bool) {
              _thousandsSeparator = decoded['thousandsSeparator'] as bool;
            }
            if (!_touchedDeg && decoded['isDeg'] is bool) {
              _isDeg = decoded['isDeg'] as bool;
            }
            if (!_touchedMemory &&
                decoded['hasMemory'] == true &&
                decoded['memory'] is num) {
              final mem = (decoded['memory'] as num).toDouble();
              if (mem.isFinite) {
                _memory = mem;
                _hasMemory = true;
              }
            }
            _tryEval();
          });
        }
      } catch (_) {
        // Ignore malformed persisted data cleanly.
      }
    }

    _hasLoadedInitialState = true;
    if (_pendingSaveAfterLoad) {
      _pendingSaveAfterLoad = false;
      _saveState();
    }
  }

  Future<void> _saveState() async {
    if (!_hasLoadedInitialState) {
      _pendingSaveAfterLoad = true;
      return;
    }
    final start = _history.length > _maxPersistedHistory
        ? _history.length - _maxPersistedHistory
        : 0;
    final payload = jsonEncode({
      'v': 1,
      'isLightMode': _isLightMode,
      'isDisplay2': _isDisplay2,
      'thousandsSeparator': _thousandsSeparator,
      'isDeg': _isDeg,
      'memory': _memory.isFinite ? _memory : 0.0,
      'hasMemory': _hasMemory,
      'history': [
        for (var i = start; i < _history.length; i++) _history[i].toJson(),
      ],
    });
    try {
      await _storageChannel.invokeMethod<void>('save', {'state': payload});
    } on PlatformException {
      // Ignore transient platform write errors cleanly.
    } on MissingPluginException {
      // No platform channel registered in headless test environments.
    }
  }

  String get _clearLabel => _inputText.isEmpty ? 'AC' : 'C';

  CalcThemeColors get _themeColors =>
      _isLightMode ? CalcThemeColors.light : CalcThemeColors.dark;

  @override
  Widget build(BuildContext context) {
    final isLandscape =
        MediaQuery.orientationOf(context) == Orientation.landscape;
    final themeColors = _themeColors;
    final iconBrightness =
        _isLightMode ? Brightness.dark : Brightness.light;

    return CalcTheme(
      colors: themeColors,
      child: AnnotatedRegion<SystemUiOverlayStyle>(
        value: SystemUiOverlayStyle(
          statusBarColor: Colors.transparent,
          statusBarIconBrightness: iconBrightness,
          systemNavigationBarColor: themeColors.background,
          systemNavigationBarIconBrightness: iconBrightness,
        ),
        child: Scaffold(
          backgroundColor: themeColors.background,
          body: SafeArea(
            bottom: false,
            child: Stack(
              children: [
                RepaintBoundary(
                  child: isLandscape
                      ? _buildLandscapeLayout()
                      : _buildPortraitLayout(),
                ),
                if (_modeMenuOpen)
                  Positioned.fill(
                    child: GestureDetector(
                      behavior: HitTestBehavior.translucent,
                      onTap: () => setState(() {
                        _animateMenuClose = true;
                        _modeMenuOpen = false;
                      }),
                      child: const SizedBox.expand(),
                    ),
                  ),
                ModeMenu(
                  visible: _modeMenuOpen,
                  selectedMode: _mode,
                  animateHide: _animateMenuClose,
                  onSelected: _selectMode,
                ),
                HistorySheet(
                  visible: _historyOpen,
                  history: _history,
                  thousandsSeparator: _thousandsSeparator,
                  onClose: () => setState(() => _historyOpen = false),
                  onEntryTap: (entry) {
                    setState(() {
                      _inputText = entry.result;
                      _lastExpression = entry.expression;
                      _liveResult = '';
                      _justEvaluated = true;
                      _historyOpen = false;
                    });
                  },
                  onDeleteEntry: (entry) {
                    setState(() => _history.remove(entry));
                    _saveState();
                  },
                  onClearAll: () {
                    setState(() => _history.clear());
                    _clearedHistoryBeforeLoad = true;
                    _saveState();
                  },
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  static const _linkChannel = MethodChannel('com.vkr.calculator/links');
  static const _aboutUrl = 'https://vkr-softworks.web.app';

  Future<void> _openAboutUs() async {
    var opened = false;
    try {
      opened = await _linkChannel.invokeMethod<bool>(
            'openUrl',
            {'url': _aboutUrl},
          ) ??
          false;
    } on PlatformException {
      opened = false;
    } on MissingPluginException {
      opened = false;
    }

    if (!opened) {
      await Clipboard.setData(const ClipboardData(text: _aboutUrl));
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Website link copied: $_aboutUrl'),
        ),
      );
    }
  }

  Widget _buildPortraitLayout() {
    if (_mode == 'Convert') {
      return Column(
        children: [
          _buildTopBar(),
          const Expanded(
            child: SafeArea(
              top: false,
              child: Padding(
                padding: EdgeInsets.fromLTRB(16, 12, 16, 16),
                child: ConverterScreen(),
              ),
            ),
          ),
        ],
      );
    }

    final isSci = _mode == 'Scientific';
    return Column(
      children: [
        _buildTopBar(),
        Expanded(
          child: SafeArea(
            top: false,
            child: LayoutBuilder(
              builder: (ctx, cst) {
                final minDisplayH =
                    math.min(isSci ? 76.0 : 120.0, cst.maxHeight * 0.35);
                final maxPadH = math.max(1.0, cst.maxHeight - minDisplayH);
                return Column(
                  children: [
                    Expanded(
                      child: RepaintBoundary(
                        child: _buildDisplayArea(isSci: isSci),
                      ),
                    ),
                    Padding(
                      padding: EdgeInsets.fromLTRB(
                        16,
                        0,
                        16,
                        isSci ? 12 : 16,
                      ),
                      child: ConstrainedBox(
                        constraints: BoxConstraints(maxHeight: maxPadH),
                        child: RepaintBoundary(
                          child: isSci
                              ? ScientificPad(
                                  clearLabel: _clearLabel,
                                  onKey: _handleKey,
                                  activeOp: null,
                                  isDeg: _isDeg,
                                  isSecond: _isSecond,
                                  hasMemory: _hasMemory,
                                )
                              : BasicPad(
                                  clearLabel: _clearLabel,
                                  onKey: _handleKey,
                                  activeOp: null,
                                ),
                        ),
                      ),
                    ),
                  ],
                );
              },
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildLandscapeLayout() {
    if (_mode == 'Convert') {
      return Column(
        children: [
          _buildTopBar(),
          const Expanded(
            child: SafeArea(
              top: false,
              child: Padding(
                padding: EdgeInsets.fromLTRB(16, 8, 16, 12),
                child: ConverterScreen(),
              ),
            ),
          ),
        ],
      );
    }

    final isSci = _mode == 'Scientific';
    return SafeArea(
      top: false,
      child: Row(
        children: [
          Expanded(
            flex: isSci ? 3 : 4,
            child: Column(
              children: [
                _buildTopBar(),
                Expanded(
                  child: RepaintBoundary(
                    child: _buildDisplayArea(isSci: isSci),
                  ),
                ),
                const SizedBox(height: 8),
              ],
            ),
          ),
          Expanded(
            flex: isSci ? 7 : 6,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(0, 8, 16, 12),
              child: RepaintBoundary(
                child: isSci
                    ? ScientificPad(
                        clearLabel: _clearLabel,
                        onKey: _handleKey,
                        activeOp: null,
                        isDeg: _isDeg,
                        isSecond: _isSecond,
                        hasMemory: _hasMemory,
                      )
                    : BasicPad(
                        clearLabel: _clearLabel,
                        onKey: _handleKey,
                        activeOp: null,
                      ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTopBar() {
    final theme = _themeColors;
    return Padding(
      padding: const EdgeInsets.fromLTRB(18, 8, 18, 0),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          TopIconButton(
            onTap: () => setState(() {
              _animateMenuClose = true;
              _modeMenuOpen = false;
              _historyOpen = !_historyOpen;
            }),
            child: HistoryClockIcon(size: 20, color: theme.textPrimary),
          ),
          TopIconButton(
            onTap: () => setState(() {
              _animateMenuClose = true;
              _historyOpen = false;
              _modeMenuOpen = !_modeMenuOpen;
            }),
            child: ModeCalcIcon(
              size: 20,
              color: _mode == 'Basic' ? theme.textPrimary : theme.orange,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildDisplayArea({required bool isSci}) {
    final theme = _themeColors;
    final mainFontSize = isSci ? 56.0 : 68.0;
    final subFontSize = isSci ? 18.0 : 22.0;

    final rawMain = _inputText.isEmpty ? '0' : _inputText;
    final formattedMain = rawMain == 'Error'
        ? 'Error'
        : Evaluator.formatDisplay(
            rawMain.replaceAll('-', '−'),
            thousands: _thousandsSeparator,
          );

    String secondaryText = '';
    if (_lastExpression.isNotEmpty) {
      secondaryText = Evaluator.formatDisplay(
        _lastExpression.replaceAll('-', '−'),
        thousands: _thousandsSeparator,
      );
    } else if (_liveResult.isNotEmpty) {
      final formattedPreview = Evaluator.formatDisplay(
        _liveResult.replaceAll('-', '−'),
        thousands: _thousandsSeparator,
      );
      secondaryText = '= $formattedPreview';
    }

    final content = Stack(
      children: [
        if (isSci && !_isDeg)
          Positioned(
            left: 0,
            bottom: 6,
            child: Text(
              'Rad',
              style: sfPro(
                size: 14,
                weight: FontWeight.w500,
                color: theme.textSecondary,
              ),
            ),
          ),
        Align(
          alignment: Alignment.bottomRight,
          child: GestureDetector(
            onLongPress: () {
              Clipboard.setData(ClipboardData(text: rawMain));
              HapticFeedback.mediumImpact();
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(
                  behavior: SnackBarBehavior.floating,
                  duration: const Duration(milliseconds: 1100),
                  backgroundColor: theme.glassMenuBg,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(20),
                  ),
                  content: Text(
                    'Copied $formattedMain',
                    textAlign: TextAlign.center,
                    style: sfPro(
                      size: 14,
                      weight: FontWeight.w500,
                      color: theme.textPrimary,
                    ),
                  ),
                ),
              );
            },
            child: FittedBox(
              fit: BoxFit.scaleDown,
              alignment: Alignment.bottomRight,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  if (secondaryText.isNotEmpty)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 2),
                      child: Text(
                        secondaryText,
                        maxLines: 1,
                        textAlign: TextAlign.right,
                        style: sfPro(
                          size: subFontSize,
                          weight: FontWeight.w500,
                          color: theme.textSecondary,
                        ),
                      ),
                    ),
                  Text(
                    formattedMain,
                    maxLines: 1,
                    textAlign: TextAlign.right,
                    style: sfPro(
                      size: mainFontSize,
                      weight: FontWeight.w700,
                      color: theme.textPrimary,
                      height: 1.05,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ],
    );

    if (!_isDisplay2) {
      return Padding(
        padding: EdgeInsets.fromLTRB(22, 0, 22, isSci ? 12 : 16),
        child: content,
      );
    }

    final boxRadius = isSci ? 28.0 : 36.0;
    return Padding(
      padding: EdgeInsets.fromLTRB(16, isSci ? 8 : 14, 16, isSci ? 10 : 16),
      child: CustomPaint(
        foregroundPainter: GlassRimPainter(
          radius: boxRadius,
          strokeWidth: theme.isLight ? 1.15 : 1.05,
          peakTopLeftAlpha: theme.isLight ? 0.96 : 0.46,
          peakBottomRightAlpha: theme.isLight ? 0.86 : 0.40,
          troughAlpha: theme.isLight ? 0.18 : 0.14,
          innerGlowAlpha: theme.isLight ? 0.24 : 0.16,
          outerHairlineAlpha: theme.isLight ? 0.11 : 0.0,
          isLight: theme.isLight,
        ),
        child: Container(
          width: double.infinity,
          height: double.infinity,
          padding: EdgeInsets.fromLTRB(
            20,
            isSci ? 10 : 16,
            20,
            isSci ? 10 : 18,
          ),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(boxRadius),
            gradient: LinearGradient(
              begin: theme.isLight ? Alignment.topLeft : Alignment.topCenter,
              end: theme.isLight ? Alignment.bottomRight : Alignment.bottomCenter,
              colors: theme.isLight
                  ? [
                      const Color(0xFFFAFBFD),
                      const Color(0xFFF0F3F9),
                      const Color(0xFFE7ECF5),
                    ]
                  : [
                      const Color(0xFF0A0A0C),
                      const Color(0xFF050506),
                      const Color(0xFF101014),
                    ],
              stops: const [0.0, 0.52, 1.0],
            ),
            boxShadow: glassDropShadow(isLight: theme.isLight),
          ),
          child: content,
        ),
      ),
    );
  }

  void _handleKey(String key) {
    HapticFeedback.selectionClick();

    setState(() {
      switch (key) {
        case 'clear':
          _inputText = '';
          _liveResult = '';
          _lastExpression = '';
          _justEvaluated = false;
          _editingNegParen = false;
          return;

        case 'backspace':
          _editingNegParen = false;
          if (_inputText == 'Error') {
            _inputText = '';
            _lastExpression = '';
            _justEvaluated = false;
            return;
          }
          _justEvaluated = false;
          _lastExpression = '';
          _inputText = _removeTrailingToken(_inputText);
          break;

        case '=':
          _editingNegParen = false;
          if (_inputText.isEmpty || _inputText == 'Error') return;
          final res = Evaluator.evaluate(_inputText, isDeg: _isDeg);
          if (res.isEmpty) return;
          if (res != 'Error' && res != _inputText) {
            _history.add(
              HistoryEntry(
                expression: _inputText,
                result: res,
                time: DateTime.now(),
              ),
            );
            _saveState();
          }
          _lastExpression = _inputText;
          _inputText = res;
          _liveResult = '';
          _justEvaluated = true;
          return;

        case '2nd':
          _isSecond = !_isSecond;
          return;

        case 'rad':
          _isDeg = !_isDeg;
          _touchedDeg = true;
          _saveState();
          break;

        case 'mc':
          _memory = 0;
          _hasMemory = false;
          _touchedMemory = true;
          _saveState();
          return;

        case 'm+':
        case 'm-':
          final currentVal = _currentNumericValue();
          if (currentVal != null) {
            _memory += (key == 'm+') ? currentVal : -currentVal;
            _hasMemory = true;
            _touchedMemory = true;
            _saveState();
          }
          return;

        case 'mr':
          if (_hasMemory) {
            _appendToken(Evaluator.formatNumber(_memory));
          }
          break;

        case 'Rand':
          final r = (_rng.nextDouble() * 10000).round() / 10000.0;
          _appendToken(Evaluator.formatNumber(r));
          break;

        case '+/-':
          if (_inputText == 'Error') _inputText = '';
          _justEvaluated = false;
          _lastExpression = '';
          _inputText = _toggleTrailingSign(_inputText);
          break;

        case 'x2':
          _appendPower('^2');
          break;

        case 'x3':
          _appendPower('^3');
          break;

        case 'xy':
        case 'yx':
          _appendBinaryOp('^');
          break;

        case 'ex':
          _appendToken('e^(');
          break;

        case '10x':
          _appendToken('10^(');
          break;

        case '2x':
          _appendToken('2^(');
          break;

        case 'inv':
          _applyReciprocal();
          break;

        case 'sqrt2':
          _appendToken('√(');
          break;

        case 'sqrt3':
          _appendToken('³√(');
          break;

        case 'sqrty':
          _appendBinaryOp('ʸ√');
          break;

        case 'ln':
          _appendToken('ln(');
          break;

        case 'log10':
          _appendToken('log(');
          break;

        case 'log2':
          _appendToken('log2(');
          break;

        case 'logy':
          _appendBinaryOp('log_');
          break;

        case 'fact':
          if (_endsWithValue(_inputText)) {
            _justEvaluated = false;
            _lastExpression = '';
            _inputText += '!';
          }
          break;

        case 'EE':
          if (_endsWithValue(_inputText) && !_inputText.endsWith('E')) {
            _justEvaluated = false;
            _lastExpression = '';
            _inputText += 'E';
          }
          break;

        case 'sin':
        case 'cos':
        case 'tan':
        case 'asin':
        case 'acos':
        case 'atan':
        case 'sinh':
        case 'cosh':
        case 'tanh':
        case 'asinh':
        case 'acosh':
        case 'atanh':
          _appendToken('$key(');
          break;

        case '%':
          if (_endsWithValue(_inputText)) {
            _justEvaluated = false;
            _lastExpression = '';
            _inputText += '%';
          }
          break;

        case '÷':
        case '×':
        case '−':
        case '+':
          _appendBinaryOp(key);
          break;

        case '.':
          _appendDecimal();
          break;

        case '(':
        case ')':
        case 'π':
        case 'e':
          _appendToken(key);
          break;

        default:
          // Digits 0..9
          if (_justEvaluated || _inputText == 'Error') {
            _inputText = key;
            _lastExpression = '';
            _justEvaluated = false;
            _editingNegParen = false;
          } else if (_editingNegParen && _inputText.endsWith(')')) {
            _inputText =
                '${_inputText.substring(0, _inputText.length - 1)}$key)';
          } else if (_inputText == '0') {
            _inputText = key;
          } else {
            _inputText += key;
          }
      }

      _tryEval();
    });
  }

  double? _currentNumericValue() {
    if (_inputText.isEmpty) return 0;
    final res = Evaluator.evaluate(_inputText, isDeg: _isDeg);
    if (res.isEmpty || res == 'Error') return null;
    return double.tryParse(res);
  }

  bool _endsWithValue(String s) {
    if (s.isEmpty || s == 'Error') return false;
    final last = s[s.length - 1];
    return RegExp(r'[0-9.)πe!%]').hasMatch(last);
  }

  void _appendToken(String token) {
    _editingNegParen = false;
    if (_justEvaluated || _inputText == 'Error') {
      _inputText = token;
      _lastExpression = '';
      _justEvaluated = false;
    } else if (_inputText == '0' && token != ')') {
      _inputText = token;
    } else {
      final startsNumeric =
          token.isNotEmpty && RegExp(r'[0-9.−-]').hasMatch(token[0]);
      if (startsNumeric && _endsWithValue(_inputText)) {
        _inputText += '×$token';
      } else {
        _inputText += token;
      }
    }
  }

  void _appendPower(String suffix) {
    _editingNegParen = false;
    if (_inputText.isEmpty || _inputText == 'Error') {
      _inputText = '0$suffix';
      return;
    }
    if (!_endsWithValue(_inputText)) return;
    _justEvaluated = false;
    _lastExpression = '';
    _inputText += suffix;
  }

  void _appendBinaryOp(String op) {
    _editingNegParen = false;
    if (_inputText == 'Error') {
      _inputText = '0$op';
      _lastExpression = '';
      _justEvaluated = false;
      return;
    }
    _justEvaluated = false;
    _lastExpression = '';
    if (_inputText.isEmpty) {
      _inputText = op == '−' ? '−' : '0$op';
      return;
    }
    for (final multi in const ['ʸ√', 'log_']) {
      if (_inputText.endsWith(multi)) {
        _inputText =
            '${_inputText.substring(0, _inputText.length - multi.length)}$op';
        return;
      }
    }
    const singleCharOps = ['+', '−', '×', '÷', '^'];
    final last = _inputText[_inputText.length - 1];
    if (singleCharOps.contains(last) && op.length == 1) {
      _inputText = '${_inputText.substring(0, _inputText.length - 1)}$op';
    } else {
      _inputText += op;
    }
  }

  void _appendDecimal() {
    if (_justEvaluated || _inputText == 'Error') {
      _inputText = '0.';
      _lastExpression = '';
      _justEvaluated = false;
      _editingNegParen = false;
      return;
    }
    if (_editingNegParen && _inputText.endsWith(')')) {
      final inner = _inputText.substring(0, _inputText.length - 1);
      final trailingNum = RegExp(r'(\d+\.?\d*)$').firstMatch(inner);
      if (trailingNum != null && !trailingNum.group(0)!.contains('.')) {
        _inputText = '$inner.)';
      }
      return;
    }
    if (_inputText.isEmpty) {
      _inputText = '0.';
      return;
    }
    final trailingNum = RegExp(r'(\d+\.?\d*)$').firstMatch(_inputText);
    if (trailingNum != null) {
      if (!trailingNum.group(0)!.contains('.')) {
        _inputText += '.';
      }
      return;
    }
    _inputText += '0.';
  }

  void _applyReciprocal() {
    _editingNegParen = false;
    if (_inputText.isEmpty || _inputText == 'Error') {
      _inputText = '1÷(';
      _lastExpression = '';
      _justEvaluated = false;
      return;
    }
    _justEvaluated = false;
    _lastExpression = '';
    if (RegExp(r'^\([−-]?\d+(?:\.\d+)?\)$').hasMatch(_inputText) ||
        _inputText == 'π' ||
        _inputText == 'e') {
      _inputText = '1÷($_inputText)';
      return;
    }
    if (RegExp(r'^[−-]?\d+(?:\.\d+)?$').hasMatch(_inputText)) {
      _inputText = '1÷($_inputText)';
      return;
    }
    if (!_endsWithValue(_inputText)) {
      _inputText += '1÷(';
      return;
    }
    final wrappedNeg =
        RegExp(r'\([−-](\d+(?:\.\d+)?)\)$').firstMatch(_inputText);
    if (wrappedNeg != null) {
      _inputText =
          '${_inputText.substring(0, wrappedNeg.start)}1÷(${wrappedNeg.group(0)})';
      return;
    }
    final trailingNum = RegExp(r'(\d+(?:\.\d+)?)$').firstMatch(_inputText);
    if (trailingNum != null) {
      _inputText =
          '${_inputText.substring(0, trailingNum.start)}1÷(${trailingNum.group(0)})';
      return;
    }
    final last = _inputText[_inputText.length - 1];
    if (last == 'π' || last == 'e') {
      _inputText =
          '${_inputText.substring(0, _inputText.length - 1)}1÷($last)';
      return;
    }
    _inputText += '×1÷(';
  }

  String _toggleTrailingSign(String expr) {
    if (expr.isEmpty) {
      _editingNegParen = false;
      return '(−';
    }
    if (expr.endsWith('(−') || expr.endsWith('(-')) {
      _editingNegParen = false;
      return expr.substring(0, expr.length - 2);
    }
    final wrapped = RegExp(r'\([−-](\d+(?:\.\d*)?)\)$').firstMatch(expr);
    if (wrapped != null) {
      _editingNegParen = false;
      return '${expr.substring(0, wrapped.start)}${wrapped.group(1)}';
    }
    final unclosedWrapped =
        RegExp(r'\([−-](\d+(?:\.\d*)?)$').firstMatch(expr);
    if (unclosedWrapped != null) {
      _editingNegParen = false;
      return '${expr.substring(0, unclosedWrapped.start)}${unclosedWrapped.group(1)}';
    }
    final pureNeg = RegExp(r'^[−-](\d+(?:\.\d*)?)$').firstMatch(expr);
    if (pureNeg != null) {
      _editingNegParen = false;
      return pureNeg.group(1)!;
    }
    final trailing = RegExp(r'(\d+(?:\.\d*)?)$').firstMatch(expr);
    if (trailing != null) {
      final numStr = trailing.group(1)!;
      final prefix = expr.substring(0, trailing.start);
      _editingNegParen = true;
      return '$prefix(−$numStr)';
    }
    _editingNegParen = false;
    return '$expr(−';
  }

  String _removeTrailingToken(String s) {
    if (s.isEmpty) return '';
    const multiTokens = [
      'asinh(',
      'acosh(',
      'atanh(',
      'sinh(',
      'cosh(',
      'tanh(',
      'asin(',
      'acos(',
      'atan(',
      'sin(',
      'cos(',
      'tan(',
      'log2(',
      'log(',
      'ln(',
      '³√(',
      '√(',
      'ʸ√',
      'log_',
    ];
    for (final tok in multiTokens) {
      if (s.endsWith(tok)) {
        return s.substring(0, s.length - tok.length);
      }
    }
    return s.substring(0, s.length - 1);
  }

  void _tryEval() {
    if (_inputText.isEmpty) {
      _liveResult = '';
      return;
    }
    final res = Evaluator.evaluate(_inputText, isDeg: _isDeg);
    if (res.isNotEmpty && res != 'Error' && res != _inputText) {
      _liveResult = res;
    } else {
      _liveResult = '';
    }
  }

  void _selectMode(String mode) {
    if (mode == 'Settings') {
      setState(() {
        _animateMenuClose = false;
        _modeMenuOpen = false;
      });
      _openSettingsSheet();
      return;
    }
    setState(() {
      _animateMenuClose = true;
      _modeMenuOpen = false;
      _mode = mode;
      _inputText = '';
      _liveResult = '';
      _lastExpression = '';
      _justEvaluated = false;
    });
  }

  void _openSettingsSheet() {
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: Colors.transparent,
      barrierColor: Colors.black.withValues(alpha: 0.14),
      isScrollControlled: true,
      sheetAnimationStyle: const AnimationStyle(
        duration: Duration(milliseconds: 220),
        reverseDuration: Duration(milliseconds: 180),
      ),
      builder: (_) => StatefulBuilder(
        builder: (ctx, setModalState) => CalcTheme(
          colors: _themeColors,
          child: SettingsSheet(
            isLightMode: _isLightMode,
            isDisplay2: _isDisplay2,
            thousandsSeparator: _thousandsSeparator,
            isDeg: _isDeg,
            historyCount: _history.length,
            onLightModeChanged: (v) {
              _touchedLightMode = true;
              setState(() => _isLightMode = v);
              setModalState(() {});
              _saveState();
            },
            onDisplay2Changed: (v) {
              _touchedDisplay2 = true;
              setState(() => _isDisplay2 = v);
              setModalState(() {});
              _saveState();
            },
            onThousandsChanged: (v) {
              _touchedThousands = true;
              setState(() => _thousandsSeparator = v);
              setModalState(() {});
              _saveState();
            },
            onDegChanged: (v) {
              _touchedDeg = true;
              setState(() {
                _isDeg = v;
                _tryEval();
              });
              setModalState(() {});
              _saveState();
            },
            onOpenAboutUs: _openAboutUs,
            onClearHistory: () {
              setState(() => _history.clear());
              _clearedHistoryBeforeLoad = true;
              _saveState();
            },
          ),
        ),
      ),
    );
  }
}
