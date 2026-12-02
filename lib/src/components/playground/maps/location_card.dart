import 'dart:async';

import 'package:a2ui_flutter/a2ui_flutter.dart';
import 'package:a2ui_kit/src/components/playground/common.dart';
import 'package:a2ui_kit/src/components/playground/maps/map_chrome.dart';
import 'package:a2ui_kit/src/components/standard/inputs/controls.dart';
import 'package:a2ui_kit/src/document/props.g.dart';
import 'package:a2ui_kit/src/foundation/icons/lucide.dart';
import 'package:a2ui_kit/src/foundation/interaction/links.dart';
import 'package:a2ui_kit/src/foundation/map/map_canvas.dart';
import 'package:a2ui_kit/src/foundation/node_watch.dart';
import 'package:a2ui_kit/src/functions/calc.dart' show jsNumberString;
import 'package:flutter/widgets.dart';
import 'package:latlong2/latlong.dart';

/// The playground `LocationCard`: one place with a static mini-map and links.
Widget buildLocationCard(
  BuildContext context,
  KitNode node,
  ComponentProps props,
  ChildWidgetBuilder buildChild,
) {
  final view = LocationCardProps(props);
  final tokens = playgroundTokens(context);
  final name = view.name ?? '';
  final lat = view.lat;
  final lon = view.lon;
  // The links write the numbers as JavaScript does (`12`, not `12.0`).
  final latText = lat == null ? '' : jsNumberString(lat);
  final lonText = lon == null ? '' : jsNumberString(lon);
  // Official: map draws when lon/lat are valid; name may be empty.
  final ok =
      lat != null &&
      lon != null &&
      lat >= -90 &&
      lat <= 90 &&
      lon >= -180 &&
      lon <= 180;
  final address = view.address;
  final category = view.category;
  final hours = view.hours;
  final rating = view.rating;
  final accent = tokens.toneColor(A2uiTone.accent);
  final textScale = MediaQuery.textScalerOf(context).scale(1);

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
            SizedBox(
              height: 150,
              child: lat == null || lon == null || !ok
                  ? const MapSkeleton(label: 'Locating')
                  : A2uiMapCanvas(
                      points: [LatLng(lat, lon)],
                      pins: [
                        A2uiMapPin(
                          point: LatLng(lat, lon),
                          kind: A2uiMapPinKind.plain,
                        ),
                      ],
                      height: 150,
                      zoom: 14.5,
                      interactive: false,
                      showZoomButtons: false,
                      fadeBottom: true,
                      fitPadding: const EdgeInsets.all(24),
                      markerTopBonus: false,
                    ),
            ),
            mapFrameBorder(tokens),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                spacing: 8,
                children: [
                  LayoutBuilder(
                    builder: (context, rowConstraints) {
                      final hasCategory =
                          category != null && category.isNotEmpty;
                      // Cap the trailing chip so the title keeps the free space
                      // and the pill stays on the right at large text scales.
                      final chipMax = hasCategory
                          ? (rowConstraints.maxWidth - 12).clamp(
                              0.0,
                              rowConstraints.maxWidth * 0.45,
                            )
                          : 0.0;
                      return Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              spacing: 2,
                              children: [
                                Text(
                                  name,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: playgroundText(
                                    15,
                                    weight: FontWeight.w600,
                                    trackingEm: -.025,
                                    color: tokens.foreground,
                                  ),
                                ),
                                if (address != null && address.isNotEmpty)
                                  Row(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Padding(
                                        padding: const EdgeInsets.only(top: 3),
                                        child: LucideGlyph(
                                          lucideImport(
                                            'MapPin',
                                            LucideRelease.playground,
                                          ),
                                          size: 12,
                                          color: tokens.mutedForeground,
                                        ),
                                      ),
                                      const SizedBox(width: 4),
                                      Expanded(
                                        child: Text(
                                          address,
                                          maxLines: 2,
                                          overflow: TextOverflow.ellipsis,
                                          style: playgroundText(
                                            12.5,
                                            weight: FontWeight.w400,
                                            color: tokens.mutedForeground,
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                              ],
                            ),
                          ),
                          if (hasCategory) ...[
                            const SizedBox(width: 12),
                            // Official Badge secondary: h-5, rounded-4xl,
                            // px-2 py-0.5, text-xs font-medium + 11px.
                            // minHeight (not fixed) so large text scales fit.
                            Container(
                              constraints: BoxConstraints(
                                minHeight: 20 * textScale,
                                maxWidth: chipMax,
                              ),
                              padding: EdgeInsets.symmetric(
                                horizontal: 8 * textScale,
                              ),
                              decoration: BoxDecoration(
                                color: tokens.foreground.withValues(alpha: .05),
                                borderRadius: BorderRadius.circular(999),
                                border: Border.all(color: tokens.line),
                              ),
                              child: Align(
                                widthFactor: 1,
                                heightFactor: 1,
                                child: Text(
                                  category,
                                  maxLines: 1,
                                  softWrap: false,
                                  overflow: TextOverflow.ellipsis,
                                  style: playgroundText(
                                    11,
                                    weight: FontWeight.w500,
                                    color: tokens.mutedForeground,
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ],
                      );
                    },
                  ),
                  if (rating != null || (hours != null && hours.isNotEmpty))
                    Wrap(
                      spacing: 12,
                      runSpacing: 4,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        if (rating != null) MapRating(value: rating),
                        if (hours != null && hours.isNotEmpty)
                          Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              LucideGlyph(
                                lucideImport('Clock', LucideRelease.playground),
                                size: 12,
                                color: tokens.mutedForeground,
                              ),
                              const SizedBox(width: 4),
                              Flexible(
                                child: Text(
                                  hours,
                                  style: playgroundText(
                                    12,
                                    weight: FontWeight.w400,
                                    color: tokens.mutedForeground,
                                  ),
                                ),
                              ),
                            ],
                          ),
                      ],
                    ),
                  if (ok)
                    Padding(
                      padding: const EdgeInsets.only(top: 4),
                      child: Row(
                        children: [
                          Expanded(
                            child: _ActionButton(
                              label: 'Directions',
                              icon: 'Navigation',
                              filled: true,
                              accent: accent,
                              line: tokens.line,
                              foreground: tokens.foreground,
                              onPressed: () {
                                final url =
                                    'https://www.google.com/maps/dir/?api=1'
                                    '&destination=$latText,$lonText';
                                unawaited(openSafeUrl(context, url));
                              },
                            ),
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: _ActionButton(
                              label: 'Open map',
                              icon: 'Map',
                              filled: false,
                              accent: accent,
                              line: tokens.line,
                              foreground: tokens.foreground,
                              onPressed: () {
                                final url =
                                    'https://www.openstreetmap.org/'
                                    '?mlat=$latText&mlon=$lonText#map=17/$latText/$lonText';
                                unawaited(openSafeUrl(context, url));
                              },
                            ),
                          ),
                        ],
                      ),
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

class _ActionButton extends StatefulWidget {
  const _ActionButton({
    required this.label,
    required this.icon,
    required this.filled,
    required this.accent,
    required this.line,
    required this.foreground,
    required this.onPressed,
  });

  final String label;
  final String icon;
  final bool filled;
  final Color accent;
  final Color line;
  final Color foreground;
  final VoidCallback onPressed;

  @override
  State<_ActionButton> createState() => _ActionButtonState();
}

class _ActionButtonState extends State<_ActionButton> {
  bool _hover = false;

  @override
  Widget build(BuildContext context) {
    // Official Button: font-medium; default hover:bg-primary/80;
    // outline hover:bg-muted.
    final Color bg;
    final Color border;
    final Color ink;
    if (widget.filled) {
      bg = _hover
          ? Color.alphaBlend(
              const Color(0xffffffff).withValues(alpha: .2),
              widget.accent,
            )
          : widget.accent;
      border = bg;
      ink = const Color(0xffffffff);
    } else {
      bg = _hover
          ? widget.foreground.withValues(alpha: .06)
          : const Color(0x00000000);
      border = widget.line;
      ink = widget.foreground;
    }

    return Semantics(
      button: true,
      label: widget.label,
      child: MouseRegion(
        cursor: SystemMouseCursors.click,
        onEnter: (_) => setState(() => _hover = true),
        onExit: (_) => setState(() => _hover = false),
        child: Activatable(
          onActivate: widget.onPressed,
          borderRadius: BorderRadius.circular(8),
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 150),
            decoration: BoxDecoration(
              color: bg,
              borderRadius: BorderRadius.circular(8),
              border: Border.all(color: border),
            ),
            child: Builder(
              builder: (context) {
                final scale = MediaQuery.textScalerOf(context).scale(1);
                return ConstrainedBox(
                  constraints: BoxConstraints(minHeight: 32 * scale),
                  child: Padding(
                    padding: EdgeInsets.symmetric(horizontal: 8 * scale),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        LucideGlyph(
                          lucideImport(widget.icon, LucideRelease.playground),
                          size: 14,
                          color: ink,
                        ),
                        const SizedBox(width: 6),
                        Flexible(
                          child: Text(
                            widget.label,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: playgroundText(
                              12.5,
                              weight: FontWeight.w500,
                              color: ink,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                );
              },
            ),
          ),
        ),
      ),
    );
  }
}

// PORT STATUS: confidence=high todos=0 upstream=examples/showcases/a2ui-playground/src/a2ui/catalog/renderers/maps.tsx
