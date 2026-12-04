import 'package:a2ui_kit/src/components/playground/common.dart';
import 'package:a2ui_kit/src/foundation/icons/lucide.dart';
import 'package:a2ui_kit/src/foundation/scope.dart';
import 'package:a2ui_kit/src/theme/playground_accent.dart';
import 'package:a2ui_kit/src/theme/playground_tokens.dart';
import 'package:flutter/widgets.dart';

/// Playground map header: violet icon badge, 14px title, 11.5px meta.
class MapCardHeader extends StatelessWidget {
  /// Builds a header.
  const MapCardHeader({
    required this.icon,
    required this.title,
    super.key,
    this.meta,
  });

  /// Lucide icon name (playground release).
  final String icon;

  /// Title text.
  final String title;

  /// Optional trailing meta (place count, results, …).
  final String? meta;

  @override
  Widget build(BuildContext context) {
    final tokens = playgroundTokens(context);
    final accent = playgroundShade(context, Violet3.v500);
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 12),
      child: Row(
        children: [
          Container(
            width: 24,
            height: 24,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: accent.withValues(alpha: .15),
              borderRadius: BorderRadius.circular(6),
            ),
            child: LucideGlyph(
              lucideImport(icon, LucideRelease.playground),
              size: 14,
              color: playgroundShade(context, Violet3.v700),
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              title,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              // Official Header: text-[14px] font-semibold tracking-tight
              style: playgroundText(
                14,
                weight: FontWeight.w600,
                trackingEm: -.025,
                color: tokens.foreground,
              ),
            ),
          ),
          if (meta != null && meta!.isNotEmpty) ...[
            const SizedBox(width: 12),
            // Official: text-[11.5px] text-muted-foreground tabular-nums
            Text(
              meta!,
              style: playgroundText(
                11.5,
                weight: FontWeight.w400,
                color: tokens.mutedForeground,
                tabular: true,
              ),
            ),
          ],
        ],
      ),
    );
  }
}

/// Numbered circle used in MapView chips and PlaceList rows.
class MapNumberDot extends StatelessWidget {
  /// Builds a number dot.
  const MapNumberDot({required this.n, super.key, this.active = false});

  /// 1-based index.
  final int n;

  /// Selected / hovered.
  final bool active;

  @override
  Widget build(BuildContext context) {
    final tokens = playgroundTokens(context);
    final accent = playgroundShade(context, Violet3.v400);
    final onAccent = playgroundOnShade(context);
    return AnimatedContainer(
      duration: const Duration(milliseconds: 150),
      width: 20,
      height: 20,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: active ? accent : tokens.foreground.withValues(alpha: .07),
        borderRadius: BorderRadius.circular(999),
        boxShadow: active
            ? [BoxShadow(color: accent.withValues(alpha: .22), spreadRadius: 3)]
            : null,
      ),
      child: Text(
        '$n',
        // Official NumberDot: text-[10.5px] font-semibold tabular-nums
        style: playgroundText(
          10.5,
          weight: FontWeight.w600,
          height: 1,
          color: active ? onAccent : tokens.mutedForeground,
          tabular: true,
        ),
      ),
    );
  }
}

final LucideIconNode _mapStar = lucideImport('Star', LucideRelease.playground);

/// Path used by [MapRating]; lucide strokes it, official fill paints it.
final String _mapStarPath = (_mapStar.elements.single as LucidePath).d;

/// Amber star + value for LocationCard / PlaceList.
///
/// Official: filled `Star`, 11.5px medium tabular, amber-600 / amber-300.
class MapRating extends StatelessWidget {
  /// Builds a rating.
  const MapRating({required this.value, super.key});

  /// Rating 0–5.
  final double value;

  @override
  Widget build(BuildContext context) {
    final dark = A2uiKitScope.themeOf(context).brightness == Brightness.dark;
    final amber = dark
        ? const Color(0xfffcd34d) // amber-300
        : const Color(0xffd97706); // amber-600
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        SizedBox(
          width: 12,
          height: 12,
          child: Stack(
            children: [
              // Official `fill-current` on the Star path.
              SvgPathGlyph(pathData: _mapStarPath, size: 12, color: amber),
              LucideGlyph(
                _mapStar,
                size: 12,
                color: const Color(0x00000000),
                stroke: amber,
                strokeWidth: 1.5,
              ),
            ],
          ),
        ),
        const SizedBox(width: 2),
        Text(
          value.toStringAsFixed(1),
          style: playgroundText(
            11.5,
            weight: FontWeight.w500,
            color: amber,
            tabular: true,
          ),
        ),
      ],
    );
  }
}

/// Cream grid + pin + label while the map has nothing to draw.
///
/// Matches the official MapSkeleton.
class MapSkeleton extends StatelessWidget {
  /// Builds a skeleton frame.
  const MapSkeleton({super.key, this.label = 'Loading map'});

  /// Caption under the pin.
  final String label;

  @override
  Widget build(BuildContext context) {
    final tokens = playgroundTokens(context);
    // `bg-[#f2efe9] dark:bg-[#0e0e11]` (maps.tsx:33).
    final dark = A2uiKitScope.themeOf(context).brightness == Brightness.dark;
    return ColoredBox(
      color: dark ? const Color(0xff0e0e11) : const Color(0xfff2efe9),
      child: CustomPaint(
        painter: const _MapGridPainter(),
        child: Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 32,
                height: 32,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: tokens.foreground.withValues(alpha: .04),
                  shape: BoxShape.circle,
                  border: Border.all(
                    color: tokens.foreground.withValues(alpha: .1),
                  ),
                ),
                child: LucideGlyph(
                  lucideImport('MapPin', LucideRelease.playground),
                  size: 16,
                  color: playgroundShade(context, Violet3.v600),
                ),
              ),
              const SizedBox(height: 8),
              Text(
                label,
                style: playgroundText(11, color: tokens.mutedForeground),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _MapGridPainter extends CustomPainter {
  const _MapGridPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = const Color(0xff000000).withValues(alpha: .035)
      ..strokeWidth = 1;
    const step = 28.0;
    for (var x = 0.0; x < size.width; x += step) {
      canvas.drawLine(Offset(x, 0), Offset(x, size.height), paint);
    }
    for (var y = 0.0; y < size.height; y += step) {
      canvas.drawLine(Offset(0, y), Offset(size.width, y), paint);
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

/// Horizontal rule used above/below map frames.
Widget mapFrameBorder(A2uiPlaygroundTokens tokens) =>
    ColoredBox(color: tokens.line, child: const SizedBox(height: 1));

// PORT STATUS: confidence=high todos=0 upstream=examples/showcases/a2ui-playground/src/a2ui/catalog/renderers/maps.tsx
