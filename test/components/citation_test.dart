// Widget tests of the standard Citation (react-core
// standard/composites.tsx:223-340): the card's width, hover, a long source,
// two Citations on one surface, the card kept on screen, no url, the
// marker's text, and the fit at 320px and text scale 2.0.

import 'package:a2ui_kit/a2ui_kit.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers/harness.dart' show surfaceApp;
import '../helpers/parity.dart';

const ValueKey<String> _card = ValueKey('a2ui Citation card');

Map<String, Object?> _citation(String id, {Object? index, String? title}) => {
  'id': id,
  'component': 'Citation',
  'index': ?index,
  'title': title ?? 'Vienna population',
  'url': 'https://en.wikipedia.org/wiki/Vienna',
  'snippet': '1.9 million inhabitants',
};

/// A Row of a sentence and a Citation, as the prompt spec writes one.
List<Map<String, Object?>> _sentence() => [
  {
    'id': 'root',
    'component': 'Row',
    'children': ['t', 'c'],
  },
  {'id': 't', 'component': 'Text', 'text': 'Vienna has', 'inline': true},
  _citation('c', index: 1),
];

/// Sets the test screen to [size] logical pixels.
void _screen(WidgetTester tester, Size size) {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
}

void main() {
  testWidgets('the card is 280px wide, short content or long', (tester) async {
    await renderStandard(tester, [
      {
        'id': 'root',
        'component': 'Row',
        'children': ['a', 'b'],
      },
      {'id': 'a', 'component': 'Citation', 'index': 1, 'title': 'Hi'},
      _citation(
        'b',
        index: 2,
        title: 'A very long title that wraps inside the citation card',
      ),
    ]);
    await tester.tap(find.bySemanticsLabel('Source 1'));
    await tester.pump();
    expect(tester.getSize(find.byKey(_card)).width, 280);
    await tester.tap(find.bySemanticsLabel('Source 2'));
    await tester.pump();
    expect(tester.getSize(find.byKey(_card)).width, 280);
  });

  // composites.tsx:249-250: the span opens on mouseenter.
  testWidgets('hover opens the card; leaving closes it', (tester) async {
    await renderStandard(tester, [_citation('root', index: 1)]);
    expect(find.text('Vienna population'), findsNothing);
    final gesture = await tester.createGesture(kind: PointerDeviceKind.mouse);
    await gesture.addPointer(location: Offset.zero);
    addTearDown(gesture.removePointer);
    await gesture.moveTo(tester.getCenter(find.bySemanticsLabel('Source 1')));
    await tester.pump();
    expect(find.text('Vienna population'), findsOneWidget);
    expect(find.text('Open source'), findsOneWidget);
    await gesture.moveTo(const Offset(350, 500));
    await tester.pump(const Duration(milliseconds: 200));
    expect(find.text('Vienna population'), findsNothing);
  });

  // composites.tsx:227-234: a press outside this Citation's root closes it,
  // a press on another Citation included.
  testWidgets('opening a second Citation closes the first', (tester) async {
    await renderStandard(tester, [
      {
        'id': 'root',
        'component': 'Row',
        'children': ['a', 'b'],
      },
      _citation('a', index: 1, title: 'First source'),
      _citation('b', index: 2, title: 'Second source'),
    ]);
    await tester.tap(find.bySemanticsLabel('Source 1'));
    await tester.pump();
    expect(find.text('First source'), findsOneWidget);
    await tester.tap(find.bySemanticsLabel('Source 2'));
    await tester.pump();
    expect(find.text('First source'), findsNothing);
    expect(find.text('Second source'), findsOneWidget);
    expect(find.byKey(_card), findsOneWidget);
  });

  testWidgets('a press outside closes the card', (tester) async {
    await renderStandard(tester, [_citation('root', index: 1)]);
    await tester.tap(find.bySemanticsLabel('Source 1'));
    await tester.pump();
    expect(find.byKey(_card), findsOneWidget);
    await tester.tapAt(const Offset(700, 550));
    await tester.pump();
    expect(find.byKey(_card), findsNothing);
  });

  // composites.tsx:298-310: the source row is a flex row, so a long
  // source wraps inside the card.
  for (final (width, scale) in [(360.0, 1.0), (320.0, 2.0)]) {
    testWidgets('a long source wraps in the card at ${width}px, text scale '
        '$scale', (tester) async {
      await renderStandard(
        tester,
        [
          {
            ..._citation('root', index: 1),
            'source': 'Centers for Disease Control and Prevention, Atlanta',
          },
        ],
        width: width,
        textScale: scale,
      );
      await tester.tap(find.bySemanticsLabel('Source 1'));
      await tester.pump();
      expect(tester.takeException(), isNull);
      final card = tester.getRect(find.byKey(_card));
      final source = tester.getRect(
        find.text('Centers for Disease Control and Prevention, Atlanta'),
      );
      expect(source.right, lessThanOrEqualTo(card.right));
      expect(
        source.height,
        greaterThan(tester.getSize(find.text('Open source')).height),
      );
    });
  }

  testWidgets('near the screen edge the card moves left to stay on screen', (
    tester,
  ) async {
    _screen(tester, const Size(360, 640));
    await renderStandard(tester, _sentence());
    final marker = tester.getRect(find.bySemanticsLabel('Source 1'));
    // Below the marker's left edge, the card would end past the screen.
    expect(marker.left + 280, greaterThan(360));
    await tester.tap(find.bySemanticsLabel('Source 1'));
    await tester.pump();
    final card = tester.getRect(find.byKey(_card));
    expect(card.right, lessThanOrEqualTo(360));
    expect(card.left, greaterThanOrEqualTo(0));
    expect(card.top, greaterThan(marker.bottom));
  });

  testWidgets('near the screen bottom the card opens above the marker', (
    tester,
  ) async {
    _screen(tester, const Size(360, 640));
    final view = await renderStandard(tester, [_citation('root', index: 1)]);
    await tester.pumpWidget(
      surfaceApp(
        view.surface,
        theme: A2uiKitTheme.standard(Brightness.light),
        view: Padding(
          padding: const EdgeInsets.only(top: 560),
          child: view.surfaceView(),
        ),
      ),
    );
    await tester.tap(find.bySemanticsLabel('Source 1'));
    await tester.pump();
    final marker = tester.getRect(find.bySemanticsLabel('Source 1'));
    final card = tester.getRect(find.byKey(_card));
    expect(card.bottom, lessThan(marker.top));
    expect(card.top, greaterThanOrEqualTo(0));
  });

  // composites.tsx:241-243, :308-309, :329: no url, no host, no favicon
  // and no "Open source"; `source` still shows.
  testWidgets('without a url: the source, no favicon, no link', (tester) async {
    await renderStandard(tester, [
      {
        'id': 'root',
        'component': 'Citation',
        'index': 3,
        'source': 'Annual report',
        'title': 'Revenue',
      },
    ]);
    await tester.tap(find.bySemanticsLabel('Source 3'));
    await tester.pump();
    expect(find.text('Annual report'), findsOneWidget);
    expect(find.byType(Image), findsNothing);
    expect(find.text('Open source'), findsNothing);
  });

  // composites.tsx:238: `props.label || String(props.index ?? 1)`.
  testWidgets('the marker: label, else the index as JavaScript writes it', (
    tester,
  ) async {
    await renderStandard(tester, [
      {
        'id': 'root',
        'component': 'Column',
        'children': ['a', 'b', 'c'],
      },
      {'id': 'a', 'component': 'Citation', 'index': 2.5},
      {'id': 'b', 'component': 'Citation', 'index': 4, 'label': 'WHO'},
      {'id': 'c', 'component': 'Citation'},
    ]);
    expect(find.text('2.5'), findsOneWidget);
    expect(find.text('WHO'), findsOneWidget);
    expect(find.text('1'), findsOneWidget);
    expect(find.bySemanticsLabel('Source WHO'), findsOneWidget);
  });

  // composites.tsx:280: `role="dialog"`, no name; :330-336: a plain link.
  testWidgets('screen readers: the card is a dialog, the link "Open source"', (
    tester,
  ) async {
    await renderStandard(tester, [_citation('root', index: 1)]);
    await tester.tap(find.bySemanticsLabel('Source 1'));
    await tester.pump();
    expect(
      tester.getSemantics(find.bySemanticsLabel('Open source')),
      isSemantics(isLink: true, label: 'Open source'),
    );
    expect(find.bySemanticsLabel('Citation'), findsNothing);
  });
}
