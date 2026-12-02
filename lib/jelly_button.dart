import 'dart:math' as math;
import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:flutter/physics.dart';
import 'package:flutter/services.dart';
import 'theme.dart';

class CalcButton extends StatefulWidget {
  const CalcButton({
    super.key,
    required this.label,
    required this.bgColor,
    required this.onTap,
    this.size,
    this.width,
    this.height,
    this.icon,
    this.customChild,
    this.isActive = false,
    this.activeBgColor,
    this.activeTextColor,
    this.textColor,
    this.fontSize,
    this.fontWeight = FontWeight.w700,
    this.hapticsEnabled = true,
  });

  final String label;
  final IconData? icon;
  final Widget? customChild;
  final Color bgColor;
  final double? size;
  final double? width;
  final double? height;
  final VoidCallback onTap;
  final bool isActive;
  final Color? activeBgColor;
  final Color? activeTextColor;
  final Color? textColor;
  final double? fontSize;
  final FontWeight fontWeight;
  final bool hapticsEnabled;

  @override
  State<CalcButton> createState() => _CalcButtonState();
}

class _CalcButtonState extends State<CalcButton>
    with TickerProviderStateMixin, WidgetsBindingObserver {
  late final AnimationController _inflateCtrl;
  late final Animation<double> _inflateAnim;
  late final AnimationController _snapCtrl;

  int? _activePointer;
  bool _isPressed = false;
  bool _outsideCancel = false;
  Offset _downLocal = Offset.zero;

  Offset _pullOffset = Offset.zero;
  double _pullRatio = 0.0;
  double _pullAngle = 0.0;

  Offset _snapStartOffset = Offset.zero;
  double _snapStartRatio = 0.0;
  double _snapStartAngle = 0.0;

  static const double _dragDeadzone = 8.0;

  static const _spring = SpringDescription(
    mass: 1.0,
    stiffness: 460.0,
    damping: 22.0,
  );

  @override
  void initState() {
    super.initState();
    _inflateCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 140),
      reverseDuration: const Duration(milliseconds: 240),
    );
    _inflateAnim = CurvedAnimation(
      parent: _inflateCtrl,
      curve: Curves.easeOutCubic,
      reverseCurve: Curves.easeOutBack,
    );

    _snapCtrl = AnimationController.unbounded(vsync: this, value: 0.0)
      ..addStatusListener((status) {
        if (status == AnimationStatus.completed ||
            status == AnimationStatus.dismissed) {
          _snapStartOffset = Offset.zero;
          _snapStartRatio = 0.0;
        }
      });
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void deactivate() {
    _clearGestureState();
    super.deactivate();
  }

  @override
  void didUpdateWidget(CalcButton oldWidget) {
    super.didUpdateWidget(oldWidget);
    final sizeChanged = widget.width != oldWidget.width ||
        widget.height != oldWidget.height ||
        widget.size != oldWidget.size;
    if (sizeChanged && _activePointer != null) {
      _releasePointer();
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _inflateCtrl.dispose();
    _snapCtrl.dispose();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state != AppLifecycleState.resumed && _activePointer != null) {
      _releasePointer();
    }
  }

  @override
  void didChangeMetrics() {
    if (_activePointer != null) {
      _releasePointer();
    }
  }

  void _clearGestureState() {
    _activePointer = null;
    _isPressed = false;
    _outsideCancel = false;
    _pullOffset = Offset.zero;
    _pullRatio = 0.0;
    _snapStartOffset = Offset.zero;
    _snapStartRatio = 0.0;
  }

  double get _w => math.max(0.0, widget.width ?? widget.size ?? 64.0);
  double get _h => math.max(0.0, widget.height ?? widget.size ?? 64.0);
  Offset get _center => Offset(_w / 2, _h / 2);

  bool _isInsideCancelBounds(Offset pos) {
    final minDim = math.min(_w, _h);
    final slack = math.max(12.0, minDim * 0.22);
    if (pos.dx < -slack ||
        pos.dx > _w + slack ||
        pos.dy < -slack ||
        pos.dy > _h + slack) {
      return false;
    }
    if ((_w - _h).abs() < 1.0) {
      return (pos - _center).distance <= (_w * 0.5 + slack);
    }
    return true;
  }

  void _onPointerDown(PointerDownEvent event) {
    if (!mounted || _activePointer != null) return;
    if (widget.hapticsEnabled) {
      HapticFeedback.lightImpact();
    }
    _snapCtrl.stop();
    _snapCtrl.value = 0.0;

    setState(() {
      _activePointer = event.pointer;
      _isPressed = true;
      _outsideCancel = false;
      _downLocal = event.localPosition;
      _pullAngle = 0.0;
      _pullOffset = Offset.zero;
      _pullRatio = 0.0;
    });
    _inflateCtrl.forward();
  }

  void _onPointerMove(PointerMoveEvent event) {
    if (!mounted || event.pointer != _activePointer) return;
    final minDim = math.min(_w, _h);
    final maxDim = math.max(_w, _h).clamp(24.0, double.infinity);
    final isOutside = !_isInsideCancelBounds(event.localPosition);

    if (isOutside && !_outsideCancel) {
      if (widget.hapticsEnabled) {
        HapticFeedback.selectionClick();
      }
      _snapStartOffset = _pullOffset;
      _snapStartRatio = _pullRatio;
      _snapStartAngle = _pullAngle;
      setState(() {
        _outsideCancel = true;
        _pullOffset = Offset.zero;
        _pullRatio = 0.0;
      });
      _inflateCtrl.reverse();
      _snapCtrl.animateWith(SpringSimulation(_spring, 1.0, 0.0, -1.5));
      return;
    }

    if (!isOutside) {
      if (_outsideCancel) {
        _snapCtrl.stop();
        _snapCtrl.value = 0.0;
        _inflateCtrl.forward();
      }
      final dragDelta = event.localPosition - _downLocal;
      final dragDist = dragDelta.distance;
      if (dragDist <= _dragDeadzone) {
        if (_pullOffset != Offset.zero || _pullRatio != 0.0 || _outsideCancel) {
          setState(() {
            _outsideCancel = false;
            _pullOffset = Offset.zero;
            _pullRatio = 0.0;
          });
        }
        return;
      }

      final effectiveDrag = dragDist - _dragDeadzone;
      final maxShift = (minDim * 0.16).clamp(4.0, 12.0);
      final factor =
          (1.0 - math.exp(-effectiveDrag / (maxDim * 0.45))).clamp(0.0, 1.0);
      final unit = dragDelta / dragDist;
      setState(() {
        _outsideCancel = false;
        _pullOffset = unit * (maxShift * factor);
        _pullRatio = factor;
        _pullAngle = math.atan2(dragDelta.dy, dragDelta.dx);
      });
    }
  }

  void _onPointerUp(PointerUpEvent event) {
    if (!mounted || event.pointer != _activePointer) return;
    final shouldTap = !_outsideCancel && _isInsideCancelBounds(event.localPosition);

    _releasePointer();
    if (shouldTap) {
      widget.onTap();
    }
  }

  void _onPointerCancel(PointerCancelEvent event) {
    if (!mounted || event.pointer != _activePointer) return;
    _releasePointer();
  }

  void _releasePointer() {
    if (!mounted) {
      _clearGestureState();
      return;
    }
    _snapStartOffset = _pullOffset;
    _snapStartRatio = _pullRatio;
    _snapStartAngle = _pullAngle;

    setState(() {
      _activePointer = null;
      _isPressed = false;
      _outsideCancel = false;
      _pullOffset = Offset.zero;
      _pullRatio = 0.0;
    });

    _inflateCtrl.reverse();
    if (_snapStartOffset != Offset.zero || _snapStartRatio > 0.01) {
      _snapCtrl.animateWith(SpringSimulation(_spring, 1.0, 0.0, -2.0));
    }
  }

  @override
  Widget build(BuildContext context) {
    final w = _w;
    final h = _h;
    final radius = h / 2;
    final theme = CalcTheme.of(context);
    final isLight = theme.isLight;
    final isOp = widget.bgColor == theme.orange;
    final isSciDark = widget.bgColor == theme.sciBtn;
    final reduceMotion = MediaQuery.disableAnimationsOf(context);

    final baseFill = widget.isActive
        ? (widget.activeBgColor ?? AppColors.white)
        : widget.bgColor;
    final activeGlow = _isPressed && !_outsideCancel;
    final fillColor = activeGlow
        ? Color.alphaBlend(
            Colors.white.withValues(
              alpha: isOp ? (isLight ? 0.28 : 0.24) : (isLight ? 0.78 : 0.18),
            ),
            baseFill,
          )
        : baseFill;

    final defaultTextColor = isOp ? theme.operatorText : theme.textPrimary;
    final contentColor = widget.isActive
        ? (widget.activeTextColor ?? widget.bgColor)
        : (widget.textColor ?? defaultTextColor);

    final peakTL = isOp
        ? (isLight ? 0.80 : 0.68)
        : (isLight ? (activeGlow ? 1.0 : 0.96) : (isSciDark ? 0.56 : 0.60));
    final peakBR = isOp
        ? (isLight ? 0.70 : 0.60)
        : (isLight ? (activeGlow ? 0.94 : 0.86) : (isSciDark ? 0.48 : 0.52));
    final trough = isOp ? (isLight ? 0.10 : 0.08) : (isLight ? 0.18 : 0.04);
    final glowAlpha = isOp
        ? (isLight ? 0.24 : 0.22)
        : (isLight ? (activeGlow ? 0.34 : 0.26) : (isSciDark ? 0.16 : 0.18));

    return RepaintBoundary(
      child: Listener(
        behavior: HitTestBehavior.opaque,
        onPointerDown: _onPointerDown,
        onPointerMove: _onPointerMove,
        onPointerUp: _onPointerUp,
        onPointerCancel: _onPointerCancel,
        child: AnimatedBuilder(
          animation: Listenable.merge([_inflateAnim, _snapCtrl]),
          builder: (_, child) {
            final isEngaged = _isPressed && !_outsideCancel;
            final offset =
                isEngaged ? _pullOffset : _snapStartOffset * _snapCtrl.value;
            final ratio = isEngaged
                ? _pullRatio
                : (_snapStartRatio * _snapCtrl.value).abs().clamp(0.0, 1.0);
            final angle = isEngaged ? _pullAngle : _snapStartAngle;

            final inflate = reduceMotion
                ? 1.0
                : (1.0 + _inflateAnim.value * 0.035 + ratio * 0.045);
            final stretchAlong =
                reduceMotion ? 1.0 : inflate * (1.0 + ratio * 0.14);
            final squeezePerp =
                reduceMotion ? 1.0 : inflate * (1.0 - ratio * 0.045);

            final matrix = Matrix4.identity();
            if (!reduceMotion && offset != Offset.zero) {
              matrix.translateByDouble(offset.dx, offset.dy, 0.0, 1.0);
            }
            if (!reduceMotion && ratio > 0.005) {
              matrix.rotateZ(angle);
              matrix.scaleByDouble(stretchAlong, squeezePerp, 1.0, 1.0);
              matrix.rotateZ(-angle);
            } else if (inflate != 1.0) {
              matrix.scaleByDouble(inflate, inflate, 1.0, 1.0);
            }

            final shimmerStrength = isEngaged
                ? ((isLight ? 0.28 : 0.15) + ratio * (isLight ? 0.72 : 0.85))
                : (ratio * 0.85);

            return Transform(
              alignment: Alignment.center,
              transform: matrix,
              child: CustomPaint(
                foregroundPainter: GlassRimPainter(
                  radius: radius,
                  strokeWidth: isLight && !isOp ? 1.15 : 1.05,
                  peakTopLeftAlpha: peakTL,
                  peakBottomRightAlpha: peakBR,
                  troughAlpha: trough,
                  innerGlowAlpha: glowAlpha,
                  pullAngle: angle,
                  pullStrength: shimmerStrength,
                  outerHairlineAlpha: isLight ? (isOp ? 0.07 : 0.11) : 0.0,
                  isLight: isLight,
                ),
                child: child,
              ),
            );
          },
          child: RepaintBoundary(
            child: SizedBox(
              width: w,
              height: h,
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 110),
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: isLight
                        ? [
                            Color.alphaBlend(
                              Colors.white.withValues(alpha: isOp ? 0.22 : 0.82),
                              fillColor,
                            ),
                            fillColor,
                            Color.alphaBlend(
                              (isOp ? Colors.black : const Color(0xFF7E8BA3))
                                  .withValues(alpha: isOp ? 0.08 : 0.12),
                              fillColor,
                            ),
                          ]
                        : [
                            Color.alphaBlend(
                              Colors.white.withValues(alpha: isOp ? 0.06 : 0.035),
                              fillColor,
                            ),
                            fillColor,
                            Color.alphaBlend(
                              Colors.black.withValues(alpha: 0.06),
                              fillColor,
                            ),
                          ],
                  ),
                  borderRadius: BorderRadius.circular(radius),
                  boxShadow: glassDropShadow(
                    isLight: isLight,
                    tintColor: isOp ? widget.bgColor : null,
                  ),
                ),
                alignment: Alignment.center,
                child: Padding(
                  padding:
                      EdgeInsets.symmetric(horizontal: math.min(4.0, w * 0.08)),
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    child: _buildContent(h, contentColor),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildContent(double h, Color contentColor) {
    if (widget.customChild != null) {
      return IconTheme(
        data: IconThemeData(color: contentColor),
        child: DefaultTextStyle(
          style: sfPro(
            size: widget.fontSize ?? h * 0.40,
            weight: widget.fontWeight,
            color: contentColor,
            height: 1.0,
          ),
          child: widget.customChild!,
        ),
      );
    }
    if (widget.icon != null) {
      return Icon(widget.icon, color: contentColor, size: h * 0.38);
    }
    return Text(
      widget.label,
      textAlign: TextAlign.center,
      style: sfPro(
        size: widget.fontSize ?? _defaultFontSize(widget.label, h),
        weight: widget.fontWeight,
        color: contentColor,
        height: 1.0,
      ),
    );
  }

  double _defaultFontSize(String label, double h) {
    if (label.length >= 4) return h * 0.24;
    if (label.length == 3) return h * 0.30;
    if (label.length == 2) return h * 0.36;
    if (label == '÷' ||
        label == '×' ||
        label == '−' ||
        label == '+' ||
        label == '=') {
      return h * 0.46;
    }
    return h * 0.43;
  }
}

/// Top bar circular Liquid Glass button with interactive pull, stretch & cancel safety.
class TopIconButton extends StatefulWidget {
  const TopIconButton({
    super.key,
    this.icon,
    this.child,
    required this.onTap,
    this.size = 44,
    this.iconColor,
    this.hapticsEnabled = true,
  });

  final IconData? icon;
  final Widget? child;
  final VoidCallback onTap;
  final double size;
  final Color? iconColor;
  final bool hapticsEnabled;

  @override
  State<TopIconButton> createState() => _TopIconButtonState();
}

class _TopIconButtonState extends State<TopIconButton>
    with TickerProviderStateMixin, WidgetsBindingObserver {
  late final AnimationController _inflateCtrl;
  late final Animation<double> _inflateAnim;
  late final AnimationController _snapCtrl;

  int? _activePointer;
  bool _pressed = false;
  bool _outsideCancel = false;
  Offset _downLocal = Offset.zero;
  Offset _pullOffset = Offset.zero;
  double _pullRatio = 0.0;
  double _pullAngle = 0.0;
  Offset _snapStartOffset = Offset.zero;
  double _snapStartRatio = 0.0;
  double _snapStartAngle = 0.0;

  static const double _dragDeadzone = 8.0;

  static const _spring = SpringDescription(
    mass: 1.0,
    stiffness: 460.0,
    damping: 22.0,
  );

  @override
  void initState() {
    super.initState();
    _inflateCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 140),
      reverseDuration: const Duration(milliseconds: 220),
    );
    _inflateAnim = CurvedAnimation(
      parent: _inflateCtrl,
      curve: Curves.easeOutCubic,
      reverseCurve: Curves.easeOutBack,
    );
    _snapCtrl = AnimationController.unbounded(vsync: this, value: 0.0)
      ..addStatusListener((status) {
        if (status == AnimationStatus.completed ||
            status == AnimationStatus.dismissed) {
          _snapStartOffset = Offset.zero;
          _snapStartRatio = 0.0;
        }
      });
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void deactivate() {
    _activePointer = null;
    _pressed = false;
    _outsideCancel = false;
    _pullOffset = Offset.zero;
    _pullRatio = 0.0;
    super.deactivate();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _inflateCtrl.dispose();
    _snapCtrl.dispose();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state != AppLifecycleState.resumed && _activePointer != null) {
      _release();
    }
  }

  @override
  void didChangeMetrics() {
    if (_activePointer != null) {
      _release();
    }
  }

  Offset get _center => Offset(widget.size / 2, widget.size / 2);

  void _onPointerDown(PointerDownEvent event) {
    if (!mounted || _activePointer != null) return;
    if (widget.hapticsEnabled) HapticFeedback.lightImpact();
    _snapCtrl.stop();
    _snapCtrl.value = 0.0;
    setState(() {
      _activePointer = event.pointer;
      _pressed = true;
      _outsideCancel = false;
      _downLocal = event.localPosition;
      _pullAngle = 0.0;
      _pullOffset = Offset.zero;
      _pullRatio = 0.0;
    });
    _inflateCtrl.forward();
  }

  void _onPointerMove(PointerMoveEvent event) {
    if (!mounted || event.pointer != _activePointer) return;
    final centerDelta = event.localPosition - _center;
    final dist = centerDelta.distance;
    final cancelRadius = widget.size * 0.68;
    final isOutside = dist > cancelRadius;

    if (isOutside && !_outsideCancel) {
      _snapStartOffset = _pullOffset;
      _snapStartRatio = _pullRatio;
      _snapStartAngle = _pullAngle;
      setState(() {
        _outsideCancel = true;
        _pullOffset = Offset.zero;
        _pullRatio = 0.0;
      });
      _inflateCtrl.reverse();
      _snapCtrl.animateWith(SpringSimulation(_spring, 1.0, 0.0, -1.5));
      return;
    }

    if (!isOutside) {
      if (_outsideCancel) {
        _snapCtrl.stop();
        _snapCtrl.value = 0.0;
        _inflateCtrl.forward();
      }
      final dragDelta = event.localPosition - _downLocal;
      final dragDist = dragDelta.distance;
      if (dragDist <= _dragDeadzone) {
        if (_pullOffset != Offset.zero || _pullRatio != 0.0 || _outsideCancel) {
          setState(() {
            _outsideCancel = false;
            _pullOffset = Offset.zero;
            _pullRatio = 0.0;
          });
        }
        return;
      }

      final effectiveDrag = dragDist - _dragDeadzone;
      final maxShift = widget.size * 0.16;
      final factor = (1.0 - math.exp(-effectiveDrag / (widget.size * 0.45)))
          .clamp(0.0, 1.0);
      final unit = dragDelta / dragDist;
      setState(() {
        _outsideCancel = false;
        _pullOffset = unit * (maxShift * factor);
        _pullRatio = factor;
        _pullAngle = math.atan2(dragDelta.dy, dragDelta.dx);
      });
    }
  }

  void _onPointerUp(PointerUpEvent event) {
    if (!mounted || event.pointer != _activePointer) return;
    final delta = event.localPosition - _center;
    final shouldTap = !_outsideCancel && delta.distance <= widget.size * 0.68;
    _release();
    if (shouldTap) widget.onTap();
  }

  void _onPointerCancel(PointerCancelEvent event) {
    if (!mounted || event.pointer != _activePointer) return;
    _release();
  }

  void _release() {
    if (!mounted) {
      _activePointer = null;
      _pressed = false;
      _outsideCancel = false;
      _pullOffset = Offset.zero;
      _pullRatio = 0.0;
      return;
    }
    _snapStartOffset = _pullOffset;
    _snapStartRatio = _pullRatio;
    _snapStartAngle = _pullAngle;
    setState(() {
      _activePointer = null;
      _pressed = false;
      _outsideCancel = false;
      _pullOffset = Offset.zero;
      _pullRatio = 0.0;
    });
    _inflateCtrl.reverse();
    if (_snapStartOffset != Offset.zero || _snapStartRatio > 0.01) {
      _snapCtrl.animateWith(SpringSimulation(_spring, 1.0, 0.0, -2.0));
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = CalcTheme.of(context);
    final isLight = theme.isLight;
    final reduceMotion = MediaQuery.disableAnimationsOf(context);
    final pressedActive = _pressed && !_outsideCancel;
    final fillColor = pressedActive
        ? Color.alphaBlend(
            Colors.white.withValues(alpha: isLight ? 0.78 : 0.16),
            theme.topBtn,
          )
        : theme.topBtn;

    return RepaintBoundary(
      child: Listener(
        behavior: HitTestBehavior.opaque,
        onPointerDown: _onPointerDown,
        onPointerMove: _onPointerMove,
        onPointerUp: _onPointerUp,
        onPointerCancel: _onPointerCancel,
        child: AnimatedBuilder(
          animation: Listenable.merge([_inflateAnim, _snapCtrl]),
          builder: (_, child) {
            final isEngaged = _pressed && !_outsideCancel;
            final offset =
                isEngaged ? _pullOffset : _snapStartOffset * _snapCtrl.value;
            final ratio = isEngaged
                ? _pullRatio
                : (_snapStartRatio * _snapCtrl.value).abs().clamp(0.0, 1.0);
            final angle = isEngaged ? _pullAngle : _snapStartAngle;
            final inflate = reduceMotion
                ? 1.0
                : (1.0 + _inflateAnim.value * 0.035 + ratio * 0.045);
            final stretchAlong =
                reduceMotion ? 1.0 : inflate * (1.0 + ratio * 0.14);
            final squeezePerp =
                reduceMotion ? 1.0 : inflate * (1.0 - ratio * 0.045);

            final matrix = Matrix4.identity();
            if (!reduceMotion && offset != Offset.zero) {
              matrix.translateByDouble(offset.dx, offset.dy, 0.0, 1.0);
            }
            if (!reduceMotion && ratio > 0.005) {
              matrix.rotateZ(angle);
              matrix.scaleByDouble(stretchAlong, squeezePerp, 1.0, 1.0);
              matrix.rotateZ(-angle);
            } else if (inflate != 1.0) {
              matrix.scaleByDouble(inflate, inflate, 1.0, 1.0);
            }

            return Transform(
              alignment: Alignment.center,
              transform: matrix,
              child: CustomPaint(
                foregroundPainter: GlassRimPainter(
                  radius: widget.size / 2,
                  strokeWidth: isLight ? 1.15 : 1.05,
                  peakTopLeftAlpha: isLight ? (isEngaged ? 1.0 : 0.96) : 0.60,
                  peakBottomRightAlpha:
                      isLight ? (isEngaged ? 0.94 : 0.86) : 0.52,
                  troughAlpha: isLight ? 0.18 : 0.04,
                  innerGlowAlpha: isLight ? (isEngaged ? 0.34 : 0.26) : 0.20,
                  pullAngle: angle,
                  pullStrength: isEngaged
                      ? ((isLight ? 0.28 : 0.15) + ratio * (isLight ? 0.72 : 0.85))
                      : (ratio * 0.85),
                  outerHairlineAlpha: isLight ? 0.11 : 0.0,
                  isLight: isLight,
                ),
                child: child,
              ),
            );
          },
          child: RepaintBoundary(
            child: SizedBox(
              width: widget.size,
              height: widget.size,
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 110),
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: isLight
                        ? [
                            Color.alphaBlend(
                              Colors.white.withValues(alpha: 0.82),
                              fillColor,
                            ),
                            fillColor,
                            Color.alphaBlend(
                              const Color(0xFF7E8BA3).withValues(alpha: 0.12),
                              fillColor,
                            ),
                          ]
                        : [
                            Color.alphaBlend(
                              Colors.white.withValues(alpha: 0.04),
                              fillColor,
                            ),
                            fillColor,
                          ],
                  ),
                  shape: BoxShape.circle,
                  boxShadow: glassDropShadow(isLight: isLight),
                ),
                alignment: Alignment.center,
                child: widget.child ??
                    Icon(
                      widget.icon,
                      color: widget.iconColor ?? theme.textPrimary,
                      size: widget.size * 0.48,
                    ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// iOS 26 / iOS 27 Liquid Glass toggle switch implementing all 4 interaction stages:
/// 1. Idle pill thumb inside a wider pill track
/// 2. Touch-down inflation + solid-to-glass optical morph + rim specular glow
/// 3. Horizontal scrubbing, live midpoint track transition, rubber-band over-drag & vertical stretch/escape
/// 4. Overdamped spring settle + glass-to-solid reverse morph + haptic click
class LiquidGlassToggle extends StatefulWidget {
  const LiquidGlassToggle({
    super.key,
    required this.value,
    required this.onChanged,
    this.activeColor = AppColors.switchGreen,
    this.inactiveColor,
    this.hapticsEnabled = true,
  });

  final bool value;
  final ValueChanged<bool> onChanged;
  final Color activeColor;
  final Color? inactiveColor;
  final bool hapticsEnabled;

  @override
  State<LiquidGlassToggle> createState() => _LiquidGlassToggleState();
}

class _LiquidGlassToggleState extends State<LiquidGlassToggle>
    with TickerProviderStateMixin, WidgetsBindingObserver {
  static const double _trackW = 64.0;
  static const double _trackH = 32.0;
  static const double _thumbRestW = 36.0;
  static const double _thumbRestH = 26.0;
  static const double _thumbActiveW = 44.0;
  static const double _thumbActiveH = 33.0;
  static const double _pad = 3.0;
  static const double _travel = _trackW - _thumbRestW - _pad * 2; // 22.0

  static const _settleSpring = SpringDescription(
    mass: 1.0,
    stiffness: 380.0,
    damping: 30.0,
  );

  late final AnimationController _pressCtrl;
  late final Animation<double> _pressAnim;
  late final AnimationController _posCtrl;

  int? _activePointer;
  Offset _downLocal = Offset.zero;
  double _startProgress = 0.0;
  double _dragProgress = 0.0;
  bool _isDragging = false;
  bool _hasMoved = false;
  bool _escaped = false;

  Offset _pullOffset = Offset.zero;
  double _pullAngle = 0.0;
  double _pullStrength = 0.0;

  @override
  void initState() {
    super.initState();
    _pressCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 140),
      reverseDuration: const Duration(milliseconds: 210),
    );
    _pressAnim = CurvedAnimation(
      parent: _pressCtrl,
      curve: Curves.easeOutCubic,
      reverseCurve: Curves.easeOut,
    );
    final initial = widget.value ? 1.0 : 0.0;
    _posCtrl = AnimationController.unbounded(vsync: this, value: initial);
    _dragProgress = initial;
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void didUpdateWidget(LiquidGlassToggle oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.value != oldWidget.value && !_isDragging) {
      final target = widget.value ? 1.0 : 0.0;
      _posCtrl.animateWith(
        SpringSimulation(_settleSpring, _posCtrl.value, target, 0.0),
      );
      _dragProgress = target;
    }
  }

  @override
  void deactivate() {
    _activePointer = null;
    _isDragging = false;
    _hasMoved = false;
    _escaped = false;
    _pullOffset = Offset.zero;
    _pullStrength = 0.0;
    super.deactivate();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _pressCtrl.dispose();
    _posCtrl.dispose();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state != AppLifecycleState.resumed && _activePointer != null) {
      _cancelAndSettle();
    }
  }

  @override
  void didChangeMetrics() {
    if (_activePointer != null) {
      _cancelAndSettle();
    }
  }

  void _onPointerDown(PointerDownEvent event) {
    if (!mounted || _activePointer != null) return;
    _posCtrl.stop();
    setState(() {
      _activePointer = event.pointer;
      _downLocal = event.localPosition;
      _startProgress = _posCtrl.value.clamp(0.0, 1.0);
      _dragProgress = _startProgress;
      _isDragging = true;
      _hasMoved = false;
      _escaped = false;
      _pullOffset = Offset.zero;
      _pullStrength = 0.0;
    });
    _pressCtrl.forward();
  }

  void _onPointerMove(PointerMoveEvent event) {
    if (!mounted || event.pointer != _activePointer) return;
    final dx = event.localPosition.dx - _downLocal.dx;
    final dy = event.localPosition.dy - _downLocal.dy;

    if (dy.abs() > 48.0) {
      if (!_escaped) {
        setState(() {
          _escaped = true;
          _pullOffset = Offset.zero;
          _pullStrength = 0.0;
        });
        _pressCtrl.reverse();
        final rest = widget.value ? 1.0 : 0.0;
        _posCtrl.animateWith(
          SpringSimulation(_settleSpring, _dragProgress, rest, 0.0),
        );
      }
      return;
    }

    if (_escaped) {
      _posCtrl.stop();
      _pressCtrl.forward();
    }

    final rawP = _startProgress + (dx / _travel);
    double dampedP;
    if (rawP < 0.0) {
      dampedP = -0.14 * (1.0 - math.exp(rawP / 0.35));
    } else if (rawP > 1.0) {
      dampedP = 1.0 + 0.14 * (1.0 - math.exp(-(rawP - 1.0) / 0.35));
    } else {
      dampedP = rawP;
    }

    final moved = _hasMoved || dx.abs() > 5.0 || dy.abs() > 5.0;
    final pullY = (dy * 0.14).clamp(-5.0, 5.0);
    final overX = rawP < 0.0
        ? (dampedP * 14.0)
        : (rawP > 1.0 ? ((dampedP - 1.0) * 14.0) : 0.0);
    final vec = Offset(overX, pullY);
    final vecDist = vec.distance;

    setState(() {
      _escaped = false;
      _hasMoved = moved;
      _dragProgress = dampedP;
      _posCtrl.value = dampedP;
      _pullOffset = vec;
      _pullStrength = (vecDist / 6.0).clamp(0.0, 1.0);
      if (vecDist > 0.2) {
        _pullAngle = math.atan2(vec.dy, vec.dx);
      }
    });
  }

  void _onPointerUp(PointerUpEvent event) {
    if (!mounted || event.pointer != _activePointer) return;
    final didEscape = _escaped;
    final dragged = _hasMoved;
    final currentP = _dragProgress;

    bool nextValue = widget.value;
    if (!didEscape) {
      nextValue = dragged ? (currentP >= 0.5) : !widget.value;
    }

    final target = nextValue ? 1.0 : 0.0;
    setState(() {
      _activePointer = null;
      _isDragging = false;
      _hasMoved = false;
      _escaped = false;
      _pullOffset = Offset.zero;
      _pullStrength = 0.0;
      _dragProgress = target;
    });

    _pressCtrl.reverse();
    _posCtrl.animateWith(
      SpringSimulation(_settleSpring, currentP, target, 0.0),
    );

    if (!didEscape && nextValue != widget.value) {
      if (widget.hapticsEnabled) HapticFeedback.lightImpact();
      widget.onChanged(nextValue);
    }
  }

  void _onPointerCancel(PointerCancelEvent event) {
    if (!mounted || event.pointer != _activePointer) return;
    _cancelAndSettle();
  }

  void _cancelAndSettle() {
    if (!mounted) {
      _activePointer = null;
      _isDragging = false;
      _hasMoved = false;
      _escaped = false;
      _pullOffset = Offset.zero;
      _pullStrength = 0.0;
      return;
    }
    if (!mounted) {
      _activePointer = null;
      _isDragging = false;
      _hasMoved = false;
      _escaped = false;
      _pullOffset = Offset.zero;
      _pullStrength = 0.0;
      return;
    }
    final target = widget.value ? 1.0 : 0.0;
    final currentP = _posCtrl.value;
    setState(() {
      _activePointer = null;
      _isDragging = false;
      _hasMoved = false;
      _escaped = false;
      _pullOffset = Offset.zero;
      _pullStrength = 0.0;
      _dragProgress = target;
    });
    _pressCtrl.reverse();
    _posCtrl.animateWith(
      SpringSimulation(_settleSpring, currentP, target, 0.0),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = CalcTheme.of(context);
    final isLight = theme.isLight;
    final reduceMotion = MediaQuery.disableAnimationsOf(context);
    final offColor = widget.inactiveColor ??
        (isLight
            ? const Color(0xFF787880).withValues(alpha: 0.28)
            : const Color(0xFF787880).withValues(alpha: 0.38));

    return RepaintBoundary(
      child: Listener(
        behavior: HitTestBehavior.opaque,
        onPointerDown: _onPointerDown,
        onPointerMove: _onPointerMove,
        onPointerUp: _onPointerUp,
        onPointerCancel: _onPointerCancel,
        child: AnimatedBuilder(
          animation: Listenable.merge([_pressAnim, _posCtrl]),
          builder: (_, _) {
            final pressT = reduceMotion ? 0.0 : _pressAnim.value;
            final rawProgress = _posCtrl.value;
            final clampedP = rawProgress.clamp(0.0, 1.0);

            // Smooth track transition across midpoint when scrubbing
            final trackT = _isDragging
                ? ((clampedP - 0.35) / 0.30).clamp(0.0, 1.0)
                : clampedP;
            final trackColor = Color.lerp(offColor, widget.activeColor, trackT)!;

            final thumbW = lerpDouble(_thumbRestW, _thumbActiveW, pressT)! +
                (reduceMotion ? 0.0 : _pullStrength * 3.0);
            final thumbH = lerpDouble(_thumbRestH, _thumbActiveH, pressT)!;

            // Center X of thumb moves from (_pad + _thumbRestW/2) to (_trackW - _pad - _thumbRestW/2)
            final minCenterX = _pad + _thumbRestW / 2;
            final maxCenterX = _trackW - _pad - _thumbRestW / 2;
            final baseCenterX = lerpDouble(minCenterX, maxCenterX, rawProgress)!;
            final thumbLeft =
                baseCenterX - (thumbW / 2) + (reduceMotion ? 0.0 : _pullOffset.dx);
            final thumbTop =
                (_trackH - thumbH) / 2 + (reduceMotion ? 0.0 : _pullOffset.dy);

            // Stage 2: solid white dissolves into clear refractive glass lens
            final solidAlpha = (1.0 - pressT * 0.86).clamp(0.14, 1.0);
            final lensTintAlpha = pressT * 0.22;

            return SizedBox(
              width: _trackW,
              height: _trackH,
              child: Stack(
                clipBehavior: Clip.none,
                children: [
                  // Track capsule
                  Positioned.fill(
                    child: Container(
                      decoration: BoxDecoration(
                        color: trackColor,
                        borderRadius: BorderRadius.circular(_trackH / 2),
                        border: isLight
                            ? Border.all(
                                color: Colors.black.withValues(alpha: 0.06),
                                width: 0.6,
                              )
                            : null,
                      ),
                    ),
                  ),
                  // Liquid Glass / white pill thumb (unclipped above/below track)
                  Positioned(
                    left: thumbLeft,
                    top: thumbTop,
                    width: thumbW,
                    height: thumbH,
                    child: CustomPaint(
                      foregroundPainter: GlassRimPainter(
                        radius: thumbH / 2,
                        strokeWidth: 0.9 + pressT * 0.5,
                        peakTopLeftAlpha: lerpDouble(0.45, 0.98, pressT)!,
                        peakBottomRightAlpha: lerpDouble(0.32, 0.88, pressT)!,
                        troughAlpha: lerpDouble(0.08, 0.18, pressT)!,
                        innerGlowAlpha: lerpDouble(0.06, 0.34, pressT)!,
                        pullAngle: _pullAngle,
                        pullStrength: pressT * (0.4 + _pullStrength * 0.6),
                        outerHairlineAlpha:
                            pressT > 0.1 ? 0.14 * pressT : (isLight ? 0.09 : 0.06),
                        isLight: isLight,
                      ),
                      child: Container(
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(thumbH / 2),
                          color: Colors.white.withValues(alpha: solidAlpha),
                          gradient: pressT > 0.02
                              ? RadialGradient(
                                  center: const Alignment(-0.25, -0.30),
                                  radius: 1.15,
                                  colors: [
                                    Colors.white.withValues(
                                        alpha: solidAlpha + 0.12 * pressT),
                                    Color.lerp(
                                      Colors.white.withValues(alpha: solidAlpha),
                                      trackColor.withValues(
                                          alpha: (solidAlpha + lensTintAlpha)
                                              .clamp(0.0, 1.0)),
                                      pressT * 0.72,
                                    )!,
                                    Color.alphaBlend(
                                      trackColor.withValues(alpha: 0.25 * pressT),
                                      Colors.white.withValues(alpha: solidAlpha),
                                    ),
                                  ],
                                )
                              : null,
                          boxShadow: [
                            BoxShadow(
                              color: Colors.black.withValues(
                                  alpha: lerpDouble(0.20, 0.30, pressT)!),
                              blurRadius: lerpDouble(5.0, 12.0, pressT)!,
                              offset: Offset(0, lerpDouble(2.0, 4.5, pressT)!),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            );
          },
        ),
      ),
    );
  }
}

/// Layered optical shadows for iOS 26/27 Light-Mode Liquid Glass surfaces.
/// Returns `null` in dark mode so dark surfaces preserve pure OLED contrast.
List<BoxShadow>? glassDropShadow({
  required bool isLight,
  Color? tintColor,
  bool elevated = false,
}) {
  if (!isLight) return null;
  if (tintColor != null) {
    return [
      BoxShadow(
        color: tintColor.withValues(alpha: 0.28),
        blurRadius: 14,
        offset: const Offset(0, 5),
      ),
      BoxShadow(
        color: const Color(0xFF3A1F00).withValues(alpha: 0.08),
        blurRadius: 4,
        offset: const Offset(0, 1.5),
      ),
    ];
  }
  if (elevated) {
    return [
      BoxShadow(
        color: const Color(0xFF141C2E).withValues(alpha: 0.11),
        blurRadius: 28,
        offset: const Offset(0, 10),
      ),
      BoxShadow(
        color: const Color(0xFF141C2E).withValues(alpha: 0.05),
        blurRadius: 6,
        offset: const Offset(0, 2),
      ),
    ];
  }
  return [
    BoxShadow(
      color: const Color(0xFF141C2E).withValues(alpha: 0.08),
      blurRadius: 13,
      offset: const Offset(0, 4.5),
    ),
    BoxShadow(
      color: const Color(0xFF141C2E).withValues(alpha: 0.06),
      blurRadius: 3.5,
      offset: const Offset(0, 1.2),
    ),
  ];
}

/// Reusable frosted Liquid Glass container (used for Mode Menu, Settings, Converter).
class LiquidGlassSurface extends StatelessWidget {
  const LiquidGlassSurface({
    super.key,
    required this.child,
    required this.borderRadius,
    this.color,
    this.blurSigma = 12,
    this.enableBlur = true,
    this.rimWidth = 1.0,
    this.topRimAlpha,
    this.midRimAlpha,
    this.botRimAlpha,
    this.boxShadow,
  });

  final Widget child;
  final double borderRadius;
  final Color? color;
  final double blurSigma;
  final bool enableBlur;
  final double rimWidth;
  final double? topRimAlpha;
  final double? midRimAlpha;
  final double? botRimAlpha;
  final List<BoxShadow>? boxShadow;

  @override
  Widget build(BuildContext context) {
    final theme = CalcTheme.of(context);
    final isLight = theme.isLight;
    final resolvedColor = color ?? theme.glassMenuBg;
    final useBlur = enableBlur && blurSigma > 0 && resolvedColor.a < 0.995;

    final innerContent = CustomPaint(
      foregroundPainter: GlassRimPainter(
        radius: borderRadius,
        strokeWidth: isLight ? rimWidth + 0.15 : rimWidth,
        peakTopLeftAlpha: topRimAlpha ?? (isLight ? 0.96 : 0.46),
        peakBottomRightAlpha: botRimAlpha ?? (isLight ? 0.85 : 0.38),
        troughAlpha: midRimAlpha ?? (isLight ? 0.18 : 0.06),
        innerGlowAlpha: isLight ? 0.22 : 0.14,
        outerHairlineAlpha: isLight ? 0.11 : 0.0,
        isLight: isLight,
      ),
      child: ColoredBox(
        color: resolvedColor,
        child: Material(
          type: MaterialType.transparency,
          child: RepaintBoundary(child: child),
        ),
      ),
    );

    return Container(
      decoration: boxShadow != null
          ? BoxDecoration(
              borderRadius: BorderRadius.circular(borderRadius),
              boxShadow: boxShadow,
            )
          : null,
      child: ClipRRect(
        borderRadius: BorderRadius.circular(borderRadius),
        child: useBlur
            ? BackdropFilter(
                filter: ImageFilter.blur(sigmaX: blurSigma, sigmaY: blurSigma),
                child: innerContent,
              )
            : innerContent,
      ),
    );
  }
}

/// Paints the signature iOS 26/27 Liquid Glass opposing-diagonal rim reflection:
/// crisp specular peaks at top-left (~225°) and bottom-right (~45°), fading
/// cleanly at top-right (~315°) and bottom-left (~135°), plus a soft inner bevel
/// and dynamic directional light gleam shifting toward [pullAngle].
class GlassRimPainter extends CustomPainter {
  const GlassRimPainter({
    required this.radius,
    this.strokeWidth = 1.05,
    this.peakTopLeftAlpha = 0.58,
    this.peakBottomRightAlpha = 0.50,
    this.troughAlpha = 0.04,
    this.innerGlowAlpha = 0.18,
    this.pullAngle = 0.0,
    this.pullStrength = 0.0,
    this.outerHairlineAlpha = 0.0,
    this.isLight = false,
  });

  final double radius;
  final double strokeWidth;
  final double peakTopLeftAlpha;
  final double peakBottomRightAlpha;
  final double troughAlpha;
  final double innerGlowAlpha;
  final double pullAngle;
  final double pullStrength;
  final double outerHairlineAlpha;
  final bool isLight;

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    final outerClip = RRect.fromRectAndRadius(rect, Radius.circular(radius));

    final midGlowBR = isLight
        ? peakBottomRightAlpha * 0.36
        : (peakBottomRightAlpha + troughAlpha) * 0.42;
    final midGlowTL = isLight
        ? peakTopLeftAlpha * 0.36
        : (peakTopLeftAlpha + troughAlpha) * 0.42;
    final troughColor = isLight
        ? const Color(0xFF7B88A1).withValues(alpha: troughAlpha)
        : Colors.white.withValues(alpha: troughAlpha);

    final sweepColors = [
      Colors.white.withValues(alpha: midGlowBR),
      Colors.white.withValues(alpha: peakBottomRightAlpha),
      Colors.white.withValues(alpha: midGlowBR),
      troughColor,
      Colors.white.withValues(alpha: midGlowTL),
      Colors.white.withValues(alpha: peakTopLeftAlpha),
      Colors.white.withValues(alpha: midGlowTL),
      troughColor,
      Colors.white.withValues(alpha: midGlowBR),
    ];

    const stops = [0.0, 0.125, 0.25, 0.375, 0.5, 0.625, 0.75, 0.875, 1.0];

    canvas.save();
    canvas.clipRRect(outerClip);

    if (pullStrength > 0.01) {
      final alignX = math.cos(pullAngle) * 0.72;
      final alignY = math.sin(pullAngle) * 0.72;
      final sheenPaint = Paint()
        ..shader = RadialGradient(
          center: Alignment(alignX, alignY),
          radius: 1.05,
          colors: [
            Colors.white.withValues(alpha: (isLight ? 0.32 : 0.22) * pullStrength),
            Colors.white.withValues(alpha: (isLight ? 0.10 : 0.06) * pullStrength),
            Colors.transparent,
          ],
          stops: const [0.0, 0.48, 1.0],
        ).createShader(rect);
      canvas.drawRRect(outerClip, sheenPaint);
    }

    if (innerGlowAlpha > 0) {
      final softAlpha = innerGlowAlpha * 0.72;
      final glowColors = [
        Colors.white.withValues(alpha: softAlpha * 0.40),
        Colors.white.withValues(alpha: softAlpha),
        Colors.white.withValues(alpha: softAlpha * 0.35),
        Colors.white.withValues(alpha: 0.0),
        Colors.white.withValues(alpha: softAlpha * 0.40),
        Colors.white.withValues(alpha: (softAlpha * 1.1).clamp(0.0, 1.0)),
        Colors.white.withValues(alpha: softAlpha * 0.35),
        Colors.white.withValues(alpha: 0.0),
        Colors.white.withValues(alpha: softAlpha * 0.40),
      ];
      final glowRect = rect.deflate(1.1);
      final glowRRect = RRect.fromRectAndRadius(
        glowRect,
        Radius.circular((radius - 1.1).clamp(0.0, radius)),
      );
      // Avoid MaskFilter.blur here: multiple GPU offscreen blur passes on
      // every glass control stall tile-based GPUs during animations.
      final glowPaint = Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = isLight ? 3.2 : 2.8
        ..shader = SweepGradient(
          colors: glowColors,
          stops: stops,
        ).createShader(rect);
      canvas.drawRRect(glowRRect, glowPaint);
    }

    final inset = strokeWidth / 2;
    final rimRRect = RRect.fromRectAndRadius(
      rect.deflate(inset),
      Radius.circular((radius - inset).clamp(0.0, radius)),
    );
    final rimPaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth
      ..shader = SweepGradient(
        colors: sweepColors,
        stops: stops,
      ).createShader(rect);
    canvas.drawRRect(rimRRect, rimPaint);

    if (pullStrength > 0.05) {
      final alignX = math.cos(pullAngle);
      final alignY = math.sin(pullAngle);
      final pullRimPaint = Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = strokeWidth * 1.35
        ..shader = RadialGradient(
          center: Alignment(alignX, alignY),
          radius: 0.95,
          colors: [
            Colors.white.withValues(alpha: (isLight ? 0.58 : 0.45) * pullStrength),
            Colors.white.withValues(alpha: (isLight ? 0.14 : 0.10) * pullStrength),
            Colors.transparent,
          ],
          stops: const [0.0, 0.55, 1.0],
        ).createShader(rect);
      canvas.drawRRect(rimRRect, pullRimPaint);
    }

    if (outerHairlineAlpha > 0) {
      final hairlinePaint = Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 0.7;
      if (isLight) {
        const edgeInk = Color(0xFF141C2E);
        hairlinePaint.shader = SweepGradient(
          colors: [
            edgeInk.withValues(alpha: outerHairlineAlpha * 0.65),
            edgeInk.withValues(alpha: outerHairlineAlpha * 0.30),
            edgeInk.withValues(alpha: outerHairlineAlpha * 0.65),
            edgeInk.withValues(alpha: outerHairlineAlpha),
            edgeInk.withValues(alpha: outerHairlineAlpha * 0.65),
            edgeInk.withValues(alpha: outerHairlineAlpha * 0.25),
            edgeInk.withValues(alpha: outerHairlineAlpha * 0.65),
            edgeInk.withValues(alpha: outerHairlineAlpha),
            edgeInk.withValues(alpha: outerHairlineAlpha * 0.65),
          ],
          stops: stops,
        ).createShader(rect);
      } else {
        hairlinePaint.color = Colors.black.withValues(alpha: outerHairlineAlpha);
      }
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          rect.deflate(0.35),
          Radius.circular((radius - 0.35).clamp(0.0, radius)),
        ),
        hairlinePaint,
      );
    }

    canvas.restore();
  }

  @override
  bool shouldRepaint(GlassRimPainter oldDelegate) =>
      oldDelegate.radius != radius ||
      oldDelegate.strokeWidth != strokeWidth ||
      oldDelegate.peakTopLeftAlpha != peakTopLeftAlpha ||
      oldDelegate.peakBottomRightAlpha != peakBottomRightAlpha ||
      oldDelegate.troughAlpha != troughAlpha ||
      oldDelegate.innerGlowAlpha != innerGlowAlpha ||
      oldDelegate.pullAngle != pullAngle ||
      oldDelegate.pullStrength != pullStrength ||
      oldDelegate.outerHairlineAlpha != outerHairlineAlpha ||
      oldDelegate.isLight != isLight;
}

/// Top-left circular clock icon matching the screenshots.
class HistoryClockIcon extends StatelessWidget {
  const HistoryClockIcon({
    super.key,
    this.size = 20,
    this.color,
  });

  final double size;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final resolved = color ?? CalcTheme.of(context).textPrimary;
    return CustomPaint(
      size: Size.square(size),
      painter: _HistoryClockPainter(resolved),
    );
  }
}

class _HistoryClockPainter extends CustomPainter {
  const _HistoryClockPainter(this.color);
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final c = Offset(size.width / 2, size.height / 2);
    final r = size.width * 0.43;
    final stroke = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = size.width * 0.105
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;

    canvas.drawCircle(c, r, stroke);
    canvas.drawLine(c, Offset(c.dx, c.dy - r * 0.56), stroke);
    canvas.drawLine(
      c,
      Offset(c.dx + r * 0.44 * math.cos(0.45), c.dy + r * 0.44 * math.sin(0.45)),
      stroke,
    );
  }

  @override
  bool shouldRepaint(_HistoryClockPainter old) => old.color != color;
}

/// Top-right rounded calculator icon with 2x2 (-, x, +, =) glyphs.
class ModeCalcIcon extends StatelessWidget {
  const ModeCalcIcon({
    super.key,
    this.size = 20,
    this.color = Colors.white,
  });

  final double size;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return CustomPaint(
      size: Size.square(size),
      painter: _ModeCalcPainter(color),
    );
  }
}

class _ModeCalcPainter extends CustomPainter {
  const _ModeCalcPainter(this.color);
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    final frameRect = Rect.fromLTWH(w * 0.12, h * 0.12, w * 0.76, h * 0.76);
    final frame = RRect.fromRectAndRadius(frameRect, Radius.circular(w * 0.17));

    final border = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = w * 0.10;
    canvas.drawRRect(frame, border);

    final glyph = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = w * 0.088
      ..strokeCap = StrokeCap.round;

    final cx1 = w * 0.355;
    final cx2 = w * 0.645;
    final cy1 = h * 0.36;
    final cy2 = h * 0.64;
    final arm = w * 0.085;

    canvas.drawLine(Offset(cx1 - arm, cy1), Offset(cx1 + arm, cy1), glyph);

    final xArm = arm * 0.85;
    canvas.drawLine(
      Offset(cx2 - xArm, cy1 - xArm),
      Offset(cx2 + xArm, cy1 + xArm),
      glyph,
    );
    canvas.drawLine(
      Offset(cx2 + xArm, cy1 - xArm),
      Offset(cx2 - xArm, cy1 + xArm),
      glyph,
    );

    canvas.drawLine(Offset(cx1 - arm, cy2), Offset(cx1 + arm, cy2), glyph);
    canvas.drawLine(Offset(cx1, cy2 - arm), Offset(cx1, cy2 + arm), glyph);

    canvas.drawLine(
      Offset(cx2 - arm, cy2 - arm * 0.48),
      Offset(cx2 + arm, cy2 - arm * 0.48),
      glyph,
    );
    canvas.drawLine(
      Offset(cx2 - arm, cy2 + arm * 0.48),
      Offset(cx2 + arm, cy2 + arm * 0.48),
      glyph,
    );
  }

  @override
  bool shouldRepaint(_ModeCalcPainter old) => old.color != color;
}

/// Crisp iOS-style backspace tag with 'x' icon matching Basic & Scientific pads.
class BackspaceIcon extends StatelessWidget {
  const BackspaceIcon({
    super.key,
    required this.size,
    this.color,
  });

  final double size;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final resolved = color ?? CalcTheme.of(context).textPrimary;
    return CustomPaint(
      size: Size(size * 1.24, size),
      painter: _BackspacePainter(resolved),
    );
  }
}

class _BackspacePainter extends CustomPainter {
  const _BackspacePainter(this.color);
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    final stroke = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = h * 0.092
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;

    final r = h * 0.16;
    final tipX = w * 0.06;
    final shoulderX = w * 0.30;
    final rightX = w * 0.94;
    final topY = h * 0.10;
    final botY = h * 0.90;
    final midY = h * 0.50;

    final path = Path()
      ..moveTo(tipX + w * 0.04, midY - h * 0.06)
      ..lineTo(shoulderX - r * 0.3, topY + r * 0.25)
      ..quadraticBezierTo(shoulderX, topY, shoulderX + r * 0.6, topY)
      ..lineTo(rightX - r, topY)
      ..quadraticBezierTo(rightX, topY, rightX, topY + r)
      ..lineTo(rightX, botY - r)
      ..quadraticBezierTo(rightX, botY, rightX - r, botY)
      ..lineTo(shoulderX + r * 0.6, botY)
      ..quadraticBezierTo(shoulderX, botY, shoulderX - r * 0.3, botY - r * 0.25)
      ..lineTo(tipX + w * 0.04, midY + h * 0.06)
      ..quadraticBezierTo(tipX, midY, tipX + w * 0.04, midY - h * 0.06);

    canvas.drawPath(path, stroke);

    final cx = w * 0.58;
    final cy = midY;
    final arm = h * 0.17;
    canvas.drawLine(Offset(cx - arm, cy - arm), Offset(cx + arm, cy + arm), stroke);
    canvas.drawLine(Offset(cx + arm, cy - arm), Offset(cx - arm, cy + arm), stroke);
  }

  @override
  bool shouldRepaint(_BackspacePainter old) => old.color != color;
}

/// 2x2 "+ - / x ÷" icon used in the Mode Menu "Basic" row.
class BasicOperatorsIcon extends StatelessWidget {
  const BasicOperatorsIcon({
    super.key,
    this.size = 20,
    this.color,
  });

  final double size;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final resolved = color ?? CalcTheme.of(context).textPrimary;
    return CustomPaint(
      size: Size.square(size),
      painter: _BasicOperatorsPainter(resolved),
    );
  }
}

class _BasicOperatorsPainter extends CustomPainter {
  const _BasicOperatorsPainter(this.color);
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    final stroke = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = w * 0.095
      ..strokeCap = StrokeCap.round;

    final cx1 = w * 0.27;
    final cx2 = w * 0.73;
    final cy1 = h * 0.27;
    final cy2 = h * 0.73;
    final arm = w * 0.14;

    canvas.drawLine(Offset(cx1 - arm, cy1), Offset(cx1 + arm, cy1), stroke);
    canvas.drawLine(Offset(cx1, cy1 - arm), Offset(cx1, cy1 + arm), stroke);

    canvas.drawLine(Offset(cx2 - arm, cy1), Offset(cx2 + arm, cy1), stroke);

    final xArm = arm * 0.82;
    canvas.drawLine(
      Offset(cx1 - xArm, cy2 - xArm),
      Offset(cx1 + xArm, cy2 + xArm),
      stroke,
    );
    canvas.drawLine(
      Offset(cx1 + xArm, cy2 - xArm),
      Offset(cx1 - xArm, cy2 + xArm),
      stroke,
    );

    canvas.drawLine(Offset(cx2 - arm, cy2), Offset(cx2 + arm, cy2), stroke);
    final dotPaint = Paint()..color = color;
    canvas.drawCircle(Offset(cx2, cy2 - arm * 0.82), w * 0.048, dotPaint);
    canvas.drawCircle(Offset(cx2, cy2 + arm * 0.82), w * 0.048, dotPaint);
  }

  @override
  bool shouldRepaint(_BasicOperatorsPainter old) => old.color != color;
}

/// Opposing horizontal arrows icon used in the Mode Menu "Convert" row.
class ConvertArrowsIcon extends StatelessWidget {
  const ConvertArrowsIcon({
    super.key,
    this.size = 20,
    this.color,
  });

  final double size;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final resolved = color ?? CalcTheme.of(context).textPrimary;
    return CustomPaint(
      size: Size.square(size),
      painter: _ConvertArrowsPainter(resolved),
    );
  }
}

class _ConvertArrowsPainter extends CustomPainter {
  const _ConvertArrowsPainter(this.color);
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    final stroke = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = w * 0.095
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;

    final leftX = w * 0.14;
    final rightX = w * 0.86;
    final topY = h * 0.34;
    final botY = h * 0.68;
    final head = w * 0.16;

    canvas.drawLine(Offset(leftX, topY), Offset(rightX, topY), stroke);
    canvas.drawLine(
      Offset(rightX - head, topY - head),
      Offset(rightX, topY),
      stroke,
    );
    canvas.drawLine(
      Offset(rightX - head, topY + head),
      Offset(rightX, topY),
      stroke,
    );

    canvas.drawLine(Offset(leftX, botY), Offset(rightX, botY), stroke);
    canvas.drawLine(
      Offset(leftX + head, botY - head),
      Offset(leftX, botY),
      stroke,
    );
    canvas.drawLine(
      Offset(leftX + head, botY + head),
      Offset(leftX, botY),
      stroke,
    );
  }

  @override
  bool shouldRepaint(_ConvertArrowsPainter old) => old.color != color;
}
