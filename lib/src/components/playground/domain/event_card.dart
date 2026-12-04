import 'dart:async';

import 'package:a2ui_flutter/a2ui_flutter.dart';
import 'package:a2ui_kit/src/components/playground/common.dart';
import 'package:a2ui_kit/src/components/playground/domain/domain_chrome.dart';
import 'package:a2ui_kit/src/document/props.g.dart';
import 'package:a2ui_kit/src/foundation/css/css_color.dart';
import 'package:a2ui_kit/src/foundation/format/chart_format.dart';
import 'package:a2ui_kit/src/foundation/icons/lucide.dart';
import 'package:a2ui_kit/src/foundation/node_watch.dart';
import 'package:a2ui_kit/src/foundation/scope.dart';
import 'package:a2ui_kit/src/theme/playground_tokens.dart';
import 'package:a2ui_kit/src/theme/shadows.dart';
import 'package:a2ui_kit/src/theme/tokens.dart';
import 'package:flutter/widgets.dart';

/// The playground `EventCard`: a date block, the event, and an RSVP.
///
/// `date` of the form `YYYY-MM-DD` is that local day; an ISO timestamp and
/// `Nov 14, 2026` parse too. Anything else leaves the date block as "Date"
/// and shows the text beside the time. The image hides when it fails. The
/// button is `actionLabel`, or "RSVP", and only when `onAction` is bound.
/// It sends that action with no arguments. Props may be data bindings.
Widget buildEventCard(
  BuildContext context,
  KitNode node,
  ComponentProps props,
  ChildWidgetBuilder buildChild,
) {
  final view = EventCardProps(props);
  final tokens = playgroundTokens(context);
  final dark = domainDark(context);
  final date = domainParseDate(view.date);
  final tags = domainStrings(view.tags);
  final attendees = domainNum(view.attendees);
  final image = view.image;
  final hasImage = image != null && image.isNotEmpty;
  final action = view.onAction;
  final time = view.time;
  final when = [
    if (date == null && view.date != null && view.date!.isNotEmpty) view.date,
    if (time != null && time.isNotEmpty) time,
  ].join(', ');
  return domainCard(
    tokens: tokens,
    child: Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (hasImage)
          SizedBox(
            height: 128,
            child: ColoredBox(
              color: (dark ? const Color(0xffffffff) : const Color(0xff000000))
                  .withValues(alpha: .03),
              child: Stack(
                fit: StackFit.expand,
                children: [
                  DomainCover(src: image, alt: view.title ?? ''),
                  DecoratedBox(
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.bottomCenter,
                        end: Alignment.topCenter,
                        colors: [
                          tokens.surface,
                          tokens.surface.withValues(alpha: 0),
                          tokens.surface.withValues(alpha: 0),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        Padding(
          padding: EdgeInsets.fromLTRB(16, hasImage ? 0 : 16, 16, 16),
          child: DomainPullUp(
            by: hasImage ? 28 : 0,
            child: _EventBody(
              view: view,
              date: date,
              when: when,
              tokens: tokens,
              dark: dark,
              hasImage: hasImage,
            ),
          ),
        ),
        if (view.description case final String description
            when description.isNotEmpty)
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
            child: Text(
              description,
              style: playgroundText(
                13,
                height: 1.625,
                color: tokens.foreground.withValues(alpha: .8),
              ),
            ),
          ),
        if (tags.isNotEmpty)
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 14),
            child: Wrap(
              spacing: 6,
              runSpacing: 6,
              children: [
                for (final tag in tags) DomainChip(text: tag, tokens: tokens),
              ],
            ),
          ),
        if (attendees != null || action != null)
          DecoratedBox(
            decoration: BoxDecoration(
              border: Border(top: BorderSide(color: tokens.line)),
            ),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              child: Row(
                spacing: 12,
                children: [
                  if (attendees != null)
                    Expanded(
                      child: Row(
                        spacing: 8,
                        children: [
                          SizedBox(
                            width: 48,
                            height: 20,
                            child: Stack(
                              children: [
                                for (final (i, _) in [0, 1, 2].indexed)
                                  Positioned(
                                    left: i * 14.0,
                                    child: _Dot(index: i, ring: tokens.surface),
                                  ),
                              ],
                            ),
                          ),
                          Flexible(
                            child: Text(
                              '${formatEnNumber(attendees)} going',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: playgroundText(
                                12,
                                tabular: true,
                                color: tokens.mutedForeground,
                              ),
                            ),
                          ),
                        ],
                      ),
                    )
                  else
                    const Spacer(),
                  // TODO(port): the RSVP button is `shrink-0`; a long label at
                  // 320px and text scale 2 overflows the row (CSS lets it
                  // spill; a RenderFlex reports it). Needs CssFlex here.
                  if (action != null)
                    DomainPrimaryButton(
                      label: view.actionLabel ?? 'RSVP',
                      onPressed: () => unawaited(action()),
                    ),
                ],
              ),
            ),
          ),
      ],
    ),
  );
}

class _EventBody extends StatelessWidget {
  const _EventBody({
    required this.view,
    required this.date,
    required this.when,
    required this.tokens,
    required this.dark,
    required this.hasImage,
  });

  final EventCardProps view;
  final DateTime? date;
  final String when;
  final A2uiPlaygroundTokens tokens;
  final bool dark;
  final bool hasImage;

  @override
  Widget build(BuildContext context) {
    final accent = tokens.toneColor(A2uiTone.accent);
    final onAccent = A2uiKitScope.themeOf(
      context,
    ).color(A2uiColorToken.onAccent);
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      spacing: 14,
      children: [
        // Official: w-14 rounded-[12px] border line-strong + surface-2
        // + overflow-hidden. Shadow sits outside so it is not clipped;
        // Container insets the child so the 12px stroke stays intact;
        // ClipRRect(11) rounds only the fill (CSS padding-box). The
        // month strip gets a line-strong bottom edge — the hairline
        // between Nov and 14 that reads as the divider above the day.
        DecoratedBox(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(12),
            boxShadow: [
              _dateShadow(
                dark
                    ? const Color(0xff000000).withValues(alpha: .6)
                    : oklch(.21, .012, 285, .22),
              ),
            ],
          ),
          child: Container(
            width: 56,
            decoration: BoxDecoration(
              color: tokens.surface2,
              border: Border.all(color: tokens.lineStrong),
              borderRadius: BorderRadius.circular(12),
            ),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(11),
              child: Column(
                children: [
                  DecoratedBox(
                    decoration: BoxDecoration(
                      color: accent,
                      border: Border(
                        bottom: BorderSide(color: tokens.lineStrong),
                      ),
                    ),
                    child: SizedBox(
                      width: double.infinity,
                      child: Padding(
                        padding: const EdgeInsets.symmetric(vertical: 3),
                        child: Text(
                          date == null ? 'Date' : domainMonth(date!),
                          textAlign: TextAlign.center,
                          style: playgroundText(
                            11,
                            weight: FontWeight.w600,
                            height: 1.25,
                            color: onAccent,
                          ),
                        ),
                      ),
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.only(top: 4, bottom: 4),
                    child: Text(
                      date == null ? '?' : '${date!.day}',
                      style: playgroundText(
                        22,
                        weight: FontWeight.w600,
                        height: 1,
                        tabular: true,
                        color: tokens.foreground,
                      ),
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.only(bottom: 6),
                    child: Text(
                      date == null ? '' : domainWeekday(date!),
                      style: playgroundText(10, color: tokens.mutedForeground),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
        Expanded(
          child: Padding(
            padding: EdgeInsets.only(top: hasImage ? 32 : 0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              spacing: 6,
              children: [
                Text(
                  view.title ?? '',
                  style: playgroundText(
                    15,
                    weight: FontWeight.w600,
                    height: 1.375,
                    trackingEm: -.025,
                    color: tokens.foreground,
                  ),
                ),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  spacing: 4,
                  children: [
                    // The time wraps; venue and host are `truncate`
                    // (renderers__domain.tsx:676-695).
                    if (when.isNotEmpty)
                      _Meta('Clock', when, tokens, wrap: true),
                    if (view.venue case final String venue
                        when venue.isNotEmpty)
                      _Meta('MapPin', venue, tokens),
                    if (view.host case final String host when host.isNotEmpty)
                      _Meta('Users', 'Hosted by $host', tokens),
                  ],
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

/// `shadow-[0_6px_18px_-6px_…]`: the blur of a 18px CSS shadow, spread -6.
BoxShadow _dateShadow(Color color) {
  final base = cssShadow(0, 6, 18, color);
  return BoxShadow(
    color: base.color,
    offset: base.offset,
    blurRadius: base.blurRadius,
    spreadRadius: -6,
  );
}

class _Meta extends StatelessWidget {
  const _Meta(this.icon, this.text, this.tokens, {this.wrap = false});

  final String icon;
  final String text;
  final A2uiPlaygroundTokens tokens;

  /// Whether the text wraps instead of ending in an ellipsis.
  final bool wrap;

  @override
  Widget build(BuildContext context) {
    return Row(
      spacing: 6,
      crossAxisAlignment: wrap
          ? CrossAxisAlignment.start
          : CrossAxisAlignment.center,
      children: [
        LucideGlyph(
          lucideImport(icon, LucideRelease.playground),
          size: 14,
          color: tokens.mutedForeground,
        ),
        Expanded(
          child: Text(
            text,
            maxLines: wrap ? null : 1,
            overflow: wrap ? null : TextOverflow.ellipsis,
            style: playgroundText(12.5, color: tokens.mutedForeground),
          ),
        ),
      ],
    );
  }
}

class _Dot extends StatelessWidget {
  const _Dot({required this.index, required this.ring});

  final int index;
  final Color ring;

  @override
  Widget build(BuildContext context) {
    final chart = playgroundTokens(context).chart;
    Color at(int i) => chart[i % chart.length];
    return Container(
      width: 20,
      height: 20,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [at(index), at(index + 1)],
        ),
        boxShadow: [BoxShadow(spreadRadius: 2, color: ring)],
      ),
    );
  }
}

// PORT STATUS: confidence=high todos=1 upstream=examples/showcases/a2ui-playground/src/a2ui/catalog/renderers/domain.tsx
