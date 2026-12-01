import 'package:flutter/material.dart';

class AppColors {
  static const black = Color(0xFF000000);
  static const panel = Color(0xFF151515);
  static const darkBtn = Color(0xFF404040);
  static const utilBtn = Color(0xFF404040);
  static const sciBtn = Color(0xFF1F1F1F);
  static const sciBtnActive = Color(0xFF6A6A6E);
  static const topBtn = Color(0xFF1F1F1F);
  static const orange = Color(0xFFEB9409);
  static const orangeGlow = Color(0xFFEB9409);
  static const glassMenuBg = Color(0xE018181A);
  static const glassSheetBg = Color(0xB8262628);
  static const glassControl = Color(0xCC1F1F21);
  static const switchGreen = Color(0xFF34C759);
  static const white = Colors.white;
}

class CalcThemeColors {
  const CalcThemeColors({
    required this.isLight,
    required this.background,
    required this.darkBtn,
    required this.sciBtn,
    required this.sciBtnActive,
    required this.topBtn,
    required this.orange,
    required this.textPrimary,
    required this.textSecondary,
    required this.textMuted,
    required this.operatorText,
    required this.glassMenuBg,
    required this.glassSheetBg,
    required this.glassControl,
    required this.divider,
    required this.dropdownBg,
  });

  final bool isLight;
  final Color background;
  final Color darkBtn;
  final Color sciBtn;
  final Color sciBtnActive;
  final Color topBtn;
  final Color orange;
  final Color textPrimary;
  final Color textSecondary;
  final Color textMuted;
  final Color operatorText;
  final Color glassMenuBg;
  final Color glassSheetBg;
  final Color glassControl;
  final Color divider;
  final Color dropdownBg;

  static const dark = CalcThemeColors(
    isLight: false,
    background: AppColors.black,
    darkBtn: AppColors.darkBtn,
    sciBtn: AppColors.sciBtn,
    sciBtnActive: AppColors.sciBtnActive,
    topBtn: AppColors.topBtn,
    orange: AppColors.orange,
    textPrimary: Colors.white,
    textSecondary: Color(0xA6FFFFFF),
    textMuted: Color(0x73FFFFFF),
    operatorText: Colors.white,
    glassMenuBg: AppColors.glassMenuBg,
    glassSheetBg: AppColors.glassSheetBg,
    glassControl: AppColors.glassControl,
    divider: Color(0x24FFFFFF),
    dropdownBg: Color(0xFF262628),
  );

  static const light = CalcThemeColors(
    isLight: true,
    background: Color(0xFFE7EAF1),
    darkBtn: Color(0xFFF3F5FA),
    sciBtn: Color(0xFFDCE1EC),
    sciBtnActive: Color(0xFFC3CBDC),
    topBtn: Color(0xFFF3F5FA),
    orange: AppColors.orange,
    textPrimary: Color(0xFF14161D),
    textSecondary: Color(0x9E14161D),
    textMuted: Color(0x6614161D),
    operatorText: Colors.white,
    glassMenuBg: Color(0xADF7F9FE),
    glassSheetBg: Color(0xA3EEF2F8),
    glassControl: Color(0xCCFFFFFF),
    divider: Color(0x1C141E30),
    dropdownBg: Color(0xF0F7F9FE),
  );
}

class CalcTheme extends InheritedWidget {
  const CalcTheme({
    super.key,
    required this.colors,
    required super.child,
  });

  final CalcThemeColors colors;

  static CalcThemeColors of(BuildContext context) {
    return context.dependOnInheritedWidgetOfExactType<CalcTheme>()?.colors ??
        CalcThemeColors.dark;
  }

  @override
  bool updateShouldNotify(CalcTheme oldWidget) =>
      colors.isLight != oldWidget.colors.isLight;
}

TextStyle sfPro({
  double size = 20,
  FontWeight weight = FontWeight.w400,
  FontStyle fontStyle = FontStyle.normal,
  Color color = Colors.white,
  double? height,
  double? letterSpacing,
}) {
  // pubspec.yaml maps w600 exclusively to SFPRODISPLAYSEMIBOLDITALIC.OTF.
  // Normalize non-italic w600 to w700 so normal text never resolves to italic.
  final resolvedWeight =
      (fontStyle == FontStyle.normal && weight == FontWeight.w600)
          ? FontWeight.w700
          : weight;

  return TextStyle(
    fontFamily: 'SF Pro Display',
    fontSize: size,
    fontWeight: resolvedWeight,
    fontStyle: fontStyle,
    color: color,
    height: height,
    letterSpacing: letterSpacing,
  );
}
