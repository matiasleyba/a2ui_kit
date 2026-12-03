import 'package:a2ui_kit_example/main.dart';
import 'package:a2ui_kit_example/replays.dart';
import 'package:a2ui_kit_example/samples.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

Future<void> _pumpGallery(WidgetTester tester, {String? initialSample}) async {
  await tester.binding.setSurfaceSize(const Size(1280, 900));
  addTearDown(() => tester.binding.setSurfaceSize(null));
  await tester.pumpWidget(GalleryApp(initialSample: initialSample));
  await tester.pump();
}

void main() {
  testWidgets('the gallery shows every sample without an error', (
    tester,
  ) async {
    // Blueprint's outline keeps flowing, so a settle would not finish.
    tester.platformDispatcher.accessibilityFeaturesTestValue =
        const FakeAccessibilityFeatures(disableAnimations: true);
    addTearDown(tester.platformDispatcher.clearAccessibilityFeaturesTestValue);
    for (final name in gallerySamples.keys) {
      await _pumpGallery(tester, initialSample: name);
      expect(tester.takeException(), isNull, reason: name);
    }
  });

  for (final name in replayNames) {
    testWidgets('plays the $name replay frame by frame', (tester) async {
      final replay = (await tester.runAsync(() => Replay.load(name)))!;
      expect(replay.frames, isNotEmpty);
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: SingleChildScrollView(child: ReplayView(replay: replay)),
          ),
        ),
      );
      final count = replay.frames.length;
      expect(find.textContaining('Frame 1 of $count'), findsOneWidget);
      for (var frame = 2; frame <= count; frame++) {
        await tester.tap(find.byTooltip('Next frame'));
        await tester.pump();
        expect(
          find.textContaining('Frame $frame of $count'),
          findsOneWidget,
          reason: '$name frame $frame',
        );
        expect(tester.takeException(), isNull, reason: '$name frame $frame');
      }
      // Back one frame, then play from the start to the end.
      await tester.tap(find.byTooltip('Previous frame'));
      await tester.pump();
      expect(find.textContaining('Frame ${count - 1} of'), findsOneWidget);
      await tester.tap(find.byTooltip('Play'));
      await tester.pump();
      for (var i = 0; i < count; i++) {
        await tester.pump(const Duration(seconds: 1));
      }
      expect(find.textContaining('Frame $count of $count'), findsOneWidget);
      expect(find.byTooltip('Play'), findsOneWidget);
      // The last frame still holds Blueprint stand-ins, whose outline
      // keeps flowing.
      tester.platformDispatcher.accessibilityFeaturesTestValue =
          const FakeAccessibilityFeatures(disableAnimations: true);
      addTearDown(
        tester.platformDispatcher.clearAccessibilityFeaturesTestValue,
      );
      await tester.pumpAndSettle();
    });
  }

  testWidgets('a replay entry of the menu loads and plays the replay', (
    tester,
  ) async {
    await _pumpGallery(tester, initialSample: replayEntry('lisbon-weather'));
    // The replay loads from the asset bundle.
    for (var i = 0; i < 10 && find.byType(ReplayView).evaluate().isEmpty; i++) {
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 20)),
      );
      await tester.pump();
    }
    expect(find.textContaining('Frame 1 of 2'), findsOneWidget);
    expect(find.text('lisbon-weather'), findsWidgets);
  });

  testWidgets('switches brightness and the three looks', (tester) async {
    await _pumpGallery(tester);
    await tester.tap(find.byTooltip('Brightness'));
    await tester.pumpAndSettle();
    for (final look in ['Playground', 'Standard', 'Material']) {
      await tester.tap(find.text(look).last);
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      expect(find.text('This week'), findsOneWidget);
    }
  });

  testWidgets(
    'the Flow sample packs a square into the gap a wide cell leaves',
    (tester) async {
      await _pumpGallery(tester, initialSample: 'Flow');
      final notes = tester.getRect(find.text('Ship notes'));
      final deploys = tester.getRect(find.text('12'));
      final oncall = tester.getRect(find.text('On call'));
      // Dense packing puts Deploys on the notes' row. A fixed layout would
      // leave it under both wide cells.
      expect(deploys.left, greaterThan(notes.right));
      expect(deploys.top, lessThan(oncall.top));
    },
  );

  testWidgets('LinkCard shows domain, title, description and a thumbnail', (
    tester,
  ) async {
    await _pumpGallery(tester, initialSample: 'LinkCard');
    expect(find.text('A2UI'), findsOneWidget);
    expect(find.text('a2ui.org'), findsOneWidget);
    expect(find.text('CopilotKit docs'), findsOneWidget);
    expect(find.text('Flutter documentation'), findsOneWidget);
    expect(
      find.byWidgetPredicate(
        (widget) =>
            widget is Image &&
            widget.image is NetworkImage &&
            (widget.image as NetworkImage).url.contains('picsum.photos'),
      ),
      findsOneWidget,
    );
  });

  testWidgets('shows an action with the agent ids', (tester) async {
    // Callout's outline can keep flowing.
    tester.platformDispatcher.accessibilityFeaturesTestValue =
        const FakeAccessibilityFeatures(disableAnimations: true);
    addTearDown(tester.platformDispatcher.clearAccessibilityFeaturesTestValue);
    await _pumpGallery(tester, initialSample: 'Callout');
    await tester.ensureVisible(find.text('Learn more'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Learn more'));
    await tester.pump();
    expect(find.text('learn_more {}'), findsOneWidget);
  });
}
