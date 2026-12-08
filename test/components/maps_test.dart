// Widget tests of MapView, RouteMap, LocationCard and PlaceList.

import 'package:a2ui_kit/a2ui_kit.dart';
import 'package:flutter/material.dart' show ColorScheme;
import 'package:flutter/widgets.dart';
import 'package:flutter_map/flutter_map.dart' show FlutterMap;
import 'package:flutter_test/flutter_test.dart';

import '../helpers/harness.dart';

CatalogImplementation _catalog({A2uiOpenUrl? onOpenUrl}) => a2uiKitCatalog(
  options: A2uiKitOptions(
    mapTiles: A2uiMapTiles.offlineTiles,
    onOpenUrl: onOpenUrl,
  ),
);

void main() {
  group('MapView', () {
    testWidgets('draws the title, place count and marker chips', (
      tester,
    ) async {
      await pumpComponents(tester, catalog: _catalog(), width: 420, [
        {
          'id': 'root',
          'component': 'MapView',
          'title': 'Weekend in Lisbon',
          'height': 240,
          'markers': [
            {'name': 'Belém Tower', 'lat': 38.6916, 'lon': -9.216},
            {'name': 'LX Factory', 'lat': 38.7036, 'lon': -9.1786},
          ],
        },
      ]);
      expect(find.text('Weekend in Lisbon'), findsOneWidget);
      expect(find.text('2 places'), findsOneWidget);
      expect(find.text('Belém Tower'), findsOneWidget);
      expect(find.text('LX Factory'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    // `<Marker anchor="bottom">` (map-canvas.tsx): the bottom of the pin,
    // its shadow ellipse, is on the place. One marker centres the camera
    // on it, so that is the middle of the map.
    testWidgets('a pin stands on its place, the ellipse under the diamond', (
      tester,
    ) async {
      await pumpComponents(tester, catalog: _catalog(), width: 420, [
        {
          'id': 'root',
          'component': 'MapView',
          'height': 240,
          'markers': [
            {'name': 'Belém Tower', 'lat': 38.6916, 'lon': -9.216},
          ],
        },
      ]);
      expect(tester.takeException(), isNull);
      final pin = find.byWidgetPredicate(
        (widget) => widget.runtimeType.toString() == '_PinGlyph',
      );
      expect(pin, findsOneWidget);
      final ellipse = tester.getRect(
        find.descendant(of: pin, matching: find.byType(ImageFiltered)),
      );
      final map = tester.getCenter(find.byType(FlutterMap));
      expect(ellipse.bottomCenter.dx, closeTo(map.dx, .5));
      expect(ellipse.bottomCenter.dy, closeTo(map.dy, .5));
      // `mt-[3px]`: 3px under the 26px diamond box, centred 20px down the
      // pin's 40px slot.
      expect(ellipse.top - tester.getRect(pin).top, 20 + 13 + 3);
    });
  });

  group('RouteMap', () {
    testWidgets('draws from → to, distance and duration', (tester) async {
      await pumpComponents(tester, catalog: _catalog(), width: 420, [
        {
          'id': 'root',
          'component': 'RouteMap',
          'title': 'Cycling route',
          'from': 'Golden Gate Park',
          'to': 'Ferry Building',
          'distance': '8.4 km',
          'duration': '32 min',
          'height': 240,
          'coordinates': [
            [-122.4862, 37.7694],
            [-122.4192, 37.7752],
            [-122.3936, 37.7955],
          ],
        },
      ]);
      expect(find.text('Cycling route'), findsOneWidget);
      expect(find.textContaining('Golden Gate Park'), findsOneWidget);
      expect(find.textContaining('Ferry Building'), findsOneWidget);
      expect(find.text('8.4 km'), findsOneWidget);
      expect(find.text('32 min'), findsOneWidget);
      expect(find.text('Start'), findsOneWidget);
      expect(find.text('Destination'), findsOneWidget);
      expect(find.text('3 waypoints'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('shows a skeleton when the route is too short', (tester) async {
      await pumpComponents(tester, catalog: _catalog(), [
        {
          'id': 'root',
          'component': 'RouteMap',
          'from': 'A',
          'to': 'B',
          'coordinates': [
            [-122.4, 37.7],
          ],
        },
      ]);
      expect(find.text('Plotting route'), findsOneWidget);
    });
  });

  group('LocationCard', () {
    testWidgets('draws the place and opens Directions / Open map', (
      tester,
    ) async {
      final opened = <Uri>[];
      await pumpComponents(tester, catalog: _catalog(onOpenUrl: opened.add), [
        {
          'id': 'root',
          'component': 'LocationCard',
          'name': 'Blue Bottle Coffee',
          'address': '66 Mint St, San Francisco, CA 94103',
          'lat': 37.7825,
          'lon': -122.4073,
          'category': 'Coffee shop',
          'rating': 4.6,
          'hours': 'Open until 6 PM',
        },
      ]);
      expect(find.text('Blue Bottle Coffee'), findsOneWidget);
      expect(find.text('66 Mint St, San Francisco, CA 94103'), findsOneWidget);
      expect(find.text('Coffee shop'), findsOneWidget);
      expect(find.text('4.6'), findsOneWidget);
      expect(find.text('Open until 6 PM'), findsOneWidget);

      await tester.tap(find.text('Directions'));
      await tester.pump();
      await tester.tap(find.text('Open map'));
      await tester.pump();

      expect(opened, hasLength(2));
      expect(opened[0].host, 'www.google.com');
      expect(opened[1].host, 'www.openstreetmap.org');
      expect(tester.takeException(), isNull);
    });

    // RULEBOOK §2 `overflow: hidden` (maps.tsx:271, `a2-card
    // overflow-hidden`): the map is clipped to the card's padding box, 1px
    // inside the border with the radius less 1, so it never paints over
    // the border's top corners. main's DecoratedBox and full-radius clip
    // fail this.
    testWidgets('keeps the map inside the card border', (tester) async {
      final theme = A2uiKitTheme.playground(Brightness.light);
      await pumpComponents(tester, catalog: _catalog(), theme: theme, [
        {
          'id': 'root',
          'component': 'LocationCard',
          'name': 'Cafe',
          'lat': 37.7825,
          'lon': -122.4073,
        },
      ]);
      final clip = find
          .ancestor(of: find.text('Cafe'), matching: find.byType(ClipRRect))
          .last;
      final card = find
          .ancestor(of: clip, matching: find.byType(Container))
          .first;
      expect(
        tester.widget<ClipRRect>(clip).borderRadius,
        BorderRadius.circular(theme.playground.radius - 1),
      );
      expect(tester.getRect(clip), tester.getRect(card).deflate(1));
    });

    // maps.tsx:320 is shadcn's default Button: `bg-primary
    // text-primary-foreground` (ui/button.tsx:12), the playground's
    // `--primary` pair (globals.css:65-66, :103-104), pinned as literals.
    // The accent with white ink, as before, fails the dark case.
    for (final (brightness, fill, ink) in [
      (Brightness.light, 0xff6b40c9, 0xfffaf9fd),
      (Brightness.dark, 0xffa88dff, 0xff0d0c15),
    ]) {
      testWidgets('Directions is --primary with its foreground '
          '(${brightness.name})', (tester) async {
        await pumpComponents(
          tester,
          catalog: _catalog(),
          brightness: brightness,
          theme: A2uiKitTheme.playground(brightness),
          [
            {
              'id': 'root',
              'component': 'LocationCard',
              'name': 'Cafe',
              'lat': 37.7825,
              'lon': -122.4073,
            },
          ],
        );
        final label = find.text('Directions');
        final button = tester.widget<AnimatedContainer>(
          find.ancestor(of: label, matching: find.byType(AnimatedContainer)),
        );
        expect((button.decoration! as BoxDecoration).color!.toARGB32(), fill);
        expect(tester.widget<Text>(label).style!.color!.toARGB32(), ink);
      });
    }

    // A host's accent (A2uiKitTheme.fromColorScheme: the scheme's primary)
    // takes the violet's place, with its on-primary.
    testWidgets('Directions follows a host accent', (tester) async {
      final scheme = ColorScheme.fromSeed(seedColor: const Color(0xff0b7a4b));
      await pumpComponents(
        tester,
        catalog: _catalog(),
        theme: A2uiKitTheme.fromColorScheme(scheme),
        [
          {
            'id': 'root',
            'component': 'LocationCard',
            'name': 'Cafe',
            'lat': 37.7825,
            'lon': -122.4073,
          },
        ],
      );
      final label = find.text('Directions');
      final button = tester.widget<AnimatedContainer>(
        find.ancestor(of: label, matching: find.byType(AnimatedContainer)),
      );
      expect((button.decoration! as BoxDecoration).color, scheme.primary);
      expect(tester.widget<Text>(label).style!.color, scheme.onPrimary);
    });

    testWidgets('grows the category chip with the text scale', (tester) async {
      Future<Size> labelAt(double textScale) async {
        await pumpComponents(
          tester,
          catalog: _catalog(),
          textScale: textScale,
          // Wide card + short name so the chip is not squeezed by the title.
          width: 720,
          [
            {
              'id': 'root',
              'component': 'LocationCard',
              'name': 'Cafe',
              'lat': 37.7825,
              'lon': -122.4073,
              'category': 'Coffee shop',
            },
          ],
        );
        expect(tester.takeException(), isNull);
        return tester.getSize(find.text('Coffee shop'));
      }

      final normal = await labelAt(1);
      final huge = await labelAt(2);
      expect(huge.width, greaterThan(normal.width * 1.8));
      expect(huge.height, greaterThan(normal.height * 1.8));
      final chip = tester.getSize(
        find
            .ancestor(
              of: find.text('Coffee shop'),
              matching: find.byType(Container),
            )
            .first,
      );
      expect(chip.width, greaterThanOrEqualTo(huge.width));
      expect(chip.height, greaterThanOrEqualTo(huge.height));
    });
  });

  group('PlaceList', () {
    testWidgets('draws the list and highlights a tapped row', (tester) async {
      await pumpComponents(tester, catalog: _catalog(), width: 600, [
        {
          'id': 'root',
          'component': 'PlaceList',
          'title': 'Ramen near Shibuya',
          'source': 'Sample data',
          'height': 280,
          'places': [
            {
              'name': 'Ichiran Shibuya',
              'lat': 35.6614,
              'lon': 139.7005,
              'address': '1-22-7 Jinnan, Shibuya',
              'rating': 4.5,
              'distanceKm': 0.4,
            },
            {
              'name': 'Afuri Ebisu',
              'lat': 35.6467,
              'lon': 139.7087,
              'address': '1-1-7 Ebisu, Shibuya',
              'rating': 4.4,
              'distanceKm': 1.6,
            },
          ],
        },
      ]);
      expect(find.text('Ramen near Shibuya'), findsOneWidget);
      expect(find.text('2 results'), findsOneWidget);
      expect(find.text('Source: Sample data'), findsOneWidget);
      expect(find.text('Ichiran Shibuya'), findsOneWidget);
      expect(find.text('Afuri Ebisu'), findsOneWidget);
      expect(find.text('400 m'), findsOneWidget);

      await tester.tap(find.text('Afuri Ebisu'));
      await tester.pump();
      expect(tester.takeException(), isNull);
    });
  });

  group('bad data never throws (ours)', () {
    testWidgets('a route with lon and lat swapped drops those pairs', (
      tester,
    ) async {
      // geo.ts `validPath`: lat -122 is out of range. Kept, it made
      // LatLngBounds assert in build.
      await pumpComponents(tester, catalog: _catalog(), width: 420, [
        {
          'id': 'root',
          'component': 'RouteMap',
          'from': 'A',
          'to': 'B',
          'coordinates': [
            [37.77, -122.41],
            [37.78, -122.42],
            [-122.41, 37.77],
          ],
        },
      ]);
      await tester.pump();
      expect(tester.takeException(), isNull);
    });

    testWidgets('a map card inside a playground Row', (tester) async {
      // A CSS flex row asks its children for intrinsic widths; flutter_map's
      // LayoutBuilder can't answer them.
      await pumpComponents(tester, catalog: _catalog(), width: 420, [
        {
          'id': 'root',
          'component': 'Row',
          'children': ['map', 'list'],
        },
        {
          'id': 'map',
          'component': 'MapView',
          'markers': [
            {'name': 'Belém Tower', 'lat': 38.6916, 'lon': -9.216},
          ],
        },
        {
          'id': 'list',
          'component': 'PlaceList',
          'places': [
            {'name': 'LX Factory', 'lat': 38.7036, 'lon': -9.1786},
          ],
        },
      ]);
      await tester.pump();
      expect(tester.takeException(), isNull);
    });

    testWidgets('numbers that are not finite and a negative height', (
      tester,
    ) async {
      // `.round()` of an infinite distance or `selected` threw, and a
      // negative height broke the box constraints.
      await pumpComponents(tester, catalog: _catalog(), width: 420, [
        {
          'id': 'root',
          'component': 'PlaceList',
          'height': -5,
          'selected': double.infinity,
          'places': [
            {
              'name': 'Far',
              'lat': 38.7036,
              'lon': -9.1786,
              'distanceKm': double.negativeInfinity,
            },
          ],
        },
      ]);
      await tester.pump();
      expect(tester.takeException(), isNull);
      expect(find.text('Far'), findsOneWidget);
    });
  });

  group('credits (ours)', () {
    test('each default style names its own source', () {
      const tiles = A2uiMapTiles.openFreeMap;
      expect(
        tiles.creditFor(A2uiMapBasemap.streets).text,
        '© CARTO © OpenStreetMap contributors',
      );
      expect(
        tiles.creditFor(A2uiMapBasemap.dark).url,
        'https://carto.com/attributions',
      );
      expect(
        tiles.creditFor(A2uiMapBasemap.liberty).text,
        'OpenFreeMap © OpenMapTiles Data from OpenStreetMap',
      );
      expect(
        const A2uiMapTiles(
          attribution: 'Our tiles',
        ).creditFor(A2uiMapBasemap.liberty).text,
        'Our tiles',
      );
    });
  });
}
