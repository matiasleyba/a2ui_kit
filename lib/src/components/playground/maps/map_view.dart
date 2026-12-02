import 'package:a2ui_flutter/a2ui_flutter.dart';
import 'package:a2ui_kit/src/components/playground/common.dart';
import 'package:a2ui_kit/src/components/playground/maps/map_chrome.dart';
import 'package:a2ui_kit/src/components/playground/maps/map_helpers.dart';
import 'package:a2ui_kit/src/components/standard/inputs/controls.dart';
import 'package:a2ui_kit/src/document/props.g.dart';
import 'package:a2ui_kit/src/foundation/map/map_canvas.dart';
import 'package:a2ui_kit/src/foundation/node_watch.dart';
import 'package:flutter/widgets.dart';

/// The playground `MapView`: numbered markers on a map that fits them.
Widget buildMapView(
  BuildContext context,
  KitNode node,
  ComponentProps props,
  ChildWidgetBuilder buildChild,
) {
  final view = MapViewProps(props);
  final places = parsePlaces(view.markers);
  // An inline-size container (PlaceList's `@container`; the other cards'
  // map has no width of its own in CSS either): the card answers its
  // intrinsic widths itself, so a Row or Grid asking for them never reaches
  // flutter_map's LayoutBuilder, which can't answer.
  return InlineSizeContainer(
    inset: 2,
    child: _MapViewBody(
      title: view.title,
      height: clampMapHeight(view.height),
      zoom: view.zoom,
      places: places,
    ),
  );
}

class _MapViewBody extends StatefulWidget {
  const _MapViewBody({
    required this.title,
    required this.height,
    required this.places,
    this.zoom,
  });

  final String? title;
  final double height;
  final double? zoom;
  final List<A2uiMapPlace> places;

  @override
  State<_MapViewBody> createState() => _MapViewBodyState();
}

class _MapViewBodyState extends State<_MapViewBody> {
  // Upstream's MapView keeps one `active` (maps.tsx:142-189): a chip's
  // hover sets it, leaving clears it, a click toggles it. Its MapCanvas
  // gets no `focus` or `followActive`, so the camera stays where the fit
  // put it and only the highlight moves.
  int? _active;

  void _set(int? i) => setState(() => _active = i);

  void _toggle(int i) => _set(_active == i ? null : i);

  @override
  Widget build(BuildContext context) {
    final tokens = playgroundTokens(context);
    final places = widget.places;
    final points = [for (final p in places) p.point];
    final pins = [
      for (var i = 0; i < places.length; i++)
        A2uiMapPin(
          point: places[i].point,
          label: '${i + 1}',
          active: _active == i,
          onTap: () => _toggle(i),
        ),
    ];
    final showHeader = (widget.title?.isNotEmpty ?? false) || places.isNotEmpty;

    return DecoratedBox(
      decoration: playgroundCardDecoration(tokens),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(tokens.radius),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (showHeader)
              MapCardHeader(
                icon: 'Map',
                title: widget.title?.isNotEmpty == true ? widget.title! : 'Map',
                meta: places.isEmpty
                    ? null
                    : '${places.length} '
                          '${places.length == 1 ? 'place' : 'places'}',
              ),
            mapFrameBorder(tokens),
            if (places.isEmpty)
              SizedBox(
                height: widget.height,
                child: const MapSkeleton(label: 'Waiting for locations'),
              )
            else
              A2uiMapCanvas(
                points: points,
                pins: pins,
                height: widget.height,
                zoom: widget.zoom,
                fitPadding: const EdgeInsets.all(56),
                activeIndex: _active,
                onMapTap: () => _set(null),
              ),
            mapFrameBorder(tokens),
            if (places.isNotEmpty)
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.fromLTRB(12, 10, 12, 10),
                child: Row(
                  children: [
                    for (var i = 0; i < places.length; i++) ...[
                      if (i > 0) const SizedBox(width: 6),
                      _MarkerChip(
                        index: i + 1,
                        name: places[i].name,
                        active: _active == i,
                        onHover: (inside) => _set(inside ? i : null),
                        onTap: () => _toggle(i),
                      ),
                    ],
                  ],
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _MarkerChip extends StatelessWidget {
  const _MarkerChip({
    required this.index,
    required this.name,
    required this.active,
    required this.onHover,
    required this.onTap,
  });

  final int index;
  final String name;
  final bool active;
  final ValueChanged<bool> onHover;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final tokens = playgroundTokens(context);
    final accent = kitAccent(tokens);
    return MouseRegion(
      onEnter: (_) => onHover(true),
      onExit: (_) => onHover(false),
      child: Activatable(
        onActivate: onTap,
        borderRadius: BorderRadius.circular(999),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 220),
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 150),
            padding: const EdgeInsets.fromLTRB(4, 4, 12, 4),
            decoration: BoxDecoration(
              color: active
                  ? accent.withValues(alpha: .1)
                  : tokens.foreground.withValues(alpha: .02),
              borderRadius: BorderRadius.circular(999),
              border: Border.all(
                color: active ? accent.withValues(alpha: .4) : tokens.line,
              ),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                MapNumberDot(n: index, active: active),
                const SizedBox(width: 8),
                Flexible(
                  child: Text(
                    name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    // Official chip: text-[12px]; active → foreground,
                    // else muted-foreground (no medium/semibold).
                    style: playgroundText(
                      12,
                      weight: FontWeight.w400,
                      color: active
                          ? tokens.foreground
                          : tokens.mutedForeground,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

// PORT STATUS: confidence=high todos=0 upstream=examples/showcases/a2ui-playground/src/a2ui/catalog/renderers/maps.tsx
