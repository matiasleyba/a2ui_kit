import 'package:a2ui_flutter/a2ui_flutter.dart';
import 'package:a2ui_kit/src/components/playground/common.dart';
import 'package:a2ui_kit/src/components/playground/domain/domain_chrome.dart';
import 'package:a2ui_kit/src/document/props.g.dart';
import 'package:a2ui_kit/src/foundation/css/css_color.dart';
import 'package:a2ui_kit/src/foundation/node_watch.dart';
import 'package:a2ui_kit/src/foundation/scope.dart';
import 'package:a2ui_kit/src/theme/playground_tokens.dart';
import 'package:flutter/material.dart';

/// The playground `Avatar`: initials (or an image) beside a name.
///
/// The disc is 24px (`sm`), 32px (`md`, the default) or 40px (`lg`). Its
/// tint is a hue of the name (`hueOf`, `data.tsx`), light or dark with the
/// theme. A `status` is a dot on the disc: positive, warning, or muted.
/// The initials are 12px (14px at `lg`); the name is 13px (14px at `lg`);
/// the subtitle is 11.5px and muted. The disc, the dot and the gaps are
/// fixed pixel sizes: only the text grows with the text scale (RULEBOOK
/// section 6 item 3).
Widget buildAvatar(
  BuildContext context,
  KitNode node,
  ComponentProps props,
  ChildWidgetBuilder buildChild,
) {
  final view = AvatarProps(props);
  final tokens = playgroundTokens(context);
  final dark = A2uiKitScope.themeOf(context).brightness == Brightness.dark;
  final given = view.name;
  final name = (given == null || given.isEmpty) ? 'Unknown' : given;
  final size = view.size ?? A2uiSize.md;
  final hue = avatarHue(name);
  final showText =
      (given != null && given.isNotEmpty) ||
      (view.subtitle != null && view.subtitle!.isNotEmpty);
  return Row(
    mainAxisSize: MainAxisSize.min,
    // Keep the disc top-aligned with the name when the subtitle wraps.
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      _Disc(
        tokens: tokens,
        name: name,
        image: view.image,
        hue: hue,
        dark: dark,
        diameter: _discSize(size),
        // The renderer asks for `text-[10px]` at `sm` (data.tsx:817-821),
        // but shadcn's AvatarFallback keeps `group-data-[size=sm]/avatar:
        // text-xs` beside it (ui/avatar.tsx:51: tailwind-merge drops only
        // a class with the same variants), and that selector,
        // `.x:is(:where(.group\/avatar)[data-size="sm"] *)` in Tailwind
        // 4.3.3 (dist/lib.js, the `group` and `data` variants), is more
        // specific (0,2,0) than `.text-\[10px\]` (0,1,0): 12px.
        fontSize: switch (size) {
          A2uiSize.lg => 14,
          _ => 12,
        },
        status: view.status,
        // AvatarBadge: `size-2`, `size-2.5`, `size-3` (ui/avatar.tsx:62-64).
        badge: switch (size) {
          A2uiSize.sm => 8.0,
          A2uiSize.lg => 12.0,
          _ => 10.0,
        },
      ),
      if (showText) ...[
        // `gap-2.5` (data.tsx:808).
        const SizedBox(width: 10),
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
                  // Role / one-line bio often wraps on narrow cards; keep
                  // wrapping instead of a single ellipsized line.
                  softWrap: true,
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

/// shadcn's Avatar: `size-8`, `data-[size=sm]:size-6`, `data-[size=lg]:
/// size-10` (ui/avatar.tsx:20). The renderer adds `size-11` at `lg`
/// (data.tsx:811), which tailwind-merge keeps beside `data-[size=lg]:
/// size-10` (other variants), and `.data-\[size\=lg\]\:size-10[data-size=
/// "lg"]` (0,2,0) wins over `.size-11` (0,1,0): 40px.
double _discSize(A2uiSize size) => switch (size) {
  A2uiSize.sm => 24,
  A2uiSize.lg => 40,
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
    return SizedBox(
      width: diameter,
      height: diameter,
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          Positioned.fill(
            child: DecoratedBox(
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: fill,
                border: Border.all(color: tokens.line),
                // `ring-2` (data.tsx:878): a fixed 2px.
                boxShadow: ring == null
                    ? null
                    : [BoxShadow(spreadRadius: 2, color: ring!)],
              ),
              child: ClipOval(
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    // `flex items-center justify-center`: the initials'
                    // own box, centred in the disc. They never wrap (one
                    // word): at a large text scale they stay on one line,
                    // still centred, and the disc clips both sides. The
                    // zero minimums matter: an OverflowBox passes the
                    // disc's tight minimum on, and the paragraph then fills
                    // the disc and paints at its top left.
                    OverflowBox(
                      minWidth: 0,
                      minHeight: 0,
                      maxWidth: double.infinity,
                      maxHeight: double.infinity,
                      child: Text(
                        _initials(name),
                        maxLines: 1,
                        softWrap: false,
                        style: playgroundText(
                          fontSize,
                          weight: FontWeight.w500,
                          color: ink,
                        ),
                      ),
                    ),
                    // AvatarImage over AvatarFallback: the initials show
                    // until the image loads, and again when it fails, as
                    // ProfileCard's avatar does (the shared image loader).
                    if (photo != null && photo.isNotEmpty)
                      DomainCover(src: photo, alt: name),
                  ],
                ),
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
    // Fixed pixel sizes (RULEBOOK section 6 item 3): `size-8` discs,
    // `-space-x-1.5` overlap and `hover:-translate-y-0.5` (data.tsx:871-878).
    const diameter = 32.0;
    const step = 26.0;
    const lift = 2.0;
    final width = count == 0 ? 0.0 : diameter + (count - 1) * step;
    return SizedBox(
      width: width,
      height: diameter + 2,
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
                    BoxShadow(spreadRadius: 2, color: widget.tokens.surface),
                  ],
                ),
                child: SizedBox(
                  width: diameter,
                  height: diameter,
                  // One line, centred, as `+N` lays out in CSS (zero
                  // minimums: see the initials above).
                  child: OverflowBox(
                    minWidth: 0,
                    minHeight: 0,
                    maxWidth: double.infinity,
                    maxHeight: double.infinity,
                    child: Text(
                      '+${widget.extra}',
                      maxLines: 1,
                      softWrap: false,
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
