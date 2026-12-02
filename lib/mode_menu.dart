import 'package:flutter/material.dart';
import 'jelly_button.dart';
import 'theme.dart';

class ModeMenu extends StatefulWidget {
  const ModeMenu({
    super.key,
    required this.visible,
    required this.selectedMode,
    required this.onSelected,
    this.hapticsEnabled = true,
    this.animateHide = true,
  });

  final bool visible;
  final String selectedMode;
  final ValueChanged<String> onSelected;
  final bool hapticsEnabled;
  final bool animateHide;

  @override
  State<ModeMenu> createState() => _ModeMenuState();
}

class _ModeMenuState extends State<ModeMenu>
    with SingleTickerProviderStateMixin {
  late final AnimationController _ctrl;
  late final Animation<double> _opacity;
  late final Animation<double> _scale;
  bool _inTree = false;

  @override
  void initState() {
    super.initState();
    _inTree = widget.visible;
    _ctrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 160),
      reverseDuration: const Duration(milliseconds: 120),
      value: widget.visible ? 1.0 : 0.0,
    )..addStatusListener((status) {
        if (status == AnimationStatus.dismissed &&
            mounted &&
            !widget.visible &&
            _inTree) {
          setState(() => _inTree = false);
        }
      });
    _opacity = CurvedAnimation(parent: _ctrl, curve: Curves.easeOutCubic);
    _scale = Tween<double>(begin: 0.90, end: 1.0).animate(
      CurvedAnimation(
        parent: _ctrl,
        curve: Curves.easeOutCubic,
        reverseCurve: Curves.easeInCubic,
      ),
    );
  }

  @override
  void didUpdateWidget(ModeMenu oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.visible != oldWidget.visible) {
      if (widget.visible) {
        _inTree = true;
        _ctrl.forward();
      } else if (!widget.animateHide) {
        _ctrl.stop();
        _ctrl.value = 0.0;
        _inTree = false;
      } else {
        _ctrl.reverse();
      }
    }
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (!_inTree && !widget.visible) {
      return const SizedBox.shrink();
    }

    final theme = CalcTheme.of(context);
    final isLight = theme.isLight;
    final mediaSize = MediaQuery.sizeOf(context);
    final menuW = (mediaSize.width * 0.58).clamp(220.0, 276.0);

    final itemsList = ConstrainedBox(
      constraints: BoxConstraints(
        maxWidth: menuW,
        maxHeight: mediaSize.height * 0.82,
      ),
      child: SizedBox(
        width: menuW,
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(vertical: 6),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              _ModeItem(
                label: 'Basic',
                iconWidget: BasicOperatorsIcon(
                  size: 18,
                  color: theme.textPrimary,
                ),
                selected: widget.selectedMode == 'Basic',
                textColor: theme.textPrimary,
                enableFeedback: widget.hapticsEnabled,
                onTap: () => widget.onSelected('Basic'),
              ),
              _ModeItem(
                label: 'Scientific',
                iconWidget: Text(
                  'f(x)',
                  style: sfPro(
                    size: 14,
                    weight: FontWeight.w600,
                    fontStyle: FontStyle.italic,
                    color: theme.textPrimary,
                    height: 1.0,
                  ),
                ),
                selected: widget.selectedMode == 'Scientific',
                textColor: theme.textPrimary,
                enableFeedback: widget.hapticsEnabled,
                onTap: () => widget.onSelected('Scientific'),
              ),
              Divider(
                color: theme.divider,
                height: 8,
                thickness: 0.7,
              ),
              _ModeItem(
                label: 'Convert',
                iconWidget: ConvertArrowsIcon(
                  size: 18,
                  color: theme.textPrimary,
                ),
                selected: widget.selectedMode == 'Convert',
                textColor: theme.textPrimary,
                enableFeedback: widget.hapticsEnabled,
                onTap: () => widget.onSelected('Convert'),
              ),
              Divider(
                color: theme.divider,
                height: 8,
                thickness: 0.7,
              ),
              _ModeItem(
                label: 'Settings',
                iconWidget: Icon(
                  Icons.settings_outlined,
                  color: theme.textPrimary,
                  size: 20,
                ),
                selected: false,
                textColor: theme.textPrimary,
                enableFeedback: widget.hapticsEnabled,
                onTap: () => widget.onSelected('Settings'),
              ),
            ],
          ),
        ),
      ),
    );

    // Avoid wrapping BackdropFilter in FadeTransition (extra saveLayer per frame).
    // Fade inner menu items cleanly while scaling the glass surface.
    return Positioned(
      top: 8,
      right: 16,
      child: IgnorePointer(
        ignoring: !widget.visible,
        child: ScaleTransition(
          scale: _scale,
          alignment: Alignment.topRight,
          child: AnimatedBuilder(
            animation: _opacity,
            child: FadeTransition(
              opacity: _opacity,
              child: itemsList,
            ),
            builder: (_, fadedChild) {
              final t = _opacity.value.clamp(0.0, 1.0);
              return LiquidGlassSurface(
                borderRadius: 28,
                color: theme.glassSheetBg.withValues(
                  alpha: theme.glassSheetBg.a * t,
                ),
                blurSigma: 10,
                enableBlur: t > 0.12,
                topRimAlpha: (isLight ? 0.96 : 0.46) * t,
                botRimAlpha: (isLight ? 0.85 : 0.38) * t,
                midRimAlpha: (isLight ? 0.18 : 0.06) * t,
                child: fadedChild!,
              );
            },
          ),
        ),
      ),
    );
  }
}

class _ModeItem extends StatelessWidget {
  const _ModeItem({
    required this.label,
    required this.iconWidget,
    required this.selected,
    required this.textColor,
    required this.enableFeedback,
    required this.onTap,
  });

  final String label;
  final Widget iconWidget;
  final bool selected;
  final Color textColor;
  final bool enableFeedback;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        enableFeedback: enableFeedback,
        splashColor: textColor.withValues(alpha: 0.06),
        highlightColor: textColor.withValues(alpha: 0.05),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 13),
          child: Row(
            children: [
              SizedBox(
                width: 20,
                child: selected
                    ? Icon(
                        Icons.check_rounded,
                        color: textColor,
                        size: 18,
                      )
                    : null,
              ),
              const SizedBox(width: 8),
              SizedBox(
                width: 26,
                child: Center(child: iconWidget),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  label,
                  style: sfPro(
                    size: 16,
                    weight: FontWeight.w500,
                    color: textColor,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
