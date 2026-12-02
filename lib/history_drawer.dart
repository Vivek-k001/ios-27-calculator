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

  Map<String, dynamic> toJson() => {
        'e': expression,
        'r': result,
        't': time.millisecondsSinceEpoch,
      };

  static HistoryEntry? fromJson(dynamic raw) {
    if (raw is! Map) return null;
    final expr = raw['e'];
    final res = raw['r'];
    final ms = raw['t'];
    if (expr is! String || res is! String || ms is! num) return null;
    return HistoryEntry(
      expression: expr,
      result: res,
      time: DateTime.fromMillisecondsSinceEpoch(ms.toInt()),
    );
  }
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
  bool _inTree = false;
  late final AnimationController _ctrl;
  late final Animation<double> _fade;
  late final Animation<Offset> _slide;

  List<_HistoryListItem> _items = const [];
  int _cachedLen = -1;
  HistoryEntry? _cachedFirst;
  HistoryEntry? _cachedLast;
  bool? _cachedThousands;

  @override
  void initState() {
    super.initState();
    _inTree = widget.visible;
    _ctrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 240),
      reverseDuration: const Duration(milliseconds: 190),
      value: widget.visible ? 1.0 : 0.0,
    )..addStatusListener((status) {
        if (status == AnimationStatus.dismissed &&
            mounted &&
            !widget.visible &&
            _inTree) {
          setState(() => _inTree = false);
        }
      });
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
        _inTree = true;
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

  void _ensureGroupedItems() {
    final len = widget.history.length;
    final first = len > 0 ? widget.history.first : null;
    final last = len > 0 ? widget.history.last : null;
    if (len == _cachedLen &&
        identical(first, _cachedFirst) &&
        identical(last, _cachedLast) &&
        widget.thousandsSeparator == _cachedThousands) {
      return;
    }
    _cachedLen = len;
    _cachedFirst = first;
    _cachedLast = last;
    _cachedThousands = widget.thousandsSeparator;

    if (len == 0) {
      _items = const [];
      return;
    }

    final groups = _groupHistory(widget.history);
    final flattened = <_HistoryListItem>[];
    for (var i = 0; i < groups.length; i++) {
      final g = groups[i];
      flattened.add(_HistoryListItem.header(g.title, isFirst: i == 0));
      for (final entry in g.entries) {
        flattened.add(
          _HistoryListItem.entry(
            entry: entry,
            exprText: Evaluator.formatDisplay(
              entry.expression.replaceAll('-', '−'),
              thousands: widget.thousandsSeparator,
            ),
            resText: Evaluator.formatDisplay(
              entry.result.replaceAll('-', '−'),
              thousands: widget.thousandsSeparator,
            ),
          ),
        );
      }
    }
    _items = flattened;
  }

  @override
  Widget build(BuildContext context) {
    if (!_inTree && !widget.visible) {
      return const SizedBox.shrink();
    }

    _ensureGroupedItems();

    final theme = CalcTheme.of(context);
    final media = MediaQuery.of(context);
    final isLandscape = media.orientation == Orientation.landscape;
    final sheetHeight = isLandscape
        ? media.size.height * 0.78
        : media.size.height * 0.56;

    // Static sheet content built outside animation ticks; SlideTransition &
    // FadeTransition animate the layers without rebuilding widgets every frame.
    final sheet = GestureDetector(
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
            filter: ImageFilter.blur(sigmaX: 11, sigmaY: 11),
            child: CustomPaint(
              foregroundPainter: _TopSheetRimPainter(
                radius: 36,
                isLight: theme.isLight,
              ),
              child: ColoredBox(
                color: theme.glassSheetBg,
                child: RepaintBoundary(
                  child: SafeArea(
                    top: false,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        _buildHeader(theme),
                        Expanded(
                          child: RepaintBoundary(
                            child: _buildBody(theme),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );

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
              child: sheet,
            ),
          ),
        ],
      ),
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

    return Material(
      type: MaterialType.transparency,
      child: ListView.builder(
        padding: const EdgeInsets.only(bottom: 20),
        itemCount: _items.length,
        itemBuilder: (ctx, idx) {
          final item = _items[idx];
          if (item.headerTitle != null) {
            return Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Padding(
                  padding: EdgeInsets.fromLTRB(
                    20,
                    item.isFirst ? 10 : 18,
                    20,
                    10,
                  ),
                  child: Text(
                    item.headerTitle!,
                    style: sfPro(
                      size: 15,
                      weight: FontWeight.w700,
                      color: theme.textSecondary,
                    ),
                  ),
                ),
                _hairlineDivider(theme),
              ],
            );
          }
          final entry = item.entry!;
          return Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _HistoryRow(
                exprText: item.exprText!,
                resText: item.resText!,
                theme: theme,
                editing: _editing,
                enableFeedback: widget.hapticsEnabled,
                onTap: () => widget.onEntryTap(entry),
                onDelete: () => widget.onDeleteEntry(entry),
              ),
              _hairlineDivider(theme),
            ],
          );
        },
      ),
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

class _HistoryListItem {
  const _HistoryListItem._({
    this.headerTitle,
    this.isFirst = false,
    this.entry,
    this.exprText,
    this.resText,
  });

  const _HistoryListItem.header(String title, {required bool isFirst})
      : this._(headerTitle: title, isFirst: isFirst);

  const _HistoryListItem.entry({
    required HistoryEntry entry,
    required String exprText,
    required String resText,
  }) : this._(entry: entry, exprText: exprText, resText: resText);

  final String? headerTitle;
  final bool isFirst;
  final HistoryEntry? entry;
  final String? exprText;
  final String? resText;
}

class _HistoryRow extends StatelessWidget {
  const _HistoryRow({
    required this.exprText,
    required this.resText,
    required this.theme,
    required this.editing,
    required this.enableFeedback,
    required this.onTap,
    required this.onDelete,
  });

  final String exprText;
  final String resText;
  final CalcThemeColors theme;
  final bool editing;
  final bool enableFeedback;
  final VoidCallback onTap;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    return InkWell(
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
