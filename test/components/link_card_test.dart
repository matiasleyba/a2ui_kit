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

  // RULEBOOK §6 item 4: 320px at text scale 2.0, in both looks, with the
  // 96px thumbnail beside the text.
  for (final look in A2uiKitLook.values) {
    testWidgets('long text and a thumbnail fit at 320px and text scale 2 '
        '(${look.name})', (tester) async {
      const title = 'A title long enough to wrap onto a second line';
      const description =
          'A description that keeps going across several lines so the card '
          'grows with the copy instead of overflowing its row.';
      for (final scale in [1.0, 2.0]) {
        await renderStandard(
          tester,
          [
            {
              'id': 'root',
              'component': 'LinkCard',
              'href': 'https://example.com/a-very-long-path',
              'title': title,
              'description': description,
              'image': 'https://example.com/cover.png',
            },
          ],
          width: 320,
          textScale: scale,
          theme: A2uiKitTheme.fromLook(look, Brightness.light),
          options: A2uiKitOptions(
            look: look,
            mapTiles: A2uiMapTiles.offlineTiles,
          ),
        );
        expect(tester.takeException(), isNull);
        expect(tester.widget<Text>(find.text(title)).maxLines, 2);
        expect(tester.widget<Text>(find.text(description)).maxLines, isNull);
        final card = tester.getRect(
          find
              .ancestor(of: find.text(title), matching: find.byType(Padding))
              .last,
        );
        expect(card.width, lessThanOrEqualTo(320));
      }
    });
  }

  testWidgets('a long description grows the card instead of overflowing', (
    tester,
  ) async {
    const short = 'One short line.';
    const long =
        'A protocol for agents to describe a UI as JSON a client renders, '
        'including tables, charts, forms and cards an agent can emit on its '
        'own, plus enough extra copy that three or four lines are needed at '
        'a narrow width so the card must grow with the description.';
    Future<double> heightOf(String description) async {
      await renderStandard(tester, [
        {
          'id': 'root',
          'component': 'LinkCard',
          'href': 'https://example.com',
          'title': 'A2UI',
          'description': description,
          'image': 'https://example.com/cover.png',
        },
      ], width: 280);
      expect(tester.takeException(), isNull);
      return tester
          .getSize(
            find
                .ancestor(of: find.text('A2UI'), matching: find.byType(Padding))
                .last,
          )
          .height;
    }

    final shortHeight = await heightOf(short);
    final longHeight = await heightOf(long);
    expect(longHeight, greaterThan(shortHeight));
    expect(longHeight, greaterThan(96));
  });

  // A Row's items and a Grid's `auto` track ask their children for
  // intrinsic widths (a LayoutBuilder in the card throws there); a Grid of
  // 1fr tracks never does, so it can't catch one.
  testWidgets('a LinkCard in a Row and in an auto Grid track: no throw', (
    tester,
  ) async {
    await renderStandard(tester, [
      {
        'id': 'root',
        'component': 'Column',
        'children': ['row', 'grid'],
      },
      {
        'id': 'row',
        'component': 'Row',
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
      {
        'id': 'grid',
        'component': 'Grid',
        'columns': 'auto 1fr',
        'children': ['c', 'd'],
      },
      {
        'id': 'c',
        'component': 'LinkCard',
        'href': 'https://example.com/c',
        'title': 'Third',
      },
      {
        'id': 'd',
        'component': 'LinkCard',
        'href': 'https://example.com/d',
        'title': 'Fourth',
      },
    ]);
    expect(tester.takeException(), isNull);
    for (final title in ['First', 'Second', 'Third', 'Fourth']) {
      expect(find.text(title), findsOneWidget);
    }
  });
}
