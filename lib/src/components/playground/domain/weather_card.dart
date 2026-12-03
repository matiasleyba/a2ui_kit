import 'dart:math' as math;

import 'package:a2ui_flutter/a2ui_flutter.dart';
import 'package:a2ui_kit/src/components/playground/common.dart';
import 'package:a2ui_kit/src/components/playground/domain/domain_chrome.dart';
import 'package:a2ui_kit/src/document/props.g.dart';
import 'package:a2ui_kit/src/foundation/css/css_color.dart';
import 'package:a2ui_kit/src/foundation/icons/lucide.dart';
import 'package:a2ui_kit/src/foundation/layout/render_css_grid.dart';
import 'package:a2ui_kit/src/foundation/node_watch.dart';
import 'package:a2ui_kit/src/theme/playground_tokens.dart';
import 'package:a2ui_kit/src/theme/tone_colors.dart';
import 'package:flutter/widgets.dart';

/// The playground `WeatherCard`: the current conditions, an hourly strip
/// and a daily forecast.
///
/// The icon is `icon` when it is one of sun, cloud-sun, cloud, fog,
/// drizzle, rain, snow or storm, else a guess from `icon` and `condition`.
/// Temperature, high, low, feels-like, humidity and wind are rounded.
/// `unit` defaults to C, and the wind is km/h or mph. An hourly chance of
/// rain shows only above 0. Props may be data bindings.
Widget buildWeatherCard(
  BuildContext context,
  KitNode node,
  ComponentProps props,
  ChildWidgetBuilder buildChild,
) {
  final view = WeatherCardProps(props);
  final tokens = playgroundTokens(context);
  final dark = domainDark(context);
  final key = domainWeatherKey(view.icon, view.condition);
  final tint = domainWeatherTint(key, dark: dark);
  final unit = view.unit?.wire ?? 'C';
  final temp = domainNum(view.temp);
  final hourly = [
    for (final raw in view.hourly)
      if (_hour(raw) case final _Hour hour) hour,
  ];
  final daily = [
    for (final raw in view.daily)
      if (_day(raw) case final _Day day) day,
  ];
  final lo = daily.isEmpty
      ? 0.0
      : daily.map((d) => d.min).reduce((a, b) => a < b ? a : b);
  final hi = daily.isEmpty
      ? 1.0
      : daily.map((d) => d.max).reduce((a, b) => a > b ? a : b);
  final span = math.max(hi - lo, 1).toDouble();
  final high = domainNum(view.high);
  final low = domainNum(view.low);
  final details = [
    if (domainNum(view.feels) case final double feels)
      _Detail('Thermometer', 'Feels like', '${domainRound(feels)}°'),
    if (domainNum(view.humidity) case final double humidity)
      _Detail('Droplets', 'Humidity', '${domainRound(humidity)}%'),
    if (domainNum(view.wind) case final double wind)
      _Detail(
        'Wind',
        'Wind',
        '${domainRound(wind)} ${unit == 'F' ? 'mph' : 'km/h'}',
      ),
  ];
  final ink = dark ? const Color(0xffffffff) : const Color(0xff000000);
  // Tailwind preflight line boxes split the extra leading evenly, which is
  // how the 56px figure and the °C beside it sit on a2ui.open.bot. Flutter's
  // default leading follows the font's ascender, so the degree rides too low.
  // Intrinsic widths stop here: hourly/daily strips use LayoutBuilder, and a
  // parent Flex/Grid asking for them would throw (same idea as MapView).
  return InlineSizeContainer(
    inset: 0,
    child: DefaultTextStyle.merge(
      textHeightBehavior: const TextHeightBehavior(
        leadingDistribution: TextLeadingDistribution.even,
      ),
      child: domainCard(
        tokens: tokens,
        child: Stack(
          children: [
            Positioned(
              right: -64 - 128,
              top: -80 - 128,
              child: DomainGlow(color: tint.glow),
            ),
            Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(20, 16, 20, 16),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    spacing: 16,
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              spacing: 4,
                              children: [
                                LucideGlyph(
                                  lucideImport(
                                    'MapPin',
                                    LucideRelease.playground,
                                  ),
                                  size: 12,
                                  color: tokens.mutedForeground,
                                ),
                                Expanded(
                                  child: Text(
                                    view.location ?? '',
                                    maxLines: 1,
                                    softWrap: false,
                                    overflow: TextOverflow.ellipsis,
                                    style: playgroundText(
                                      12.5,
                                      weight: FontWeight.w500,
                                      color: tokens.mutedForeground,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 6),
                            FittedBox(
                              alignment: Alignment.centerLeft,
                              fit: BoxFit.scaleDown,
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    temp == null
                                        ? '--'
                                        : '${domainRound(temp)}',
                                    style: playgroundText(
                                      56,
                                      weight: FontWeight.w600,
                                      height: .95,
                                      trackingEm: -.04,
                                      tabular: true,
                                      color: tokens.foreground,
                                    ),
                                  ),
                                  Padding(
                                    padding: const EdgeInsets.only(top: 6),
                                    child: Text(
                                      '°$unit',
                                      style: playgroundText(
                                        20,
                                        weight: FontWeight.w500,
                                        color: tokens.mutedForeground,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(height: 8),
                            Text(
                              view.condition ?? '',
                              style: playgroundText(
                                14,
                                weight: FontWeight.w500,
                                color: tokens.foreground,
                              ),
                            ),
                            if (high != null || low != null) ...[
                              const SizedBox(height: 2),
                              Text(
                                [
                                  if (high != null) 'H ${domainRound(high)}°',
                                  if (low != null) 'L ${domainRound(low)}°',
                                ].join('  ·  '),
                                style: playgroundText(
                                  12,
                                  tabular: true,
                                  color: tokens.mutedForeground,
                                ),
                              ),
                            ],
                          ],
                        ),
                      ),
                      DomainIconShadow(
                        dark: dark,
                        child: DomainWeatherIcon(icon: key, size: 72),
                      ),
                    ],
                  ),
                ),
                if (details.isNotEmpty)
                  Padding(
                    padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
                    child: CssGrid(
                      columns: GridColumns.autoFit(
                        count: details.length,
                        minTrack: 96,
                      ),
                      columnGap: 8,
                      rowGap: 8,
                      children: [
                        for (final detail in details)
                          _Well(detail: detail, tokens: tokens),
                      ],
                    ),
                  ),
                if (hourly.isNotEmpty)
                  DecoratedBox(
                    decoration: BoxDecoration(
                      border: Border(top: BorderSide(color: tokens.line)),
                    ),
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
                      child: LayoutBuilder(
                        builder: (context, constraints) {
                          final minWidth =
                              hourly.length * 52 + (hourly.length - 1) * 2;
                          final share =
                              constraints.maxWidth.isFinite &&
                              constraints.maxWidth >= minWidth;
                          final cells = [
                            for (final (i, hour) in hourly.indexed)
                              _HourCell(
                                hour: hour,
                                first: i == 0,
                                tokens: tokens,
                                ink: ink,
                              ),
                          ];
                          final row = Row(
                            spacing: 2,
                            children: [
                              for (final cell in cells)
                                if (share) Expanded(child: cell) else cell,
                            ],
                          );
                          if (share) return row;
                          return SingleChildScrollView(
                            scrollDirection: Axis.horizontal,
                            child: row,
                          );
                        },
                      ),
                    ),
                  ),
                if (daily.isNotEmpty)
                  DecoratedBox(
                    decoration: BoxDecoration(
                      border: Border(top: BorderSide(color: tokens.line)),
                    ),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 8,
                      ),
                      child: Column(
                        children: [
                          for (final day in daily)
                            _DailyRow(
                              day: day,
                              lo: lo,
                              span: span,
                              tokens: tokens,
                            ),
                        ],
                      ),
                    ),
                  ),
              ],
            ),
          ],
        ),
      ),
    ),
  );
}

class _Detail {
  const _Detail(this.icon, this.label, this.value);

  final String icon;
  final String label;
  final String value;
}

class _Well extends StatelessWidget {
  const _Well({required this.detail, required this.tokens});

  final _Detail detail;
  final A2uiPlaygroundTokens tokens;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        color: tokens.ink.withValues(alpha: .03),
        border: Border.all(color: tokens.line),
        borderRadius: BorderRadius.circular(10),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
        child: Row(
          spacing: 8,
          children: [
            LucideGlyph(
              lucideImport(detail.icon, LucideRelease.playground),
              size: 14,
              color: tokens.mutedForeground,
            ),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    detail.label,
                    maxLines: 1,
                    softWrap: false,
                    overflow: TextOverflow.ellipsis,
                    style: playgroundText(10.5, color: tokens.mutedForeground),
                  ),
                  Text(
                    detail.value,
                    maxLines: 1,
                    softWrap: false,
                    style: playgroundText(
                      13,
                      weight: FontWeight.w500,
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
    );
  }
}

class _Hour {
  const _Hour(this.label, this.temp, this.icon, this.precip);

  final String label;
  final double temp;
  final String? icon;
  final double? precip;
}

_Hour? _hour(Object? raw) {
  final map = domainMap(raw);
  if (map == null) return null;
  final temp = domainNum(map['temp']);
  if (temp == null) return null;
  return _Hour(
    domainString(map['label']) ?? '',
    temp,
    domainString(map['icon']),
    domainNum(map['precip']),
  );
}

class _HourCell extends StatelessWidget {
  const _HourCell({
    required this.hour,
    required this.first,
    required this.tokens,
    required this.ink,
  });

  final _Hour hour;
  final bool first;
  final A2uiPlaygroundTokens tokens;
  final Color ink;

  @override
  Widget build(BuildContext context) {
    final dark = domainDark(context);
    final precip = hour.precip ?? 0;
    final show = precip > 0;
    return Container(
      constraints: const BoxConstraints(minWidth: 52),
      padding: const EdgeInsets.symmetric(vertical: 8),
      decoration: BoxDecoration(
        color: first ? ink.withValues(alpha: .045) : null,
        border: first ? Border.all(color: tokens.line) : null,
        borderRadius: BorderRadius.circular(10),
      ),
      child: Column(
        spacing: 6,
        children: [
          Text(
            hour.label,
            style: playgroundText(
              11,
              weight: first ? FontWeight.w500 : null,
              color: first ? tokens.foreground : tokens.mutedForeground,
            ),
          ),
          DomainWeatherIcon(icon: domainWeatherKey(hour.icon), size: 18),
          Text(
            '${domainRound(hour.temp)}°',
            style: playgroundText(
              13,
              weight: FontWeight.w500,
              tabular: true,
              color: tokens.foreground,
            ),
          ),
          SizedBox(
            height: 12,
            child: Opacity(
              opacity: show ? 1 : 0,
              child: Text(
                '${domainRound(precip)}%',
                style: playgroundText(
                  10,
                  tabular: true,
                  height: 1.2,
                  color: dark
                      ? TailwindPalette.sky[300]
                      : TailwindPalette.sky[700],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _Day {
  const _Day(this.label, this.min, this.max, this.icon, this.precip);

  final String label;
  final double min;
  final double max;
  final String? icon;
  final double? precip;
}

_Day? _day(Object? raw) {
  final map = domainMap(raw);
  if (map == null) return null;
  final min = domainNum(map['min']);
  final max = domainNum(map['max']);
  if (min == null || max == null) return null;
  return _Day(
    domainString(map['label']) ?? '',
    min,
    max,
    domainString(map['icon']),
    domainNum(map['precip']),
  );
}

class _DailyRow extends StatelessWidget {
  const _DailyRow({
    required this.day,
    required this.lo,
    required this.span,
    required this.tokens,
  });

  final _Day day;
  final double lo;
  final double span;
  final A2uiPlaygroundTokens tokens;

  @override
  Widget build(BuildContext context) {
    final dark = domainDark(context);
    final precip = day.precip;
    final left = (day.min - lo) / span;
    final width = math.max((day.max - day.min) / span, .04);
    final sky = dark ? TailwindPalette.sky[300]! : TailwindPalette.sky[700]!;
    final track = (dark ? const Color(0xffffffff) : const Color(0xff000000))
        .withValues(alpha: .07);
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 7),
      child: CssGrid(
        columns: const GridColumns.tracks([
          GridTrack(pixels: 44),
          GridTrack(pixels: 22),
          GridTrack(pixels: 34),
          GridTrack(pixels: 32),
          GridTrack(fraction: 1),
          GridTrack(pixels: 32),
        ]),
        columnGap: 8,
        align: A2uiAlign.center,
        children: [
          Text(
            day.label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: playgroundText(
              13,
              weight: FontWeight.w500,
              color: tokens.foreground,
            ),
          ),
          DomainWeatherIcon(icon: domainWeatherKey(day.icon), size: 16),
          Text(
            precip != null && precip != 0 ? '${domainRound(precip)}%' : '',
            style: playgroundText(10.5, tabular: true, color: sky),
          ),
          Text(
            '${domainRound(day.min)}°',
            textAlign: TextAlign.right,
            style: playgroundText(
              12.5,
              tabular: true,
              color: tokens.mutedForeground,
            ),
          ),
          SizedBox(
            height: 5,
            child: DecoratedBox(
              decoration: BoxDecoration(
                color: track,
                borderRadius: BorderRadius.circular(999),
              ),
              child: LayoutBuilder(
                builder: (context, constraints) {
                  final bar = constraints.maxWidth * width;
                  final start = constraints.maxWidth * left;
                  return Stack(
                    children: [
                      Positioned(
                        left: start,
                        width: bar,
                        top: 0,
                        bottom: 0,
                        child: DecoratedBox(
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(999),
                            gradient: LinearGradient(
                              colors: [
                                oklch(.78, .12, 220),
                                oklch(.83, .14, 120),
                                oklch(.8, .15, 70),
                              ],
                              stops: const [0, .55, 1],
                            ),
                          ),
                        ),
                      ),
                    ],
                  );
                },
              ),
            ),
          ),
          Text(
            '${domainRound(day.max)}°',
            style: playgroundText(
              12.5,
              weight: FontWeight.w500,
              tabular: true,
              color: tokens.foreground,
            ),
          ),
        ],
      ),
    );
  }
}

// PORT STATUS: confidence=high todos=0 upstream=examples/showcases/a2ui-playground/src/a2ui/catalog/renderers/domain.tsx
