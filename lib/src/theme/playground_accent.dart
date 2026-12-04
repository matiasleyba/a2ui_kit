import 'package:a2ui_kit/src/document/props.g.dart';
import 'package:a2ui_kit/src/foundation/css/css_color.dart';
import 'package:a2ui_kit/src/theme/a2ui_kit_theme.dart';
import 'package:a2ui_kit/src/theme/playground_tokens.dart';
import 'package:a2ui_kit/src/theme/tokens.dart';
import 'package:flutter/painting.dart';

// The playground's violet chrome, or a host's accent in its place.
//
// CopilotKit paints the playground's chrome (map pins and the route, chips,
// step dots, a quote's mark, an avatar's initials, the primary button) in
// fixed violets: Tailwind's palette and the app's `--primary`. While the
// playground accent (`--a2-accent`, [A2uiPlaygroundTokens.tones]) is its own,
// these give exactly those colours. A host that sets its own accent
// (`A2uiKitTheme.fromColorScheme` does, from the scheme's primary) gets it in
// the same roles instead.

final Color _ownLight = A2uiPlaygroundTokens.light().tones[A2uiTone.accent]!;
final Color _ownDark = A2uiPlaygroundTokens.dark().tones[A2uiTone.accent]!;

/// The accent a host set in place of the playground's violet, or null while
/// [theme] (or no theme) keeps the playground's own.
Color? playgroundHostAccent(A2uiKitTheme? theme) {
  final accent = theme?.playground.tones[A2uiTone.accent];
  if (accent == null || accent == _ownLight || accent == _ownDark) return null;
  return accent;
}

/// Tailwind 3's violets in hex, as the map and quote renderers write them
/// (`map-canvas.tsx`, `maps.tsx`, `content.tsx`).
abstract final class Violet3 {
  /// `violet-300`.
  static const Color v300 = Color(0xffc4b5fd);

  /// `violet-400`.
  static const Color v400 = Color(0xffa78bfa);

  /// `violet-500`.
  static const Color v500 = Color(0xff8b5cf6);

  /// `violet-600`.
  static const Color v600 = Color(0xff7c3aed);

  /// `violet-700`.
  static const Color v700 = Color(0xff6d28d9);
}

/// [own], the violet CopilotKit paints in this role; with a host's accent,
/// that accent made as much lighter or darker as [own] is than `violet-500`
/// (by luminance), so each role keeps its contrast.
Color playgroundViolet(A2uiKitTheme? theme, Color own) {
  final host = playgroundHostAccent(theme);
  if (host == null) return own;
  final mid = Violet3.v500.computeLuminance();
  final y = own.computeLuminance();
  return y >= mid
      ? Color.lerp(host, const Color(0xffffffff), (y - mid) / (1 - mid))!
      : Color.lerp(host, const Color(0xff000000), (mid - y) / mid)!;
}

/// What is drawn on a violet fill: [own] (CopilotKit's), or the host's
/// on-accent.
Color playgroundOnAccent(A2uiKitTheme? theme, {required Color own}) =>
    playgroundHostAccent(theme) == null
    ? own
    : theme!.color(A2uiColorToken.onAccent);

/// `--primary` and `--primary-foreground` (`globals.css:65-66`, `:103-104`):
/// shadcn's default Button and the checkbox fill; a host's accent and
/// on-accent once it sets one.
(Color, Color) playgroundPrimaryOf(A2uiKitTheme? theme, {required bool dark}) {
  final host = playgroundHostAccent(theme);
  if (host != null) return (host, theme!.color(A2uiColorToken.onAccent));
  return dark
      ? (oklch(.72, .17, 292), oklch(.16, .02, 292))
      : (oklch(.5, .2, 292), oklch(.985, .005, 292));
}

// PORT STATUS: confidence=high todos=0 upstream=examples/showcases/a2ui-playground/src/app/globals.css, examples/showcases/a2ui-playground/src/a2ui/catalog/renderers/map/map-canvas.tsx, examples/showcases/a2ui-playground/src/a2ui/catalog/renderers/maps.tsx, examples/showcases/a2ui-playground/src/a2ui/catalog/renderers/content.tsx, examples/showcases/a2ui-playground/src/a2ui/catalog/renderers/domain.tsx
