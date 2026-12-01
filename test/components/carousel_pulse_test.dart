// Widget tests of Carousel, CarouselItem and PulseIndicator.

import 'package:a2ui_kit/a2ui_kit.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers/harness.dart';

final _standard = A2uiKitTheme.standard(Brightness.light);

void main() {
  group('PulseIndicator', () {
    testWidgets('draws a labelled live dot', (tester) async {
      await pumpComponents(tester, theme: _standard, [
        {'id': 'root', 'component': 'PulseIndicator', 'label': 'Live'},
      ]);
      expect(find.bySemanticsLabel('Live'), findsOneWidget);
    });

    testWidgets('hides an unlabelled dot from semantics', (tester) async {
      await pumpComponents(tester, theme: _standard, [
        {'id': 'root', 'component': 'PulseIndicator'},
      ]);
      expect(find.bySemanticsLabel('Live'), findsNothing);
      expect(tester.takeException(), isNull);
    });
  });

  group('Carousel', () {
    testWidgets('draws its slides and names the region', (tester) async {
      await pumpComponents(tester, theme: _standard, width: 280, [
        {
          'id': 'root',
          'component': 'Carousel',
          'label': 'Release highlights',
          'children': ['s1', 's2', 's3'],
        },
        {
          'id': 's1',
          'component': 'CarouselItem',
          'children': ['s1_t'],
        },
        {'id': 's1_t', 'component': 'Title', 'text': 'Faster deploys'},
        {
          'id': 's2',
          'component': 'CarouselItem',
          'children': ['s2_t'],
        },
        {'id': 's2_t', 'component': 'Title', 'text': 'Audit log'},
        {
          'id': 's3',
          'component': 'CarouselItem',
          'children': ['s3_t'],
        },
        {'id': 's3_t', 'component': 'Title', 'text': 'Usage alerts'},
      ]);
      expect(find.text('Faster deploys'), findsOneWidget);
      expect(find.text('Audit log'), findsOneWidget);
      expect(find.text('Usage alerts'), findsOneWidget);
      expect(find.bySemanticsLabel('Release highlights'), findsOneWidget);
      expect(find.bySemanticsLabel('Next'), findsOneWidget);
      expect(find.bySemanticsLabel('Previous'), findsOneWidget);
    });

    testWidgets('writes activeIndex when the next arrow is pressed', (
      tester,
    ) async {
      final surfaces = await pumpComponents(
        tester,
        theme: _standard,
        width: 200,
        data: {'slide': 0},
        [
          {
            'id': 'root',
            'component': 'Carousel',
            'label': 'Slides',
            'activeIndex': {'@path': '/slide'},
            'children': ['s1', 's2'],
          },
          {
            'id': 's1',
            'component': 'CarouselItem',
            'width': 40,
            'children': ['s1_t'],
          },
          {'id': 's1_t', 'component': 'Title', 'text': 'One'},
          {
            'id': 's2',
            'component': 'CarouselItem',
            'width': 40,
            'children': ['s2_t'],
          },
          {'id': 's2_t', 'component': 'Title', 'text': 'Two'},
        ],
      );
      await tester.pumpAndSettle();
      await tester.tap(find.bySemanticsLabel('Next'));
      await tester.pumpAndSettle();
      expect(surfaces.surface.dataModel.get('/slide'), 1);
    });

    testWidgets('an activeIndex with no slide does nothing', (tester) async {
      // `scrollTo` finds no slide and returns (layout.tsx:604-606); a clamp
      // to 0..length-1 throws on an empty carousel.
      await pumpComponents(
        tester,
        theme: _standard,
        data: {'slide': 2},
        [
          {
            'id': 'root',
            'component': 'Carousel',
            'activeIndex': {'@path': '/slide'},
            'children': <String>[],
          },
        ],
      );
      await tester.pump();
      expect(tester.takeException(), isNull);
    });

    testWidgets('a slide is at most the track wide, so its text wraps', (
      tester,
    ) async {
      const long =
          'A slide with a long line of text that is wider than the '
          'carousel itself and has to wrap';
      await pumpComponents(tester, theme: _standard, width: 240, [
        {
          'id': 'root',
          'component': 'Carousel',
          'showArrows': false,
          'children': ['s1'],
        },
        {
          'id': 's1',
          'component': 'CarouselItem',
          'children': ['s1_t'],
        },
        {'id': 's1_t', 'component': 'Text', 'text': long},
      ]);
      await tester.pump();
      // Unbounded, the text would be one line far wider than 240px.
      expect(tester.getSize(find.text(long)).width, lessThanOrEqualTo(240));
      expect(tester.takeException(), isNull);
    });

    testWidgets('a slide streaming in keeps the others in place', (
      tester,
    ) async {
      List<Map<String, Object?>> slides(List<String> ids) => [
        {'id': 'root', 'component': 'Carousel', 'children': ids},
        for (final id in ids) ...[
          {
            'id': id,
            'component': 'CarouselItem',
            'children': ['${id}_t'],
          },
          {'id': '${id}_t', 'component': 'Title', 'text': id},
        ],
      ];
      final surfaces = await pumpComponents(
        tester,
        theme: _standard,
        slides(['one']),
      );
      final before = tester.element(find.text('one'));
      surfaces.apply([
        {
          'version': '1.0',
          'updateComponents': {
            'surfaceId': testSurfaceId,
            'components': slides(['one', 'two']),
          },
        },
      ]);
      await tester.pump();
      expect(find.text('two'), findsOneWidget);
      // New keys for every slide would remount the first one.
      expect(tester.element(find.text('one')), same(before));
    });

    testWidgets('writes the slide again after the agent moved it away', (
      tester,
    ) async {
      final surfaces = await pumpComponents(
        tester,
        theme: _standard,
        width: 200,
        data: {'slide': 0},
        [
          {
            'id': 'root',
            'component': 'Carousel',
            'activeIndex': {'@path': '/slide'},
            'children': ['s1', 's2'],
          },
          {
            'id': 's1',
            'component': 'CarouselItem',
            'width': 40,
            'children': ['s1_t'],
          },
          {'id': 's1_t', 'component': 'Title', 'text': 'One'},
          {
            'id': 's2',
            'component': 'CarouselItem',
            'width': 40,
            'children': ['s2_t'],
          },
          {'id': 's2_t', 'component': 'Title', 'text': 'Two'},
        ],
      );
      await tester.pumpAndSettle();
      await tester.tap(find.bySemanticsLabel('Next'));
      await tester.pumpAndSettle();
      expect(surfaces.surface.dataModel.get('/slide'), 1);
      surfaces.setData('/slide', 0);
      await tester.pumpAndSettle();
      await tester.tap(find.bySemanticsLabel('Next'));
      await tester.pumpAndSettle();
      // `index !== activeIndex` (layout.tsx:647) compares with the prop
      // (0), not with the last value written (1).
      expect(surfaces.surface.dataModel.get('/slide'), 1);
    });

    testWidgets('the keyboard reaches the next arrow and presses it', (
      tester,
    ) async {
      final surfaces = await pumpComponents(
        tester,
        theme: _standard,
        width: 200,
        data: {'slide': 0},
        [
          {
            'id': 'root',
            'component': 'Carousel',
            'activeIndex': {'@path': '/slide'},
            'children': ['s1', 's2'],
          },
          {
            'id': 's1',
            'component': 'CarouselItem',
            'width': 40,
            'children': ['s1_t'],
          },
          {'id': 's1_t', 'component': 'Title', 'text': 'One'},
          {
            'id': 's2',
            'component': 'CarouselItem',
            'width': 40,
            'children': ['s2_t'],
          },
          {'id': 's2_t', 'component': 'Title', 'text': 'Two'},
        ],
      );
      await tester.pumpAndSettle();
      // The track, then the next arrow (the previous one is disabled).
      await tester.sendKeyEvent(LogicalKeyboardKey.tab);
      await tester.sendKeyEvent(LogicalKeyboardKey.tab);
      await tester.pump();
      await tester.sendKeyEvent(LogicalKeyboardKey.enter);
      await tester.pumpAndSettle();
      expect(surfaces.surface.dataModel.get('/slide'), 1);
    });
  });
}
