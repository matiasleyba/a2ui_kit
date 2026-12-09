import 'dart:async';

import 'package:a2ui_flutter/a2ui_flutter.dart';
import 'package:a2ui_kit/src/components/playground/common.dart';
import 'package:a2ui_kit/src/components/playground/domain/domain_chrome.dart';
import 'package:a2ui_kit/src/components/standard/inputs/controls.dart';
import 'package:a2ui_kit/src/document/props.g.dart';
import 'package:a2ui_kit/src/foundation/css/css_color.dart';
import 'package:a2ui_kit/src/foundation/icons/lucide.dart';
import 'package:a2ui_kit/src/foundation/layout/render_css_grid.dart';
import 'package:a2ui_kit/src/foundation/node_watch.dart';
import 'package:a2ui_kit/src/theme/playground_tokens.dart';
import 'package:flutter/widgets.dart';

/// The playground `ProfileCard`: a person, with a banner, avatar, role,
/// tags, up to four stats and contact links.
///
/// The avatar is the image, or the initials of the first two words. Email
/// is a mailto link, the phone a tel link of its digits and `+`, and the
/// website opens with https added when it has no scheme. Props may be
/// data bindings.
Widget buildProfileCard(
  BuildContext context,
  KitNode node,
  ComponentProps props,
  ChildWidgetBuilder buildChild,
) {
  final view = ProfileCardProps(props);
  final tokens = playgroundTokens(context);
  final dark = domainDark(context);
  final tags = domainStrings(view.tags);
  final stats = [
    for (final raw in view.stats)
      if (_stat(raw) case final (String, String) stat) stat,
  ].take(4).toList();
  final contacts = [
    if (view.email case final String email when email.isNotEmpty)
      _Contact('Mail', email, 'mailto:$email'),
    if (view.phone case final String phone when phone.isNotEmpty)
      _Contact(
        'Phone',
        phone,
        'tel:${phone.replaceAll(RegExp(r'[^\d+]'), '')}',
      ),
    if (view.website case final String site when site.isNotEmpty)
      _Contact(
        'Globe',
        site.replaceFirst(RegExp('^https?://'), ''),
        RegExp('^https?:').hasMatch(site) ? site : 'https://$site',
      ),
  ];
  final (begin, end) = domainGradientAngle(120);
  final banner = dark
      ? [oklch(.42, .14, 292), oklch(.32, .09, 250), oklch(.25, .04, 285)]
      : [oklch(.8, .1, 292), oklch(.87, .06, 250), oklch(.95, .015, 285)];
  final name = view.name ?? '';
  final role = view.role;
  final company = view.company;
  return domainCard(
    tokens: tokens,
    child: Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SizedBox(
          height: 64,
          child: DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: begin,
                end: end,
                colors: banner,
                stops: const [0, .55, 1],
              ),
            ),
            child: const DecoratedBox(
              decoration: BoxDecoration(
                gradient: RadialGradient(
                  center: Alignment(.6, -1.4),
                  radius: .9,
                  colors: [Color(0x2effffff), Color(0x00ffffff)],
                  stops: [0, .55],
                ),
              ),
            ),
          ),
        ),
        DomainPullUp(
          by: 32,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Official: `-mt-8 flex items-end justify-between gap-3`.
                Row(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  spacing: 12,
                  children: [
                    _Avatar(
                      src: view.avatar,
                      name: name,
                      ring: tokens.surface,
                      tokens: tokens,
                      dark: dark,
                    ),
                    if (view.location case final String location
                        when location.isNotEmpty)
                      Expanded(
                        child: Padding(
                          padding: const EdgeInsets.only(bottom: 4),
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.end,
                            spacing: 4,
                            children: [
                              LucideGlyph(
                                lucideImport(
                                  'MapPin',
                                  LucideRelease.playground,
                                ),
                                size: 12,
                                color: tokens.mutedForeground,
                              ),
                              Flexible(
                                child: Text(
                                  location,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  textAlign: TextAlign.end,
                                  style: playgroundText(
                                    11.5,
                                    color: tokens.mutedForeground,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                  ],
                ),
                const SizedBox(height: 10),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: playgroundText(
                        16,
                        weight: FontWeight.w600,
                        trackingEm: -.025,
                        color: tokens.foreground,
                      ),
                    ),
                    if ((role != null && role.isNotEmpty) ||
                        (company != null && company.isNotEmpty))
                      _RoleLine(role: role, company: company, tokens: tokens),
                    if (view.bio case final String bio when bio.isNotEmpty)
                      Padding(
                        padding: const EdgeInsets.only(top: 10),
                        child: Text(
                          bio,
                          style: playgroundText(
                            13,
                            height: 1.625,
                            color: tokens.foreground.withValues(alpha: .8),
                          ),
                        ),
                      ),
                    if (tags.isNotEmpty)
                      Padding(
                        padding: const EdgeInsets.only(top: 12),
                        child: Wrap(
                          spacing: 6,
                          runSpacing: 6,
                          children: [
                            for (final tag in tags)
                              DomainChip(text: tag, tokens: tokens),
                          ],
                        ),
                      ),
                    if (stats.isNotEmpty)
                      Padding(
                        padding: const EdgeInsets.only(top: 14),
                        // Official stats: border + gap-px grid on --a2-line.
                        // Clip only the inner grid (radius 9) so the 10px
                        // border corners are not cut by clipBehavior.
                        child: Container(
                          decoration: BoxDecoration(
                            border: Border.all(color: tokens.line),
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: ClipRRect(
                            borderRadius: BorderRadius.circular(9),
                            child: ColoredBox(
                              color: tokens.line,
                              child: CssGrid(
                                columns: GridColumns.tracks([
                                  for (var i = 0; i < stats.length; i++)
                                    const GridTrack(fraction: 1),
                                ]),
                                columnGap: 1,
                                children: [
                                  for (final stat in stats)
                                    ColoredBox(
                                      color: tokens.surface,
                                      child: Padding(
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: 8,
                                          vertical: 10,
                                        ),
                                        child: Column(
                                          children: [
                                            Text(
                                              stat.$2,
                                              style: playgroundText(
                                                15,
                                                weight: FontWeight.w600,
                                                trackingEm: -.025,
                                                tabular: true,
                                                color: tokens.foreground,
                                              ),
                                            ),
                                            Text(
                                              stat.$1,
                                              maxLines: 1,
                                              overflow: TextOverflow.ellipsis,
                                              style: playgroundText(
                                                11,
                                                color: tokens.mutedForeground,
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                    ),
                                ],
                              ),
                            ),
                          ),
                        ),
                      ),
                    if (contacts.isNotEmpty)
                      Padding(
                        padding: const EdgeInsets.only(top: 14),
                        child: Column(
                          spacing: 2,
                          children: [
                            for (final contact in contacts)
                              _ContactRow(contact: contact, tokens: tokens),
                          ],
                        ),
                      ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ],
    ),
  );
}

(String, String)? _stat(Object? raw) {
  final map = domainMap(raw);
  if (map == null) return null;
  final label = domainString(map['label']);
  if (label == null || label.isEmpty) return null;
  return (label, playgroundString(map['value']));
}

class _Contact {
  const _Contact(this.icon, this.value, this.href);

  final String icon;
  final String value;
  final String href;
}

/// The avatar's diameter in logical pixels.
const double _avatarSize = 64;

class _Avatar extends StatelessWidget {
  const _Avatar({
    required this.src,
    required this.name,
    required this.ring,
    required this.tokens,
    required this.dark,
  });

  final String? src;
  final String name;
  final Color ring;
  final A2uiPlaygroundTokens tokens;
  final bool dark;

  @override
  Widget build(BuildContext context) {
    final accent = kitAccent(tokens);
    final fallback = kitAccentInk(accent, dark: dark);
    return Container(
      width: _avatarSize,
      height: _avatarSize,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        boxShadow: [BoxShadow(spreadRadius: 4, color: ring)],
      ),
      clipBehavior: Clip.antiAlias,
      child: ColoredBox(
        color: accent.withValues(alpha: .2),
        child: Stack(
          fit: StackFit.expand,
          children: [
            Center(
              child: Text(
                domainInitials(name),
                style: playgroundText(
                  18,
                  weight: FontWeight.w600,
                  color: fallback,
                ),
              ),
            ),
            if (src != null && src!.isNotEmpty)
              DomainCover(
                src: src!,
                alt: name,
                decodeBox: const Size.square(_avatarSize),
              ),
          ],
        ),
      ),
    );
  }
}

class _RoleLine extends StatelessWidget {
  const _RoleLine({
    required this.role,
    required this.company,
    required this.tokens,
  });

  final String? role;
  final String? company;
  final A2uiPlaygroundTokens tokens;

  @override
  Widget build(BuildContext context) {
    final hasRole = role != null && role!.isNotEmpty;
    final hasCompany = company != null && company!.isNotEmpty;
    final muted = playgroundText(12.5, color: tokens.mutedForeground);
    return Row(
      spacing: 4,
      children: [
        if (hasRole)
          Flexible(
            child: Text(
              role!,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: muted,
            ),
          ),
        if (hasRole && hasCompany)
          Text(
            'at',
            style: muted.copyWith(
              color: tokens.mutedForeground.withValues(alpha: .5),
            ),
          ),
        if (hasCompany)
          Flexible(
            child: Row(
              spacing: 4,
              children: [
                LucideGlyph(
                  lucideImport('Building2', LucideRelease.playground),
                  size: 12,
                  color: tokens.foreground.withValues(alpha: .85),
                ),
                Flexible(
                  child: Text(
                    company!,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: playgroundText(
                      12.5,
                      weight: FontWeight.w500,
                      color: tokens.foreground.withValues(alpha: .85),
                    ),
                  ),
                ),
              ],
            ),
          ),
      ],
    );
  }
}

class _ContactRow extends StatefulWidget {
  const _ContactRow({required this.contact, required this.tokens});

  final _Contact contact;
  final A2uiPlaygroundTokens tokens;

  @override
  State<_ContactRow> createState() => _ContactRowState();
}

class _ContactRowState extends State<_ContactRow> {
  bool _hover = false;

  @override
  Widget build(BuildContext context) {
    final tokens = widget.tokens;
    final contact = widget.contact;
    final dark = domainDark(context);
    final ink = dark ? const Color(0xffffffff) : const Color(0xff000000);
    // Official: `hover:bg-black/[0.04] … hover:text-foreground`.
    final text = _hover ? tokens.foreground : tokens.mutedForeground;
    return Semantics(
      link: true,
      child: MouseRegion(
        cursor: SystemMouseCursors.click,
        onEnter: (_) => setState(() => _hover = true),
        onExit: (_) => setState(() => _hover = false),
        child: Activatable(
          borderRadius: BorderRadius.circular(8),
          onActivate: () => unawaited(domainOpen(context, contact.href)),
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 150),
            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 6),
            decoration: BoxDecoration(
              color: _hover ? ink.withValues(alpha: .04) : null,
              borderRadius: BorderRadius.circular(8),
            ),
            child: Row(
              spacing: 10,
              children: [
                Container(
                  width: 24,
                  height: 24,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: ink.withValues(alpha: .05),
                    borderRadius: BorderRadius.circular(6),
                  ),
                  child: LucideGlyph(
                    lucideImport(contact.icon, LucideRelease.playground),
                    size: 14,
                    color: text,
                  ),
                ),
                Expanded(
                  child: Text(
                    contact.value,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: playgroundText(12.5, color: text),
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

// PORT STATUS: confidence=high todos=0 upstream=examples/showcases/a2ui-playground/src/a2ui/catalog/renderers/domain.tsx
