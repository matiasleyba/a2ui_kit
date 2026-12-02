import 'package:a2ui_flutter/a2ui_flutter.dart';
import 'package:a2ui_kit/src/components/playground/common.dart';
import 'package:a2ui_kit/src/components/playground/maps/map_chrome.dart';
import 'package:a2ui_kit/src/components/playground/maps/map_helpers.dart';
import 'package:a2ui_kit/src/components/standard/inputs/controls.dart';
import 'package:a2ui_kit/src/document/props.g.dart';
import 'package:a2ui_kit/src/foundation/map/map_canvas.dart';
import 'package:a2ui_kit/src/foundation/map/map_tiles.dart';
import 'package:a2ui_kit/src/foundation/node_watch.dart';
import 'package:a2ui_kit/src/functions/calc.dart'
    show jsMathRound, jsNumberString, jsToFixed;
import 'package:a2ui_kit/src/theme/playground_tokens.dart';
import 'package:flutter/widgets.dart';

/// The playground `PlaceList`: ranked places linked to a map.
Widget buildPlaceList(
  BuildContext context,
  KitNode node,
  ComponentProps props,
  ChildWidgetBuilder buildChild,
) {
  final view = PlaceListProps(props);
  final places = parsePlaces(view.places);
  // TODO(port): the list scrolls a picked row in as `block: "nearest"`
  // (maps.tsx), only within the list, rows not yet built included, and
  // has a max-height rather than a fixed one on narrow cards.
  final raw = view.selected;
  final selected = raw != null && raw.isFinite ? raw.round() : null;
  // An inline-size container (PlaceList's `@container`; the other cards'
  // map has no width of its own in CSS either): the card answers its
  // intrinsic widths itself, so a Row or Grid asking for them never reaches
  // flutter_map's LayoutBuilder, which can't answer.
  return InlineSizeContainer(
    inset: 2,
    child: _PlaceListBody(
      title: view.title,
      source: view.source,
      height: switch (view.height) {
        final h? when h.isFinite && h >= 0 => h,
        _ => 340,
      },
      basemap: _basemap(view.basemap),
      initialSelected: selected,
      places: places,
    ),
  );
}

A2uiMapBasemap _basemap(PlaceListBasemap? value) => switch (value) {
  PlaceListBasemap.dark => A2uiMapBasemap.dark,
  PlaceListBasemap.streets => A2uiMapBasemap.streets,
  PlaceListBasemap.liberty => A2uiMapBasemap.liberty,
  null => A2uiMapBasemap.auto,
};

class _PlaceListBody extends StatefulWidget {
  const _PlaceListBody({
    required this.height,
    required this.basemap,
    required this.places,
    this.title,
    this.source,
    this.initialSelected,
  });

  final String? title;
  final String? source;
  final double height;
  final A2uiMapBasemap basemap;
  final int? initialSelected;
  final List<A2uiMapPlace> places;

  @override
  State<_PlaceListBody> createState() => _PlaceListBodyState();
}

class _PlaceListBodyState extends State<_PlaceListBody> {
  late int? _selected = widget.initialSelected;
  int? _hover;
  bool _touched = false;
  final List<GlobalKey> _rowKeys = [];

  int? get _active => _hover ?? _selected;

  @override
  void initState() {
    super.initState();
    _ensureKeys();
  }

  @override
  void didUpdateWidget(_PlaceListBody oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.places.length != widget.places.length) _ensureKeys();
    if (oldWidget.initialSelected != widget.initialSelected) {
      _selected = widget.initialSelected;
    }
  }

  void _ensureKeys() {
    while (_rowKeys.length < widget.places.length) {
      _rowKeys.add(GlobalKey());
    }
    if (_rowKeys.length > widget.places.length) {
      _rowKeys.removeRange(widget.places.length, _rowKeys.length);
    }
  }

  void _setSelected(int? index) {
    setState(() {
      _touched = true;
      _selected = index;
      _hover = null;
    });
    if (index == null) return;
    final ctx = _rowKeys[index].currentContext;
    if (ctx != null) {
      Scrollable.ensureVisible(
        ctx,
        duration: const Duration(milliseconds: 300),
        alignment: 0.2,
      );
    }
  }

  void _onHover(int? index) {
    setState(() => _hover = index);
  }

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
          onTap: () => _setSelected(_selected == i ? null : i),
        ),
    ];

    final list = MouseRegion(
      onExit: (_) => _onHover(null),
      child: places.isEmpty
          ? Padding(
              padding: const EdgeInsets.all(8),
              child: Column(
                children: [
                  for (var i = 0; i < 3; i++)
                    Container(
                      height: 44,
                      margin: const EdgeInsets.all(4),
                      decoration: BoxDecoration(
                        color: tokens.foreground.withValues(alpha: .04),
                        borderRadius: BorderRadius.circular(10),
                      ),
                    ),
                ],
              ),
            )
          : ListView.builder(
              padding: const EdgeInsets.all(6),
              itemCount: places.length,
              itemBuilder: (context, i) {
                final place = places[i];
                return KeyedSubtree(
                  key: _rowKeys[i],
                  child: _PlaceRow(
                    index: i + 1,
                    place: place,
                    active: _active == i,
                    tokens: tokens,
                    onHover: () => _onHover(i),
                    onTap: () => _setSelected(_selected == i ? null : i),
                  ),
                );
              },
            ),
    );

    final map = places.isEmpty
        ? const MapSkeleton(label: 'Finding places')
        : A2uiMapCanvas(
            points: points,
            pins: pins,
            height: widget.height,
            basemap: widget.basemap,
            fitPadding: const EdgeInsets.all(44),
            activeIndex: _active,
            focusIndex: _touched ? _selected : null,
            followActive: _touched || _hover != null,
            onMapTap: () => _setSelected(null),
          );

    return DecoratedBox(
      decoration: playgroundCardDecoration(tokens),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(tokens.radius),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            MapCardHeader(
              icon: 'MapPin',
              title: widget.title?.isNotEmpty == true
                  ? widget.title!
                  : 'Places',
              meta: places.isEmpty ? null : '${places.length} results',
            ),
            mapFrameBorder(tokens),
            LayoutBuilder(
              builder: (context, constraints) {
                final wide = constraints.maxWidth >= 540;
                if (wide) {
                  return SizedBox(
                    height: widget.height,
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Expanded(
                          flex: 100,
                          child: DecoratedBox(
                            decoration: BoxDecoration(
                              border: Border(
                                right: BorderSide(color: tokens.line),
                              ),
                            ),
                            child: list,
                          ),
                        ),
                        Expanded(flex: 115, child: map),
                      ],
                    ),
                  );
                }
                return Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    DecoratedBox(
                      decoration: BoxDecoration(
                        border: Border(bottom: BorderSide(color: tokens.line)),
                      ),
                      child: SizedBox(height: 240, child: map),
                    ),
                    SizedBox(height: widget.height, child: list),
                  ],
                );
              },
            ),
            if (widget.source != null && widget.source!.isNotEmpty) ...[
              mapFrameBorder(tokens),
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
                child: Text(
                  'Source: ${widget.source}',
                  style: playgroundText(
                    11,
                    weight: FontWeight.w400,
                    color: tokens.mutedForeground.withValues(alpha: .8),
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _PlaceRow extends StatelessWidget {
  const _PlaceRow({
    required this.index,
    required this.place,
    required this.active,
    required this.tokens,
    required this.onHover,
    required this.onTap,
  });

  final int index;
  final A2uiMapPlace place;
  final bool active;
  final A2uiPlaygroundTokens tokens;
  final VoidCallback onHover;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final accent = kitAccent(tokens);
    final subtitle = place.address ?? place.description ?? place.category ?? '';
    final showCategory =
        place.category != null &&
        place.category!.isNotEmpty &&
        (place.address != null && place.address!.isNotEmpty ||
            place.description != null && place.description!.isNotEmpty);
    return MouseRegion(
      onEnter: (_) => onHover(),
      child: Activatable(
        onActivate: onTap,
        borderRadius: BorderRadius.circular(10),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 150),
          margin: const EdgeInsets.symmetric(vertical: 2),
          padding: const EdgeInsets.fromLTRB(10, 6, 10, 6),
          decoration: BoxDecoration(
            color: active
                ? accent.withValues(alpha: .09)
                : const Color(0x00000000),
            borderRadius: BorderRadius.circular(10),
            border: Border.all(
              color: active
                  ? accent.withValues(alpha: .3)
                  : const Color(0x00000000),
            ),
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Padding(
                padding: const EdgeInsets.only(top: 1),
                child: MapNumberDot(n: index, active: active),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  spacing: 2,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            place.name,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            // Official: text-[13px] font-medium
                            style: playgroundText(
                              13,
                              weight: FontWeight.w500,
                              color: tokens.foreground,
                            ),
                          ),
                        ),
                        if (place.rating != null)
                          MapRating(value: place.rating!),
                      ],
                    ),
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            subtitle,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            // Official: text-[12px] text-muted-foreground
                            style: playgroundText(
                              12,
                              weight: FontWeight.w400,
                              color: tokens.mutedForeground,
                            ),
                          ),
                        ),
                        // Official: category + distance at text-[11px]
                        // text-muted-foreground/80 tabular-nums.
                        if (showCategory || place.distanceKm != null)
                          Padding(
                            padding: const EdgeInsets.only(left: 8),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                // TODO(port): upstream hides the category
                                // below a 420px container (`hidden
                                // @[420px]:inline`, maps.tsx:440-443); here
                                // it shows, bounded so the row never overflows.
                                if (showCategory) ...[
                                  ConstrainedBox(
                                    constraints: const BoxConstraints(
                                      maxWidth: 120,
                                    ),
                                    child: Text(
                                      place.category!,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: playgroundText(
                                        11,
                                        weight: FontWeight.w400,
                                        color: tokens.mutedForeground
                                            .withValues(alpha: .8),
                                      ),
                                    ),
                                  ),
                                  if (place.distanceKm != null)
                                    const SizedBox(width: 6),
                                ],
                                if (place.distanceKm != null)
                                  Text(
                                    _formatDistance(place.distanceKm!),
                                    style: playgroundText(
                                      11,
                                      weight: FontWeight.w400,
                                      color: tokens.mutedForeground.withValues(
                                        alpha: .8,
                                      ),
                                      tabular: true,
                                    ),
                                  ),
                              ],
                            ),
                          ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

String _formatDistance(double km) {
  if (km < 1) return '${jsNumberString(jsMathRound(km * 1000))} m';
  return '${jsToFixed(km, 1)} km';
}

// PORT STATUS: confidence=high todos=2 upstream=examples/showcases/a2ui-playground/src/a2ui/catalog/renderers/maps.tsx
