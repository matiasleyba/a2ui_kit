import 'package:a2ui_flutter/a2ui_flutter.dart';
import 'package:a2ui_kit/src/components/playground/common.dart';
import 'package:a2ui_kit/src/components/playground/domain/domain_chrome.dart';
import 'package:a2ui_kit/src/components/playground/maps/map_chrome.dart';
import 'package:a2ui_kit/src/components/playground/maps/map_helpers.dart';
import 'package:a2ui_kit/src/document/props.g.dart';
import 'package:a2ui_kit/src/foundation/icons/lucide.dart';
import 'package:a2ui_kit/src/foundation/map/map_canvas.dart';
import 'package:a2ui_kit/src/foundation/node_watch.dart';
import 'package:flutter/widgets.dart';

/// The playground `RouteMap`: a polyline with start/end pins and meta chips.
// TODO(port): the stat pills show over the skeleton and hide while empty
// (maps.tsx:203-209, 231); here it is the other way round.
Widget buildRouteMap(
  BuildContext context,
  KitNode node,
  ComponentProps props,
  ChildWidgetBuilder buildChild,
) {
  final view = RouteMapProps(props);
  final tokens = playgroundTokens(context);
  final accent = kitAccent(tokens);
  final route = parseRouteCoordinates(view.coordinates);
  final from = view.from ?? '';
  final to = view.to ?? '';
  final height = clampMapHeight(view.height, fallback: 320);

  // An inline-size container (PlaceList's `@container`; the other cards'
  // map has no width of its own in CSS either): the card answers its
  // intrinsic widths itself, so a Row or Grid asking for them never reaches
  // flutter_map's LayoutBuilder, which can't answer.
  return InlineSizeContainer(
    inset: 2,
    child: DecoratedBox(
      decoration: playgroundCardDecoration(tokens),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(tokens.radius),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Official: px-4 pt-3.5 pb-3, gap-2.5 between title and endpoints.
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 14, 16, 12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                spacing: 10,
                children: [
                  if (view.title != null && view.title!.isNotEmpty)
                    Text(
                      view.title!,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      // .a2-label: 12.5px / 500 / muted
                      style: playgroundLabelStyle(tokens),
                    ),
                  // Official: gap-2.5 between endpoints and dashed connector.
                  Row(
                    children: [
                      Flexible(
                        child: _Endpoint(tone: _Tone.start, label: from),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: ConstrainedBox(
                          constraints: const BoxConstraints(minWidth: 24),
                          child: Row(
                            children: [
                              Expanded(
                                child: SizedBox(
                                  height: 1,
                                  child: CustomPaint(
                                    painter: _DashedLinePainter(
                                      color: tokens.foreground.withValues(
                                        alpha: .15,
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                              const SizedBox(width: 4),
                              LucideGlyph(
                                lucideImport(
                                  'ArrowRight',
                                  LucideRelease.playground,
                                ),
                                size: 14,
                                color: tokens.mutedForeground.withValues(
                                  alpha: .6,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Flexible(
                        child: _Endpoint(tone: _Tone.end, label: to),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            mapFrameBorder(tokens),
            SizedBox(
              height: height,
              child: Stack(
                fit: StackFit.expand,
                children: [
                  if (route.length < 2)
                    const MapSkeleton(label: 'Plotting route')
                  else
                    A2uiMapCanvas(
                      points: route,
                      pins: [
                        A2uiMapPin(
                          point: route.first,
                          kind: A2uiMapPinKind.routeStart,
                        ),
                        A2uiMapPin(
                          point: route.last,
                          kind: A2uiMapPinKind.routeEnd,
                        ),
                      ],
                      route: route,
                      height: height,
                      // Official RouteMap: padding={48}, no marker top bonus.
                      fitPadding: const EdgeInsets.all(48),
                      markerTopBonus: false,
                    ),
                  if (route.length >= 2 &&
                      (view.distance != null || view.duration != null))
                    Positioned(
                      left: 12,
                      top: 12,
                      child: IgnorePointer(
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          spacing: 6,
                          children: [
                            if (view.distance != null)
                              _StatPill(icon: 'Route', value: view.distance!),
                            if (view.duration != null)
                              _StatPill(icon: 'Clock', value: view.duration!),
                          ],
                        ),
                      ),
                    ),
                ],
              ),
            ),
            mapFrameBorder(tokens),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 10, 16, 10),
              child: Row(
                children: [
                  Expanded(
                    child: Row(
                      children: [
                        const _LegendDot(
                          color: Color(0xff34d399),
                          label: 'Start',
                        ),
                        const SizedBox(width: 12),
                        Flexible(
                          child: _LegendDot(
                            color: accent,
                            label: 'Destination',
                            ring: true,
                          ),
                        ),
                      ],
                    ),
                  ),
                  if (route.isNotEmpty) ...[
                    const SizedBox(width: 8),
                    Text(
                      '${route.length} waypoints',
                      style: playgroundText(
                        11.5,
                        weight: FontWeight.w400,
                        color: tokens.mutedForeground,
                        tabular: true,
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
    ),
  );
}

enum _Tone { start, end }

class _Endpoint extends StatelessWidget {
  const _Endpoint({required this.tone, required this.label});

  final _Tone tone;
  final String label;

  @override
  Widget build(BuildContext context) {
    final tokens = playgroundTokens(context);
    final dark = domainDark(context);
    final accent = kitAccent(tokens);
    final accentInk = kitAccentInk(accent, dark: dark);
    final start = tone == _Tone.start;
    final ink = start ? const Color(0xff047857) : accentInk;
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 24,
          height: 24,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: start
                ? const Color(0xff34d399).withValues(alpha: .1)
                : accent.withValues(alpha: .15),
            shape: BoxShape.circle,
            border: Border.all(
              color: start
                  ? const Color(0xff34d399).withValues(alpha: .3)
                  : accent.withValues(alpha: .3),
            ),
          ),
          child: start
              ? Container(
                  width: 8,
                  height: 8,
                  decoration: BoxDecoration(color: ink, shape: BoxShape.circle),
                )
              : LucideGlyph(
                  lucideImport('MapPin', LucideRelease.playground),
                  size: 12,
                  color: ink,
                ),
        ),
        const SizedBox(width: 8),
        Flexible(
          child: Text(
            label.isEmpty ? '...' : label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: playgroundText(
              13.5,
              weight: FontWeight.w600,
              trackingEm: -.025,
              color: tokens.foreground,
            ),
          ),
        ),
      ],
    );
  }
}

class _StatPill extends StatelessWidget {
  const _StatPill({required this.icon, required this.value});

  final String icon;
  final String value;

  @override
  Widget build(BuildContext context) {
    final tokens = playgroundTokens(context);
    final dark = domainDark(context);
    final iconColor = kitAccentInk(kitAccent(tokens), dark: dark);
    return DecoratedBox(
      decoration: BoxDecoration(
        color: tokens.surface.withValues(alpha: .85),
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: tokens.foreground.withValues(alpha: .1)),
        boxShadow: const [
          BoxShadow(
            color: Color(0x33000000),
            blurRadius: 12,
            offset: Offset(0, 4),
          ),
        ],
      ),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(10, 4, 10, 4),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            LucideGlyph(
              lucideImport(icon, LucideRelease.playground),
              size: 14,
              color: iconColor,
            ),
            const SizedBox(width: 6),
            Text(
              value,
              style: playgroundText(
                12,
                weight: FontWeight.w500,
                color: tokens.foreground,
                tabular: true,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _LegendDot extends StatelessWidget {
  const _LegendDot({
    required this.color,
    required this.label,
    this.ring = false,
  });

  final Color color;
  final String label;
  final bool ring;

  @override
  Widget build(BuildContext context) {
    final tokens = playgroundTokens(context);
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 8,
          height: 8,
          decoration: BoxDecoration(
            color: color,
            shape: BoxShape.circle,
            boxShadow: ring
                ? [
                    BoxShadow(
                      color: color.withValues(alpha: .3),
                      spreadRadius: 2,
                    ),
                  ]
                : null,
          ),
        ),
        const SizedBox(width: 6),
        Flexible(
          child: Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: playgroundText(
              11.5,
              weight: FontWeight.w400,
              color: tokens.mutedForeground,
            ),
          ),
        ),
      ],
    );
  }
}

class _DashedLinePainter extends CustomPainter {
  _DashedLinePainter({required this.color});

  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..strokeWidth = 1;
    const dash = 3.0;
    const gap = 3.0;
    var x = 0.0;
    final y = size.height / 2;
    while (x < size.width) {
      final end = x + dash;
      canvas.drawLine(
        Offset(x, y),
        Offset(end > size.width ? size.width : end, y),
        paint,
      );
      x += dash + gap;
    }
  }

  @override
  bool shouldRepaint(covariant _DashedLinePainter oldDelegate) =>
      oldDelegate.color != color;
}

// PORT STATUS: confidence=high todos=1 upstream=examples/showcases/a2ui-playground/src/a2ui/catalog/renderers/maps.tsx
