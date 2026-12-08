import 'package:a2ui_flutter/a2ui_flutter.dart';
import 'package:a2ui_kit/src/components/playground/common.dart';
import 'package:a2ui_kit/src/document/props.g.dart';
import 'package:a2ui_kit/src/foundation/icons/lucide.dart';
import 'package:a2ui_kit/src/foundation/node_watch.dart';
import 'package:a2ui_kit/src/foundation/scope.dart';
import 'package:a2ui_kit/src/theme/playground_accent.dart';
import 'package:flutter/widgets.dart';

/// The playground `Quote`: a pull quote with optional attribution.
///
/// A bordered figure with a violet 7% corner gradient, padding 20×16, a
/// faint 32px quote icon at the top-right, painted over the text, 15px
/// medium quote text, and a 12px caption "**author**, role" when `author`
/// is set.
Widget buildQuote(
  BuildContext context,
  KitNode node,
  ComponentProps props,
  ChildWidgetBuilder buildChild,
) {
  final view = QuoteProps(props);
  final tokens = playgroundTokens(context);
  final text = view.text ?? '';
  final author = view.author;
  final role = view.role;
  final radius = BorderRadius.circular(tokens.radius);
  // from-violet-500/[0.07] to transparent (content.tsx Quote).
  final accent = playgroundShade(context, Violet3.v500);
  // The icon: text-violet-700/15, dark:text-violet-300/15 (content.tsx:148).
  final dark = A2uiKitScope.themeOf(context).brightness == Brightness.dark;
  final mark = playgroundShade(context, dark ? Violet3.v300 : Violet3.v700);
  return ClipRRect(
    borderRadius: radius,
    child: Stack(
      children: [
        Positioned.fill(
          child: DecoratedBox(
            decoration: BoxDecoration(
              borderRadius: radius,
              border: Border.all(color: tokens.line),
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [
                  accent.withValues(alpha: .07),
                  accent.withValues(alpha: 0),
                ],
              ),
            ),
          ),
        ),
        Padding(
          // `px-5 py-4` (content.tsx:147): long lines run under the mark,
          // a 15% watermark, as they do in CopilotKit.
          padding: const EdgeInsets.fromLTRB(20, 16, 20, 16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                text,
                style: playgroundText(
                  15,
                  weight: FontWeight.w500,
                  height: 1.625,
                  trackingEm: -.025,
                  color: tokens.foreground,
                ),
              ),
              if (author != null && author.isNotEmpty) ...[
                const SizedBox(height: 12),
                Text.rich(
                  TextSpan(
                    style: playgroundText(12, color: tokens.mutedForeground),
                    children: [
                      TextSpan(
                        text: author,
                        style: playgroundText(
                          12,
                          weight: FontWeight.w500,
                          color: tokens.foreground.withValues(alpha: .9),
                        ),
                      ),
                      if (role != null && role.isNotEmpty)
                        TextSpan(text: ', $role'),
                    ],
                  ),
                ),
              ],
            ],
          ),
        ),
        // After the text: CSS paints a positioned element (the `absolute`
        // QuoteIcon) above the block's in-flow text, wherever it stands in
        // the source.
        Positioned(
          top: 12,
          right: 16,
          child: IgnorePointer(
            child: LucideGlyph(
              lucideImport('Quote', LucideRelease.playground),
              size: 32,
              color: mark.withValues(alpha: .15),
            ),
          ),
        ),
      ],
    ),
  );
}

// PORT STATUS: confidence=high todos=0 upstream=examples/showcases/a2ui-playground/src/a2ui/catalog/renderers/content.tsx
