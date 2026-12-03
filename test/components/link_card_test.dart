// Widget tests of the standard LinkCard (react-core
// standard/composites.tsx): domain and favicon, the thumbnail, an unsafe
// href, both looks, and the fit at 320px and text scale 2.0.

import 'package:a2ui_kit/a2ui_kit.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers/parity.dart';

/// The network URLs of the images [tester] shows.
Iterable<String> _urls(WidgetTester tester) => tester
    .widgetList<Image>(find.byType(Image))
    .map((image) => image.image)
    .whereType<NetworkImage>()
    .map((image) => image.url);

void main() {
  testWidgets('shows a custom domain and the favicon of the href host', (
    tester,
  ) async {
    await renderStandard(tester, [
      {
        'id': 'root',
        'component': 'LinkCard',
        'href': 'https://docs.example.com:8443/guide',
        'domain': 'Handbook',
        'title': 'Getting started',
        'description': 'Install, then render a surface.',
      },
    ]);
    expect(find.text('Handbook'), findsOneWidget);
    expect(find.text('docs.example.com'), findsNothing);
    expect(find.text('Getting started'), findsOneWidget);
    expect(_urls(tester), [
      'https://www.google.com/s2/favicons?domain=docs.example.com&sz=64',
    ]);
  });

  testWidgets('draws no favicon when favicon is false', (tester) async {
    await renderStandard(tester, [
      {
        'id': 'root',
        'component': 'LinkCard',
        'href': 'https://docs.example.com',
        'title': 'Docs',
        'favicon': false,
      },
    ]);
    expect(find.text('docs.example.com'), findsOneWidget);
    expect(find.byType(Image), findsNothing);
  });

  testWidgets('a thumbnail is a 96px cover image and stays out of the name', (
    tester,
  ) async {
    await renderStandard(tester, [
      {
        'id': 'root',
        'component': 'LinkCard',
        'href': 'https://example.com/post',
        'title': 'A post',
        'image': 'https://example.com/cover.png',
      },
    ]);
    final thumb = find.byWidgetPredicate(
      (widget) =>
          widget is Image &&
          widget.image is NetworkImage &&
          (widget.image as NetworkImage).url == 'https://example.com/cover.png',
    );
    expect(tester.getSize(thumb), const Size(96, 96));
    expect(tester.widget<Image>(thumb).excludeFromSemantics, isTrue);
  });

  testWidgets('an unsafe href is text, and a tap opens nothing', (
    tester,
  ) async {
    final launcher = fakeUrlLauncher();
    await renderStandard(tester, [
      {
        'id': 'root',
        'component': 'LinkCard',
        'href': 'javascript:alert(1)',
        'title': 'Do not open',
        'domain': 'example.com',
      },
    ]);
    expect(find.text('Do not open'), findsOneWidget);
    expect(find.text('example.com'), findsOneWidget);
    expect(find.byType(Image), findsNothing);
    await tester.tap(find.text('Do not open'));
    await tester.pump();
    expect(launcher.launches, isEmpty);
  });

  testWidgets('Tab then Enter opens the link', (tester) async {
    final launcher = fakeUrlLauncher();
    await renderStandard(tester, [
      {
        'id': 'root',
        'component': 'LinkCard',
        'href': 'https://a2ui.org',
        'title': 'A2UI',
      },
    ]);
    await tester.sendKeyEvent(LogicalKeyboardKey.tab);
    await tester.pump();
    await tester.sendKeyEvent(LogicalKeyboardKey.enter);
    await tester.pump();
    expect(launcher.opened, [openedInNewTab('https://a2ui.org')]);
  });

  testWidgets('the title uses the text colour in the dark standard look', (
    tester,
  ) async {
    const title = 'Dark card';
    await renderStandard(tester, [
      {
        'id': 'root',
        'component': 'LinkCard',
        'href': 'https://example.com',
        'title': title,
      },
    ], brightness: Brightness.dark);
    expect(
      tester.widget<Text>(find.text(title)).style?.color,
      A2uiKitTheme.standard(Brightness.dark).color(A2uiColorToken.textDefault),
    );
  });

  testWidgets('long text fits at 320px and at text scale 2', (tester) async {
    const title = 'A title long enough to wrap onto a second line of the card';
    const description =
        'A description that keeps going so the second line ellipsizes '
        'instead of leaving the card.';
    for (final (width, scale) in [(320.0, 1.0), (600.0, 2.0)]) {
      await renderStandard(
        tester,
        [
          {
            'id': 'root',
            'component': 'LinkCard',
            'href': 'https://example.com/a-very-long-path',
            'title': title,
            'description': description,
          },
        ],
        width: width,
        textScale: scale,
      );
      expect(tester.takeException(), isNull);
      expect(tester.widget<Text>(find.text(title)).maxLines, 2);
    }
  });

  testWidgets('a LinkCard in a Grid answers intrinsic width without throwing', (
    tester,
  ) async {
    await renderStandard(tester, [
      {
        'id': 'root',
        'component': 'Grid',
        'columns': 1,
        'minChildWidth': 3,
        'children': ['a', 'b'],
      },
      {
        'id': 'a',
        'component': 'LinkCard',
        'href': 'https://example.com/a',
        'title': 'First',
      },
      {
        'id': 'b',
        'component': 'LinkCard',
        'href': 'https://example.com/b',
        'title': 'Second',
      },
    ]);
    expect(find.text('First'), findsOneWidget);
    expect(find.text('Second'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
