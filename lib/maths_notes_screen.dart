import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'evaluator.dart';
import 'jelly_button.dart';
import 'theme.dart';

class MathsNotesScreen extends StatefulWidget {
  const MathsNotesScreen({super.key, this.hapticsEnabled = true});

  final bool hapticsEnabled;

  @override
  State<MathsNotesScreen> createState() => _MathsNotesScreenState();
}

class _MathsNotesScreenState extends State<MathsNotesScreen> {
  final List<_NoteLine> _lines = [];
  String _quickResult = '';
  String _currentInput = '';

  void _onDigit(String d) {
    setState(() {
      if (d == 'AC') {
        _lines.clear();
        _currentInput = '';
        _quickResult = '';
        return;
      }
      if (d == 'backspace') {
        if (_currentInput.isNotEmpty) {
          _currentInput =
              _currentInput.substring(0, _currentInput.length - 1);
        }
      } else if (d == '=') {
        _evaluate();
        return;
      } else {
        _currentInput += d;
      }
      final res = Evaluator.evaluate(_currentInput);
      _quickResult = res.isNotEmpty && res != 'Error' ? '= $res' : '';
    });
  }

  void _evaluate() {
    if (_currentInput.isEmpty) return;
    final res = Evaluator.evaluate(_currentInput);
    setState(() {
      _lines.add(
        _NoteLine(
          expression: _currentInput,
          result: res.isEmpty ? 'Error' : res,
        ),
      );
      _currentInput = '';
      _quickResult = '';
    });
  }

  @override
  Widget build(BuildContext context) {
    final theme = CalcTheme.of(context);
    final isLandscape =
        MediaQuery.orientationOf(context) == Orientation.landscape;
    const noteKeys = [
      ['7', '8', '9', '÷'],
      ['4', '5', '6', '×'],
      ['1', '2', '3', '−'],
      ['(', '0', ')', '+'],
      ['AC', '.', 'backspace', '='],
    ];

    if (isLandscape) {
      return Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Expanded(
            flex: 5,
            child: _buildNotesCard(theme, fillHeight: true),
          ),
          const SizedBox(width: 14),
          Expanded(
            flex: 5,
            child: _buildKeypad(theme, noteKeys),
          ),
        ],
      );
    }

    return Column(
      children: [
        _buildNotesCard(theme, fillHeight: false),
        const SizedBox(height: 12),
        Expanded(child: _buildKeypad(theme, noteKeys)),
      ],
    );
  }

  Widget _buildNotesCard(CalcThemeColors theme, {required bool fillHeight}) {
    return LiquidGlassSurface(
      borderRadius: 22,
      color: theme.sciBtn,
      blurSigma: 20,
      child: Container(
        width: double.infinity,
        height: fillHeight ? double.infinity : null,
        padding: const EdgeInsets.all(14),
        constraints: fillHeight
            ? null
            : const BoxConstraints(minHeight: 100, maxHeight: 180),
        child: SingleChildScrollView(
          reverse: true,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (_lines.isEmpty && _currentInput.isEmpty)
                Text(
                  'Type an expression below...',
                  textAlign: TextAlign.right,
                  style: sfPro(size: 15, color: theme.textMuted),
                ),
              for (final line in _lines)
                Padding(
                  padding: const EdgeInsets.only(bottom: 6),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      Text(
                        line.expression,
                        textAlign: TextAlign.right,
                        style: sfPro(size: 15, color: theme.textSecondary),
                      ),
                      Text(
                        '= ${line.result}',
                        textAlign: TextAlign.right,
                        style: sfPro(
                          size: 20,
                          weight: FontWeight.w700,
                          color: theme.textPrimary,
                        ),
                      ),
                    ],
                  ),
                ),
              if (_currentInput.isNotEmpty) ...[
                Text(
                  _currentInput,
                  textAlign: TextAlign.right,
                  style: sfPro(size: 18, color: theme.textPrimary),
                ),
                if (_quickResult.isNotEmpty)
                  Text(
                    _quickResult,
                    textAlign: TextAlign.right,
                    style: sfPro(size: 14, color: theme.orange),
                  ),
              ],
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildKeypad(CalcThemeColors theme, List<List<String>> noteKeys) {
    return LayoutBuilder(
      builder: (ctx, cst) {
        if (cst.maxWidth <= 0 || cst.maxHeight <= 0) {
          return const SizedBox.shrink();
        }
        var gapX = 8.0;
        var gapY = 8.0;
        if (gapX * 3 > cst.maxWidth * 0.3) {
          gapX = (cst.maxWidth * 0.3) / 3;
        }
        if (gapY * 4 > cst.maxHeight * 0.3) {
          gapY = (cst.maxHeight * 0.3) / 4;
        }
        final btnW = math.max(1.0, (cst.maxWidth - gapX * 3) / 4);
        final btnH = math.max(
          1.0,
          math.min(
            btnW * 0.78,
            (cst.maxHeight - gapY * 4) / 5,
          ),
        );
        return Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              for (int r = 0; r < noteKeys.length; r++) ...[
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    for (int c = 0; c < noteKeys[r].length; c++) ...[
                      _buildBtn(noteKeys[r][c], btnW, btnH, theme),
                      if (c < noteKeys[r].length - 1) SizedBox(width: gapX),
                    ],
                  ],
                ),
                if (r < noteKeys.length - 1) SizedBox(height: gapY),
              ],
            ],
          ),
        );
      },
    );
  }

  Widget _buildBtn(
    String key,
    double w,
    double h,
    CalcThemeColors theme,
  ) {
    final isOp = {'÷', '×', '−', '+', '='}.contains(key);
    final bgColor = isOp ? theme.orange : theme.darkBtn;

    if (key == 'backspace') {
      return CalcButton(
        label: '',
        customChild: BackspaceIcon(size: h * 0.34, color: theme.textPrimary),
        bgColor: bgColor,
        width: w,
        height: h,
        hapticsEnabled: widget.hapticsEnabled,
        onTap: () => _onDigit('backspace'),
      );
    }

    return CalcButton(
      label: key,
      bgColor: bgColor,
      textColor: isOp ? theme.operatorText : theme.textPrimary,
      width: w,
      height: h,
      fontSize: key == 'AC' ? h * 0.36 : h * 0.46,
      hapticsEnabled: widget.hapticsEnabled,
      onTap: () => _onDigit(key),
    );
  }
}

class _NoteLine {
  const _NoteLine({required this.expression, required this.result});
  final String expression;
  final String result;
}
