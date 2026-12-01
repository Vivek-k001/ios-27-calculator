import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'jelly_button.dart';
import 'theme.dart';

class ConverterScreen extends StatefulWidget {
  const ConverterScreen({super.key, this.hapticsEnabled = true});

  final bool hapticsEnabled;

  @override
  State<ConverterScreen> createState() => _ConverterScreenState();
}

class _ConverterScreenState extends State<ConverterScreen> {
  String _category = 'Length';
  String _fromUnit = 'Meters';
  String _toUnit = 'Feet';
  String _input = '0';
  String _result = '0';

  static const _categories = {
    'Length': {
      'Meters': 1.0,
      'Feet': 3.28084,
      'Inches': 39.3701,
      'Kilometers': 0.001,
      'Miles': 0.000621371,
      'Centimeters': 100.0,
      'Yards': 1.09361,
    },
    'Weight': {
      'Kilograms': 1.0,
      'Pounds': 2.20462,
      'Grams': 1000.0,
      'Ounces': 35.274,
      'Tons': 0.001,
    },
    'Temperature': {
      'Celsius': 1.0,
      'Fahrenheit': 1.0,
      'Kelvin': 1.0,
    },
    'Volume': {
      'Liters': 1.0,
      'Milliliters': 1000.0,
      'Gallons (US)': 0.264172,
      'Cups': 4.22675,
      'Fluid oz': 33.814,
    },
    'Speed': {
      'km/h': 1.0,
      'm/s': 0.277778,
      'mph': 0.621371,
      'knots': 0.539957,
    },
    'Area': {
      'sq. meters': 1.0,
      'sq. feet': 10.7639,
      'acres': 0.000247105,
      'hectares': 0.0001,
    },
    'Time': {
      'Seconds': 1.0,
      'Minutes': 1 / 60,
      'Hours': 1 / 3600,
      'Days': 1 / 86400,
    },
    'Data': {
      'Megabytes': 1.0,
      'Bytes': 1048576.0,
      'Kilobytes': 1024.0,
      'Gigabytes': 1 / 1024,
      'Terabytes': 1 / 1048576,
    },
  };

  List<String> get _units => _categories[_category]?.keys.toList() ?? [];

  void _convert() {
    final val = double.tryParse(_input) ?? 0;
    double result;
    if (_category == 'Temperature') {
      result = _convertTemp(val, _fromUnit, _toUnit);
    } else {
      final rates = _categories[_category]!;
      final baseVal = val / (rates[_fromUnit] ?? 1);
      result = baseVal * (rates[_toUnit] ?? 1);
    }
    setState(() {
      _result = result % 1 == 0
          ? result.toInt().toString()
          : result
              .toStringAsFixed(6)
              .replaceFirst(RegExp(r'\.?0+$'), '');
    });
  }

  double _convertTemp(double val, String from, String to) {
    double celsius;
    switch (from) {
      case 'Fahrenheit':
        celsius = (val - 32) * 5 / 9;
        break;
      case 'Kelvin':
        celsius = val - 273.15;
        break;
      default:
        celsius = val;
    }
    switch (to) {
      case 'Fahrenheit':
        return celsius * 9 / 5 + 32;
      case 'Kelvin':
        return celsius + 273.15;
      default:
        return celsius;
    }
  }

  void _onDigit(String d) {
    setState(() {
      if (d == 'C') {
        _input = '0';
        _result = '0';
        return;
      }
      if (d == 'backspace') {
        _input =
            _input.length <= 1 ? '0' : _input.substring(0, _input.length - 1);
      } else if (d == '.') {
        if (!_input.contains('.')) _input += '.';
      } else {
        _input = _input == '0' ? d : _input + d;
      }
      _convert();
    });
  }

  @override
  Widget build(BuildContext context) {
    final theme = CalcTheme.of(context);
    final cats = _categories.keys.toList();
    final isLandscape =
        MediaQuery.orientationOf(context) == Orientation.landscape;

    if (isLandscape) {
      return Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Expanded(
            flex: 5,
            child: SingleChildScrollView(
              child: _buildSelectorAndCard(theme, cats),
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            flex: 5,
            child: _buildKeypad(theme),
          ),
        ],
      );
    }

    return Column(
      children: [
        _buildSelectorAndCard(theme, cats),
        const SizedBox(height: 14),
        Expanded(child: _buildKeypad(theme)),
      ],
    );
  }

  Widget _buildSelectorAndCard(CalcThemeColors theme, List<String> cats) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        SizedBox(
          height: 40,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 4),
            itemCount: cats.length,
            separatorBuilder: (_, __) => const SizedBox(width: 8),
            itemBuilder: (_, i) {
              final sel = cats[i] == _category;
              return GestureDetector(
                onTap: () {
                  setState(() {
                    _category = cats[i];
                    final units = _categories[_category]!.keys.toList();
                    _fromUnit = units[0];
                    _toUnit = units.length > 1 ? units[1] : units[0];
                    _input = '0';
                    _result = '0';
                  });
                },
                child: CustomPaint(
                  foregroundPainter: GlassRimPainter(
                    radius: 20,
                    strokeWidth: theme.isLight ? 1.05 : 0.95,
                    peakTopLeftAlpha: sel ? 0.74 : (theme.isLight ? 0.92 : 0.46),
                    peakBottomRightAlpha:
                        sel ? 0.62 : (theme.isLight ? 0.80 : 0.38),
                    troughAlpha: theme.isLight ? 0.16 : 0.04,
                    innerGlowAlpha: sel ? 0.20 : (theme.isLight ? 0.16 : 0.10),
                    outerHairlineAlpha: theme.isLight ? (sel ? 0.07 : 0.10) : 0.0,
                    isLight: theme.isLight,
                  ),
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 180),
                    padding:
                        const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                    decoration: BoxDecoration(
                      color: sel ? theme.orange : theme.sciBtn,
                      borderRadius: BorderRadius.circular(20),
                      boxShadow: glassDropShadow(
                        isLight: theme.isLight,
                        tintColor: sel ? theme.orange : null,
                      ),
                    ),
                    child: Center(
                      child: Text(
                        cats[i],
                        style: sfPro(
                          size: 14,
                          weight: FontWeight.w500,
                          color: sel ? Colors.white : theme.textPrimary,
                        ),
                      ),
                    ),
                  ),
                ),
              );
            },
          ),
        ),
        const SizedBox(height: 12),
        LiquidGlassSurface(
          borderRadius: 24,
          color: theme.sciBtn,
          blurSigma: 20,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 12),
            child: Column(
              children: [
                _UnitRow(
                  label: _fromUnit,
                  value: _input,
                  units: _units,
                  theme: theme,
                  enableFeedback: widget.hapticsEnabled,
                  onChanged: (v) => setState(() {
                    _fromUnit = v;
                    _convert();
                  }),
                ),
                Divider(
                  color: theme.divider,
                  height: 18,
                ),
                _UnitRow(
                  label: _toUnit,
                  value: _result,
                  units: _units,
                  theme: theme,
                  enableFeedback: widget.hapticsEnabled,
                  onChanged: (v) => setState(() {
                    _toUnit = v;
                    _convert();
                  }),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildKeypad(CalcThemeColors theme) {
    return LayoutBuilder(
      builder: (ctx, cst) {
        if (cst.maxWidth <= 0 || cst.maxHeight <= 0) {
          return const SizedBox.shrink();
        }
        var gap = 10.0;
        final minDim = math.min(cst.maxWidth, cst.maxHeight);
        if (gap * 3 > minDim * 0.3) {
          gap = (minDim * 0.3) / 3;
        }
        const rows = [
          ['7', '8', '9'],
          ['4', '5', '6'],
          ['1', '2', '3'],
          ['C', '0', 'backspace'],
        ];
        final sz = math.max(
          1.0,
          math.min(
            (cst.maxWidth - gap * 3) / 4,
            (cst.maxHeight - gap * 3) / 4,
          ),
        );
        return Center(
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  for (int r = 0; r < rows.length; r++) ...[
                    Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        for (int c = 0; c < rows[r].length; c++) ...[
                          _buildKey(rows[r][c], sz, theme),
                          if (c < rows[r].length - 1) SizedBox(width: gap),
                        ],
                      ],
                    ),
                    if (r < rows.length - 1) SizedBox(height: gap),
                  ],
                ],
              ),
              SizedBox(width: gap),
              Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  CalcButton(
                    label: '.',
                    bgColor: theme.darkBtn,
                    textColor: theme.textPrimary,
                    size: sz,
                    hapticsEnabled: widget.hapticsEnabled,
                    onTap: () => _onDigit('.'),
                  ),
                  SizedBox(height: gap),
                  CalcButton(
                    label: '',
                    customChild: ConvertArrowsIcon(
                      size: sz * 0.36,
                      color: Colors.white,
                    ),
                    bgColor: theme.orange,
                    width: sz,
                    height: sz * 2 + gap,
                    hapticsEnabled: widget.hapticsEnabled,
                    onTap: () {
                      setState(() {
                        final tmp = _fromUnit;
                        _fromUnit = _toUnit;
                        _toUnit = tmp;
                        _convert();
                      });
                    },
                  ),
                  SizedBox(height: gap),
                  CalcButton(
                    label: 'AC',
                    bgColor: theme.darkBtn,
                    textColor: theme.textPrimary,
                    size: sz,
                    fontSize: sz * 0.34,
                    hapticsEnabled: widget.hapticsEnabled,
                    onTap: () => _onDigit('C'),
                  ),
                ],
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildKey(String key, double sz, CalcThemeColors theme) {
    if (key == 'backspace') {
      return CalcButton(
        label: '',
        customChild: BackspaceIcon(size: sz * 0.30, color: theme.textPrimary),
        bgColor: theme.darkBtn,
        size: sz,
        hapticsEnabled: widget.hapticsEnabled,
        onTap: () => _onDigit('backspace'),
      );
    }
    return CalcButton(
      label: key,
      bgColor: theme.darkBtn,
      textColor: theme.textPrimary,
      size: sz,
      fontSize: key == 'C' ? sz * 0.35 : sz * 0.42,
      hapticsEnabled: widget.hapticsEnabled,
      onTap: () => _onDigit(key),
    );
  }
}

class _UnitRow extends StatelessWidget {
  const _UnitRow({
    required this.label,
    required this.value,
    required this.units,
    required this.theme,
    required this.enableFeedback,
    required this.onChanged,
  });

  final String label;
  final String value;
  final List<String> units;
  final CalcThemeColors theme;
  final bool enableFeedback;
  final ValueChanged<String> onChanged;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        DropdownButton<String>(
          value: label,
          dropdownColor: theme.dropdownBg,
          enableFeedback: enableFeedback,
          underline: const SizedBox(),
          style: sfPro(
            size: 16,
            weight: FontWeight.w500,
            color: theme.textSecondary,
          ),
          items: units
              .map((u) => DropdownMenuItem(value: u, child: Text(u)))
              .toList(),
          onChanged: (v) => v != null ? onChanged(v) : null,
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Align(
            alignment: Alignment.centerRight,
            child: FittedBox(
              fit: BoxFit.scaleDown,
              alignment: Alignment.centerRight,
              child: Text(
                value,
                maxLines: 1,
                textAlign: TextAlign.right,
                style: sfPro(
                  size: 28,
                  weight: FontWeight.w700,
                  color: theme.textPrimary,
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}
