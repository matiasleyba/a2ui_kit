// The playground's violet chrome: CopilotKit's exact colours while the
// playground accent is its own, a host's accent in the same roles once it
// sets one (A2uiKitTheme.fromColorScheme).

import 'package:a2ui_kit/a2ui_kit.dart';
import 'package:a2ui_kit/src/theme/playground_accent.dart';
import 'package:a2ui_kit/src/theme/tone_colors.dart';
import 'package:flutter/material.dart' show ColorScheme;
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('the playground and standard looks keep CopilotKit colours', () {
    for (final theme in <A2uiKitTheme?>[
      null,
      A2uiKitTheme.playground(Brightness.light),
      A2uiKitTheme.playground(Brightness.dark),
      A2uiKitTheme.standard(Brightness.light),
      A2uiKitTheme.standard(Brightness.dark),
    ]) {
      test('${theme?.brightness.name ?? 'no theme'} '
          '${theme == null ? '' : theme.color(A2uiColorToken.accent)}', () {
        expect(playgroundHostAccent(theme), isNull);
        for (final own in [
          ...TailwindPalette.violet.values,
          Violet3.v300,
          Violet3.v400,
          Violet3.v500,
          Violet3.v600,
          Violet3.v700,
        ]) {
          expect(playgroundViolet(theme, own), own);
        }
        expect(
          playgroundOnAccent(theme, own: const Color(0xffffffff)),
          const Color(0xffffffff),
        );
        expect(playgroundPrimaryOf(theme, dark: false), (
          oklch(.5, .2, 292),
          oklch(.985, .005, 292),
        ));
        expect(playgroundPrimaryOf(theme, dark: true), (
          oklch(.72, .17, 292),
          oklch(.16, .02, 292),
        ));
      });
    }
  });

  group("a host's accent takes the violet's place", () {
    for (final brightness in Brightness.values) {
      test(brightness.name, () {
        final scheme = ColorScheme.fromSeed(
          seedColor: const Color(0xff0b7a4b),
          brightness: brightness,
        );
        final theme = A2uiKitTheme.fromColorScheme(scheme);
        expect(playgroundHostAccent(theme), scheme.primary);
        expect(playgroundViolet(theme, Violet3.v500), scheme.primary);
        final mid = scheme.primary.computeLuminance();
        // Lighter shades lighter, darker shades darker, in order.
        final luminance = [
          for (final shade in [200, 300, 400, 500, 600, 800])
            playgroundViolet(
              theme,
              TailwindPalette.violet[shade]!,
            ).computeLuminance(),
        ];
        for (var i = 1; i < luminance.length; i++) {
          expect(luminance[i], lessThanOrEqualTo(luminance[i - 1]));
        }
        expect(luminance.first, greaterThan(mid));
        expect(luminance.last, lessThan(mid));
        expect(
          playgroundOnAccent(theme, own: const Color(0xffffffff)),
          scheme.onPrimary,
        );
        expect(
          playgroundPrimaryOf(theme, dark: brightness == Brightness.dark),
          (scheme.primary, scheme.onPrimary),
        );
      });
    }
  });
}
