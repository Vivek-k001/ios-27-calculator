import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'jelly_button.dart';
import 'theme.dart';

class ScientificPad extends StatelessWidget {
  const ScientificPad({
    super.key,
    required this.clearLabel,
    required this.onKey,
    required this.activeOp,
    required this.isDeg,
    this.isSecond = false,
    this.hasMemory = false,
    this.hapticsEnabled = true,
  });

  final String clearLabel;
  final ValueChanged<String> onKey;
  final String? activeOp;
  final bool isDeg;
  final bool isSecond;
  final bool hasMemory;
  final bool hapticsEnabled;

  static const _sciRows = [
    ['(', ')', 'mc', 'm+', 'm-', 'mr'],
    ['2nd', 'x2', 'x3', 'xy', 'ex', '10x'],
    ['inv', 'sqrt2', 'sqrt3', 'sqrty', 'ln', 'log10'],
    ['fact', 'sin', 'cos', 'tan', 'e', 'EE'],
    ['Rand', 'sinh', 'cosh', 'tanh', 'π', 'rad'],
  ];

  static const _basicRows = [
    ['backspace', 'clear', '%', '÷'],
    ['7', '8', '9', '×'],
    ['4', '5', '6', '−'],
    ['1', '2', '3', '+'],
    ['+/-', '0', '.', '='],
  ];

  static const _ops = {'÷', '×', '−', '+', '='};

  @override
  Widget build(BuildContext context) {
    final theme = CalcTheme.of(context);
    return LayoutBuilder(
      builder: (ctx, cst) {
        if (cst.maxWidth <= 0 || cst.maxHeight <= 0) {
          return const SizedBox.shrink();
        }
        final isLandscape =
            MediaQuery.orientationOf(ctx) == Orientation.landscape;
        if (isLandscape) {
          return _buildLandscape(cst, theme);
        }
        return _buildPortrait(cst, theme);
      },
    );
  }

  Widget _buildPortrait(BoxConstraints cst, CalcThemeColors theme) {
    final w = cst.maxWidth;
    var gapSciX = (w * 0.025).clamp(7.0, 12.0);
    if (gapSciX * 5 > w * 0.35) gapSciX = (w * 0.35) / 5;
    var gapSciY = gapSciX * 1.15;
    var sciSize = math.max(1.0, (w - gapSciX * 5) / 6);

    var gapBasicX = (w * 0.029).clamp(8.0, 14.0);
    if (gapBasicX * 3 > w * 0.35) gapBasicX = (w * 0.35) / 3;
    var basicW = math.max(1.0, (w - gapBasicX * 3) / 4);
    var basicH = basicW * 0.72;
    var gapBasicY = (gapBasicX * 0.54).clamp(5.0, 8.0);
    var gapMid = gapSciX * 0.85;

    final naturalH = (_sciRows.length * sciSize) +
        ((_sciRows.length - 1) * gapSciY) +
        gapMid +
        (_basicRows.length * basicH) +
        ((_basicRows.length - 1) * gapBasicY);

    if (cst.maxHeight.isFinite && naturalH > cst.maxHeight && naturalH > 0) {
      final scale = (cst.maxHeight / naturalH).clamp(0.05, 1.0);
      sciSize = math.max(1.0, sciSize * scale);
      gapSciX *= scale;
      gapSciY *= scale;
      gapMid *= scale;
      basicW = math.max(1.0, basicW * scale);
      basicH = math.max(1.0, basicH * scale);
      gapBasicX *= scale;
      gapBasicY *= scale;
    }

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        for (int r = 0; r < _sciRows.length; r++) ...[
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              for (int c = 0; c < _sciRows[r].length; c++) ...[
                _buildSciBtn(_sciRows[r][c], sciSize, sciSize, theme),
                if (c < _sciRows[r].length - 1) SizedBox(width: gapSciX),
              ],
            ],
          ),
          if (r < _sciRows.length - 1) SizedBox(height: gapSciY),
        ],
        SizedBox(height: gapMid),
        for (int r = 0; r < _basicRows.length; r++) ...[
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              for (int c = 0; c < _basicRows[r].length; c++) ...[
                _buildBasicBtn(_basicRows[r][c], basicW, basicH, theme),
                if (c < _basicRows[r].length - 1) SizedBox(width: gapBasicX),
              ],
            ],
          ),
          if (r < _basicRows.length - 1) SizedBox(height: gapBasicY),
        ],
      ],
    );
  }

  Widget _buildLandscape(BoxConstraints cst, CalcThemeColors theme) {
    const totalCols = 10;
    const totalRows = 5;
    var gapX = 7.0;
    var gapY = 7.0;
    if (gapX * (totalCols - 1) > cst.maxWidth * 0.35) {
      gapX = (cst.maxWidth * 0.35) / (totalCols - 1);
    }
    if (gapY * (totalRows - 1) > cst.maxHeight * 0.35) {
      gapY = (cst.maxHeight * 0.35) / (totalRows - 1);
    }
    final cellW = math.max(
      1.0,
      (cst.maxWidth - gapX * (totalCols - 1)) / totalCols,
    );
    final cellH = math.max(
      1.0,
      math.min(
        (cst.maxHeight - gapY * (totalRows - 1)) / totalRows,
        cellW,
      ),
    );

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        for (int r = 0; r < totalRows; r++) ...[
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              for (int c = 0; c < _sciRows[r].length; c++) ...[
                _buildSciBtn(_sciRows[r][c], cellW, cellH, theme),
                SizedBox(width: gapX),
              ],
              for (int c = 0; c < _basicRows[r].length; c++) ...[
                _buildBasicBtn(_basicRows[r][c], cellW, cellH, theme),
                if (c < _basicRows[r].length - 1) SizedBox(width: gapX),
              ],
            ],
          ),
          if (r < totalRows - 1) SizedBox(height: gapY),
        ],
      ],
    );
  }

  String _resolvedKey(String key) {
    if (!isSecond) return key;
    switch (key) {
      case 'ex':
        return 'yx';
      case '10x':
        return '2x';
      case 'ln':
        return 'logy';
      case 'log10':
        return 'log2';
      case 'sin':
        return 'asin';
      case 'cos':
        return 'acos';
      case 'tan':
        return 'atan';
      case 'sinh':
        return 'asinh';
      case 'cosh':
        return 'acosh';
      case 'tanh':
        return 'atanh';
      default:
        return key;
    }
  }

  Widget _buildSciBtn(
    String rawKey,
    double w,
    double h,
    CalcThemeColors theme,
  ) {
    final activeKey = _resolvedKey(rawKey);
    final minDim = math.min(w, h);
    final isHighlighted =
        (rawKey == '2nd' && isSecond) || (rawKey == 'mr' && hasMemory);

    return CalcButton(
      label: '',
      customChild: _sciContent(activeKey, minDim, theme.textPrimary),
      bgColor: theme.sciBtn,
      activeBgColor: rawKey == '2nd'
          ? theme.sciBtnActive
          : (theme.isLight ? const Color(0xFFCDD4E3) : const Color(0xFF333336)),
      activeTextColor: theme.textPrimary,
      textColor: theme.textPrimary,
      isActive: isHighlighted,
      width: w,
      height: h,
      fontWeight: FontWeight.w500,
      hapticsEnabled: hapticsEnabled,
      onTap: () => onKey(activeKey),
    );
  }

  Widget _sciContent(String key, double size, Color labelColor) {
    final baseFont = size * 0.27;
    final smallFont = size * 0.24;
    final scriptFont = size * 0.175;

    TextStyle baseStyle([double? s]) => sfPro(
          size: s ?? baseFont,
          weight: FontWeight.w500,
          color: labelColor,
          height: 1.0,
        );

    Widget sup(String base, String supText, {double? baseSz}) {
      final sz = baseSz ?? baseFont;
      return Text.rich(
        TextSpan(
          children: [
            TextSpan(text: base, style: baseStyle(sz)),
            WidgetSpan(
              alignment: PlaceholderAlignment.middle,
              child: Transform.translate(
                offset: Offset(0.5, -sz * 0.28),
                child: Text(
                  supText,
                  style: sfPro(
                    size: scriptFont,
                    weight: FontWeight.w500,
                    color: labelColor,
                    height: 1.0,
                  ),
                ),
              ),
            ),
          ],
        ),
        maxLines: 1,
      );
    }

    Widget sub(String base, String subText, {double? baseSz}) {
      final sz = baseSz ?? smallFont;
      return Text.rich(
        TextSpan(
          children: [
            TextSpan(text: base, style: baseStyle(sz)),
            WidgetSpan(
              alignment: PlaceholderAlignment.middle,
              child: Transform.translate(
                offset: Offset(0.5, sz * 0.26),
                child: Text(
                  subText,
                  style: sfPro(
                    size: scriptFont * 0.92,
                    weight: FontWeight.w500,
                    color: labelColor,
                    height: 1.0,
                  ),
                ),
              ),
            ),
          ],
        ),
        maxLines: 1,
      );
    }

    Widget root(String indexText) {
      return Row(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Transform.translate(
            offset: Offset(1.0, -size * 0.08),
            child: Text(
              indexText,
              style: sfPro(
                size: scriptFont * 0.92,
                weight: FontWeight.w500,
                color: labelColor,
                height: 1.0,
              ),
            ),
          ),
          Text('√x', style: baseStyle(baseFont * 0.95)),
        ],
      );
    }

    switch (key) {
      case 'x2':
        return sup('x', '2');
      case 'x3':
        return sup('x', '3');
      case 'xy':
        return sup('x', 'y');
      case 'ex':
        return sup('e', 'x');
      case '10x':
        return sup('10', 'x', baseSz: smallFont);
      case 'yx':
        return sup('y', 'x');
      case '2x':
        return sup('2', 'x');
      case 'inv':
        return Row(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            Transform.translate(
              offset: Offset(0, -size * 0.06),
              child: Text(
                '1',
                style: sfPro(
                  size: scriptFont * 1.05,
                  weight: FontWeight.w500,
                  color: labelColor,
                  height: 1.0,
                ),
              ),
            ),
            Text('/', style: baseStyle(baseFont)),
            Transform.translate(
              offset: Offset(0, size * 0.06),
              child: Text(
                'x',
                style: sfPro(
                  size: baseFont * 0.88,
                  weight: FontWeight.w500,
                  color: labelColor,
                  height: 1.0,
                ),
              ),
            ),
          ],
        );
      case 'sqrt2':
        return root('2');
      case 'sqrt3':
        return root('3');
      case 'sqrty':
        return root('y');
      case 'log10':
        return sub('log', '10', baseSz: size * 0.22);
      case 'log2':
        return sub('log', '2', baseSz: size * 0.23);
      case 'logy':
        return sub('log', 'y', baseSz: size * 0.23);
      case 'fact':
        return Text('x!', style: baseStyle(baseFont));
      case 'asin':
        return sup('sin', '−1', baseSz: size * 0.22);
      case 'acos':
        return sup('cos', '−1', baseSz: size * 0.22);
      case 'atan':
        return sup('tan', '−1', baseSz: size * 0.22);
      case 'asinh':
        return sup('sinh', '−1', baseSz: size * 0.19);
      case 'acosh':
        return sup('cosh', '−1', baseSz: size * 0.19);
      case 'atanh':
        return sup('tanh', '−1', baseSz: size * 0.19);
      case 'rad':
        return Text(
          isDeg ? 'Rad' : 'Deg',
          style: baseStyle(size * 0.25),
        );
      case 'Rand':
      case 'sinh':
      case 'cosh':
      case 'tanh':
        return Text(key, style: baseStyle(size * 0.23));
      case '2nd':
      case 'sin':
      case 'cos':
      case 'tan':
        return Text(key, style: baseStyle(size * 0.25));
      case 'mc':
      case 'm+':
      case 'm-':
      case 'mr':
      case 'ln':
      case 'EE':
        return Text(key, style: baseStyle(size * 0.26));
      case 'π':
      case 'e':
      case '(':
      case ')':
        return Text(key, style: baseStyle(size * 0.29));
      default:
        return Text(key, style: baseStyle(baseFont));
    }
  }

  Widget _buildBasicBtn(
    String key,
    double w,
    double h,
    CalcThemeColors theme,
  ) {
    final isOp = _ops.contains(key);
    final bgColor = isOp ? theme.orange : theme.darkBtn;
    final isActive = activeOp == key && key != '=';

    if (key == 'backspace') {
      return CalcButton(
        label: '',
        customChild: BackspaceIcon(size: h * 0.34, color: theme.textPrimary),
        bgColor: bgColor,
        width: w,
        height: h,
        isActive: isActive,
        hapticsEnabled: hapticsEnabled,
        onTap: () => onKey(key),
      );
    }

    final label = key == 'clear' ? clearLabel : key;
    double fontSize;
    if (key == 'clear' || key == '+/-') {
      fontSize = h * 0.40;
    } else if (key == '%') {
      fontSize = h * 0.43;
    } else if (isOp || key == '.') {
      fontSize = h * 0.56;
    } else {
      fontSize = h * 0.50;
    }

    return CalcButton(
      label: label,
      bgColor: bgColor,
      textColor: isOp ? theme.operatorText : theme.textPrimary,
      width: w,
      height: h,
      fontSize: fontSize,
      fontWeight: FontWeight.w700,
      isActive: isActive,
      hapticsEnabled: hapticsEnabled,
      onTap: () => onKey(key),
    );
  }
}

// Scientific math helper
double evalSci(String fn, double val, bool isDeg) {
  final rad = isDeg ? val * math.pi / 180 : val;
  switch (fn) {
    case 'sin':
      return math.sin(rad);
    case 'cos':
      return math.cos(rad);
    case 'tan':
      return math.tan(rad);
    case '√':
      return math.sqrt(val);
    case 'x²':
      return val * val;
    case 'log':
      return math.log(val) / math.ln10;
    case 'ln':
      return math.log(val);
    case '1/x':
      return 1 / val;
    default:
      return val;
  }
}

int factorial(int n) => n <= 1 ? 1 : n * factorial(n - 1);
