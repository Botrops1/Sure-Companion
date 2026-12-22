import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../domain/month_stats.dart';

/// The two rings of the monthly stats (issue #106): the active side outside,
/// full width and full colour; the other side inside, thin and faded. In the
/// centre, two lines: expenses and income with their amounts, the active one
/// bigger and bold. A tap in the centre switches the sides; a tap on a slice
/// of the outer ring reports that slice.
class StatsRings extends StatelessWidget {
  const StatsRings({
    super.key,
    required this.stats,
    required this.active,
    required this.colorOf,
    required this.expensesLabel,
    required this.incomeLabel,
    required this.expensesAmount,
    required this.incomeAmount,
    required this.switchHint,
    required this.onSwitch,
    required this.onSlice,
    this.maxSize = 280,
  });

  final MonthStats stats;
  final StatsSide active;
  final Color Function(StatsSlice slice) colorOf;
  final String expensesLabel;
  final String incomeLabel;
  final String expensesAmount;
  final String incomeAmount;

  /// What a screen reader says the centre does.
  final String switchHint;
  final VoidCallback onSwitch;
  final ValueChanged<StatsSlice> onSlice;
  final double maxSize;

  StatsSide get _inactive =>
      active == StatsSide.expense ? StatsSide.income : StatsSide.expense;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final size = math.min(constraints.maxWidth, maxSize);
        final geometry = RingGeometry(size);
        // In light mode the container grey is the page's own colour, so an
        // empty month showed no ring at all.
        final track = Theme.of(context).colorScheme.secondaryContainer;
        return Center(
          child: SizedBox(
            width: size,
            height: size,
            child: GestureDetector(
              key: const Key('stats-rings'),
              behavior: HitTestBehavior.opaque,
              // Its tap would reach a screen reader without a position; the
              // centre has its own action and the slices are the list rows.
              excludeFromSemantics: true,
              onTapUp: (details) {
                final hit = geometry.hit(
                  details.localPosition,
                  stats.slicesOf(active),
                );
                switch (hit) {
                  case RingHitCentre():
                    onSwitch();
                  case RingHitSlice(:final index):
                    onSlice(stats.slicesOf(active)[index]);
                  case RingHitNothing():
                    break;
                }
              },
              child: Stack(
                children: [
                  Positioned.fill(
                    child: CustomPaint(
                      painter: _RingsPainter(
                        geometry: geometry,
                        outer: [
                          for (final s in stats.slicesOf(active))
                            (s.cents, colorOf(s)),
                        ],
                        inner: [
                          for (final s in stats.slicesOf(_inactive))
                            (s.cents, colorOf(s).withValues(alpha: 0.4)),
                        ],
                        track: track,
                      ),
                    ),
                  ),
                  Center(
                    child: SizedBox.square(
                      dimension: geometry.centreRadius * 2 * 0.86,
                      // A screen reader's double tap lands here, not on
                      // the gesture detector below (its tap would carry no
                      // position), so the centre switches by itself.
                      child: Semantics(
                        button: true,
                        hint: switchHint,
                        onTap: onSwitch,
                        // A small ring (short screen, large text) shrinks
                        // the centre's text instead of letting it spill out.
                        child: FittedBox(
                          fit: BoxFit.scaleDown,
                          child: SizedBox(
                            width: geometry.centreRadius * 2 * 0.86,
                            child: _CentreText(
                              active: active,
                              expensesLabel: expensesLabel,
                              incomeLabel: incomeLabel,
                              expensesAmount: expensesAmount,
                              incomeAmount: incomeAmount,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}

class _CentreText extends StatelessWidget {
  const _CentreText({
    required this.active,
    required this.expensesLabel,
    required this.incomeLabel,
    required this.expensesAmount,
    required this.incomeAmount,
  });

  final StatsSide active;
  final String expensesLabel;
  final String incomeLabel;
  final String expensesAmount;
  final String incomeAmount;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final scheme = Theme.of(context).colorScheme;
    Widget side(StatsSide s, String label, String amount) {
      final on = s == active;
      final color = on ? scheme.onSurface : scheme.onSurfaceVariant;
      final amountStyle = on
          ? textTheme.titleLarge?.copyWith(
              fontWeight: FontWeight.w700,
              color: color,
              fontFeatures: const [FontFeature.tabularFigures()],
            )
          : textTheme.bodyMedium?.copyWith(
              fontWeight: FontWeight.w300,
              color: color.withValues(alpha: 0.75),
              fontFeatures: const [FontFeature.tabularFigures()],
            );
      return Opacity(
        opacity: on ? 1 : 0.8,
        child: Column(
          key: Key('stats-centre-${s.name}'),
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              label,
              textAlign: TextAlign.center,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: (on ? textTheme.labelLarge : textTheme.labelSmall)
                  ?.copyWith(
                    color: color,
                    fontWeight: on ? FontWeight.w700 : FontWeight.w300,
                  ),
            ),
            // The amount keeps its size until it no longer fits.
            FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(amount, maxLines: 1, style: amountStyle),
            ),
          ],
        ),
      );
    }

    final expenses = side(StatsSide.expense, expensesLabel, expensesAmount);
    final income = side(StatsSide.income, incomeLabel, incomeAmount);
    // The active side on top.
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: active == StatsSide.expense
          ? [expenses, const SizedBox(height: 6), income]
          : [income, const SizedBox(height: 6), expenses],
    );
  }
}

/// Where a tap on the rings landed.
sealed class RingHit {
  const RingHit();
}

/// In the centre, inside the inner ring: switch the sides.
class RingHitCentre extends RingHit {
  const RingHitCentre();
}

/// On slice [index] of the outer ring.
class RingHitSlice extends RingHit {
  const RingHitSlice(this.index);
  final int index;
}

/// Between the rings, on the inner ring or outside.
class RingHitNothing extends RingHit {
  const RingHitNothing();
}

/// The sizes of the rings in a square of [size].
class RingGeometry {
  RingGeometry(this.size);

  final double size;

  double get outerStroke => size * 0.1;
  double get outerRadius => size / 2 - outerStroke / 2;
  double get innerStroke => size * 0.03;
  double get innerRadius =>
      outerRadius - outerStroke / 2 - size * 0.04 - innerStroke / 2;
  double get centreRadius => innerRadius - innerStroke / 2;

  /// The gap between two slices, in radians.
  static const double gap = 0.03;

  Offset get centre => Offset(size / 2, size / 2);

  /// Which slice of [slices] (drawn clockwise from the top) or which part of
  /// the rings is at [point]. A finger is not exact: the outer ring takes taps
  /// a little beyond its edges.
  RingHit hit(Offset point, List<StatsSlice> slices) {
    final d = point - centre;
    final distance = d.distance;
    if (distance < centreRadius) return const RingHitCentre();
    const slack = 8.0;
    if (distance < outerRadius - outerStroke / 2 - slack ||
        distance > outerRadius + outerStroke / 2 + slack) {
      return const RingHitNothing();
    }
    final total = slices.fold(0, (sum, s) => sum + s.cents);
    if (total <= 0) return const RingHitNothing();
    // 0 at the top, growing clockwise, in [0, 1).
    var turn = (math.atan2(d.dy, d.dx) + math.pi / 2) / (2 * math.pi);
    turn = turn - turn.floorToDouble();
    var start = 0.0;
    for (var i = 0; i < slices.length; i++) {
      final end = start + slices[i].cents / total;
      if (turn < end || i == slices.length - 1) return RingHitSlice(i);
      start = end;
    }
    return const RingHitNothing();
  }
}

class _RingsPainter extends CustomPainter {
  _RingsPainter({
    required this.geometry,
    required this.outer,
    required this.inner,
    required this.track,
  });

  final RingGeometry geometry;

  /// (amount, colour) per slice, largest first.
  final List<(int, Color)> outer;
  final List<(int, Color)> inner;
  final Color track;

  @override
  void paint(Canvas canvas, Size size) {
    _ring(canvas, outer, geometry.outerRadius, geometry.outerStroke);
    _ring(canvas, inner, geometry.innerRadius, geometry.innerStroke);
  }

  void _ring(
    Canvas canvas,
    List<(int, Color)> slices,
    double radius,
    double stroke,
  ) {
    final rect = Rect.fromCircle(center: geometry.centre, radius: radius);
    final paint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = stroke
      ..strokeCap = StrokeCap.butt;
    final total = slices.fold(0, (sum, s) => sum + s.$1);
    if (total <= 0) {
      // Nothing to show: an empty track, so the ring is still there.
      canvas.drawCircle(geometry.centre, radius, paint..color = track);
      return;
    }
    final gap = slices.length > 1 ? RingGeometry.gap : 0.0;
    var start = -math.pi / 2;
    for (final (cents, color) in slices) {
      final sweep = 2 * math.pi * cents / total;
      final drawn = math.max(sweep - gap, sweep * 0.5);
      canvas.drawArc(
        rect,
        start + (sweep - drawn) / 2,
        drawn,
        false,
        paint..color = color,
      );
      start += sweep;
    }
  }

  @override
  bool shouldRepaint(_RingsPainter old) =>
      old.geometry.size != geometry.size ||
      old.track != track ||
      !_same(old.outer, outer) ||
      !_same(old.inner, inner);

  static bool _same(List<(int, Color)> a, List<(int, Color)> b) {
    if (a.length != b.length) return false;
    for (var i = 0; i < a.length; i++) {
      if (a[i] != b[i]) return false;
    }
    return true;
  }
}
