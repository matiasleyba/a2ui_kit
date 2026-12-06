import 'dart:async';
import 'dart:math' as math;

import 'package:a2ui_flutter/a2ui_flutter.dart';
import 'package:a2ui_kit/src/components/standard/inputs/controls.dart';
import 'package:a2ui_kit/src/components/standard/layout/flex_container.dart';
import 'package:a2ui_kit/src/document/props.g.dart';
import 'package:a2ui_kit/src/foundation/interaction/links.dart';
import 'package:a2ui_kit/src/foundation/node_watch.dart';
import 'package:a2ui_kit/src/foundation/scope.dart';
import 'package:a2ui_kit/src/foundation/text/text_styles.dart';
import 'package:a2ui_kit/src/functions/calc.dart';
import 'package:a2ui_kit/src/theme/a2ui_kit_theme.dart';
import 'package:a2ui_kit/src/theme/tokens.dart';
import 'package:flutter/widgets.dart';

/// The standard `Citation`: an inline source marker (`[1]`) with a source
/// card (composites.tsx:223-340).
///
/// Hover opens the card; a click toggles it; a press outside closes it. The
/// card is 280px wide (favicon and source, title, snippet, "Open source")
/// and sits 6px below the marker, moved left or above where the screen
/// would cut it. Only an http, https or mailto `url` gets a link. `label`
/// replaces the number; `source` defaults to the host of `url`.
Widget buildCitation(
  BuildContext context,
  KitNode node,
  ComponentProps props,
  ChildWidgetBuilder buildChild,
) {
  final view = CitationProps(props);
  return _Citation(view: view);
}

/// The card's width (`width: 280`, composites.tsx:287), border included.
const double _cardWidth = 280;

/// The gap between the marker and the card (`marginTop: 6`,
/// composites.tsx:286).
const double _cardGap = 6;

class _Citation extends StatefulWidget {
  const _Citation({required this.view});

  final CitationProps view;

  @override
  State<_Citation> createState() => _CitationState();
}

class _CitationState extends State<_Citation> {
  final OverlayPortalController _portal = OverlayPortalController();

  /// This Citation's own tap region: a press on another Citation's marker
  /// or card is outside this one and closes it (composites.tsx:227-234
  /// checks this root only).
  final Object _group = Object();
  bool _open = false;
  Timer? _hoverLeave;

  CitationProps get _view => widget.view;

  void _setOpen(bool open) {
    if (_open == open) return;
    setState(() => _open = open);
    if (open) {
      if (!_portal.isShowing) _portal.show();
    } else if (_portal.isShowing) {
      _portal.hide();
    }
  }

  void _toggle() {
    _hoverLeave?.cancel();
    _hoverLeave = null;
    _setOpen(!_open);
  }

  /// Opens on hover. A short leave delay bridges the 6px gap between the
  /// marker and the card (inventory INV-361).
  void _hoverEnter() {
    _hoverLeave?.cancel();
    _hoverLeave = null;
    _setOpen(true);
  }

  void _hoverExit() {
    _hoverLeave?.cancel();
    _hoverLeave = Timer(const Duration(milliseconds: 120), () {
      if (!mounted) return;
      _setOpen(false);
    });
  }

  @override
  void dispose() {
    _hoverLeave?.cancel();
    if (_portal.isShowing) _portal.hide();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = A2uiKitScope.themeOf(context);
    final href = safeHref(_view.url);
    final host = href == null ? null : _shown(hostOf(href));
    final sourceText = _shown(_view.source) ?? host ?? '';
    final marker = _shown(_view.label) ?? jsNumberString(_view.index);
    final base = baseFontSize(context);
    // The card goes in the nearest Overlay, placed from the marker's box
    // each frame (inventory INV-360).
    return OverlayPortal.overlayChildLayoutBuilder(
      controller: _portal,
      overlayChildBuilder: (context, info) => CustomSingleChildLayout(
        delegate: _CardPlacement(
          MatrixUtils.transformRect(
            info.childPaintTransform,
            Offset.zero & info.childSize,
          ),
        ),
        child: TapRegion(
          groupId: _group,
          child: MouseRegion(
            onEnter: (_) => _hoverEnter(),
            onExit: (_) => _hoverExit(),
            child: _Card(
              theme: theme,
              base: base,
              source: sourceText,
              host: host,
              title: _shown(_view.title),
              snippet: _shown(_view.snippet),
              href: href,
            ),
          ),
        ),
      ),
      child: TapRegion(
        groupId: _group,
        onTapOutside: (_) {
          _hoverLeave?.cancel();
          _hoverLeave = null;
          _setOpen(false);
        },
        child: MouseRegion(
          onEnter: (_) => _hoverEnter(),
          onExit: (_) => _hoverExit(),
          child: _Marker(
            label: marker,
            open: _open,
            onPressed: _toggle,
            theme: theme,
            base: base,
          ),
        ),
      ),
    );
  }
}

/// A non-empty string, or null: JavaScript treats `""` as missing.
String? _shown(String? value) => value == null || value.isEmpty ? null : value;

/// Places the card below the marker's left edge (`top: 100%`, `left: 0`,
/// `marginTop: 6`, composites.tsx:282-286). Where the overlay would cut
/// it, the card moves left to the overlay's edge, and above the marker
/// when there is room there; a browser would let the page scroll to it
/// instead (inventory INV-360).
class _CardPlacement extends SingleChildLayoutDelegate {
  _CardPlacement(this.marker);

  /// The marker's box in the overlay's coordinates.
  final Rect marker;

  @override
  BoxConstraints getConstraintsForChild(BoxConstraints constraints) =>
      constraints.loosen();

  @override
  Offset getPositionForChild(Size size, Size childSize) {
    final x = math.min(marker.left, size.width - childSize.width);
    var y = marker.bottom + _cardGap;
    if (y + childSize.height > size.height) {
      final above = marker.top - _cardGap - childSize.height;
      y = above >= 0 ? above : math.min(y, size.height - childSize.height);
    }
    return Offset(x < 0 ? 0 : x, y < 0 ? 0 : y);
  }

  @override
  bool shouldRelayout(_CardPlacement oldDelegate) =>
      marker != oldDelegate.marker;
}

class _Marker extends StatelessWidget {
  const _Marker({
    required this.label,
    required this.open,
    required this.onPressed,
    required this.theme,
    required this.base,
  });

  final String label;
  final bool open;
  final VoidCallback onPressed;
  final A2uiKitTheme theme;
  final double base;

  @override
  Widget build(BuildContext context) {
    // `fontSize: ".75em"`, `padding: "2px 6px"`, `margin: "0 2px"`
    // (composites.tsx:261-274). Its `verticalAlign: "super"` is on a flex
    // item of the `inline-flex` span, where vertical-align does nothing
    // (CSS Flexbox 1 §3): the pill sits on the line, not raised.
    final fontSize = base * .75;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 2),
      child: Semantics(
        button: true,
        label: 'Source $label',
        expanded: open,
        onTap: onPressed,
        child: ExcludeSemantics(
          child: Activatable(
            onActivate: onPressed,
            borderRadius: BorderRadius.circular(9999),
            child: DecoratedBox(
              decoration: BoxDecoration(
                color: theme.color(A2uiColorToken.surfaceSecondary),
                borderRadius: BorderRadius.circular(9999),
              ),
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                child: Text(
                  label,
                  style: TextStyle(
                    fontSize: fontSize,
                    height: 1,
                    fontWeight: FontWeight.w500,
                    color: theme.color(A2uiColorToken.textSecondary),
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

class _Card extends StatelessWidget {
  const _Card({
    required this.theme,
    required this.base,
    required this.source,
    required this.host,
    required this.title,
    required this.snippet,
    required this.href,
  });

  final A2uiKitTheme theme;
  final double base;
  final String source;
  final String? host;
  final String? title;
  final String? snippet;
  final String? href;

  @override
  Widget build(BuildContext context) {
    final (xsEm, xsHeight) = textScale(A2uiTextSize.xs);
    final (smEm, smHeight) = textScale(A2uiTextSize.sm);
    final radius = theme.radius('lg') ?? 12;
    final xsStyle = TextStyle(
      fontSize: base * xsEm,
      height: xsHeight,
      color: theme.color(A2uiColorToken.textSecondary),
    );
    // `role="dialog"` with no name (composites.tsx:280).
    return withRole(
      'dialog',
      SizedBox(
        key: const ValueKey('a2ui Citation card'),
        width: _cardWidth,
        child: DecoratedBox(
          decoration: BoxDecoration(
            color: theme.color(A2uiColorToken.surfaceElevated),
            borderRadius: BorderRadius.circular(radius),
            border: Border.all(
              color: theme.color(A2uiColorToken.borderDefault),
            ),
            boxShadow: theme.shadow(A2uiShadowToken.md),
          ),
          // Taller than the overlay (a long snippet at a large text
          // scale), the card scrolls inside: the overlay can't scroll the
          // page to it as a browser does (inventory INV-360).
          child: SingleChildScrollView(
            padding: EdgeInsets.all(theme.space(3)),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              spacing: 4,
              children: [
                if (source.isNotEmpty)
                  // `display: flex`, `alignItems: center`, `gap: 6`
                  // (composites.tsx:298-306): a long source wraps.
                  Row(
                    spacing: 6,
                    children: [
                      if (host != null) FaviconImage(host: host!),
                      Flexible(child: Text(source, style: xsStyle)),
                    ],
                  ),
                if (title != null)
                  Text(
                    title!,
                    style: TextStyle(
                      fontSize: base * smEm,
                      height: smHeight,
                      fontWeight: FontWeight.w500,
                      color: theme.color(A2uiColorToken.textDefault),
                    ),
                  ),
                if (snippet != null)
                  Text(
                    snippet!,
                    style: TextStyle(
                      fontSize: base * smEm,
                      height: smHeight,
                      color: theme.color(A2uiColorToken.textSecondary),
                    ),
                  ),
                if (href != null)
                  _OpenSource(href: href!, theme: theme, base: base),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _OpenSource extends StatelessWidget {
  const _OpenSource({
    required this.href,
    required this.theme,
    required this.base,
  });

  final String href;
  final A2uiKitTheme theme;
  final double base;

  @override
  Widget build(BuildContext context) {
    final (xsEm, xsHeight) = textScale(A2uiTextSize.xs);
    void open() => unawaited(openSafeUrl(context, href));
    // A plain `<a target="_blank">` (composites.tsx:330-336): its name is
    // its text.
    return Semantics(
      link: true,
      label: 'Open source',
      onTap: open,
      child: ExcludeSemantics(
        child: Activatable(
          onActivate: open,
          borderRadius: BorderRadius.circular(2),
          child: Text(
            'Open source',
            style: TextStyle(
              fontSize: base * xsEm,
              height: xsHeight,
              color: theme.color(A2uiColorToken.textInfo),
            ),
          ),
        ),
      ),
    );
  }
}

// PORT STATUS: confidence=high todos=0 upstream=packages/react-core/src/v2/generative-ui/standard/composites.tsx
