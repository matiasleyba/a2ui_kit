import 'dart:async';

import 'package:a2ui_flutter/a2ui_flutter.dart';
import 'package:a2ui_kit/src/components/standard/inputs/controls.dart';
import 'package:a2ui_kit/src/document/props.g.dart';
import 'package:a2ui_kit/src/foundation/interaction/actions.dart';
import 'package:a2ui_kit/src/foundation/interaction/links.dart';
import 'package:a2ui_kit/src/foundation/node_watch.dart';
import 'package:a2ui_kit/src/foundation/scope.dart';
import 'package:a2ui_kit/src/foundation/text/text_styles.dart';
import 'package:a2ui_kit/src/theme/a2ui_kit_theme.dart';
import 'package:a2ui_kit/src/theme/tokens.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/widgets.dart';

/// The standard `LinkCard`: a preview of a URL (composites.tsx).
///
/// It shows the favicon and domain, the title (two lines) and the
/// description (as many lines as it needs; the card grows with it), and a
/// 96px thumbnail when `image` is set. A click opens `href` in a new tab.
/// When `onClick` is bound the card is a button and the click sends that
/// action instead. Only an http or https `href` opens; `domain` defaults
/// to that URL's host.
///
/// A thumbnail or favicon that fails to load keeps its box and draws
/// nothing in it: Flutter has no broken-image glyph, and both images are
/// decorative (`alt=""`).
Widget buildLinkCard(
  BuildContext context,
  KitNode node,
  ComponentProps props,
  ChildWidgetBuilder buildChild,
) {
  final view = LinkCardProps(props);
  final theme = A2uiKitScope.themeOf(context);
  final href = safeHref(view.href);
  // `href ? hostOf(href) : undefined`, read by truthiness below: "" is no
  // host (composites.tsx:102-103, :122).
  final host = _shown(href == null ? null : hostOf(href));
  final domain = _shown(view.domain) ?? host ?? '';
  final title = view.title ?? '';
  final description = _shown(view.description);
  final radius = theme.radius('xl') ?? 16;
  final name = [
    if (domain.isNotEmpty) domain,
    if (title.isNotEmpty) title,
    ?description,
  ].join(' ');
  final body = _body(
    context,
    theme,
    domain: domain,
    host: host,
    showFavicon: view.favicon && host != null,
    title: title,
    description: description,
    image: _shown(view.image),
  );
  final card = DecoratedBox(
    decoration: BoxDecoration(
      color: theme.color(A2uiColorToken.surface),
      borderRadius: BorderRadius.circular(radius),
      border: Border.all(color: theme.color(A2uiColorToken.borderDefault)),
    ),
    child: Padding(padding: EdgeInsets.all(theme.space(3)), child: body),
  );
  final onClick = view.onClick;
  final Widget framed;
  if (onClick != null) {
    void send() => unawaited(runActionWithArgs(node, props, 'onClick', {}));
    framed = Semantics(
      button: true,
      label: name,
      onTap: send,
      child: ExcludeSemantics(
        child: Activatable(
          onActivate: send,
          borderRadius: BorderRadius.circular(radius),
          child: card,
        ),
      ),
    );
  } else if (href != null) {
    void open() => unawaited(openSafeUrl(context, href));
    framed = Semantics(
      link: true,
      label: name,
      onTap: open,
      child: ExcludeSemantics(
        child: Activatable(
          onActivate: open,
          borderRadius: BorderRadius.circular(radius),
          child: card,
        ),
      ),
    );
  } else {
    framed = card;
  }
  return _FillWidth(child: framed);
}

/// A non-empty string, or null: JavaScript treats `""` as missing.
String? _shown(String? value) => value == null || value.isEmpty ? null : value;

Widget _body(
  BuildContext context,
  A2uiKitTheme theme, {
  required String domain,
  required String? host,
  required bool showFavicon,
  required String title,
  required String? description,
  required String? image,
}) {
  final text = Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    mainAxisSize: MainAxisSize.min,
    spacing: 4,
    children: [
      if (domain.isNotEmpty)
        Row(
          spacing: 6,
          children: [
            if (showFavicon && host != null) FaviconImage(host: host),
            Expanded(
              child: Text(
                domain,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: _style(context, theme, A2uiTextSize.xs, secondary: true),
              ),
            ),
          ],
        ),
      Text(
        title,
        maxLines: 2,
        overflow: TextOverflow.ellipsis,
        style: _style(context, theme, A2uiTextSize.md, weight: FontWeight.w500),
      ),
      if (description != null)
        // Grow with the copy (no line clamp): a long description must
        // raise the card instead of overflowing a fixed-height row.
        Text(
          description,
          style: _style(context, theme, A2uiTextSize.sm, secondary: true),
        ),
    ],
  );
  return Row(
    crossAxisAlignment: CrossAxisAlignment.start,
    spacing: theme.space(3),
    children: [
      Expanded(child: text),
      if (image != null) _Thumbnail(url: image, theme: theme),
    ],
  );
}

TextStyle _style(
  BuildContext context,
  A2uiKitTheme theme,
  A2uiTextSize size, {
  bool secondary = false,
  FontWeight? weight,
}) {
  final (em, lineHeight) = textScale(size);
  return TextStyle(
    fontSize: baseFontSize(context) * em,
    height: lineHeight,
    fontWeight: weight,
    color: theme.color(
      secondary ? A2uiColorToken.textSecondary : A2uiColorToken.textDefault,
    ),
  );
}

class _Thumbnail extends StatelessWidget {
  const _Thumbnail({required this.url, required this.theme});

  final String url;
  final A2uiKitTheme theme;

  @override
  Widget build(BuildContext context) {
    final radius = theme.radius('md') ?? 8;
    return ClipRRect(
      borderRadius: BorderRadius.circular(radius),
      child: Image.network(
        url,
        width: 96,
        height: 96,
        fit: BoxFit.cover,
        excludeFromSemantics: true,
        webHtmlElementStrategy: WebHtmlElementStrategy.fallback,
        errorBuilder: (context, error, stackTrace) =>
            const SizedBox(width: 96, height: 96),
      ),
    );
  }
}

/// Lays the card out at the full available width (`width: 100%`) without a
/// LayoutBuilder, so a grid measuring it does not throw. Height follows the
/// content (a stretched parent must not crush or inflate the inner column).
class _FillWidth extends SingleChildRenderObjectWidget {
  const _FillWidth({required super.child});

  @override
  RenderObject createRenderObject(BuildContext context) => _RenderFillWidth();
}

class _RenderFillWidth extends RenderProxyBox {
  // Same idea as EntityCard's width box: tight width, loose min height so
  // the card sizes to its copy; CssFlex/CssGrid can still measure dry.
  BoxConstraints _inner(BoxConstraints constraints) {
    if (!constraints.hasBoundedWidth) {
      return BoxConstraints(maxHeight: constraints.maxHeight);
    }
    return BoxConstraints(
      minWidth: constraints.maxWidth,
      maxWidth: constraints.maxWidth,
      maxHeight: constraints.maxHeight,
    );
  }

  Size _sizeOf(Size childSize, BoxConstraints constraints) =>
      constraints.constrain(
        Size(
          constraints.hasBoundedWidth ? constraints.maxWidth : childSize.width,
          childSize.height,
        ),
      );

  @override
  void performLayout() {
    final child = this.child;
    if (child == null) {
      size = constraints.smallest;
      return;
    }
    child.layout(_inner(constraints), parentUsesSize: true);
    size = _sizeOf(child.size, constraints);
  }

  @override
  Size computeDryLayout(BoxConstraints constraints) {
    final child = this.child;
    if (child == null) return constraints.smallest;
    return _sizeOf(child.getDryLayout(_inner(constraints)), constraints);
  }

  @override
  double? computeDryBaseline(
    BoxConstraints constraints,
    TextBaseline baseline,
  ) {
    final child = this.child;
    if (child == null) return 0;
    final inner = _inner(constraints);
    return child.getDryBaseline(inner, baseline) ??
        child.getDryLayout(inner).height;
  }

  @override
  double computeMinIntrinsicHeight(double width) =>
      child?.getMinIntrinsicHeight(width) ?? 0;

  @override
  double computeMaxIntrinsicHeight(double width) =>
      child?.getMaxIntrinsicHeight(width) ?? 0;
}

// PORT STATUS: confidence=high todos=0 upstream=packages/react-core/src/v2/generative-ui/standard/composites.tsx
