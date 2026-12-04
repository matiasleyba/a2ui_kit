import 'dart:async';

import 'package:a2ui_flutter/a2ui_flutter.dart';
import 'package:a2ui_kit/src/components/standard/inputs/controls.dart';
import 'package:a2ui_kit/src/document/props.g.dart';
import 'package:a2ui_kit/src/foundation/interaction/links.dart';
import 'package:a2ui_kit/src/foundation/node_watch.dart';
import 'package:a2ui_kit/src/foundation/scope.dart';
import 'package:a2ui_kit/src/foundation/text/text_styles.dart';
import 'package:a2ui_kit/src/theme/a2ui_kit_theme.dart';
import 'package:a2ui_kit/src/theme/tokens.dart';
import 'package:flutter/widgets.dart';

/// The standard `Citation`: an inline source marker (`[1]`) with a source
/// card (composites.tsx).
///
/// Hover opens the card; a click toggles it; a press outside closes it. The
/// card shrinks to its content and never exceeds 280px (favicon and source,
/// title, snippet, "Open source"). Only an http or https `url` gets a link.
/// `label` replaces the number; `source` defaults to the host of `url`.
Widget buildCitation(
  BuildContext context,
  KitNode node,
  ComponentProps props,
  ChildWidgetBuilder buildChild,
) {
  final view = CitationProps(props);
  return _Citation(view: view);
}

class _Citation extends StatefulWidget {
  const _Citation({required this.view});

  final CitationProps view;

  @override
  State<_Citation> createState() => _CitationState();
}

class _CitationState extends State<_Citation> {
  final OverlayPortalController _portal = OverlayPortalController();
  final LayerLink _link = LayerLink();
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

  /// Opens on hover. A short leave delay bridges the gap between the marker
  /// and the overlay card (composites.tsx:249-250 keeps both in one span).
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
    final host = href == null ? null : hostOf(href);
    final sourceText = _shown(_view.source) ?? _shown(host) ?? '';
    final marker = _markerLabel(_view);
    final base = baseFontSize(context);
    // TapRegion group: a press on the marker or the card is inside; a
    // press elsewhere closes (composites.tsx:227-234).
    const group = 'a2ui Citation';
    return OverlayPortal(
      controller: _portal,
      overlayChildBuilder: (context) => CompositedTransformFollower(
        link: _link,
        targetAnchor: Alignment.bottomLeft,
        offset: const Offset(0, 6),
        // The overlay's constraints are the full screen; width/height
        // factors keep the follower as wide and tall as the card only.
        child: Align(
          alignment: Alignment.topLeft,
          widthFactor: 1,
          heightFactor: 1,
          child: TapRegion(
            groupId: group,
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
      ),
      child: CompositedTransformTarget(
        link: _link,
        child: TapRegion(
          groupId: group,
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
      ),
    );
  }
}

/// A non-empty string, or null: JavaScript treats `""` as missing.
String? _shown(String? value) => value == null || value.isEmpty ? null : value;

/// The marker text: `label`, else `String(index)` as JavaScript writes it.
String _markerLabel(CitationProps view) {
  final label = _shown(view.label);
  if (label != null) return label;
  final index = view.index;
  if (index == index.truncateToDouble()) return index.truncate().toString();
  return index.toString();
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
    // `fontSize: ".75em"`, `verticalAlign: "super"` (composites.tsx:261-274).
    final fontSize = base * .75;
    final marker = Semantics(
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
    );
    // Raise the pill like CSS `vertical-align: super` (~0.3em).
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 2),
      child: Transform.translate(
        offset: Offset(0, -fontSize * .3),
        child: marker,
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
    // Cap at 280px (composites.tsx:287). A Column with start alignment
    // shrinks to its widest child; IntrinsicWidth is avoided because a
    // network favicon can report an infinite max-intrinsic width and
    // force the card out to the 280 cap.
    return Semantics(
      container: true,
      explicitChildNodes: true,
      // `role="dialog"` (composites.tsx:280).
      namesRoute: true,
      label: 'Citation',
      // OverlayPortal gives the follower tight full-screen constraints.
      // Align loosens them; ConstrainedBox caps long copy; the inner
      // width/height factors shrink-wrap the painted card to its content
      // (Material Tooltip's pattern).
      child: Align(
        alignment: Alignment.topLeft,
        widthFactor: 1,
        heightFactor: 1,
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 280),
          child: Align(
            alignment: Alignment.topLeft,
            widthFactor: 1,
            heightFactor: 1,
            child: DecoratedBox(
              key: const ValueKey('a2ui Citation card'),
              decoration: BoxDecoration(
                color: theme.color(A2uiColorToken.surfaceElevated),
                borderRadius: BorderRadius.circular(radius),
                border: Border.all(
                  color: theme.color(A2uiColorToken.borderDefault),
                ),
                boxShadow: theme.shadow(A2uiShadowToken.md),
              ),
              child: Padding(
                padding: EdgeInsets.all(theme.space(3)),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  spacing: 4,
                  children: [
                    if (source.isNotEmpty)
                      Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          if (host != null) ...[
                            _Favicon(host: host!),
                            const SizedBox(width: 6),
                          ],
                          Text(source, style: xsStyle),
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
    return Semantics(
      link: true,
      label: 'Open source (opens in a new tab)',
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

class _Favicon extends StatelessWidget {
  const _Favicon({required this.host});

  final String host;

  @override
  Widget build(BuildContext context) => SizedBox(
    width: 16,
    height: 16,
    child: ClipRRect(
      borderRadius: BorderRadius.circular(3),
      child: Image.network(
        faviconSrc(host),
        width: 16,
        height: 16,
        fit: BoxFit.cover,
        excludeFromSemantics: true,
        webHtmlElementStrategy: WebHtmlElementStrategy.fallback,
        errorBuilder: (context, error, stackTrace) => const SizedBox.expand(),
      ),
    ),
  );
}

// PORT STATUS: confidence=high todos=0 upstream=packages/react-core/src/v2/generative-ui/standard/composites.tsx
