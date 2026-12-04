// Parity tests of CopilotKit's Image lightbox and the Button's href and
// copy verbs, ported from
// packages/react-core/src/v2/generative-ui/standard/__tests__/
// composites.test.tsx (MIT, (c) Atai Barkai). Each test names its upstream
// line.
//
// Parity for: Image, Button, Citation, FollowUp, EntityCard, LinkCard
//
// Citation, FollowUp, EntityCard and LinkCard are ported below. The rest
// of the composites are later phase. The manifest test (:21) reads the
// group object `compositeComponents`; here its facts come from the catalog
// document: the group is the run of five names in the standard catalog's
// order, and the events are the generated `eventArguments` (CopilotKit's
// event declarations). Upstream's `window.open` spy is a fake url_launcher
// platform here (`fakeUrlLauncher`: the URL and
// `webOnlyWindowName: '_blank'`), and its `navigator.clipboard.writeText`
// mock a mock of the platform channel's `Clipboard.setData`. The image
// cache holds a loaded picture for each image, since the test binding
// answers every request with HTTP 400.
//
// Not ported (bound to internals):
// - :313 and :330 find the lightbox by `[data-a2ui-lightbox]` and read its
//   `<img>`'s `src`: here the lightbox is the route over the surface's
//   page, and the URL is the one its image loads.
// - :366 the `window.open` features `noopener,noreferrer`: url_launcher_web
//   opens its new tab without an opener; no platform interface carries
//   them. The URL and the `_blank` window are tested.
// - :400 `data-a2ui-copied` (a data attribute for the copied state): the
//   check mark the copied state shows is tested instead.
//
// Later phase (no Dart yet):
// - :188 "ImageGrid renders every image and opens the lightbox on click"
//   and :214 "ImageGrid lightbox walks through all images with the arrows
//   and keys": ImageGrid.
// - :241 "CarouselMediaItem opens a lightbox over every slide of its
//   carousel", :272 "CarouselMediaItem with href opens the URL instead of
//   the lightbox" and :293 "CarouselMediaItem renders its image at the
//   size's width": Carousel, CarouselMediaItem.
// - :344 "toggles a Popover when its trigger is a Button": Popover,
//   PopoverTrigger, PopoverContent (the Button only triggers it).
// - :414 "Pressable with href opens the URL": Pressable.

import 'package:a2ui_kit/a2ui_kit.dart';
import 'package:a2ui_kit/src/document/catalog_document.g.dart';
import 'package:flutter/foundation.dart' show SynchronousFuture;
import 'package:flutter/gestures.dart' show PointerDeviceKind;
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart' show RendererBinding;
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers/harness.dart' show surfaceApp;
import '../helpers/parity.dart';

/// The Image widgets whose alt text is [alt]: upstream's
/// `findByAltText(alt)`.
Finder _imageWithAlt(String alt) => find.byWidgetPredicate(
  (widget) => widget is Image && widget.semanticLabel == alt,
  description: 'an image with the alt text "$alt"',
);

/// Puts a loaded picture in the image cache for each of [urls], as a
/// browser that loads them.
Future<void> _loaded(WidgetTester tester, List<String> urls) async {
  final picture = (await tester.runAsync(
    () => createTestImage(width: 40, height: 20),
  ))!;
  addTearDown(picture.dispose);
  for (final url in urls) {
    PaintingBinding.instance.imageCache.putIfAbsent(
      NetworkImage(url),
      () => OneFrameImageStreamCompleter(
        SynchronousFuture(ImageInfo(image: picture.clone())),
      ),
    );
  }
  addTearDown(PaintingBinding.instance.imageCache.clear);
}

/// Whether a lightbox is open: upstream's `lightbox()` is not null. The
/// lightbox is the one route these surfaces push over their page.
bool _lightboxOpen(WidgetTester tester) =>
    tester.state<NavigatorState>(find.byType(Navigator)).canPop();

/// The URL of the image the lightbox shows, null when it shows none:
/// upstream's `shownSrc()` (composites.test.tsx:18).
String? _shownSrc(WidgetTester tester) {
  for (final element in find.byType(Image).evaluate()) {
    if (ModalRoute.of<Object?>(element) is! PopupRoute<Object?>) continue;
    if (element.widget case Image(:final NetworkImage image)) {
      return image.url;
    }
  }
  return null;
}

/// The button named [name]: upstream's `findByRole("button", { name })`.
Finder _button(WidgetTester tester, String name) {
  final button = find.bySemanticsLabel(name);
  expect(tester.getSemantics(button), isSemantics(isButton: true));
  return button;
}

/// The description of [name] in the catalog document.
Object? _description(String name) =>
    switch ((a2uiKitCatalogDocument['components']! as Map)[name]) {
      final Map<Object?, Object?> component => component['description'],
      _ => null,
    };

void main() {
  group('compositeComponents', () {
    // composites.test.tsx:21
    test('is valid input for createGenerativeUI, with a description for '
        'every component', () {
      const names = [
        'LinkCard',
        'Citation',
        'FollowUp',
        'EntityCard',
        'ImageGrid',
      ];
      final start = standardComponentNames.indexOf(names.first);
      expect(
        standardComponentNames.sublist(start, start + names.length),
        names,
      );
      // `toEqual` on the group's keys fails on an extra member too: the
      // composites are the last group of the catalog.
      expect(start + names.length, standardComponentNames.length);
      for (final name in names) {
        expect(_description(name), matches(RegExp(r'\S')), reason: name);
      }
      expect(eventArguments['FollowUp'], contains('onFollowUp'));
    });
  });

  group('Image lightbox and Popover trigger', () {
    // composites.test.tsx:313
    testWidgets('opens the image full-screen on click and closes on Escape', (
      tester,
    ) async {
      await _loaded(tester, ['https://example.com/a.png']);
      await renderStandard(tester, [
        {
          'id': 'root',
          'component': 'Image',
          'url': 'https://example.com/a.png',
          'description': 'A',
        },
      ]);
      final image = _imageWithAlt('A');
      expect(image, findsOneWidget);
      expect(_lightboxOpen(tester), isFalse);
      await tester.tap(image);
      await tester.pumpAndSettle();
      expect(_shownSrc(tester), 'https://example.com/a.png');
      await tester.sendKeyEvent(LogicalKeyboardKey.escape);
      await tester.pumpAndSettle();
      expect(_lightboxOpen(tester), isFalse);
    });

    // composites.test.tsx:330
    testWidgets('does not open a lightbox when lightbox is false', (
      tester,
    ) async {
      await _loaded(tester, ['https://example.com/b.png']);
      await renderStandard(tester, [
        {
          'id': 'root',
          'component': 'Image',
          'url': 'https://example.com/b.png',
          'description': 'B',
          'lightbox': false,
        },
      ]);
      await tester.tap(_imageWithAlt('B'));
      await tester.pumpAndSettle();
      expect(_lightboxOpen(tester), isFalse);
    });
  });

  group('Button and Pressable client-side verbs', () {
    // composites.test.tsx:366
    testWidgets('Button with href opens the URL in a new tab and does not '
        'dispatch', (tester) async {
      final launcher = fakeUrlLauncher();
      final view = await renderStandard(tester, [
        {
          'id': 'root',
          'component': 'Button',
          'label': 'Docs',
          'href': 'https://docs.copilotkit.ai',
          'onClick': {
            'event': {'name': 'never'},
          },
        },
      ]);
      await tester.tap(_button(tester, 'Docs'));
      await tester.pump();
      expect(
        launcher.opened,
        contains(openedInNewTab('https://docs.copilotkit.ai')),
      );
      expect(view.actions, isEmpty);
    });

    // composites.test.tsx:386
    testWidgets('Button with href ignores unsafe schemes', (tester) async {
      final launcher = fakeUrlLauncher();
      await renderStandard(tester, [
        {
          'id': 'root',
          'component': 'Button',
          'label': 'Bad',
          'href': 'javascript:alert(1)',
        },
      ]);
      await tester.tap(_button(tester, 'Bad'));
      await tester.pump();
      expect(launcher.launches, isEmpty);
    });

    // composites.test.tsx:400
    testWidgets('Button with copy writes to the clipboard and shows a check', (
      tester,
    ) async {
      final written = <Object?>[];
      tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
        SystemChannels.platform,
        (call) async {
          if (call.method == 'Clipboard.setData') written.add(call.arguments);
          return null;
        },
      );
      addTearDown(
        () => tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
          SystemChannels.platform,
          null,
        ),
      );
      await renderStandard(tester, [
        {
          'id': 'root',
          'component': 'Button',
          'label': 'Copy code',
          'copy': 'ABC-123',
        },
      ]);
      final button = _button(tester, 'Copy code');
      await tester.tap(button);
      await tester.pump();
      // toHaveBeenCalledWith("ABC-123").
      expect(written, anyElement(equals({'text': 'ABC-123'})));
      // The copied state (data-a2ui-copied) shows a check.
      expect(
        find.descendant(
          of: button,
          matching: find.byWidgetPredicate(
            (widget) =>
                widget is LucideGlyph &&
                widget.icon ==
                    lucideIcon('check', release: LucideRelease.reactCore),
          ),
        ),
        findsOneWidget,
      );
    });
  });

  group('LinkCard', () {
    // composites.test.tsx:40
    testWidgets(
      'LinkCard renders a new-tab link with domain, title and description',
      (tester) async {
        final launcher = fakeUrlLauncher();
        await renderStandard(tester, [
          {
            'id': 'root',
            'component': 'LinkCard',
            'href': 'https://docs.copilotkit.ai/a2ui',
            'title': 'A2UI markdown mode',
            'description': 'Render surfaces from fences.',
          },
        ]);
        expect(find.text('A2UI markdown mode'), findsOneWidget);
        expect(find.text('docs.copilotkit.ai'), findsOneWidget);
        expect(find.text('Render surfaces from fences.'), findsOneWidget);
        // The link's name is its text, as the `<a>`'s is. Upstream matches
        // a substring of that name.
        final link = find.bySemanticsLabel(RegExp('A2UI markdown mode'));
        expect(tester.getSemantics(link), isSemantics(isLink: true));
        await tester.tap(find.text('A2UI markdown mode'));
        await tester.pump();
        expect(launcher.opened, [
          openedInNewTab('https://docs.copilotkit.ai/a2ui'),
        ]);
      },
    );

    // composites.test.tsx:57
    testWidgets(
      'LinkCard with a bound onClick is a button that sends the event',
      (tester) async {
        final launcher = fakeUrlLauncher();
        final view = await renderStandard(tester, [
          {
            'id': 'root',
            'component': 'LinkCard',
            'href': 'https://docs.copilotkit.ai',
            'title': 'Docs',
            'onClick': {
              'event': {'name': 'open_docs'},
            },
          },
        ]);
        // `findByRole("button", { name: /Docs/ })`: the button's name is
        // its text, and the match is a substring.
        final button = find.bySemanticsLabel(RegExp('Docs'));
        expect(tester.getSemantics(button), isSemantics(isButton: true));
        await tester.tap(button);
        await tester.pump();
        expect(view.actions, hasLength(1));
        expect(view.actions.single.name, 'open_docs');
        expect(launcher.launches, isEmpty);
      },
    );
  });

  group('Citation', () {
    // composites.test.tsx:71
    testWidgets('Citation shows its source on click', (tester) async {
      await renderStandard(tester, [
        {
          'id': 'root',
          'component': 'Row',
          'children': ['t', 'c'],
        },
        {
          'id': 't',
          'component': 'Text',
          'text': 'Vienna has 1.9M people',
          'inline': true,
        },
        {
          'id': 'c',
          'component': 'Citation',
          'index': 2,
          'title': 'Vienna population',
          'url': 'https://en.wikipedia.org/wiki/Vienna',
          'snippet': '1.9 million inhabitants',
        },
      ]);
      final marker = _button(tester, 'Source 2');
      expect(find.text('Vienna population'), findsNothing);
      await tester.tap(marker);
      await tester.pump();
      expect(find.text('Vienna population'), findsOneWidget);
      expect(find.text('1.9 million inhabitants'), findsOneWidget);
      expect(find.text('Open source'), findsOneWidget);
      final launcher = fakeUrlLauncher();
      await tester.tap(find.text('Open source'));
      await tester.pump();
      expect(
        launcher.opened,
        contains(openedInNewTab('https://en.wikipedia.org/wiki/Vienna')),
      );
    });

    testWidgets('Citation shows its source on hover', (tester) async {
      await renderStandard(tester, [
        {
          'id': 'root',
          'component': 'Citation',
          'index': 1,
          'title': 'Vienna',
          'url': 'https://en.wikipedia.org/wiki/Vienna',
          'snippet': '1.9 million inhabitants',
        },
      ]);
      expect(find.text('Vienna'), findsNothing);
      final gesture = await tester.createGesture(kind: PointerDeviceKind.mouse);
      await gesture.addPointer(location: Offset.zero);
      addTearDown(gesture.removePointer);
      await gesture.moveTo(tester.getCenter(_button(tester, 'Source 1')));
      await tester.pump();
      expect(find.text('Vienna'), findsOneWidget);
      expect(find.text('Open source'), findsOneWidget);
    });
  });

  group('FollowUp and EntityCard', () {
    // composites.test.tsx:99
    testWidgets("FollowUp dispatches the item's message as an action", (
      tester,
    ) async {
      final view = await renderStandard(tester, [
        {
          'id': 'root',
          'component': 'FollowUp',
          'title': 'Next',
          'items': [
            'Cheaper version',
            {'label': 'Luxury', 'message': 'Make it luxury'},
          ],
          'onFollowUp': {
            'event': {'name': 'follow_up'},
          },
        },
      ]);
      await tester.tap(_button(tester, 'Luxury'));
      await tester.pump();
      expect(view.actions, hasLength(1));
      expect(view.actions.single.name, 'follow_up');
      expect(view.actions.single.context, {'message': 'Make it luxury'});
    });

    // composites.test.tsx:119
    testWidgets('FollowUp sends its message without an onFollowUp binding', (
      tester,
    ) async {
      final view = await renderStandard(tester, [
        {
          'id': 'root',
          'component': 'FollowUp',
          'items': ['Make it cheaper'],
        },
      ]);
      await tester.tap(_button(tester, 'Make it cheaper'));
      await tester.pump();
      final action = view.actions.single;
      expect(action.name, 'follow_up');
      expect(action.sourceComponentId, 'root');
      expect(action.userMessage, 'Make it cheaper');
    });

    // composites.test.tsx:136
    testWidgets('EntityCard renders title, meta, badge, rating and action '
        'buttons', (tester) async {
      final view = await renderStandard(tester, [
        {
          'id': 'root',
          'component': 'EntityCard',
          'title': 'Café Central',
          'subtitle': 'Coffee house',
          'description': 'Grand historic café.',
          'meta': 'Open until 22:00',
          'badge': {'label': 'Popular', 'color': 'success'},
          'rating': 4.5,
          'ratingCount': 1200,
          'actions': [
            {'label': 'Pick'},
          ],
          'onAction': {
            'event': {'name': 'pick'},
          },
        },
      ]);
      expect(find.text('Café Central'), findsOneWidget);
      expect(find.text('Open until 22:00'), findsOneWidget);
      expect(find.text('Popular'), findsOneWidget);
      expect(find.bySemanticsLabel('4.5 out of 5'), findsOneWidget);
      await tester.tap(_button(tester, 'Pick'));
      await tester.pump();
      expect(view.actions, hasLength(1));
      expect(view.actions.single.name, 'pick');
      expect(view.actions.single.context, {'label': 'Pick'});
    });

    // composites.test.tsx:162
    testWidgets('EntityCard with href opens the page and a button with href '
        'opens its URL', (tester) async {
      final launcher = fakeUrlLauncher();
      final view = await renderStandard(tester, [
        {
          'id': 'root',
          'component': 'EntityCard',
          'title': 'Sacher',
          'href': 'https://sacher.example',
          'actions': [
            {'label': 'Directions', 'href': 'https://maps.example'},
          ],
        },
      ]);
      await tester.tap(_button(tester, 'Directions'));
      await tester.pump();
      await tester.tap(find.text('Sacher'));
      await tester.pump();
      expect(launcher.opened, [
        openedInNewTab('https://maps.example'),
        openedInNewTab('https://sacher.example'),
      ]);
      expect(view.actions, isEmpty);
    });
  });

  group('beyond composites.test.tsx (ours)', () {
    // composites.tsx:534: a clickable card is `cursor: pointer`, inherited
    // by its text, and nothing makes it `user-select: none`, so a page's
    // selection still reaches the title. In a host's SelectionArea the
    // pointer shows over the text, a tap opens the card, and the title is
    // registered for selection (a SelectionContainer.disabled round the
    // card fails the last check).
    testWidgets('EntityCard in a SelectionArea: the click cursor over its '
        'text, a tap opens it, its text stays selectable', (tester) async {
      final launcher = fakeUrlLauncher();
      final view = await renderStandard(tester, [
        {
          'id': 'root',
          'component': 'EntityCard',
          'title': 'Sacher',
          'href': 'https://sacher.example',
        },
      ]);
      await tester.pumpWidget(
        surfaceApp(
          view.surface,
          theme: A2uiKitTheme.standard(Brightness.light),
          view: SelectionArea(child: view.surfaceView()),
        ),
      );
      await tester.pump();
      final title = find.text('Sacher');
      final mouse = await tester.createGesture(kind: PointerDeviceKind.mouse);
      addTearDown(mouse.removePointer);
      await mouse.addPointer(location: tester.getCenter(title));
      await tester.pump();
      expect(
        RendererBinding.instance.mouseTracker.debugDeviceActiveCursor(1),
        SystemMouseCursors.click,
      );
      expect(SelectionContainer.maybeOf(tester.element(title)), isNotNull);
      await tester.tap(title);
      await tester.pump();
      expect(launcher.opened, [openedInNewTab('https://sacher.example')]);
    });

    testWidgets('EntityCard reads a whole rating as JavaScript writes it', (
      tester,
    ) async {
      await renderStandard(tester, [
        {'id': 'root', 'component': 'EntityCard', 'title': 'Inn', 'rating': 4},
      ]);
      // `${clamped} out of 5`: "4.0 out of 5" would be toFixed's text.
      expect(find.bySemanticsLabel('4 out of 5'), findsOneWidget);
      expect(find.text('4.0'), findsOneWidget);
    });

    testWidgets('EntityCard sizes a percent width against its parent', (
      tester,
    ) async {
      await renderStandard(tester, [
        {
          'id': 'root',
          'component': 'EntityCard',
          'title': 'Half',
          'width': '50%',
        },
      ]);
      final card = find
          .ancestor(of: find.text('Half'), matching: find.byType(ClipRRect))
          .first;
      final parent = find
          .ancestor(of: card, matching: find.byType(Align))
          .first;
      // A percent the length can't resolve would fill the whole width.
      expect(tester.getSize(card).width, tester.getSize(parent).width / 2);
    });

    // A Row's items and a Grid's `auto` track ask for intrinsic widths;
    // the LayoutBuilder the card had threw there. `width: 30` is 120px
    // (composites.tsx:527), its max-content contribution: an `auto` track
    // sized from the child's own content, or a throw, fails this.
    testWidgets('EntityCard in a Row and in an auto Grid track: intrinsic '
        'widths, no throw', (tester) async {
      await renderStandard(tester, [
        {
          'id': 'root',
          'component': 'Column',
          'children': ['row', 'grid'],
        },
        {
          'id': 'row',
          'component': 'Row',
          'children': ['r1', 'r2'],
        },
        {'id': 'r1', 'component': 'EntityCard', 'title': 'One', 'width': 30},
        {'id': 'r2', 'component': 'EntityCard', 'title': 'Two'},
        {
          'id': 'grid',
          'component': 'Grid',
          'columns': 'auto 1fr',
          'children': ['g1', 'g2'],
        },
        {'id': 'g1', 'component': 'EntityCard', 'title': 'Pin', 'width': 30},
        {'id': 'g2', 'component': 'EntityCard', 'title': 'Rest'},
      ]);
      expect(tester.takeException(), isNull);
      Finder card(String title) => find
          .ancestor(of: find.text(title), matching: find.byType(ClipRRect))
          .first;
      expect(tester.getSize(card('One')).width, 120);
      expect(tester.getSize(card('Pin')).width, 120);
      expect(
        tester.getTopLeft(card('Rest')).dx,
        greaterThanOrEqualTo(tester.getTopRight(card('Pin')).dx),
      );
    });

    // A parent that measures before it lays out (CssFlex and CssGrid when
    // they are measured, a table's cells) asks for a dry layout or an
    // intrinsic height at the width it offers. A card of
    // `width: 30` (120px) wraps its title at 120px, so each answer must be
    // the card at 120px: passing the offered width through (a plain
    // RenderProxyBox) answers for a full-width card, shorter than the one
    // drawn.
    testWidgets('EntityCard of a fixed width: dry layout and intrinsic '
        'height match its layout', (tester) async {
      await renderStandard(tester, [
        {
          'id': 'root',
          'component': 'EntityCard',
          'title': 'One two three four five six',
          'width': 30,
        },
      ]);
      final card = find
          .ancestor(
            of: find.text('One two three four five six'),
            matching: find.byType(ClipRRect),
          )
          .first;
      final root = tester.renderObject<RenderBox>(
        find.ancestor(of: card, matching: find.byType(Align)).first,
      );
      expect(tester.getSize(card).width, 120);
      final offered = root.constraints;
      expect(offered.maxWidth, greaterThan(240));
      expect(root.getDryLayout(offered), root.size);
      expect(root.getMaxIntrinsicHeight(offered.maxWidth), root.size.height);
      expect(root.getMinIntrinsicHeight(offered.maxWidth), root.size.height);
    });

    testWidgets('EntityCard takes a one-number imageAspectRatio', (
      tester,
    ) async {
      await renderStandard(tester, [
        {
          'id': 'root',
          'component': 'EntityCard',
          'title': 'Wide',
          'image': 'https://example.com/a.png',
          'imageAspectRatio': '1.5',
        },
      ]);
      // CSS `aspect-ratio: 1.5`; the 4 / 3 fallback would read 1.333.
      expect(
        tester.widget<AspectRatio>(find.byType(AspectRatio)).aspectRatio,
        1.5,
      );
    });

    testWidgets('FollowUp sends an empty message as written', (tester) async {
      final view = await renderStandard(tester, [
        {
          'id': 'root',
          'component': 'FollowUp',
          'items': [
            {'label': 'Go', 'message': ''},
          ],
          'onFollowUp': {
            'event': {'name': 'follow_up'},
          },
        },
      ]);
      await tester.tap(_button(tester, 'Go'));
      await tester.pump();
      // `entry.message ?? entry.label`: only a missing message falls back.
      expect(view.actions.single.context, {'message': ''});
    });
  });
}
