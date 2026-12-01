import 'dart:async';
import 'dart:math' as math;

import 'package:a2ui_flutter/a2ui_flutter.dart';
import 'package:a2ui_kit/src/components/node_guard.dart' show isDrawnChild;
import 'package:a2ui_kit/src/components/standard/inputs/controls.dart';
import 'package:a2ui_kit/src/components/standard/layout/container_css.dart';
import 'package:a2ui_kit/src/components/standard/layout/containers.dart';
import 'package:a2ui_kit/src/components/standard/layout/flex_container.dart';
import 'package:a2ui_kit/src/components/standard/layout/focusable_scroll_box.dart';
import 'package:a2ui_kit/src/components/standard/layout/grid.dart';
import 'package:a2ui_kit/src/document/props.g.dart';
import 'package:a2ui_kit/src/foundation/icons/lucide.dart';
import 'package:a2ui_kit/src/foundation/interaction/visible_once.dart';
import 'package:a2ui_kit/src/foundation/node_watch.dart';
import 'package:a2ui_kit/src/foundation/scope.dart';
import 'package:a2ui_kit/src/theme/a2ui_kit_theme.dart';
import 'package:a2ui_kit/src/theme/tokens.dart';
import 'package:flutter/gestures.dart' show PointerDeviceKind;
import 'package:flutter/widgets.dart';

/// The standard `CarouselItem`: one slide of a [buildCarousel].
///
/// A vertical flex container sized by its content (`flex: 0 0 auto`).
/// `onVisible` fires once the slide shows.
Widget buildCarouselItem(
  BuildContext context,
  KitNode node,
  ComponentProps props,
  ChildWidgetBuilder buildChild,
) {
  final position = CardScope.of(context);
  final css = containerCss(context, props);
  containerDefaults(css, props, position);
  css.direction = Axis.vertical;
  return flexContainer(
    context,
    props: props,
    css: css,
    children: CarouselItemProps(props).children,
    buildChild: buildChild,
    childPosition: position.child,
  );
}

/// The standard `Carousel`: a horizontal snap scroller with arrows.
///
/// Gap defaults to 8px. Scrollbars are hidden; the track is a tab stop
/// that the scroll keys move, and a slide is at most the track's width.
/// A change of `activeIndex` smooth-scrolls to that slide (an index with
/// no slide does nothing); scrolling (debounced 120ms) writes the nearest
/// slide's index when it differs from `activeIndex`. Arrow buttons (32px,
/// inset 4px) fade in when the track can move more than 4px that way, and
/// Tab, Enter and Space reach them. `snap` defaults to proximity: after a
/// scroll settles, the nearest slide's left edge is brought into view
/// (`none` skips that settle). `visibleItems` and `snapAlign` are unused,
/// as in CopilotKit.
Widget buildCarousel(
  BuildContext context,
  KitNode node,
  ComponentProps props,
  ChildWidgetBuilder buildChild,
) {
  final view = CarouselProps(props);
  final position = CardScope.of(context);
  final css = containerCss(context, props);
  containerDefaults(css, props, position);
  // `gap: spacing(props.gap ?? 2)` (layout.tsx:706): 8px unless set, with
  // or without disableAutoSpacing.
  css.gap = css.steps(props.value('gap') ?? 2);
  final gap = _gapPx(css);
  final children = view.children.where(isDrawnChild).toList();
  Widget content = _CarouselTrack(
    node: node,
    props: props,
    view: view,
    children: children,
    buildChild: buildChild,
    gap: gap,
  );
  // The Carousel sets no CardDistanceContext (layout.tsx:689-718): a
  // CarouselItem sits where the Carousel does.
  content = CardScope(position: position, child: gridBox(css, content));
  final onVisible = view.onVisible;
  if (onVisible != null) {
    content = VisibleOnce(
      onVisible: () => unawaited(onVisible()),
      child: content,
    );
  }
  final label = view.label;
  // TODO(port): `role` (props.role, else "region" with a label) and
  // `aria-roledescription="carousel"` (layout.tsx:696-698).
  return Semantics(
    container: true,
    label: label,
    explicitChildNodes: true,
    child: content,
  );
}

double _gapPx(ContainerCss css) {
  final gap = css.gap;
  if (gap == null) return 8;
  return gap.resolve(fontSize: css.fontSize) ?? 8;
}

class _CarouselTrack extends StatefulWidget {
  const _CarouselTrack({
    required this.node,
    required this.props,
    required this.view,
    required this.children,
    required this.buildChild,
    required this.gap,
  });

  final KitNode node;
  final ComponentProps props;
  final CarouselProps view;
  final List<KitNode> children;
  final ChildWidgetBuilder buildChild;
  final double gap;

  @override
  State<_CarouselTrack> createState() => _CarouselTrackState();
}

class _CarouselTrackState extends State<_CarouselTrack> {
  final ScrollController _controller = ScrollController();

  /// Each slide's key, by its node: a slide that streams in leaves the
  /// others' elements (and their state) where they are.
  final Map<Object, GlobalKey> _keys = {};
  Timer? _debounce;
  bool _canPrev = false;
  bool _canNext = false;
  bool _programmatic = false;
  double? _lastPropIndex;

  /// The track's width once laid out: a slide's maximum (`maxWidth: 100%`,
  /// layout.tsx:148), so its text wraps instead of running on one line.
  double? _viewport;

  GlobalKey _keyOf(int index) =>
      _keys.putIfAbsent(widget.children[index].instanceId, GlobalKey.new);

  bool Function(Object? value)? get _write =>
      valueWriter(widget.node, widget.props, 'activeIndex');

  @override
  void initState() {
    super.initState();
    _controller.addListener(_onScroll);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      _updateArrows();
      _scrollToPropIndex(animate: false);
    });
  }

  @override
  void didUpdateWidget(covariant _CarouselTrack oldWidget) {
    super.didUpdateWidget(oldWidget);
    final live = {for (final child in widget.children) child.instanceId};
    _keys.removeWhere((id, _) => !live.contains(id));
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      _updateArrows();
      _scrollToPropIndex(animate: true);
    });
  }

  @override
  void dispose() {
    _debounce?.cancel();
    _controller
      ..removeListener(_onScroll)
      ..dispose();
    super.dispose();
  }

  void _onScroll() {
    _updateArrows();
    if (_programmatic) return;
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 120), _settle);
  }

  void _updateArrows() {
    if (!_controller.hasClients) return;
    final position = _controller.position;
    // `scrollLeft > 4` and `scrollLeft + clientWidth < scrollWidth - 4`
    // (layout.tsx:598-601).
    final prev = position.pixels > position.minScrollExtent + 4;
    final next = position.pixels < position.maxScrollExtent - 4;
    final viewport = position.hasViewportDimension
        ? position.viewportDimension
        : null;
    if (prev == _canPrev && next == _canNext && viewport == _viewport) return;
    setState(() {
      _canPrev = prev;
      _canNext = next;
      _viewport = viewport;
    });
  }

  Future<void> _settle() async {
    if (!mounted || !_controller.hasClients) return;
    final index = _nearestIndex();
    if (index == null) return;
    final snap = widget.view.snap;
    // TODO(port): snap is CSS scroll-snap upstream (layout.tsx:708, 816):
    // proximity snaps only near a slide's edge, and the padding sits inside
    // the scroller. Here a settle always brings the nearest slide in.
    if (snap != CarouselSnap.none) {
      await _scrollToIndex(index, animate: true);
    }
    _commitIndex(index);
  }

  /// `if (index !== activeIndex) setActiveIndex(index)` (layout.tsx:647):
  /// compared with the prop as it is now, not with the last write.
  void _commitIndex(int index) {
    if (widget.view.activeIndex == index) return;
    _write?.call(index.toDouble());
  }

  int? _nearestIndex() {
    if (!_controller.hasClients || widget.children.isEmpty) return null;
    final origin = _trackOrigin();
    if (origin == null) return null;
    final target = _controller.offset;
    var best = 0;
    var bestDistance = double.infinity;
    for (var i = 0; i < widget.children.length; i++) {
      final offset = _itemOffset(i, origin);
      if (offset == null) continue;
      final distance = (offset - target).abs();
      if (distance < bestDistance) {
        bestDistance = distance;
        best = i;
      }
    }
    return best;
  }

  double? _trackOrigin() {
    final box = context.findRenderObject() as RenderBox?;
    if (box == null || !box.hasSize) return null;
    return box.localToGlobal(Offset.zero).dx;
  }

  double? _itemOffset(int index, double origin) {
    final box = _keyOf(index).currentContext?.findRenderObject() as RenderBox?;
    if (box == null || !box.hasSize) return null;
    return box.localToGlobal(Offset.zero).dx - origin + _controller.offset;
  }

  Future<void> _scrollToIndex(int index, {required bool animate}) async {
    if (!_controller.hasClients ||
        index < 0 ||
        index >= widget.children.length) {
      return;
    }
    final origin = _trackOrigin();
    if (origin == null) return;
    final offset = _itemOffset(index, origin);
    if (offset == null) return;
    final clamped = offset.clamp(
      _controller.position.minScrollExtent,
      _controller.position.maxScrollExtent,
    );
    if ((clamped - _controller.offset).abs() < .5) return;
    _programmatic = true;
    try {
      if (animate) {
        await _controller.animateTo(
          clamped,
          duration: const Duration(milliseconds: 280),
          curve: Curves.easeOut,
        );
      } else {
        _controller.jumpTo(clamped);
      }
    } finally {
      if (mounted) {
        _programmatic = false;
        _updateArrows();
      }
    }
  }

  /// The effect on `activeIndex` (layout.tsx:637-641): it runs when the
  /// value changes, and `scrollTo` does nothing when no slide has that
  /// index (it never clamps, so an empty carousel or a fraction is a no-op).
  void _scrollToPropIndex({required bool animate}) {
    final raw = widget.view.activeIndex;
    if (raw == null || !raw.isFinite) return;
    if (_lastPropIndex == raw && animate) return;
    _lastPropIndex = raw;
    if (raw != raw.truncateToDouble()) return;
    unawaited(_scrollToIndex(raw.toInt(), animate: animate));
  }

  /// An arrow: `scrollTo(Math.max(0, nearest() + direction))`
  /// (layout.tsx:657); the slide it lands nearest is written, as the
  /// scroll's settle would.
  Future<void> _step(int delta) async {
    final next = math.max(0, (_nearestIndex() ?? 0) + delta);
    await _scrollToIndex(next, animate: true);
    if (!mounted) return;
    final landed = _nearestIndex();
    if (landed != null) _commitIndex(landed);
  }

  @override
  Widget build(BuildContext context) {
    final theme = A2uiKitScope.themeOf(context);
    final showArrows = widget.view.showArrows;
    // A horizontal ListView needs a bounded height; the track is sized by
    // its slides, so a Row inside a SingleChildScrollView matches React.
    // Bounce at the ends the way a browser overflow scroller does on
    // trackpads (CopilotKit's carousel); Material's default clamps on web.
    // A Carousel always scrolls, so it is a tab stop (`scrollAttributes
    // (true)`, layout.tsx:695): the one focusable scroll container.
    // TODO(port): slides keep their own height; upstream's flex row
    // stretches them and maps `align`/`justify` (layout.tsx:131-132). An
    // IntrinsicHeight would assert on a slide holding a LayoutBuilder.
    final slideMax = _viewport ?? double.infinity;
    final track = ScrollConfiguration(
      behavior: const _HiddenScrollbarBehavior(),
      child: FocusableScrollBox(
        child: NotificationListener<ScrollMetricsNotification>(
          // The track's width and length change without a scroll (a
          // resize, a slide streaming in): the arrows and the slides'
          // maximum follow.
          onNotification: (_) {
            _updateArrows();
            return false;
          },
          child: FocusableScrollBox.scrollView(
            axis: Axis.horizontal,
            controller: _controller,
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                for (var i = 0; i < widget.children.length; i++) ...[
                  if (i > 0) SizedBox(width: widget.gap),
                  KeyedSubtree(
                    key: _keyOf(i),
                    child: ConstrainedBox(
                      constraints: BoxConstraints(maxWidth: slideMax),
                      child: KeyedSubtree(
                        key: NodeKey(widget.children[i].instanceId),
                        child: widget.buildChild(widget.children[i]),
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
    if (!showArrows || widget.children.isEmpty) return track;
    return Stack(
      clipBehavior: Clip.none,
      children: [
        track,
        Positioned(
          left: 4,
          top: 0,
          bottom: 0,
          child: Center(
            child: _ArrowButton(
              label: widget.view.previousLabel,
              enabled: _canPrev,
              icon: lucideImport('ChevronLeft', LucideRelease.reactCore),
              theme: theme,
              onPressed: () => unawaited(_step(-1)),
            ),
          ),
        ),
        Positioned(
          right: 4,
          top: 0,
          bottom: 0,
          child: Center(
            child: _ArrowButton(
              label: widget.view.nextLabel,
              enabled: _canNext,
              icon: lucideImport('ChevronRight', LucideRelease.reactCore),
              theme: theme,
              onPressed: () => unawaited(_step(1)),
            ),
          ),
        ),
      ],
    );
  }
}

class _ArrowButton extends StatelessWidget {
  const _ArrowButton({
    required this.label,
    required this.enabled,
    required this.icon,
    required this.theme,
    required this.onPressed,
  });

  final String label;
  final bool enabled;
  final LucideIconNode icon;
  final A2uiKitTheme theme;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final foreground = theme.color(A2uiColorToken.textDefault);
    final fill = theme.color(A2uiColorToken.surfaceElevated);
    final border = theme.color(A2uiColorToken.borderDefault);
    // Semantics stay on the button even while AnimatedOpacity is 0
    // (Opacity hides semantics at 0).
    // A real `<button>` (layout.tsx:652): a tab stop that Enter and Space
    // press while enabled; a disabled one takes no focus or pointer.
    return Semantics(
      button: true,
      enabled: enabled,
      label: label,
      onTap: enabled ? onPressed : null,
      child: ExcludeSemantics(
        child: AnimatedOpacity(
          opacity: enabled ? 1 : 0,
          duration: const Duration(milliseconds: 150),
          child: IgnorePointer(
            ignoring: !enabled,
            child: ExcludeFocus(
              excluding: !enabled,
              child: Activatable(
                onActivate: () {
                  if (enabled) onPressed();
                },
                borderRadius: BorderRadius.circular(9999),
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    color: fill,
                    shape: BoxShape.circle,
                    border: Border.all(color: border),
                    boxShadow: theme.shadow(A2uiShadowToken.sm),
                  ),
                  child: SizedBox(
                    width: 32,
                    height: 32,
                    child: Center(
                      child: LucideGlyph(icon, size: 16, color: foreground),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Hides scrollbars the way CopilotKit's scroller does (`scrollbar-width:
/// none`), and keeps the rubber-band physics even under Material.
class _HiddenScrollbarBehavior extends ScrollBehavior {
  const _HiddenScrollbarBehavior();

  @override
  Widget buildScrollbar(
    BuildContext context,
    Widget child,
    ScrollableDetails details,
  ) => child;

  @override
  ScrollPhysics getScrollPhysics(BuildContext context) =>
      const BouncingScrollPhysics();

  @override
  Set<PointerDeviceKind> get dragDevices => const {
    PointerDeviceKind.touch,
    PointerDeviceKind.mouse,
    PointerDeviceKind.trackpad,
    PointerDeviceKind.stylus,
    PointerDeviceKind.unknown,
  };
}

// PORT STATUS: confidence=medium todos=3 upstream=packages/react-core/src/v2/generative-ui/standard/layout.tsx
