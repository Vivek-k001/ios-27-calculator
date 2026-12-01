import 'dart:ui';
import 'package:flutter/material.dart';
import 'evaluator.dart';
import 'jelly_button.dart';
import 'theme.dart';

class HistoryEntry {
  HistoryEntry({
    required this.expression,
    required this.result,
    required this.time,
  });

  final String expression;
  final String result;
  final DateTime time;
}

class HistorySheet extends StatefulWidget {
  const HistorySheet({
    super.key,
    required this.visible,
    required this.history,
    required this.thousandsSeparator,
    required this.onClose,
    required this.onEntryTap,
    required this.onDeleteEntry,
    required this.onClearAll,
    this.hapticsEnabled = true,
  });

  final bool visible;
  final List<HistoryEntry> history;
  final bool thousandsSeparator;
  final VoidCallback onClose;
  final ValueChanged<HistoryEntry> onEntryTap;
  final ValueChanged<HistoryEntry> onDeleteEntry;
  final VoidCallback onClearAll;
  final bool hapticsEnabled;

  @override
  State<HistorySheet> createState() => _HistorySheetState();
}

class _HistorySheetState extends State<HistorySheet>
    with SingleTickerProviderStateMixin {
  bool _editing = false;
  late final AnimationController _ctrl;
  late final Animation<double> _fade;
  late final Animation<Offset> _slide;

  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 280),
      value: widget.visible ? 1.0 : 0.0,
    );
    final curved = CurvedAnimation(
      parent: _ctrl,
      curve: Curves.easeOutCubic,
      reverseCurve: Curves.easeInCubic,
    );
    _fade = Tween<double>(begin: 0.0, end: 1.0).animate(curved);
    _slide = Tween<Offset>(
      begin: const Offset(0, 1.0),
      end: Offset.zero,
    ).animate(curved);
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  void didUpdateWidget(HistorySheet oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.visible != oldWidget.visible) {
      if (widget.visible) {
        _ctrl.forward();
      } else {
        _ctrl.reverse();
        _editing = false;
      }
    }
    if (widget.history.isEmpty && _editing) {
      _editing = false;
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = CalcTheme.of(context);
    final media = MediaQuery.of(context);
    final isLandscape = media.orientation == Orientation.landscape;
    final sheetHeight = isLandscape
        ? media.size.height * 0.78
        : media.size.height * 0.56;

    return AnimatedBuilder(
      animation: _ctrl,
      builder: (ctx, _) {
        if (_ctrl.isDismissed && !widget.visible) {
          return const SizedBox.shrink();
        }
        return IgnorePointer(
          ignoring: !widget.visible,
          child: Stack(
            children: [
              Positioned.fill(
                child: FadeTransition(
                  opacity: _fade,
                  child: GestureDetector(
                    behavior: HitTestBehavior.opaque,
                    onTap: widget.onClose,
                    child: Container(
                      color: Colors.black.withValues(alpha: 0.14),
                    ),
                  ),
                ),
              ),
              Align(
                alignment: Alignment.bottomCenter,
                child: SlideTransition(
                  position: _slide,
                  child: GestureDetector(
                    onVerticalDragEnd: (details) {
                      if ((details.primaryVelocity ?? 0) > 350) {
                        widget.onClose();
                      }
                    },
                    child: SizedBox(
                      height: sheetHeight,
                      width: double.infinity,
                      child: ClipRRect(
                        borderRadius: const BorderRadius.vertical(
                          top: Radius.circular(36),
                        ),
                        child: BackdropFilter(
                          filter: ImageFilter.blur(sigmaX: 30, sigmaY: 30),
                          child: CustomPaint(
                            foregroundPainter: _TopSheetRimPainter(
                              radius: 36,
                              isLight: theme.isLight,
                            ),
                            child: Container(
                              decoration: BoxDecoration(
                                color: theme.glassSheetBg,
                                borderRadius: const BorderRadius.vertical(
                                  top: Radius.circular(36),
                                ),
                              ),
                              child: SafeArea(
                                top: false,
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    _buildHeader(theme),
                                    Expanded(child: _buildBody(theme)),
                                  ],
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildHeader(CalcThemeColors theme) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 10),
      child: Row(
        children: [
          _GlassPillButton(
            theme: theme,
            onTap: () {
              if (widget.history.isEmpty) return;
              setState(() => _editing = !_editing);
            },
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 18),
              child: Text(
                _editing ? 'Done' : 'Edit',
                style: sfPro(
                  size: 15,
                  weight: FontWeight.w700,
                  color: widget.history.isEmpty
                      ? theme.textMuted
                      : theme.textPrimary,
                ),
              ),
            ),
          ),
          if (_editing && widget.history.isNotEmpty) ...[
            const SizedBox(width: 8),
            _GlassPillButton(
              theme: theme,
              onTap: () {
                widget.onClearAll();
                setState(() => _editing = false);
              },
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: Text(
                  'Clear',
                  style: sfPro(
                    size: 15,
                    weight: FontWeight.w500,
                    color: const Color(0xFFFF453A),
                  ),
                ),
              ),
            ),
          ],
          const Spacer(),
          _GlassCircleButton(
            theme: theme,
            onTap: widget.onClose,
            child: Icon(
              Icons.close_rounded,
              color: theme.textPrimary,
              size: 20,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildBody(CalcThemeColors theme) {
    if (widget.history.isEmpty) {
      return Center(
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                Icons.history_rounded,
                color: theme.textMuted,
                size: 46,
              ),
              const SizedBox(height: 10),
              Text(
                'No History',
                style: sfPro(
                  size: 16,
                  weight: FontWeight.w500,
                  color: theme.textMuted,
                ),
              ),
            ],
          ),
        ),
      );
    }

    final groups = _groupHistory(widget.history);
    return ListView.builder(
      padding: const EdgeInsets.only(bottom: 20),
      itemCount: groups.length,
      itemBuilder: (ctx, gIdx) {
        final group = groups[gIdx];
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: EdgeInsets.fromLTRB(20, gIdx == 0 ? 10 : 18, 20, 10),
              child: Text(
                group.title,
                style: sfPro(
                  size: 15,
                  weight: FontWeight.w700,
                  color: theme.textSecondary,
                ),
              ),
            ),
            _hairlineDivider(theme),
            for (final entry in group.entries) ...[
              _HistoryRow(
                entry: entry,
                theme: theme,
                editing: _editing,
                thousandsSeparator: widget.thousandsSeparator,
                enableFeedback: widget.hapticsEnabled,
                onTap: () => widget.onEntryTap(entry),
                onDelete: () => widget.onDeleteEntry(entry),
              ),
              _hairlineDivider(theme),
            ],
          ],
        );
      },
    );
  }

  Widget _hairlineDivider(CalcThemeColors theme) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20),
      child: Container(
        height: 0.6,
        color: theme.divider,
      ),
    );
  }

  List<_HistoryGroup> _groupHistory(List<HistoryEntry> entries) {
    final now = DateTime.now();
    final todayStart = DateTime(now.year, now.month, now.day);

    final buckets = <String, List<HistoryEntry>>{
      'Today': [],
      'Yesterday': [],
      'Previous 7 Days': [],
      'Previous 30 Days': [],
      'Older': [],
    };

    for (final e in entries.reversed) {
      final entryDay = DateTime(e.time.year, e.time.month, e.time.day);
      final daysAgo = todayStart.difference(entryDay).inDays;
      if (daysAgo <= 0) {
        buckets['Today']!.add(e);
      } else if (daysAgo == 1) {
        buckets['Yesterday']!.add(e);
      } else if (daysAgo <= 7) {
        buckets['Previous 7 Days']!.add(e);
      } else if (daysAgo <= 30) {
        buckets['Previous 30 Days']!.add(e);
      } else {
        buckets['Older']!.add(e);
      }
    }

    return [
      for (final entry in buckets.entries)
        if (entry.value.isNotEmpty)
          _HistoryGroup(title: entry.key, entries: entry.value),
    ];
  }
}

class _HistoryGroup {
  const _HistoryGroup({required this.title, required this.entries});
  final String title;
  final List<HistoryEntry> entries;
}

class _HistoryRow extends StatelessWidget {
  const _HistoryRow({
    required this.entry,
    required this.theme,
    required this.editing,
    required this.thousandsSeparator,
    required this.enableFeedback,
    required this.onTap,
    required this.onDelete,
  });

  final HistoryEntry entry;
  final CalcThemeColors theme;
  final bool editing;
  final bool thousandsSeparator;
  final bool enableFeedback;
  final VoidCallback onTap;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    final exprText = Evaluator.formatDisplay(
      entry.expression.replaceAll('-', '−'),
      thousands: thousandsSeparator,
    );
    final resText = Evaluator.formatDisplay(
      entry.result.replaceAll('-', '−'),
      thousands: thousandsSeparator,
    );

    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: editing ? null : onTap,
        enableFeedback: enableFeedback,
        splashColor: theme.textPrimary.withValues(alpha: 0.05),
        highlightColor: theme.textPrimary.withValues(alpha: 0.04),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      exprText,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: sfPro(
                        size: 14,
                        weight: FontWeight.w500,
                        color: theme.textSecondary,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      resText,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: sfPro(
                        size: 22,
                        weight: FontWeight.w700,
                        color: theme.textPrimary,
                      ),
                    ),
                  ],
                ),
              ),
              if (editing)
                IconButton(
                  onPressed: onDelete,
                  enableFeedback: enableFeedback,
                  icon: const Icon(
                    Icons.remove_circle_outline_rounded,
                    color: Color(0xFFFF453A),
                    size: 22,
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class _GlassPillButton extends StatelessWidget {
  const _GlassPillButton({
    required this.theme,
    required this.onTap,
    required this.child,
  });
  final CalcThemeColors theme;
  final VoidCallback onTap;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      behavior: HitTestBehavior.opaque,
      child: CustomPaint(
        foregroundPainter: GlassRimPainter(
          radius: 19,
          strokeWidth: theme.isLight ? 1.1 : 1.0,
          peakTopLeftAlpha: theme.isLight ? 0.96 : 0.56,
          peakBottomRightAlpha: theme.isLight ? 0.85 : 0.48,
          troughAlpha: theme.isLight ? 0.18 : 0.04,
          innerGlowAlpha: theme.isLight ? 0.22 : 0.16,
          outerHairlineAlpha: theme.isLight ? 0.11 : 0.0,
          isLight: theme.isLight,
        ),
        child: Container(
          height: 38,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: theme.glassControl,
            borderRadius: BorderRadius.circular(19),
            boxShadow: glassDropShadow(isLight: theme.isLight),
          ),
          child: child,
        ),
      ),
    );
  }
}

class _GlassCircleButton extends StatelessWidget {
  const _GlassCircleButton({
    required this.theme,
    required this.onTap,
    required this.child,
  });
  final CalcThemeColors theme;
  final VoidCallback onTap;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      behavior: HitTestBehavior.opaque,
      child: CustomPaint(
        foregroundPainter: GlassRimPainter(
          radius: 19,
          strokeWidth: theme.isLight ? 1.1 : 1.0,
          peakTopLeftAlpha: theme.isLight ? 0.96 : 0.56,
          peakBottomRightAlpha: theme.isLight ? 0.85 : 0.48,
          troughAlpha: theme.isLight ? 0.18 : 0.04,
          innerGlowAlpha: theme.isLight ? 0.22 : 0.16,
          outerHairlineAlpha: theme.isLight ? 0.11 : 0.0,
          isLight: theme.isLight,
        ),
        child: Container(
          width: 38,
          height: 38,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: theme.glassControl,
            shape: BoxShape.circle,
            boxShadow: glassDropShadow(isLight: theme.isLight),
          ),
          child: child,
        ),
      ),
    );
  }
}

class _TopSheetRimPainter extends CustomPainter {
  const _TopSheetRimPainter({required this.radius, required this.isLight});
  final double radius;
  final bool isLight;

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    final rrect = RRect.fromRectAndCorners(
      rect.deflate(0.5),
      topLeft: Radius.circular(radius),
      topRight: Radius.circular(radius),
    );
    final paint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = isLight ? 1.2 : 1.0
      ..shader = LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [
          Colors.white.withValues(alpha: isLight ? 0.96 : 0.42),
          Colors.white.withValues(alpha: isLight ? 0.52 : 0.14),
          (isLight ? const Color(0xFF141C2E) : Colors.white)
              .withValues(alpha: isLight ? 0.12 : 0.06),
        ],
        stops: const [0.0, 0.28, 0.72],
      ).createShader(rect);
    canvas.drawRRect(rrect, paint);
  }

  @override
  bool shouldRepaint(_TopSheetRimPainter old) =>
      old.radius != radius || old.isLight != isLight;
}
