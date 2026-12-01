import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'jelly_button.dart';
import 'theme.dart';

class BasicPad extends StatelessWidget {
  const BasicPad({
    super.key,
    required this.clearLabel,
    required this.onKey,
    required this.activeOp,
    this.hapticsEnabled = true,
  });

  final String clearLabel;
  final ValueChanged<String> onKey;
  final String? activeOp;
  final bool hapticsEnabled;

  static const _rows = [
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
        var gapX = isLandscape
            ? 10.0
            : (cst.maxWidth * 0.032).clamp(10.0, 15.0);
        var gapY = isLandscape
            ? 10.0
            : (cst.maxWidth * 0.026).clamp(9.0, 13.0);

        if (gapX * 3 > cst.maxWidth * 0.3) {
          gapX = (cst.maxWidth * 0.3) / 3;
        }
        if (gapY * (_rows.length - 1) > cst.maxHeight * 0.3) {
          gapY = (cst.maxHeight * 0.3) / (_rows.length - 1);
        }

        final btnSize = math.max(
          1.0,
          math.min(
            (cst.maxWidth - gapX * 3) / 4,
            (cst.maxHeight - gapY * (_rows.length - 1)) / _rows.length,
          ),
        );

        return Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            for (int r = 0; r < _rows.length; r++) ...[
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  for (int c = 0; c < _rows[r].length; c++) ...[
                    _buildBtn(_rows[r][c], btnSize, theme),
                    if (c < _rows[r].length - 1) SizedBox(width: gapX),
                  ],
                ],
              ),
              if (r < _rows.length - 1) SizedBox(height: gapY),
            ],
          ],
        );
      },
    );
  }

  Widget _buildBtn(String key, double size, CalcThemeColors theme) {
    final isOp = _ops.contains(key);
    final bgColor = isOp ? theme.orange : theme.darkBtn;
    final isActive = activeOp == key && key != '=';

    if (key == 'backspace') {
      return CalcButton(
        label: '',
        customChild: BackspaceIcon(size: size * 0.30, color: theme.textPrimary),
        bgColor: bgColor,
        size: size,
        isActive: isActive,
        hapticsEnabled: hapticsEnabled,
        onTap: () => onKey(key),
      );
    }

    final label = key == 'clear' ? clearLabel : key;
    double fontSize;
    if (key == 'clear' || key == '+/-') {
      fontSize = size * 0.34;
    } else if (key == '%') {
      fontSize = size * 0.36;
    } else if (isOp || key == '.') {
      fontSize = size * 0.48;
    } else {
      fontSize = size * 0.43;
    }

    return CalcButton(
      label: label,
      bgColor: bgColor,
      textColor: isOp ? theme.operatorText : theme.textPrimary,
      size: size,
      fontSize: fontSize,
      fontWeight: FontWeight.w700,
      isActive: isActive,
      hapticsEnabled: hapticsEnabled,
      onTap: () => onKey(key),
    );
  }
}
