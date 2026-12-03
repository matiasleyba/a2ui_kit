import 'package:a2ui_flutter/a2ui_flutter.dart';
import 'package:a2ui_kit/src/components/playground/common.dart';
import 'package:a2ui_kit/src/document/props.g.dart';
import 'package:a2ui_kit/src/foundation/css/css_color.dart';
import 'package:a2ui_kit/src/foundation/node_watch.dart';
import 'package:a2ui_kit/src/foundation/scope.dart';
import 'package:a2ui_kit/src/theme/playground_tokens.dart';
import 'package:flutter/material.dart';

/// The playground `Avatar`: initials (or an image) beside a name.
///
/// The disc is 24px (`sm`), 32px (`md`, the default) or 44px (`lg`). Its
/// tint is a hue of the name (`hueOf`, `data.tsx`), light or dark with the
/// theme. A `status` is a dot on the disc: positive, warning, or muted.
/// The name is 13px (14px at `lg`); the subtitle is 11.5px and muted.
Widget buildAvatar(
  BuildContext context,
  KitNode node,
  ComponentProps props,
  ChildWidgetBuilder buildChild,
) {
  final view = AvatarProps(props);
  final tokens = playgroundTokens(context);
  final dark = A2uiKitScope.themeOf(context).brightness == Brightness.dark;
  final scale = MediaQuery.textScalerOf(context).scale(1);
  final given = view.name;
  final name = (given == null || given.isEmpty) ? 'Unknown' : given;
  final size = view.size ?? A2uiSize.md;
  final hue = avatarHue(name);
  // The disc and the status grow with the text scale so the initials stay
  // inside the circle (Text scales; a fixed disc would clip them).
  final disc = _discSize(size) * scale;
  final showText =
      (given != null && given.isNotEmpty) ||
      (view.subtitle != null && view.subtitle!.isNotEmpty);
  return Row(
    mainAxisSize: MainAxisSize.min,
    children: [
      _Disc(
        tokens: tokens,
        name: name,
        image: view.image,
        hue: hue,
        dark: dark,
        diameter: disc,
        fontSize: switch (size) {
          A2uiSize.lg => 14,
          A2uiSize.sm => 10,
          _ => 12,
        },
        status: view.status,
        badge:
            (switch (size) {
              A2uiSize.sm => 8.0,
              A2uiSize.lg => 12.0,
              _ => 10.0,
            }) *
            scale,
      ),
      if (showText) ...[
        SizedBox(width: 10 * scale),
        Flexible(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                name,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: playgroundText(
                  size == A2uiSize.lg ? 14 : 13,
                  weight: FontWeight.w500,
                  color: tokens.foreground,
                ),
              ),
              if (view.subtitle != null && view.subtitle!.isNotEmpty)
                Text(
                  view.subtitle!,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: playgroundText(11.5, color: tokens.mutedForeground),
                ),
            ],
          ),
        ),
      ],
    ],
  );
}

/// The playground `AvatarGroup`: overlapping discs, then `+N`, then a label.
///
/// At most [AvatarGroupProps.max] people are drawn (5 when unset, and never
/// fewer than one). Each disc is 32px with a 2px ring in the surface colour,
/// overlapping the previous by 6px. A name shows in a tooltip. The overflow
/// count and [AvatarGroupProps.label] use the theme's muted text.
Widget buildAvatarGroup(
  BuildContext context,
  KitNode node,
  ComponentProps props,
  ChildWidgetBuilder buildChild,
) {
  final view = AvatarGroupProps(props);
  final tokens = playgroundTokens(context);
  final dark = A2uiKitScope.themeOf(context).brightness == Brightness.dark;
  final people = <({String name, String? image})>[
    for (final raw in view.people)
      if (raw is Map)
        (
          name: _personName(raw['name']),
          image: raw['image'] is String ? raw['image'] as String : null,
        ),
  ];
  final max = _groupMax(view.max);
  final shown = people.take(max).toList();
  final extra = people.length - shown.length;
  final label = view.label;
  return Row(
    mainAxisSize: MainAxisSize.min,
    children: [
      _Stack(tokens: tokens, dark: dark, people: shown, extra: extra),
      if (label != null && label.isNotEmpty) ...[
        const SizedBox(width: 12),
        Flexible(
          child: Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: playgroundText(12.5, color: tokens.mutedForeground),
          ),
        ),
      ],
    ],
  );
}

/// `hueOf` (`data.tsx`): a stable hue in 0–359 from [name]'s code units.
int avatarHue(String name) {
  var hue = 0;
  for (final unit in name.codeUnits) {
    hue = (hue * 31 + unit) % 360;
  }
  return hue;
}

double _discSize(A2uiSize size) => switch (size) {
  A2uiSize.sm => 24,
  A2uiSize.lg => 44,
  _ => 32,
};

int _groupMax(double? max) {
  if (max == null) return 5;
  final truncated = max.isFinite ? max.truncate() : 1;
  return truncated < 1 ? 1 : truncated;
}

String _personName(Object? name) {
  final text = playgroundString(name);
  return text.isEmpty ? 'Guest' : text;
}

String _initials(String name) {
  final parts = name
      .trim()
      .split(RegExp(r'\s+'))
      .where((part) => part.isNotEmpty)
      .toList();
  if (parts.isEmpty) return '?';
  final first = parts.first[0];
  final last = parts.length > 1 ? parts.last[0] : '';
  final text = '$first$last'.toUpperCase();
  return text.isEmpty ? '?' : text;
}

/// Fill and ink of `.a2-avatar-tint` (`renderers.css`) at [hue].
(Color fill, Color ink) _tint(int hue, {required bool dark}) {
  final turn = hue.toDouble();
  return dark
      ? (oklch(.32, .06, turn), oklch(.9, .06, turn))
      : (oklch(.93, .045, turn), oklch(.42, .1, turn));
}

class _Disc extends StatelessWidget {
  const _Disc({
    required this.tokens,
    required this.name,
    required this.image,
    required this.hue,
    required this.dark,
    required this.diameter,
    required this.fontSize,
    required this.status,
    required this.badge,
    this.ring,
  });

  final A2uiPlaygroundTokens tokens;
  final String name;
  final String? image;
  final int hue;
  final bool dark;
  final double diameter;
  final double fontSize;
  final AvatarStatus? status;
  final double badge;
  final Color? ring;

  @override
  Widget build(BuildContext context) {
    final (fill, ink) = _tint(hue, dark: dark);
    final photo = image;
    final scale = MediaQuery.textScalerOf(context).scale(1);
    return SizedBox(
      width: diameter,
      height: diameter,
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          DecoratedBox(
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: fill,
              border: Border.all(color: tokens.line),
              boxShadow: ring == null
                  ? null
                  : [BoxShadow(spreadRadius: 2 * scale, color: ring!)],
            ),
            child: ClipOval(
              child: Stack(
                fit: StackFit.expand,
                children: [
                  Center(
                    child: Text(
                      _initials(name),
                      style: playgroundText(
                        fontSize,
                        weight: FontWeight.w500,
                        color: ink,
                      ),
                    ),
                  ),
                  if (photo != null && photo.isNotEmpty)
                    Image.network(
                      photo,
                      fit: BoxFit.cover,
                      excludeFromSemantics: true,
                      errorBuilder: (context, error, stack) =>
                          const SizedBox.shrink(),
                    ),
                ],
              ),
            ),
          ),
          if (status != null)
            Positioned(
              right: 0,
              bottom: 0,
              child: Semantics(
                label: status!.wire,
                child: Container(
                  width: badge,
                  height: badge,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: switch (status!) {
                      AvatarStatus.online => tokens.toneColor(
                        A2uiTone.positive,
                      ),
                      AvatarStatus.away => tokens.toneColor(A2uiTone.warning),
                      AvatarStatus.offline => tokens.mutedForeground.withValues(
                        alpha: tokens.mutedForeground.a * .6,
                      ),
                    },
                    border: Border.all(
                      color: ring ?? tokens.surface,
                      width: 2,
                      strokeAlign: BorderSide.strokeAlignOutside,
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _Stack extends StatefulWidget {
  const _Stack({
    required this.tokens,
    required this.dark,
    required this.people,
    required this.extra,
  });

  final A2uiPlaygroundTokens tokens;
  final bool dark;
  final List<({String name, String? image})> people;
  final int extra;

  @override
  State<_Stack> createState() => _StackState();
}

class _StackState extends State<_Stack> {
  int? _hover;

  @override
  Widget build(BuildContext context) {
    final count = widget.people.length + (widget.extra > 0 ? 1 : 0);
    final scale = MediaQuery.textScalerOf(context).scale(1);
    final diameter = 32.0 * scale;
    final step = 26.0 * scale;
    final lift = 2.0 * scale;
    final width = count == 0 ? 0.0 : diameter + (count - 1) * step;
    return SizedBox(
      width: width,
      height: diameter + 2 * scale,
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          for (var i = 0; i < widget.people.length; i++)
            Positioned(
              left: i * step,
              top: _hover == i ? -lift : 0,
              child: MouseRegion(
                onEnter: (_) => setState(() => _hover = i),
                onExit: (_) => setState(() => _hover = null),
                child: Tooltip(
                  message: widget.people[i].name,
                  waitDuration: const Duration(milliseconds: 120),
                  child: _Disc(
                    tokens: widget.tokens,
                    name: widget.people[i].name,
                    image: widget.people[i].image,
                    hue: avatarHue(widget.people[i].name),
                    dark: widget.dark,
                    diameter: diameter,
                    fontSize: 11,
                    status: null,
                    badge: 0,
                    ring: widget.tokens.surface,
                  ),
                ),
              ),
            ),
          if (widget.extra > 0)
            Positioned(
              left: widget.people.length * step,
              child: DecoratedBox(
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: widget.tokens.secondary,
                  boxShadow: [
                    BoxShadow(
                      spreadRadius: 2 * scale,
                      color: widget.tokens.surface,
                    ),
                  ],
                ),
                child: SizedBox(
                  width: diameter,
                  height: diameter,
                  child: Center(
                    child: Text(
                      '+${widget.extra}',
                      style: playgroundText(
                        11,
                        weight: FontWeight.w500,
                        color: widget.tokens.mutedForeground,
                        tabular: true,
                      ),
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

// PORT STATUS: confidence=high todos=0 upstream=examples/showcases/a2ui-playground/src/a2ui/catalog/renderers/data.tsx
