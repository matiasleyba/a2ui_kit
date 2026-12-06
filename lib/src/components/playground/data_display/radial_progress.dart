import 'dart:math' as math;

import 'package:a2ui_flutter/a2ui_flutter.dart';
import 'package:a2ui_kit/src/components/playground/common.dart';
import 'package:a2ui_kit/src/document/props.g.dart';
import 'package:a2ui_kit/src/foundation/node_watch.dart';
import 'package:flutter/widgets.dart';

/// The playground `RadialProgress`: a ring and a label in a card.
///
/// The value is clamped to 0–100. The ring is the tone's colour (accent
/// when none is set, and for `default`) over the strong line, and a change
/// of value moves the
/// arc over 700ms. The centre is [RadialProgressProps.display], or the
/// percent. The caption is always "N of 100". Colours, the card fill and
/// its radius come from the theme.
Widget buildRadialProgress(
  BuildContext context,
  KitNode node,
  ComponentProps props,
  ChildWidgetBuilder buildChild,
) {
  final view = RadialProgressProps(props);
  final tokens = playgroundTokens(context);
  final value = _clamp(view.value);
  final tone = view.tone ?? A2uiTone.accent;
  // `Ring` (data.tsx:676): `tone === "default" ? "var(--a2-accent)" :
  // TONE[tone].color`. The default tone's own colour (muted) is never drawn.
  final color = tokens.toneColor(
    tone == A2uiTone.default_ ? A2uiTone.accent : tone,
  );
  final display = view.display;
  final label = view.label;
  return InlineSizeContainer(
    inset: 34,
    child: Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      decoration: playgroundCardDecoration(tokens),
      child: Row(
        children: [
          RadialProgressRing(
            color: color,
            track: tokens.lineStrong,
            fraction: value / 100,
            child: Text(
              (display == null || display.isEmpty)
                  ? '${value.round()}%'
                  : display,
              style: playgroundText(
                17,
                weight: FontWeight.w600,
                trackingEm: -0.025,
                color: tokens.foreground,
                tabular: true,
              ),
            ),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (label != null && label.isNotEmpty)
                  Text(
                    label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: playgroundText(
                      13,
                      weight: FontWeight.w500,
                      color: tokens.foreground,
                    ),
                  ),
                if (label != null && label.isNotEmpty)
                  const SizedBox(height: 4),
                Text(
                  '${value.round()} of 100',
                  style: playgroundText(
                    11,
                    color: tokens.mutedForeground,
                    tabular: true,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    ),
  );
}

/// The playground's `Ring` (`data.tsx`): a 76px arc in [color].
class RadialProgressRing extends StatelessWidget {
  /// An arc of [fraction] (0–1) of the circle.
  const RadialProgressRing({
    required this.color,
    required this.track,
    required this.fraction,
    required this.child,
    super.key,
  });

  /// The arc (`--a2-accent`, or the tone).
  final Color color;

  /// The track (`--a2-line-strong`).
  final Color track;

  /// How much of the ring is filled, from 0 to 1.
  final double fraction;

  /// The text centred in the ring.
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 76,
      height: 76,
      child: Stack(
        alignment: Alignment.center,
        children: [
          TweenAnimationBuilder<double>(
            tween: Tween(end: fraction.clamp(0, 1)),
            duration: const Duration(milliseconds: 700),
            curve: const Cubic(0.22, 1, 0.36, 1),
            builder: (context, value, _) => CustomPaint(
              size: const Size.square(76),
              painter: _RingPainter(
                color: color,
                track: track,
                fraction: value,
              ),
            ),
          ),
          child,
        ],
      ),
    );
  }
}

class _RingPainter extends CustomPainter {
  const _RingPainter({
    required this.color,
    required this.track,
    required this.fraction,
  });

  final Color color;
  final Color track;
  final double fraction;

  static const double _stroke = 7;

  @override
  void paint(Canvas canvas, Size size) {
    final radius = (size.width - _stroke) / 2;
    final rect = Rect.fromCircle(
      center: Offset(size.width / 2, size.height / 2),
      radius: radius,
    );
    final trackPaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = _stroke
      ..color = track;
    canvas.drawArc(rect, 0, math.pi * 2, false, trackPaint);
    if (fraction <= 0) return;
    final arc = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = _stroke
      ..strokeCap = StrokeCap.round
      ..color = color;
    final glow = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = _stroke
      ..strokeCap = StrokeCap.round
      ..color = color.withValues(alpha: color.a * .35)
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 3);
    // The SVG is rotated -90deg, so the dash starts at the top.
    const start = -math.pi / 2;
    final sweep = math.pi * 2 * fraction;
    canvas
      ..drawArc(rect, start, sweep, false, glow)
      ..drawArc(rect, start, sweep, false, arc);
  }

  @override
  bool shouldRepaint(_RingPainter old) =>
      old.color != color || old.track != track || old.fraction != fraction;
}

double _clamp(double? value) {
  final number = value ?? 0;
  if (!number.isFinite) return 0;
  return number.clamp(0, 100).toDouble();
}

// PORT STATUS: confidence=high todos=0 upstream=examples/showcases/a2ui-playground/src/a2ui/catalog/renderers/data.tsx
