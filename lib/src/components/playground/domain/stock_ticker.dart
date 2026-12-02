import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:a2ui_flutter/a2ui_flutter.dart';
import 'package:a2ui_kit/src/components/playground/common.dart';
import 'package:a2ui_kit/src/components/playground/domain/domain_chrome.dart';
import 'package:a2ui_kit/src/document/props.g.dart';
import 'package:a2ui_kit/src/foundation/icons/lucide.dart';
import 'package:a2ui_kit/src/foundation/layout/render_css_grid.dart';
import 'package:a2ui_kit/src/foundation/node_watch.dart';
import 'package:a2ui_kit/src/foundation/scope.dart';
import 'package:a2ui_kit/src/functions/calc.dart';
import 'package:a2ui_kit/src/theme/tone_colors.dart';
import 'package:flutter/widgets.dart';

/// The playground `StockTicker`: a quote, its change and a sparkline.
///
/// The price has exactly two decimals in `currency` (USD when unset). The
/// change is green at or above zero, rose below; with neither `change` nor
/// `changePct`, the sign is the series' last value minus its first. The
/// sparkline is straight segments in a 72px band (a dashed line at the
/// first value, an area fading out), and only with two or more points.
/// The symbol tile shows from a card 300px wide. `sample` adds a "Sample
/// data" badge. Props may be data bindings.
///
/// Differences from CopilotKit: the line's stroke stays 1.75px as the
/// band stretches (`vector-effect: non-scaling-stroke`).
Widget buildStockTicker(
  BuildContext context,
  KitNode node,
  ComponentProps props,
  ChildWidgetBuilder buildChild,
) {
  final view = StockTickerProps(props);
  final tokens = playgroundTokens(context);
  final dark = domainDark(context);
  final price = domainNum(view.price);
  final change = domainNum(view.change);
  final pct = domainNum(view.changePct);
  final series = [
    for (final raw in view.series)
      if (domainNum(raw) case final double n) n,
  ];
  final delta = series.length > 1 ? series.last - series.first : 0.0;
  final up = (change ?? pct ?? delta) >= 0;
  final stats = [
    for (final raw in view.stats)
      if (_stat(raw) case final (String, String) stat) stat,
  ];
  final currency = view.currency ?? 'USD';
  final positive = tokens.toneColor(A2uiTone.positive);
  final negative = tokens.toneColor(A2uiTone.negative);
  final line = up ? positive : negative;
  final changeInk = up
      ? (dark ? TailwindPalette.emerald[400]! : TailwindPalette.emerald[700]!)
      : (dark ? TailwindPalette.rose[400]! : TailwindPalette.rose[700]!);
  final symbol = view.symbol ?? '';
  final type = A2uiKitScope.themeOf(context).typography;
  final textScale = MediaQuery.textScalerOf(context).scale(1);
  return domainCard(
    tokens: tokens,
    child: LayoutBuilder(
      builder: (context, constraints) {
        // Official shows the mono tile from ~300px. Scale the threshold
        // with textScale so a 320px card at textScale 2 still fits.
        final wide =
            !constraints.maxWidth.isFinite ||
            constraints.maxWidth >= 300 * math.max(1.0, textScale);
        return Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              // Official: px-4 pt-4, justify-between gap-3; left cluster
              // gap-2.5. Sample Badge is shrink-0 with no fixed height.
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 0),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                spacing: 12,
                children: [
                  Expanded(
                    child: Row(
                      spacing: 10,
                      children: [
                        if (wide)
                          Container(
                            // Official: h-8 min-w-8. minHeight scales so
                            // the mono tile still fits at textScale 2.
                            constraints: BoxConstraints(
                              minWidth: 32,
                              minHeight: 32 * textScale,
                            ),
                            padding: const EdgeInsets.symmetric(horizontal: 6),
                            alignment: Alignment.center,
                            decoration: BoxDecoration(
                              border: Border.all(color: tokens.line),
                              color:
                                  (dark
                                          ? const Color(0xffffffff)
                                          : const Color(0xff000000))
                                      .withValues(alpha: .05),
                              borderRadius: BorderRadius.circular(9),
                            ),
                            child: Text(
                              symbol.characters.take(4).string,
                              style:
                                  playgroundText(
                                    10.5,
                                    weight: FontWeight.w700,
                                    color: tokens.foreground,
                                  ).copyWith(
                                    fontFamily: type.monoFontFamily,
                                    fontFamilyFallback:
                                        type.monoFontFamilyFallback,
                                  ),
                            ),
                          ),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                symbol,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style:
                                    playgroundText(
                                      14,
                                      weight: FontWeight.w600,
                                      height: 1.5,
                                      trackingEm: -.025,
                                      color: tokens.foreground,
                                    ).copyWith(
                                      fontFamily: type.monoFontFamily,
                                      fontFamilyFallback:
                                          type.monoFontFamilyFallback,
                                    ),
                              ),
                              if (view.name case final String name
                                  when name.isNotEmpty)
                                Text(
                                  name,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: playgroundText(
                                    11.5,
                                    weight: FontWeight.w400,
                                    height: 1.5,
                                    color: tokens.mutedForeground,
                                  ),
                                ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                  if (view.sample ?? false)
                    // Official: justify-between — Badge shrink-0 on the
                    // trailing edge. Keep it non-flex (hug) so it stays
                    // right; cap maxWidth + ellipsis for textScale 2.
                    ConstrainedBox(
                      constraints: BoxConstraints(
                        minHeight: 20 * textScale,
                        maxWidth: math.max(
                          72,
                          (constraints.maxWidth.isFinite
                                  ? constraints.maxWidth
                                  : 400) *
                              0.4,
                        ),
                      ),
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 8),
                        decoration: BoxDecoration(
                          color: TailwindPalette.amber[300]!.withValues(
                            alpha: .1,
                          ),
                          border: Border.all(
                            color: TailwindPalette.amber[300]!.withValues(
                              alpha: .25,
                            ),
                          ),
                          borderRadius: BorderRadius.circular(999),
                        ),
                        child: Text(
                          'Sample data',
                          maxLines: 1,
                          softWrap: false,
                          overflow: TextOverflow.ellipsis,
                          style: playgroundText(
                            10.5,
                            weight: FontWeight.w500,
                            height: 1.5,
                            color: dark
                                ? TailwindPalette.amber[200]
                                : TailwindPalette.amber[800],
                          ),
                        ),
                      ),
                    ),
                ],
              ),
            ),
            Padding(
              // Official: flex-wrap items-baseline gap-x-3 gap-y-1.
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
              // Flutter Wrap has no baseline cross-axis; center is the
              // closest fit. The change chip shrink-wraps (inline-flex)
              // so it sits on the price line when there is room.
              child: Wrap(
                crossAxisAlignment: WrapCrossAlignment.center,
                spacing: 12,
                runSpacing: 4,
                children: [
                  Text(
                    price == null ? '--' : domainPrice(price, currency),
                    style: playgroundText(
                      30,
                      weight: FontWeight.w600,
                      height: 1,
                      trackingEm: -.025,
                      tabular: true,
                      color: tokens.foreground,
                    ),
                  ),
                  if (change != null || pct != null)
                    // Official: inline-flex (shrink-wrap). Cap width so
                    // textScale 2 still fits; keep min so it can sit on
                    // the same baseline as the price.
                    ConstrainedBox(
                      constraints: BoxConstraints(
                        maxWidth: math.max(
                          0,
                          (constraints.maxWidth.isFinite
                                  ? constraints.maxWidth
                                  : 400) -
                              32,
                        ),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        spacing: 2,
                        children: [
                          LucideGlyph(
                            lucideImport(
                              up ? 'ArrowUpRight' : 'ArrowDownRight',
                              LucideRelease.playground,
                            ),
                            size: 16,
                            color: changeInk,
                          ),
                          Flexible(
                            child: Text(
                              _changeText(up: up, change: change, pct: pct),
                              maxLines: 1,
                              softWrap: false,
                              overflow: TextOverflow.ellipsis,
                              style: playgroundText(
                                13,
                                weight: FontWeight.w500,
                                height: 1.5,
                                tabular: true,
                                color: changeInk,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                ],
              ),
            ),
            if (series.length >= 2)
              Padding(
                padding: const EdgeInsets.only(top: 12),
                child: SizedBox(
                  height: 72,
                  child: CustomPaint(
                    painter: StockSparklinePainter(
                      series: series,
                      color: line,
                      baseline:
                          (dark
                                  ? const Color(0xffffffff)
                                  : const Color(0xff000000))
                              .withValues(alpha: .14),
                    ),
                    child: const SizedBox.expand(),
                  ),
                ),
              )
            else
              const SizedBox(height: 16),
            if (stats.isNotEmpty)
              DecoratedBox(
                decoration: BoxDecoration(
                  border: Border(top: BorderSide(color: tokens.line)),
                ),
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
                  child: CssGrid(
                    columns: GridColumns.autoFit(
                      count: stats.length,
                      minTrack: 150,
                    ),
                    columnGap: 16,
                    children: [
                      // Official: flex justify-between gap-2 py-1 text-[12px];
                      // label truncate muted (400), value shrink-0 font-medium
                      // tabular-nums (inherits foreground).
                      for (final stat in stats)
                        Padding(
                          padding: const EdgeInsets.symmetric(vertical: 4),
                          child: Row(
                            spacing: 8,
                            children: [
                              Expanded(
                                child: Text(
                                  stat.$1,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: playgroundText(
                                    12,
                                    weight: FontWeight.w400,
                                    height: 1.5,
                                    color: tokens.mutedForeground,
                                  ),
                                ),
                              ),
                              Text(
                                stat.$2,
                                maxLines: 1,
                                softWrap: false,
                                overflow: TextOverflow.ellipsis,
                                style: playgroundText(
                                  12,
                                  weight: FontWeight.w500,
                                  height: 1.5,
                                  tabular: true,
                                  color: tokens.foreground,
                                ),
                              ),
                            ],
                          ),
                        ),
                    ],
                  ),
                ),
              ),
          ],
        );
      },
    ),
  );
}

String _changeText({
  required bool up,
  required double? change,
  required double? pct,
}) {
  final sign = up ? '+' : '';
  final amount = change == null ? '' : '$sign${jsToFixed(change, 2)}';
  final percent = pct == null ? '' : ' ($sign${jsToFixed(pct, 2)}%)';
  return '$amount$percent';
}

(String, String)? _stat(Object? raw) {
  final map = domainMap(raw);
  if (map == null) return null;
  final label = domainString(map['label']);
  if (label == null || label.isEmpty) return null;
  return (label, playgroundString(map['value']));
}

/// The ticker's sparkline: straight segments, a dashed baseline at the
/// first value, and an area that fades to clear. The stroke does not
/// scale with the width (`vector-effect: non-scaling-stroke`).
class StockSparklinePainter extends CustomPainter {
  /// Draws [series] in [color].
  StockSparklinePainter({
    required this.series,
    required this.color,
    required this.baseline,
  });

  /// Two or more finite values.
  final List<double> series;

  /// The line, and the area's colour.
  final Color color;

  /// The dashed baseline.
  final Color baseline;

  @override
  void paint(Canvas canvas, Size size) {
    if (series.length < 2 || size.width <= 0 || size.height <= 0) return;
    const pad = 4.0;
    var min = series.first;
    var max = series.first;
    for (final value in series) {
      min = math.min(min, value);
      max = math.max(max, value);
    }
    final range = max - min == 0 ? 1.0 : max - min;
    final span = size.height - pad * 2;
    double yOf(double value) => pad + (1 - (value - min) / range) * span;
    double xOf(int index) => index / (series.length - 1) * size.width;
    final points = [
      for (var i = 0; i < series.length; i++) Offset(xOf(i), yOf(series[i])),
    ];
    final line = Path()..moveTo(points.first.dx, points.first.dy);
    for (final point in points.skip(1)) {
      line.lineTo(point.dx, point.dy);
    }
    final area = Path.from(line)
      ..lineTo(size.width, size.height)
      ..lineTo(0, size.height)
      ..close();
    canvas.drawPath(
      area,
      Paint()
        ..shader = ui.Gradient.linear(Offset.zero, Offset(0, size.height), [
          color.withValues(alpha: .28),
          color.withValues(alpha: 0),
        ]),
    );
    final base = yOf(series.first);
    final dash = Paint()
      ..color = baseline
      ..strokeWidth = 1
      ..style = PaintingStyle.stroke;
    for (var x = 0.0; x < size.width; x += 6) {
      canvas.drawLine(
        Offset(x, base),
        Offset(math.min(x + 2, size.width), base),
        dash,
      );
    }
    canvas.drawPath(
      line,
      Paint()
        ..color = color
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.75
        ..strokeJoin = StrokeJoin.round
        ..strokeCap = StrokeCap.round,
    );
  }

  @override
  bool shouldRepaint(covariant StockSparklinePainter oldDelegate) =>
      oldDelegate.series != series ||
      oldDelegate.color != color ||
      oldDelegate.baseline != baseline;
}

// PORT STATUS: confidence=high todos=0 upstream=examples/showcases/a2ui-playground/src/a2ui/catalog/renderers/domain.tsx
