import 'dart:async';
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:a2ui_kit/src/components/standard/inputs/controls.dart';
import 'package:a2ui_kit/src/foundation/interaction/links.dart';
import 'package:a2ui_kit/src/foundation/map/map_tiles.dart';
import 'package:a2ui_kit/src/foundation/map/open_free_map_layer.dart';
import 'package:a2ui_kit/src/foundation/scope.dart';
import 'package:a2ui_kit/src/theme/a2ui_kit_theme.dart';
import 'package:a2ui_kit/src/theme/playground_accent.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';

/// A map marker: numbered pin, plain pin, or route end pin.
enum A2uiMapPinKind {
  /// Numbered rotated square (MapView / PlaceList).
  numbered,

  /// White-dot pin (LocationCard).
  plain,

  /// Emerald start endpoint (RouteMap).
  routeStart,

  /// Violet end endpoint (RouteMap).
  routeEnd,
}

/// A pin on an [A2uiMapCanvas].
class A2uiMapPin {
  /// Builds a pin at [point].
  const A2uiMapPin({
    required this.point,
    this.label = '',
    this.active = false,
    this.kind = A2uiMapPinKind.numbered,
    this.onTap,
  });

  /// Geographic position.
  final LatLng point;

  /// Number text for [A2uiMapPinKind.numbered].
  final String label;

  /// Selected / hovered.
  final bool active;

  /// Visual variant.
  final A2uiMapPinKind kind;

  /// Called when the pin is pressed.
  final VoidCallback? onTap;
}

// MapLibre's own zoom range (its defaults, which the playground keeps, in
// the zoom numbers this port uses throughout): without a floor a pinch
// zooms out without end, without a ceiling in without end.
const double _kMapMinZoom = 0;
const double _kMapMaxZoom = 22;

// Numbered/plain pin box: rotated 26px square + active ring/scale headroom.
const double _kPinBoxWidth = 48;
const double _kPinBoxHeight = 56;
// `<Marker anchor="bottom">` (map-canvas.tsx:345) puts the bottom of the
// Pin element on the point: the diamond's own 26px box (centred at y=20 of
// the 40px slot at the top of the marker box, so 7 to 33), `mt-[3px]` and
// the 3px ellipse. The tip sits 2.3px above it, as in CopilotKit.
const double _kPinAnchorY = 20 - 13 + 26 + 3 + 3;

/// Shared playground map: tiles, pins, optional route, fit bounds.
class A2uiMapCanvas extends StatefulWidget {
  /// Builds a canvas.
  const A2uiMapCanvas({
    required this.points,
    super.key,
    this.pins = const [],
    this.route = const [],
    this.height = 340,
    this.zoom,
    this.interactive = true,
    this.showZoomButtons = true,
    this.showAttribution = true,
    this.basemap = A2uiMapBasemap.auto,
    this.fitPadding = const EdgeInsets.fromLTRB(48, 56, 48, 48),
    this.markerTopBonus = true,
    this.maxFitZoom = 15,
    this.controller,
    this.fadeBottom = false,
    this.onMapTap,
    this.activeIndex,
    this.focusIndex,
    this.followActive = false,
  });

  /// Points used to fit the camera.
  final List<LatLng> points;

  /// Markers drawn on the map.
  final List<A2uiMapPin> pins;

  /// Route polyline (geographic order).
  final List<LatLng> route;

  /// Canvas height in logical pixels.
  final double height;

  /// Caps fit zoom, or sets zoom for a single point.
  final double? zoom;

  /// Whether the user can pan and zoom.
  final bool interactive;

  /// +/- controls (top-right, matching MapLibre NavigationControl).
  final bool showZoomButtons;

  /// Compact attribution (bottom-right).
  final bool showAttribution;

  /// Tile style.
  final A2uiMapBasemap basemap;

  /// Padding around fitted bounds.
  final EdgeInsets fitPadding;

  /// Adds ~30px top pad when marker points exist (official MapCanvas).
  final bool markerTopBonus;

  /// Max zoom when fitting multiple points.
  final double maxFitZoom;

  /// Optional external controller (PlaceList camera moves).
  final MapController? controller;

  /// Soft fade at the bottom (LocationCard).
  final bool fadeBottom;

  /// Map background tap (clears selection).
  final VoidCallback? onMapTap;

  /// Index into [points]/[pins] currently highlighted (hover or selection).
  final int? activeIndex;

  /// Index the user clicked — flies in (official `focus`).
  final int? focusIndex;

  /// When true, camera follows [activeIndex]/[focusIndex] (official followActive).
  final bool followActive;

  @override
  State<A2uiMapCanvas> createState() => _A2uiMapCanvasState();
}

class _A2uiMapCanvasState extends State<A2uiMapCanvas>
    with SingleTickerProviderStateMixin {
  late final MapController _owned = MapController();
  MapController get _controller => widget.controller ?? _owned;

  late final AnimationController _cam = AnimationController(vsync: this);
  Animation<LatLng>? _centerAnim;
  Animation<double>? _zoomAnim;
  VoidCallback? _camTick;

  /// The curve over [_cam] of the move in flight; each adds a listener to
  /// [_cam], so it is disposed when the move stops.
  CurvedAnimation? _curve;

  String _pointsKey(List<LatLng> points) =>
      points.map((p) => '${p.latitude},${p.longitude}').join('|');

  @override
  void dispose() {
    _stopCam();
    _cam.dispose();
    if (widget.controller == null) _owned.dispose();
    super.dispose();
  }

  // TODO(port): the camera as map-canvas.tsx:103-199 moves it: `zoom` only
  // for points at one spot (`zoom ?? 14`), every fit capped at 15, the
  // marker's 30px top padding kept on later fits, and a refit on resize
  // (its ResizeObserver).
  @override
  void didUpdateWidget(A2uiMapCanvas oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (_pointsKey(oldWidget.points) != _pointsKey(widget.points) ||
        oldWidget.zoom != widget.zoom) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _fit(animated: false);
      });
    }
    if (widget.followActive &&
        (oldWidget.activeIndex != widget.activeIndex ||
            oldWidget.focusIndex != widget.focusIndex ||
            oldWidget.followActive != widget.followActive)) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _followSelection();
      });
    }
  }

  void _stopCam() {
    if (_camTick != null) {
      _cam.removeListener(_camTick!);
      _camTick = null;
    }
    _cam.stop();
    _centerAnim = null;
    _zoomAnim = null;
    _curve?.dispose();
    _curve = null;
  }

  Future<void> _animateTo(
    LatLng dest, {
    required Duration duration,
    double? zoom,
    Curve curve = Curves.easeOutCubic,
  }) async {
    LatLng start;
    double startZ;
    try {
      start = _controller.camera.center;
      startZ = _controller.camera.zoom;
    } on Exception {
      return;
    }
    final endZ = zoom ?? startZ;
    if ((start.latitude - dest.latitude).abs() < 1e-9 &&
        (start.longitude - dest.longitude).abs() < 1e-9 &&
        (startZ - endZ).abs() < 1e-6) {
      return;
    }
    _stopCam();
    final curved = _curve = CurvedAnimation(parent: _cam, curve: curve);
    _centerAnim = _LatLngTween(begin: start, end: dest).animate(curved);
    _zoomAnim = Tween<double>(begin: startZ, end: endZ).animate(curved);
    _cam.duration = duration;
    void tick() {
      final c = _centerAnim;
      final z = _zoomAnim;
      if (c == null || z == null) return;
      try {
        _controller.move(c.value, z.value);
      } on Exception {
        // Controller not attached.
      }
    }

    _camTick = tick;
    _cam.addListener(tick);
    try {
      await _cam.forward(from: 0);
    } finally {
      if (identical(_camTick, tick)) {
        _cam.removeListener(tick);
        _camTick = null;
      }
    }
  }

  Future<void> _animateFit() async {
    final points = widget.points;
    if (points.length < 2) return;
    LatLngBounds bounds;
    MapCamera cam;
    try {
      bounds = LatLngBounds.fromPoints(points);
      cam = _controller.camera;
    } on Exception {
      return;
    }
    final fitted = _boundsFit(
      bounds: bounds,
      padding: widget.fitPadding,
    ).fit(cam);
    await _animateTo(
      fitted.center,
      zoom: fitted.zoom,
      duration: const Duration(milliseconds: 700),
    );
  }

  void _fit({required bool animated}) {
    final points = widget.points;
    if (points.isEmpty) return;
    if (points.length == 1) {
      final z = (widget.zoom ?? 14.5).clamp(_kMapMinZoom, _kMapMaxZoom);
      if (animated) {
        unawaited(
          _animateTo(
            points.first,
            zoom: z,
            duration: const Duration(milliseconds: 500),
          ),
        );
      } else {
        try {
          _controller.move(points.first, z);
        } on Exception {
          // Not attached yet.
        }
      }
      return;
    }
    if (animated) {
      unawaited(_animateFit());
      return;
    }
    try {
      _controller.fitCamera(
        _boundsFit(
          bounds: LatLngBounds.fromPoints(points),
          padding: widget.fitPadding,
        ),
      );
    } on Exception {
      // Not attached yet.
    }
  }

  /// [CameraFit.bounds] whose maxZoom is never below [_kMapMinZoom], also
  /// its own minZoom by default — otherwise `boundsZoom.clamp(min, max)`
  /// throws when a negative `zoom` comes in.
  CameraFit _boundsFit({
    required LatLngBounds bounds,
    required EdgeInsets padding,
  }) {
    final maxZoom = math.max(_kMapMinZoom, widget.zoom ?? widget.maxFitZoom);
    return CameraFit.bounds(bounds: bounds, padding: padding, maxZoom: maxZoom);
  }

  void _followSelection() {
    if (!widget.followActive) return;
    final focus = widget.focusIndex;
    final active = widget.activeIndex;
    final idx = focus ?? active;
    if (idx == null) {
      unawaited(_animateFit());
      return;
    }
    if (idx < 0 || idx >= widget.points.length) return;
    final dest = widget.points[idx];
    if (focus != null) {
      // Official flyTo: duration 900, zoom at least 14.5.
      double z;
      try {
        z = math.max(_controller.camera.zoom, 14.5);
      } on Exception {
        z = 14.5;
      }
      unawaited(
        _animateTo(
          dest,
          zoom: z,
          duration: const Duration(milliseconds: 900),
          curve: Curves.easeInOutCubic,
        ),
      );
    } else {
      // Official easeTo: duration 450, keep zoom.
      unawaited(_animateTo(dest, duration: const Duration(milliseconds: 450)));
    }
  }

  void _zoomByScroll(PointerScrollEvent event) {
    try {
      final cam = _controller.camera;
      final dy = event.scrollDelta.dy != 0
          ? event.scrollDelta.dy
          : event.scrollDelta.dx;
      // Trackpads often send larger pixel deltas than a mouse wheel.
      final velocity = event.kind == PointerDeviceKind.trackpad ? 0.01 : 0.005;
      final next = (cam.zoom - dy * velocity).clamp(1.0, 20.0);
      if ((next - cam.zoom).abs() < 1e-6) return;
      final center = cam.focusedZoomCenter(event.localPosition, next);
      _stopCam();
      _controller.move(center, next);
    } on Exception {
      // Map not attached yet.
    }
  }

  /// Chrome/macOS trackpad pinch arrives as [PointerScaleEvent] (ctrl+wheel),
  /// not [PointerScrollEvent] or [PointerPanZoomUpdateEvent].
  void _zoomByScale(PointerScaleEvent event) {
    try {
      final cam = _controller.camera;
      final scale = event.scale <= 0 ? 1.0 : event.scale;
      final next = (cam.zoom + math.log(scale) / math.ln2).clamp(1.0, 20.0);
      if ((next - cam.zoom).abs() < 1e-6) return;
      final center = cam.focusedZoomCenter(event.localPosition, next);
      _stopCam();
      _controller.move(center, next);
    } on Exception {
      // Map not attached yet.
    }
  }

  void _zoomBy(double delta) {
    try {
      final cam = _controller.camera;
      final next = (cam.zoom + delta).clamp(1.0, 20.0);
      _stopCam();
      _controller.move(cam.center, next);
    } on Exception {
      // Map not attached yet.
    }
  }

  // Trackpad two-finger pan/pinch arrives as PointerPanZoom*, not wheel events.
  double? _pzZoomStart;
  Offset _pzLastPan = Offset.zero;

  void _onTrackpadPanZoomStart(PointerPanZoomStartEvent event) {
    try {
      _pzZoomStart = _controller.camera.zoom;
    } on Exception {
      _pzZoomStart = null;
      return;
    }
    _pzLastPan = Offset.zero;
    _stopCam();
  }

  void _onTrackpadPanZoomUpdate(PointerPanZoomUpdateEvent event) {
    final startZoom = _pzZoomStart;
    if (startZoom == null) return;
    try {
      final cam = _controller.camera;
      final scale = event.scale <= 0 ? 1.0 : event.scale;
      final newZoom = (startZoom + math.log(scale) / math.ln2).clamp(1.0, 20.0);
      final panDelta = event.pan - _pzLastPan;
      _pzLastPan = event.pan;
      final centerPt = cam.projectAtZoom(cam.center, newZoom);
      final newCenter = cam.unprojectAtZoom(centerPt - panDelta, newZoom);
      _controller.move(newCenter, newZoom);
    } on Exception {
      // Map not attached yet.
    }
  }

  void _onTrackpadPanZoomEnd(PointerPanZoomEndEvent event) {
    _pzZoomStart = null;
    _pzLastPan = Offset.zero;
  }

  @override
  Widget build(BuildContext context) {
    final scope = A2uiKitScope.maybeOf(context);
    final tiles = scope?.options.mapTiles ?? A2uiMapTiles.openFreeMap;
    final dark = scope?.theme.brightness == Brightness.dark;
    final basemap = widget.basemap == A2uiMapBasemap.auto
        ? (dark ? A2uiMapBasemap.dark : A2uiMapBasemap.streets)
        : widget.basemap;
    final streetsChrome = basemap != A2uiMapBasemap.dark;
    final initial = widget.points.isEmpty
        ? const LatLng(0, 0)
        : widget.points.first;

    // Official: top = padding + (points.length ? 30 : 0).
    // Route-only maps skip the marker bonus.
    final fitPad = widget.markerTopBonus && widget.points.isNotEmpty
        ? widget.fitPadding.copyWith(top: widget.fitPadding.top + 30)
        : widget.fitPadding;

    final layers = <Widget>[
      buildMapBasemap(tiles, dark: dark, basemap: widget.basemap),
      if (widget.route.length >= 2)
        ..._routeLayers(widget.route, dark: dark, theme: scope?.theme),
      if (widget.pins.isNotEmpty)
        MarkerLayer(
          markers: [
            for (final pin in widget.pins)
              Marker(
                point: pin.point,
                width:
                    pin.kind == A2uiMapPinKind.numbered ||
                        pin.kind == A2uiMapPinKind.plain
                    ? _kPinBoxWidth
                    : 28,
                height:
                    pin.kind == A2uiMapPinKind.numbered ||
                        pin.kind == A2uiMapPinKind.plain
                    ? _kPinBoxHeight
                    : 28,
                // flutter_map's alignment says where the box sits round the
                // point (`bottomCenter` puts it below), so name the pixel
                // that goes on the point.
                alignment:
                    pin.kind == A2uiMapPinKind.routeStart ||
                        pin.kind == A2uiMapPinKind.routeEnd
                    ? Alignment.center
                    : Marker.computePixelAlignment(
                        width: _kPinBoxWidth,
                        height: _kPinBoxHeight,
                        left: _kPinBoxWidth / 2,
                        top: _kPinAnchorY,
                      ),
                child: _PinGlyph(
                  label: pin.label,
                  active: pin.active,
                  kind: pin.kind,
                  onTap: pin.onTap,
                ),
              ),
          ],
        ),
    ];

    // Pan/pinch/fling on; we handle wheel/trackpad ourselves so a parent
    // ScrollView cannot win PointerSignalResolver first.
    final interactionFlags = widget.interactive
        ? (InteractiveFlag.all &
              ~InteractiveFlag.rotate &
              ~InteractiveFlag.scrollWheelZoom)
        : InteractiveFlag.none;

    final map = FlutterMap(
      mapController: _controller,
      options: MapOptions(
        initialCenter: initial,
        initialZoom: (widget.zoom ?? (widget.points.length <= 1 ? 14.5 : 1))
            .clamp(_kMapMinZoom, _kMapMaxZoom),
        // Do not use CameraConstraint.containLatitude — on tall viewports at
        // low zoom it returns null / a moved camera and MapOptions asserts.
        minZoom: _kMapMinZoom,
        maxZoom: _kMapMaxZoom,
        initialCameraFit: widget.points.length >= 2
            ? _boundsFit(
                bounds: LatLngBounds.fromPoints(widget.points),
                padding: fitPad,
              )
            : null,
        interactionOptions: InteractionOptions(
          flags: interactionFlags,
          cursorKeyboardRotationOptions:
              CursorKeyboardRotationOptions.disabled(),
        ),
        backgroundColor: dark
            ? const Color(0xff0e0e11)
            : const Color(0xfff2efe9),
        onTap: widget.onMapTap == null ? null : (_, _) => widget.onMapTap!(),
        onPointerDown: widget.interactive ? (_, _) => _stopCam() : null,
      ),
      children: layers,
    );

    final surface = scope?.theme.playground.surface ?? const Color(0xffffffff);

    // Mouse wheel: claim PointerScrollEvent before a parent ScrollView.
    // Trackpad two-finger: claim PointerPanZoom* via an eager recognizer —
    // otherwise the gallery ScrollView wins the arena and the map never zooms.
    final interactiveMap = widget.interactive
        ? RawGestureDetector(
            gestures: <Type, GestureRecognizerFactory>{
              _TrackpadMapGestureRecognizer:
                  GestureRecognizerFactoryWithHandlers<
                    _TrackpadMapGestureRecognizer
                  >(
                    () => _TrackpadMapGestureRecognizer(
                      onStart: _onTrackpadPanZoomStart,
                      onUpdate: _onTrackpadPanZoomUpdate,
                      onEnd: _onTrackpadPanZoomEnd,
                    ),
                    (instance) {
                      instance
                        ..onStart = _onTrackpadPanZoomStart
                        ..onUpdate = _onTrackpadPanZoomUpdate
                        ..onEnd = _onTrackpadPanZoomEnd;
                    },
                  ),
            },
            child: Listener(
              behavior: HitTestBehavior.opaque,
              onPointerSignal: (signal) {
                // Pinch on Chrome → PointerScaleEvent; two-finger scroll →
                // PointerScrollEvent. Claim both before a parent ScrollView.
                if (signal is PointerScaleEvent) {
                  GestureBinding.instance.pointerSignalResolver.register(
                    signal,
                    (resolved) => _zoomByScale(resolved as PointerScaleEvent),
                  );
                  return;
                }
                if (signal is! PointerScrollEvent) return;
                if (signal.scrollDelta.dy == 0 && signal.scrollDelta.dx == 0) {
                  return;
                }
                GestureBinding.instance.pointerSignalResolver.register(signal, (
                  resolved,
                ) {
                  _zoomByScroll(resolved as PointerScrollEvent);
                });
              },
              child: map,
            ),
          )
        : map;

    return SizedBox(
      height: widget.height,
      width: double.infinity,
      child: ClipRect(
        child: Stack(
          fit: StackFit.expand,
          children: [
            interactiveMap,
            if (widget.fadeBottom)
              Positioned(
                left: 0,
                right: 0,
                bottom: 0,
                height: 40,
                child: IgnorePointer(
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                        colors: [surface.withValues(alpha: 0), surface],
                      ),
                    ),
                  ),
                ),
              ),
            if (widget.showZoomButtons && widget.interactive)
              Positioned(
                // MapLibre NavigationControl default margin ≈ 10px.
                right: 10,
                top: 10,
                child: _ZoomButtons(
                  light: streetsChrome,
                  onZoomIn: () => _zoomBy(1),
                  onZoomOut: () => _zoomBy(-1),
                ),
              ),
            // Compact MapLibre-style (i) with the basemap's own credit, as
            // MapLibre's AttributionControl shows each style's sources
            // (map-canvas.tsx:271).
            if (widget.showAttribution)
              Positioned(
                right: 6,
                bottom: 6,
                child: _MapAttribution(
                  light: streetsChrome,
                  credit: tiles.creditFor(basemap),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

List<Widget> _routeLayers(
  List<LatLng> route, {
  required bool dark,
  required A2uiKitTheme? theme,
}) {
  // Official ROUTE light/dark stops (map-canvas.tsx): emerald, then violet
  // (a host's accent in its place, playgroundViolet).
  Color violet(Color own) => playgroundViolet(theme, own);
  final glowOpacity = dark ? 0.55 : 0.28;
  final casing = dark ? const Color(0xff1c1530) : const Color(0xffffffff);
  final stops = dark
      ? [const Color(0xff6ee7b7), violet(Violet3.v400), violet(Violet3.v300)]
      : [const Color(0xff059669), violet(Violet3.v600), violet(Violet3.v500)];
  return [
    PolylineLayer(
      polylines: [
        Polyline(
          points: route,
          strokeWidth: 14,
          color: violet(Violet3.v500).withValues(alpha: glowOpacity),
        ),
        Polyline(
          points: route,
          strokeWidth: 6.5,
          color: casing.withValues(alpha: .9),
        ),
        Polyline(
          points: route,
          strokeWidth: 3.5,
          gradientColors: stops,
          colorsStop: const [0, 0.18, 1],
        ),
      ],
    ),
  ];
}

class _PinGlyph extends StatefulWidget {
  const _PinGlyph({
    required this.label,
    required this.active,
    required this.kind,
    this.onTap,
  });

  final String label;
  final bool active;
  final A2uiMapPinKind kind;
  final VoidCallback? onTap;

  @override
  State<_PinGlyph> createState() => _PinGlyphState();
}

class _PinGlyphState extends State<_PinGlyph>
    with SingleTickerProviderStateMixin {
  late final AnimationController _pulse = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1600),
  );
  bool _hover = false;

  @override
  void initState() {
    super.initState();
    if (widget.active) _pulse.repeat();
  }

  @override
  void didUpdateWidget(_PinGlyph oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.active && !_pulse.isAnimating) {
      _pulse.repeat();
    } else if (!widget.active && _pulse.isAnimating) {
      _pulse
        ..stop()
        ..value = 0;
    }
  }

  @override
  void dispose() {
    _pulse.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final reduce = MediaQuery.disableAnimationsOf(context);
    final child = switch (widget.kind) {
      A2uiMapPinKind.routeStart => const _EndPin(start: true),
      A2uiMapPinKind.routeEnd => const _EndPin(start: false),
      A2uiMapPinKind.plain || A2uiMapPinKind.numbered => _NumberedPin(
        label: widget.label,
        active: widget.active,
        // Official: group-hover/pin:scale-110 even when interactive={false}.
        hover: _hover,
        plain: widget.kind == A2uiMapPinKind.plain,
        pulse: reduce ? null : _pulse,
      ),
    };
    final hoverable = MouseRegion(
      cursor: widget.onTap != null
          ? SystemMouseCursors.click
          : SystemMouseCursors.basic,
      onEnter: (_) => setState(() => _hover = true),
      onExit: (_) => setState(() => _hover = false),
      child: child,
    );
    if (widget.onTap == null) return hoverable;
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: widget.onTap,
      child: hoverable,
    );
  }
}

class _NumberedPin extends StatelessWidget {
  const _NumberedPin({
    required this.label,
    required this.active,
    required this.hover,
    required this.plain,
    this.pulse,
  });

  final String label;
  final bool active;
  final bool hover;
  final bool plain;
  final Animation<double>? pulse;

  @override
  Widget build(BuildContext context) {
    final theme = A2uiKitScope.maybeOf(context)?.theme;
    // violet-500, violet-400 when active or hovered, white marks.
    final accent = playgroundViolet(theme, Violet3.v500);
    final accentActive = playgroundViolet(theme, Violet3.v400);
    final onAccent = playgroundOnAccent(theme, own: const Color(0xffffffff));
    // Official: active → 1.18; else hover → 1.10; else 1.0.
    final scale = active ? 1.18 : (hover ? 1.10 : 1.0);
    final fill = active || hover ? accentActive : accent;
    // Official shadows:
    // idle:  0 6px 14px -4px rgba(0,0,0,0.7)
    // active: 0 0 0 4px rgba(167,139,250,0.28), 0 8px 18px -4px rgba(0,0,0,0.8)
    final shadows = <BoxShadow>[
      if (active)
        BoxShadow(color: accentActive.withValues(alpha: .28), spreadRadius: 4),
      BoxShadow(
        color: const Color(0xff000000).withValues(alpha: active ? .8 : .7),
        blurRadius: active ? 18 : 14,
        spreadRadius: -4,
        offset: Offset(0, active ? 8 : 6),
      ),
    ];
    // Official Pin: 26px teardrop, tip down, then mt-[3px] blurred ellipse.
    // The 40px slot sits at the top of the marker box, where _kPinAnchorY
    // counts from.
    return Align(
      alignment: Alignment.topCenter,
      child: SizedBox(
        width: 44,
        height: 40,
        child: Stack(
          alignment: Alignment.center,
          clipBehavior: Clip.none,
          children: [
            // Official pulse: absolute bottom-0 left-1/2 size-5 violet-400/50.
            if (active && pulse != null)
              AnimatedBuilder(
                animation: pulse!,
                builder: (context, _) {
                  final t = pulse!.value;
                  final s = 0.6 + t * 1.8;
                  final opacity = (1 - t) * 0.7;
                  return Align(
                    alignment: Alignment.bottomCenter,
                    child: Transform.scale(
                      scale: s,
                      child: Opacity(
                        opacity: opacity.clamp(0, 1),
                        child: Container(
                          width: 20,
                          height: 20,
                          decoration: BoxDecoration(
                            color: accentActive.withValues(alpha: .5),
                            shape: BoxShape.circle,
                          ),
                        ),
                      ),
                    ),
                  );
                },
              ),
            Transform.rotate(
              angle: math.pi / 4,
              // `scale-[1.18]` / `scale-110` on the diamond itself, round
              // its centre (CSS's transform-origin), as in CopilotKit.
              child: AnimatedScale(
                scale: scale,
                duration: const Duration(milliseconds: 200),
                curve: Curves.easeOut,
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 200),
                  curve: Curves.easeOut,
                  width: 26,
                  height: 26,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: fill,
                    borderRadius: const BorderRadius.only(
                      topLeft: Radius.circular(13),
                      topRight: Radius.circular(13),
                      bottomLeft: Radius.circular(13),
                      bottomRight: Radius.circular(4),
                    ),
                    border: Border.all(
                      color: active
                          ? const Color(0xffffffff)
                          : const Color(0xffffffff).withValues(alpha: .85),
                      width: 1.5,
                    ),
                    boxShadow: shadows,
                  ),
                  child: Transform.rotate(
                    angle: -math.pi / 4,
                    child: plain
                        ? Container(
                            width: 8,
                            height: 8,
                            decoration: BoxDecoration(
                              color: onAccent,
                              shape: BoxShape.circle,
                            ),
                          )
                        : Text(
                            label,
                            style: TextStyle(
                              color: onAccent,
                              fontSize: 11,
                              fontWeight: FontWeight.w600,
                              height: 1,
                              fontFeatures: const [
                                FontFeature.tabularFigures(),
                              ],
                            ),
                          ),
                  ),
                ),
              ),
            ),
            // Official: mt-[3px] h-[3px] w-2.5 rounded-full bg-black/50
            // blur-[1px], 3px under the diamond's own 26px box (7 to 33
            // in this slot), so its bottom is the anchor, _kPinAnchorY.
            Positioned(
              top: _kPinAnchorY - 3,
              child: ImageFiltered(
                imageFilter: ui.ImageFilter.blur(sigmaX: 1, sigmaY: 1),
                child: Container(
                  width: 10,
                  height: 3,
                  decoration: BoxDecoration(
                    color: const Color(0xff000000).withValues(alpha: .5),
                    borderRadius: BorderRadius.circular(999),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Compact MapLibre AttributionControl: (i) expands to OSM credit.
///
/// Streets: black glyph @ 0.6 (map.css `opacity(0.6)`). Dark: white @ 0.55
/// (`invert(1) opacity(0.55)`).
class _MapAttribution extends StatefulWidget {
  const _MapAttribution({required this.light, required this.credit});

  final bool light;

  /// The credit line and the page it links to.
  final ({String text, String url}) credit;

  @override
  State<_MapAttribution> createState() => _MapAttributionState();
}

class _MapAttributionState extends State<_MapAttribution> {
  bool _open = false;

  void _toggle() => setState(() => _open = !_open);

  @override
  Widget build(BuildContext context) {
    final bg = widget.light
        ? const Color(0xffffffff).withValues(alpha: .8)
        : const Color(0xff1f1f24).withValues(alpha: .72);
    // Official MapLibre attrib button filters — not a mid-gray “i”.
    final ink = widget.light
        ? const Color(0xff000000).withValues(alpha: .6)
        : const Color(0xffffffff).withValues(alpha: .55);
    final link = widget.light
        ? const Color(0xff000000).withValues(alpha: .55)
        : const Color(0xffffffff).withValues(alpha: .7);

    final infoGlyph = SizedBox(
      width: 20,
      height: 20,
      child: Center(
        child: Text(
          'i',
          style: TextStyle(
            fontSize: 11,
            fontWeight: FontWeight.w700,
            height: 1,
            fontStyle: FontStyle.italic,
            color: ink,
          ),
        ),
      ),
    );

    final chip = AnimatedContainer(
      duration: const Duration(milliseconds: 160),
      curve: Curves.easeOut,
      constraints: const BoxConstraints(minHeight: 20, maxWidth: 220),
      padding: _open ? const EdgeInsets.fromLTRB(8, 2, 2, 2) : EdgeInsets.zero,
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(_open ? 10 : 999),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (_open)
            Flexible(
              child: Padding(
                padding: const EdgeInsets.only(right: 4),
                child: MouseRegion(
                  cursor: SystemMouseCursors.click,
                  child: Activatable(
                    onActivate: () {
                      unawaited(openSafeUrl(context, widget.credit.url));
                    },
                    child: Text(
                      widget.credit.text,
                      style: TextStyle(
                        fontSize: 9.5,
                        height: 1.5,
                        color: link,
                        decoration: TextDecoration.underline,
                        decorationColor: link.withValues(alpha: .35),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          // Opaque so the 20×20 chip hits even though the “i” glyph is tiny.
          MouseRegion(
            cursor: SystemMouseCursors.click,
            child: Activatable(onActivate: _toggle, child: infoGlyph),
          ),
        ],
      ),
    );

    // Collapsed: opaque pill so the map underneath cannot steal taps.
    if (!_open) {
      return MouseRegion(
        cursor: SystemMouseCursors.click,
        child: Activatable(onActivate: _toggle, child: chip),
      );
    }
    return chip;
  }
}

class _EndPin extends StatelessWidget {
  const _EndPin({required this.start});

  final bool start;

  @override
  Widget build(BuildContext context) {
    final theme = A2uiKitScope.maybeOf(context)?.theme;
    final onAccent = playgroundOnAccent(theme, own: const Color(0xffffffff));
    final glow = start
        ? const Color(0xff6ee7b7).withValues(alpha: .2)
        : playgroundViolet(theme, Violet3.v300).withValues(alpha: .25);
    final fill = start
        ? const Color(0xff34d399)
        : playgroundViolet(theme, Violet3.v500);
    return SizedBox(
      width: 28,
      height: 28,
      child: Stack(
        alignment: Alignment.center,
        children: [
          Container(
            width: 24,
            height: 24,
            decoration: BoxDecoration(color: glow, shape: BoxShape.circle),
          ),
          Container(
            width: 15,
            height: 15,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: fill,
              shape: BoxShape.circle,
              border: Border.all(color: const Color(0xffffffff), width: 2),
              boxShadow: [
                BoxShadow(
                  color: const Color(0xff000000).withValues(alpha: .45),
                  blurRadius: 8,
                  offset: const Offset(0, 2),
                ),
              ],
            ),
            child: start
                ? null
                : Container(
                    width: 5,
                    height: 5,
                    decoration: BoxDecoration(
                      color: onAccent,
                      shape: BoxShape.circle,
                    ),
                  ),
          ),
        ],
      ),
    );
  }
}

class _ZoomButtons extends StatelessWidget {
  const _ZoomButtons({
    required this.light,
    required this.onZoomIn,
    required this.onZoomOut,
  });

  final bool light;
  final VoidCallback onZoomIn;
  final VoidCallback onZoomOut;

  @override
  Widget build(BuildContext context) {
    // Official .maplibregl-ctrl-group (map.css): 9px radius, blur, 26×26 btns.
    return DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(9),
        boxShadow: [
          BoxShadow(
            color: const Color(0xff000000).withValues(alpha: light ? .18 : .35),
            blurRadius: 14,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(9),
        child: BackdropFilter(
          filter: ui.ImageFilter.blur(sigmaX: 6, sigmaY: 6),
          child: DecoratedBox(
            decoration: BoxDecoration(
              color: light
                  ? const Color(0xffffffff).withValues(alpha: .92)
                  : const Color(0xff303038).withValues(alpha: .88),
              border: Border.all(
                color: light
                    ? const Color(0xff000000).withValues(alpha: .1)
                    : const Color(0xffffffff).withValues(alpha: .09),
              ),
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                _ZoomButton(
                  label: 'Zoom in',
                  icon: 'Plus',
                  light: light,
                  onPressed: onZoomIn,
                ),
                ColoredBox(
                  color: light
                      ? const Color(0xff000000).withValues(alpha: .08)
                      : const Color(0xffffffff).withValues(alpha: .08),
                  child: const SizedBox(width: 26, height: 1),
                ),
                _ZoomButton(
                  label: 'Zoom out',
                  icon: 'Minus',
                  light: light,
                  onPressed: onZoomOut,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _LatLngTween extends Tween<LatLng> {
  _LatLngTween({required LatLng begin, required LatLng end})
    : super(begin: begin, end: end);

  @override
  LatLng lerp(double t) {
    final a = begin!;
    final b = end!;
    return LatLng(
      a.latitude + (b.latitude - a.latitude) * t,
      a.longitude + (b.longitude - a.longitude) * t,
    );
  }
}

class _ZoomButton extends StatefulWidget {
  const _ZoomButton({
    required this.label,
    required this.icon,
    required this.light,
    required this.onPressed,
  });

  final String label;
  final String icon;
  final bool light;
  final VoidCallback onPressed;

  @override
  State<_ZoomButton> createState() => _ZoomButtonState();
}

class _ZoomButtonState extends State<_ZoomButton> {
  bool _hover = false;

  @override
  Widget build(BuildContext context) {
    // Streets: black @ 0.75; dark: white @ 0.7. Hover: black/5% or white/6%.
    final ink = widget.light
        ? const Color(0xff000000).withValues(alpha: .75)
        : const Color(0xffffffff).withValues(alpha: .7);
    final hoverBg = widget.light
        ? const Color(0xff000000).withValues(alpha: .05)
        : const Color(0xffffffff).withValues(alpha: .06);
    final plus = widget.icon == 'Plus';
    return Semantics(
      button: true,
      label: widget.label,
      child: MouseRegion(
        cursor: SystemMouseCursors.click,
        onEnter: (_) => setState(() => _hover = true),
        onExit: (_) => setState(() => _hover = false),
        child: Activatable(
          onActivate: widget.onPressed,
          child: ColoredBox(
            color: _hover ? hoverBg : const Color(0x00000000),
            child: SizedBox(
              width: 26,
              height: 26,
              child: Center(
                // MapLibre ctrl-icon: thin square-capped bars, not Lucide.
                child: CustomPaint(
                  size: const Size(12, 12),
                  painter: _ZoomGlyphPainter(plus: plus, color: ink),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _ZoomGlyphPainter extends CustomPainter {
  _ZoomGlyphPainter({required this.plus, required this.color});

  final bool plus;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..strokeWidth = 1.5
      ..strokeCap = StrokeCap.square
      ..style = PaintingStyle.stroke;
    final cx = size.width / 2;
    final cy = size.height / 2;
    const arm = 5.0;
    canvas.drawLine(Offset(cx - arm, cy), Offset(cx + arm, cy), paint);
    if (plus) {
      canvas.drawLine(Offset(cx, cy - arm), Offset(cx, cy + arm), paint);
    }
  }

  @override
  bool shouldRepaint(covariant _ZoomGlyphPainter oldDelegate) =>
      oldDelegate.plus != plus || oldDelegate.color != color;
}

/// Eagerly claims trackpad [PointerPanZoom*] so a parent [Scrollable] cannot
/// steal two-finger zoom/pan from the map.
class _TrackpadMapGestureRecognizer extends OneSequenceGestureRecognizer {
  _TrackpadMapGestureRecognizer({
    required this.onStart,
    required this.onUpdate,
    required this.onEnd,
  });

  ValueChanged<PointerPanZoomStartEvent> onStart;
  ValueChanged<PointerPanZoomUpdateEvent> onUpdate;
  ValueChanged<PointerPanZoomEndEvent> onEnd;

  @override
  void addAllowedPointer(PointerDownEvent event) {
    // Mouse / touch stay with flutter_map; only pan-zoom is claimed here.
  }

  @override
  void addAllowedPointerPanZoom(PointerPanZoomStartEvent event) {
    startTrackingPointer(event.pointer, event.transform);
    resolve(GestureDisposition.accepted);
    onStart(event);
  }

  @override
  void handleEvent(PointerEvent event) {
    if (event is PointerPanZoomUpdateEvent) {
      onUpdate(event);
    } else if (event is PointerPanZoomEndEvent) {
      onEnd(event);
      stopTrackingPointer(event.pointer);
    } else if (event is PointerCancelEvent) {
      stopTrackingPointer(event.pointer);
    }
  }

  @override
  String get debugDescription => 'trackpad_map_zoom';

  @override
  void didStopTrackingLastPointer(int pointer) {}
}

// PORT STATUS: confidence=medium todos=1 upstream=examples/showcases/a2ui-playground/src/a2ui/catalog/renderers/map/map-canvas.tsx
