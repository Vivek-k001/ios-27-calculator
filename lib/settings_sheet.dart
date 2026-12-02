import 'package:flutter/material.dart';
import 'jelly_button.dart';
import 'theme.dart';

class SettingsSheet extends StatelessWidget {
  const SettingsSheet({
    super.key,
    required this.isLightMode,
    required this.isDisplay2,
    required this.thousandsSeparator,
    required this.isDeg,
    required this.historyCount,
    required this.onLightModeChanged,
    required this.onDisplay2Changed,
    required this.onThousandsChanged,
    required this.onDegChanged,
    required this.onOpenAboutUs,
    required this.onClearHistory,
  });

  final bool isLightMode;
  final bool isDisplay2;
  final bool thousandsSeparator;
  final bool isDeg;
  final int historyCount;
  final ValueChanged<bool> onLightModeChanged;
  final ValueChanged<bool> onDisplay2Changed;
  final ValueChanged<bool> onThousandsChanged;
  final ValueChanged<bool> onDegChanged;
  final VoidCallback onOpenAboutUs;
  final VoidCallback onClearHistory;

  @override
  Widget build(BuildContext context) {
    final theme = CalcTheme.of(context);
    final maxH = MediaQuery.sizeOf(context).height * 0.88;
    return Padding(
      padding: const EdgeInsets.fromLTRB(12, 0, 12, 12),
      child: ConstrainedBox(
        constraints: BoxConstraints(maxHeight: maxH),
        child: LiquidGlassSurface(
          borderRadius: 32,
          color: theme.glassSheetBg,
          blurSigma: 12,
          child: SafeArea(
            top: false,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(20, 16, 20, 20),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Row(
                    children: [
                      Text(
                        'Settings',
                        style: sfPro(
                          size: 20,
                          weight: FontWeight.w700,
                          color: theme.textPrimary,
                        ),
                      ),
                      const Spacer(),
                      GestureDetector(
                        onTap: () => Navigator.pop(context),
                        behavior: HitTestBehavior.opaque,
                        child: RepaintBoundary(
                          child: CustomPaint(
                            foregroundPainter: GlassRimPainter(
                              radius: 18,
                              strokeWidth: theme.isLight ? 1.1 : 1.0,
                              peakTopLeftAlpha: theme.isLight ? 0.96 : 0.56,
                              peakBottomRightAlpha: theme.isLight ? 0.85 : 0.48,
                              troughAlpha: theme.isLight ? 0.18 : 0.04,
                              innerGlowAlpha: theme.isLight ? 0.22 : 0.16,
                              outerHairlineAlpha: theme.isLight ? 0.11 : 0.0,
                              isLight: theme.isLight,
                            ),
                            child: Container(
                              width: 36,
                              height: 36,
                              decoration: BoxDecoration(
                                color: theme.glassControl,
                                shape: BoxShape.circle,
                                boxShadow: glassDropShadow(isLight: theme.isLight),
                              ),
                              child: Icon(
                                Icons.close_rounded,
                                color: theme.textPrimary,
                                size: 19,
                              ),
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  Flexible(
                    child: RepaintBoundary(
                      child: SingleChildScrollView(
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            _SettingSwitchRow(
                              icon: isLightMode
                                  ? Icons.light_mode_rounded
                                  : Icons.dark_mode_outlined,
                              title: 'White Mode',
                              value: isLightMode,
                              onChanged: onLightModeChanged,
                            ),
                            _divider(theme),
                            _SettingSwitchRow(
                              icon: Icons.crop_7_5_rounded,
                              title: 'Display 2',
                              value: isDisplay2,
                              onChanged: onDisplay2Changed,
                            ),
                            _divider(theme),
                            _SettingSwitchRow(
                              icon: Icons.pin_outlined,
                              title: 'Thousands Separator',
                              value: thousandsSeparator,
                              onChanged: onThousandsChanged,
                            ),
                            _divider(theme),
                            Padding(
                              padding: const EdgeInsets.symmetric(vertical: 10),
                              child: Row(
                                children: [
                                  Icon(
                                    Icons.architecture_rounded,
                                    color: theme.textSecondary,
                                    size: 20,
                                  ),
                                  const SizedBox(width: 12),
                                  Text(
                                    'Angle Unit',
                                    style: sfPro(
                                      size: 16,
                                      weight: FontWeight.w500,
                                      color: theme.textPrimary,
                                    ),
                                  ),
                                  const Spacer(),
                                  RepaintBoundary(
                                    child: _AngleToggle(
                                      isDeg: isDeg,
                                      onChanged: onDegChanged,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            _divider(theme),
                            _SettingActionRow(
                              icon: Icons.info_outline_rounded,
                              iconColor: theme.textSecondary,
                              title: 'About Us',
                              titleColor: theme.textPrimary,
                              trailing: Icon(
                                Icons.open_in_new_rounded,
                                color: theme.textSecondary,
                                size: 20,
                              ),
                              onTap: () {
                                Navigator.pop(context);
                                onOpenAboutUs();
                              },
                            ),
                            _divider(theme),
                            _SettingActionRow(
                              icon: Icons.delete_outline_rounded,
                              iconColor: historyCount > 0
                                  ? const Color(0xFFFF453A)
                                  : theme.textMuted,
                              title: 'Clear History ($historyCount)',
                              titleColor: historyCount > 0
                                  ? const Color(0xFFFF453A)
                                  : theme.textMuted,
                              onTap: historyCount > 0
                                  ? () {
                                      onClearHistory();
                                      Navigator.pop(context);
                                    }
                                  : null,
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _divider(CalcThemeColors theme) => Divider(
        color: theme.divider,
        height: 1,
      );
}

class _SettingActionRow extends StatelessWidget {
  const _SettingActionRow({
    required this.icon,
    required this.iconColor,
    required this.title,
    required this.titleColor,
    this.trailing,
    this.onTap,
  });

  final IconData icon;
  final Color iconColor;
  final String title;
  final Color titleColor;
  final Widget? trailing;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 14),
        child: Row(
          children: [
            Icon(icon, color: iconColor, size: 22),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                title,
                style: sfPro(
                  size: 16,
                  weight: FontWeight.w500,
                  color: titleColor,
                ),
              ),
            ),
            if (trailing != null) trailing!,
          ],
        ),
      ),
    );
  }
}

class _SettingSwitchRow extends StatelessWidget {
  const _SettingSwitchRow({
    required this.icon,
    required this.title,
    required this.value,
    required this.onChanged,
  });

  final IconData icon;
  final String title;
  final bool value;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) {
    final theme = CalcTheme.of(context);
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 10),
      child: Row(
        children: [
          Icon(icon, color: theme.textSecondary, size: 20),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              title,
              style: sfPro(
                size: 16,
                weight: FontWeight.w500,
                color: theme.textPrimary,
              ),
            ),
          ),
          LiquidGlassToggle(
            value: value,
            onChanged: onChanged,
          ),
        ],
      ),
    );
  }
}

class _AngleToggle extends StatelessWidget {
  const _AngleToggle({required this.isDeg, required this.onChanged});
  final bool isDeg;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) {
    final theme = CalcTheme.of(context);
    return CustomPaint(
      foregroundPainter: GlassRimPainter(
        radius: 16,
        strokeWidth: theme.isLight ? 1.05 : 0.9,
        peakTopLeftAlpha: theme.isLight ? 0.92 : 0.45,
        peakBottomRightAlpha: theme.isLight ? 0.80 : 0.38,
        troughAlpha: theme.isLight ? 0.16 : 0.04,
        innerGlowAlpha: theme.isLight ? 0.18 : 0.10,
        outerHairlineAlpha: theme.isLight ? 0.10 : 0.0,
        isLight: theme.isLight,
      ),
      child: Container(
        padding: const EdgeInsets.all(3),
        decoration: BoxDecoration(
          color: theme.sciBtn,
          borderRadius: BorderRadius.circular(16),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            _pill('Deg', isDeg, () => onChanged(true), theme),
            _pill('Rad', !isDeg, () => onChanged(false), theme),
          ],
        ),
      ),
    );
  }

  Widget _pill(
    String label,
    bool active,
    VoidCallback onTap,
    CalcThemeColors theme,
  ) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 160),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
        decoration: BoxDecoration(
          color: active ? theme.orange : Colors.transparent,
          borderRadius: BorderRadius.circular(13),
        ),
        child: Text(
          label,
          style: sfPro(
            size: 13,
            weight: FontWeight.w700,
            color: active ? Colors.white : theme.textSecondary,
          ),
        ),
      ),
    );
  }
}
