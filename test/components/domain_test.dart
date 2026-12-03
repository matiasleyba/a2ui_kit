// Widget tests of the playground's Domain cards.

import 'package:a2ui_kit/a2ui_kit.dart';
import 'package:a2ui_kit/src/components/playground/domain/domain_chrome.dart'
    show domainParseDate;
import 'package:a2ui_kit/src/components/playground/domain/stock_ticker.dart';
import 'package:a2ui_kit/src/theme/tone_colors.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers/harness.dart';

void main() {
  group('WeatherCard', () {
    // A playground Row asks its items for intrinsic widths; the card's
    // forecast strips are LayoutBuilders, which can't answer, so the card
    // is an inline-size container as the map cards are (it threw on main).
    // Like theirs, its width in a Row is still wrong: its max-content is 0,
    // where upstream's `w-full` takes the row's width.
    testWidgets('builds in a Row without throwing', (tester) async {
      await pumpComponents(tester, width: 420, [
        {
          'id': 'root',
          'component': 'Row',
          'children': ['w'],
        },
        {
          'id': 'w',
          'component': 'WeatherCard',
          'location': 'Oslo',
          'temp': 3,
          'condition': 'Sleet',
          'hourly': [
            {'label': 'Now', 'temp': 3, 'icon': 'cloud'},
          ],
          'daily': [
            {'label': 'Today', 'min': -1, 'max': 4, 'icon': 'snow'},
          ],
        },
      ]);
      expect(tester.takeException(), isNull);
      expect(find.text('Oslo'), findsOneWidget);
      expect(find.text('Today'), findsOneWidget);
    });

    testWidgets('draws the hero, the details and both forecasts', (
      tester,
    ) async {
      await pumpComponents(tester, [
        {
          'id': 'root',
          'component': 'WeatherCard',
          'location': 'San Francisco, CA',
          'temp': 18.4,
          'condition': 'Partly cloudy',
          'high': 21.2,
          'low': 12,
          'feels': 16.6,
          'humidity': 68.4,
          'wind': 19,
          'unit': 'C',
          'hourly': [
            {'label': 'Now', 'temp': 18, 'icon': 'cloud-sun'},
            {'label': '5 PM', 'temp': 18, 'icon': 'cloud', 'precip': 10},
          ],
          'daily': [
            {'label': 'Today', 'min': 12, 'max': 21, 'icon': 'cloud-sun'},
            {
              'label': 'Thu',
              'min': 11,
              'max': 17,
              'icon': 'rain',
              'precip': 70,
            },
          ],
        },
      ], width: 420);
      expect(find.text('San Francisco, CA'), findsOneWidget);
      expect(find.text('18'), findsOneWidget);
      expect(find.text('°C'), findsOneWidget);
      expect(find.text('Partly cloudy'), findsOneWidget);
      expect(find.text('H 21°  ·  L 12°'), findsOneWidget);
      expect(find.text('Feels like'), findsOneWidget);
      expect(find.text('17°'), findsWidgets);
      expect(find.text('68%'), findsOneWidget);
      expect(find.text('19 km/h'), findsOneWidget);
      expect(find.text('10%'), findsOneWidget);
      expect(find.text('70%'), findsOneWidget);
      expect(
        tester
            .widgetList<LucideGlyph>(find.byType(LucideGlyph))
            .map((glyph) => glyph.icon.name),
        contains('CloudSun'),
      );
      expect(tester.takeException(), isNull);
    });

    testWidgets('guesses a storm and uses miles in F', (tester) async {
      await pumpComponents(tester, [
        {
          'id': 'root',
          'component': 'WeatherCard',
          'location': 'Denver',
          'temp': 70,
          'condition': 'Thunderstorms',
          'wind': 12,
          'unit': 'F',
        },
      ]);
      expect(find.text('12 mph'), findsOneWidget);
      expect(
        tester
            .widgetList<LucideGlyph>(find.byType(LucideGlyph))
            .map((g) => g.icon.name),
        contains('CloudLightning'),
      );
    });

    testWidgets('stays inside 320px at text scale 2', (tester) async {
      await pumpComponents(
        tester,
        [
          {
            'id': 'root',
            'component': 'WeatherCard',
            'location': 'A very long place name that must truncate',
            'temp': -3.2,
            'condition': 'Snow',
            'hourly': [
              for (var i = 0; i < 8; i++)
                {'label': '${i}h', 'temp': i.toDouble(), 'precip': i * 10},
            ],
            'daily': [
              {'label': 'Today', 'min': -5, 'max': 1},
            ],
          },
        ],
        width: 320,
        textScale: 2,
      );
      expect(find.text('-3'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  });

  group('ProfileCard', () {
    testWidgets('draws the person and opens each contact', (tester) async {
      final opened = <Uri>[];
      await pumpComponents(
        tester,
        [
          {
            'id': 'root',
            'component': 'ProfileCard',
            'name': 'Maya Chen',
            'role': 'Staff Engineer',
            'company': 'Northwind',
            'location': 'Seattle, WA',
            'bio': 'Builds the realtime sync layer.',
            'email': 'maya@northwind.dev',
            'phone': '+1 206 555 0142',
            'website': 'mayachen.dev',
            'tags': ['Rust'],
            'stats': [
              {'label': 'Projects', 'value': '24'},
              {'label': 'Years', 'value': '9'},
            ],
          },
        ],
        catalog: a2uiKitCatalog(options: A2uiKitOptions(onOpenUrl: opened.add)),
      );
      expect(find.text('Maya Chen'), findsOneWidget);
      expect(find.text('MC'), findsOneWidget);
      expect(find.text('Staff Engineer'), findsOneWidget);
      expect(find.text('at'), findsOneWidget);
      expect(find.text('Northwind'), findsOneWidget);
      expect(find.text('Seattle, WA'), findsOneWidget);
      expect(find.text('Rust'), findsOneWidget);
      expect(find.text('24'), findsOneWidget);
      expect(find.text('mayachen.dev'), findsOneWidget);

      await tester.tap(find.text('maya@northwind.dev'));
      await tester.pump();
      await tester.tap(find.text('+1 206 555 0142'));
      await tester.pump();
      await tester.tap(find.text('mayachen.dev'));
      await tester.pump();
      expect(opened.map((u) => u.toString()), [
        'mailto:maya@northwind.dev',
        'tel:+12065550142',
        'https://mayachen.dev',
      ]);
      expect(tester.takeException(), isNull);
    });
  });

  group('ReceiptCard', () {
    testWidgets('sums the lines and tints a paid status', (tester) async {
      await pumpComponents(tester, [
        {
          'id': 'root',
          'component': 'ReceiptCard',
          'merchant': 'Fieldnote Supply Co.',
          'orderId': '#FN-48213',
          'date': 'Oct 14, 2026',
          'status': 'paid',
          'items': [
            {'name': 'Notebook', 'qty': 2, 'price': 18},
            {'name': 'Pen', 'qty': 1, 'price': 64, 'note': 'Engraved'},
            {'name': 'Ink', 'qty': 3, 'price': 6.5},
          ],
          'shipping': 0,
          'discount': 10,
          'tax': 9.62,
          'payment': 'Visa ending 4242',
        },
      ]);
      expect(find.text('Fieldnote Supply Co.'), findsOneWidget);
      expect(find.text('Order #FN-48213  ·  Oct 14, 2026'), findsOneWidget);
      expect(find.text('Paid'), findsOneWidget);
      expect(find.text('Engraved'), findsOneWidget);
      expect(find.text(r'$36.00'), findsOneWidget);
      expect(find.text(r'$19.50'), findsOneWidget);
      expect(find.text(r'$119.50'), findsOneWidget);
      expect(find.text('Free'), findsOneWidget);
      expect(find.text(r'-$10.00'), findsOneWidget);
      expect(find.text(r'$9.62'), findsOneWidget);
      expect(find.text(r'$119.12'), findsOneWidget);
      expect(find.text('Visa ending 4242'), findsOneWidget);
      expect(
        tester.widget<Text>(find.text('Paid')).style!.color,
        TailwindPalette.emerald[700],
      );
      expect(tester.takeException(), isNull);
    });

    testWidgets('a cancelled status is rose and an empty list shimmers', (
      tester,
    ) async {
      await pumpComponents(tester, [
        {
          'id': 'root',
          'component': 'ReceiptCard',
          'merchant': 'Closed',
          'status': 'cancelled',
          'items': <Object?>[],
          'currency': 'nope',
        },
      ]);
      expect(find.text('Cancelled'), findsOneWidget);
      expect(
        tester.widget<Text>(find.text('Cancelled')).style!.color,
        TailwindPalette.rose[700],
      );
      expect(find.text('nope 0.00'), findsNWidgets(2));
      expect(tester.takeException(), isNull);
    });

    testWidgets('stays inside 320px at text scale 2', (tester) async {
      await pumpComponents(
        tester,
        [
          {
            'id': 'root',
            'component': 'ReceiptCard',
            'merchant': 'Fieldnote Supply Co.',
            'orderId': '#FN-48213',
            'date': 'Oct 14, 2026',
            'status': 'Paid',
            'items': [
              {'name': 'Dot grid notebook, A5', 'qty': 2, 'price': 18},
              {
                'name': 'Brass fountain pen',
                'qty': 1,
                'price': 64,
                'note': 'Fine nib, engraved',
              },
              {'name': 'Ink cartridges, blue black', 'qty': 3, 'price': 6.5},
            ],
            'shipping': 0,
            'discount': 10,
            'tax': 9.62,
            'payment': 'Visa ending 4242',
          },
        ],
        width: 320,
        textScale: 2,
      );
      expect(find.text('Paid'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  });

  group('EventCard', () {
    testWidgets('parses the date and sends the RSVP', (tester) async {
      final surfaces = await pumpComponents(tester, [
        {
          'id': 'root',
          'component': 'EventCard',
          'title': 'Agentic UI Meetup',
          'date': '2026-11-14',
          'time': '6:30 PM',
          'venue': 'The Foundry',
          'host': 'Bay Area AI Builders',
          'description': 'Three short talks.',
          'attendees': 1480,
          'tags': ['Free'],
          'onAction': {
            'event': {'name': 'rsvp'},
          },
        },
      ], width: 420);
      expect(find.text('Nov'), findsOneWidget);
      expect(find.text('14'), findsOneWidget);
      expect(find.text('Sat'), findsOneWidget);
      expect(find.text('6:30 PM'), findsOneWidget);
      expect(find.text('The Foundry'), findsOneWidget);
      expect(find.text('Hosted by Bay Area AI Builders'), findsOneWidget);
      expect(find.text('1,480 going'), findsOneWidget);
      expect(find.text('Free'), findsOneWidget);
      await tester.tap(find.text('RSVP'));
      await tester.pump();
      expect(surfaces.actions.map((a) => a.name), ['rsvp']);
      expect(surfaces.actions.single.context, isEmpty);
      expect(tester.takeException(), isNull);
    });

    testWidgets('a free-text date stays beside the time', (tester) async {
      await pumpComponents(tester, [
        {
          'id': 'root',
          'component': 'EventCard',
          'title': 'Sometime',
          'date': 'next Friday',
          'time': 'noon',
        },
      ]);
      expect(find.text('Date'), findsOneWidget);
      expect(find.text('?'), findsOneWidget);
      expect(find.text('next Friday, noon'), findsOneWidget);
      expect(find.text('RSVP'), findsNothing);
    });

    testWidgets('draws the image header when image is set', (tester) async {
      await pumpComponents(tester, [
        {
          'id': 'root',
          'component': 'EventCard',
          'title': 'With photo',
          'image': 'https://example.com/meetup.jpg',
          'date': '2026-11-14',
        },
      ], width: 420);
      // Network URL is wired; the host fails so DomainCover hides the
      // bitmap, but the 128px header shell still lays out above the title.
      final title = tester.getTopLeft(find.text('With photo'));
      expect(title.dy, greaterThan(60));
      expect(tester.takeException(), isNull);
    });

    testWidgets('reads Nov 14, 2026', (tester) async {
      await pumpComponents(tester, [
        {
          'id': 'root',
          'component': 'EventCard',
          'title': 'Named',
          'date': 'Nov 14, 2026',
        },
      ]);
      expect(find.text('Nov'), findsOneWidget);
      expect(find.text('Sat'), findsOneWidget);
    });
  });

  group('StockTicker', () {
    testWidgets('draws the quote, the gain and the sparkline', (tester) async {
      await pumpComponents(tester, [
        {
          'id': 'root',
          'component': 'StockTicker',
          'symbol': 'HLVR',
          'name': 'Kestrel Robotics Inc.',
          'price': 182.47,
          'change': 3.21,
          'changePct': 1.79,
          'sample': true,
          'series': [176.2, 182.47],
          'stats': [
            {'label': 'Open', 'value': '179.40'},
          ],
        },
      ], width: 420);
      expect(find.text('HLVR'), findsNWidgets(2));
      expect(find.text('Kestrel Robotics Inc.'), findsOneWidget);
      expect(find.text(r'$182.47'), findsOneWidget);
      expect(find.text('+3.21 (+1.79%)'), findsOneWidget);
      expect(find.text('Sample data'), findsOneWidget);
      expect(find.text('Open'), findsOneWidget);
      expect(find.text('179.40'), findsOneWidget);
      expect(find.byType(StockSparklinePainter), findsNothing);
      expect(
        find.byWidgetPredicate(
          (w) => w is CustomPaint && w.painter is StockSparklinePainter,
        ),
        findsOneWidget,
      );
      expect(
        tester.widget<Text>(find.text('+3.21 (+1.79%)')).style!.color,
        TailwindPalette.emerald[700],
      );
      expect(
        tester
            .widgetList<LucideGlyph>(find.byType(LucideGlyph))
            .map((g) => g.icon.name),
        contains('ArrowUpRight'),
      );
    });

    testWidgets('a loss is rose and hides the tile under 300px', (
      tester,
    ) async {
      await pumpComponents(tester, [
        {
          'id': 'root',
          'component': 'StockTicker',
          'symbol': 'ABCDXYZ',
          'price': 10,
          'change': -1.5,
          'series': [1],
        },
      ], width: 280);
      expect(find.text('ABCDXYZ'), findsOneWidget);
      expect(find.text('ABCD'), findsNothing);
      expect(find.text('-1.50'), findsOneWidget);
      expect(
        tester.widget<Text>(find.text('-1.50')).style!.color,
        TailwindPalette.rose[700],
      );
      expect(
        find.byWidgetPredicate(
          (w) => w is CustomPaint && w.painter is StockSparklinePainter,
        ),
        findsNothing,
      );
    });

    testWidgets('dark mode uses the night gain colour', (tester) async {
      await pumpComponents(tester, [
        {
          'id': 'root',
          'component': 'StockTicker',
          'symbol': 'UP',
          'price': 2,
          'changePct': 1,
        },
      ], brightness: Brightness.dark);
      expect(
        tester.widget<Text>(find.text(' (+1.00%)')).style!.color,
        TailwindPalette.emerald[400],
      );
    });

    testWidgets('stays inside 320px at text scale 2', (tester) async {
      await pumpComponents(
        tester,
        [
          {
            'id': 'root',
            'component': 'StockTicker',
            'symbol': 'HLVR',
            'name': 'Kestrel Robotics Inc.',
            'price': 182.47,
            'change': 3.21,
            'changePct': 1.79,
            'sample': true,
            'series': [176.2, 182.47],
            'stats': [
              {'label': 'Open', 'value': '179.40'},
              {'label': 'High', 'value': '183.12'},
            ],
          },
        ],
        width: 320,
        textScale: 2,
      );
      expect(find.text('Sample data'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  });

  group('RecipeCard', () {
    Future<void> pumpRecipe(WidgetTester tester, {required double width}) {
      return pumpComponents(tester, [
        {
          'id': 'root',
          'component': 'RecipeCard',
          'title': 'Pesto',
          'time': '25 min',
          'servings': 2,
          'difficulty': 'Easy',
          'tags': ['Vegetarian'],
          'ingredients': ['Farfalle', 'Basil'],
          'steps': ['Boil.', 'Toss.'],
        },
      ], width: width);
    }

    testWidgets('checks an ingredient and keeps it', (tester) async {
      await pumpRecipe(tester, width: 360);
      expect(find.text('0/2'), findsOneWidget);
      expect(find.text('2 servings'), findsOneWidget);
      expect(find.text('1'), findsOneWidget);
      expect(find.text('2'), findsOneWidget);
      await tester.tap(find.text('Farfalle'));
      await tester.pump();
      expect(find.text('1/2'), findsOneWidget);
      expect(
        tester.widget<Text>(find.text('Farfalle')).style!.decoration,
        TextDecoration.lineThrough,
      );
      await tester.tap(find.text('Farfalle'));
      await tester.pump();
      expect(find.text('0/2'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('draws the image header when image is set', (tester) async {
      await pumpComponents(tester, [
        {
          'id': 'root',
          'component': 'RecipeCard',
          'title': 'Pesto pasta',
          'image': 'https://example.com/pesto.jpg',
          'ingredients': ['Basil'],
          'steps': ['Blend.'],
        },
      ], width: 420);
      // Network URL is wired; the host fails so DomainCover hides the
      // bitmap, but the 160px header shell still lays out above the title.
      final title = tester.getTopLeft(find.text('Pesto pasta'));
      expect(title.dy, greaterThan(80));
      expect(tester.takeException(), isNull);
    });

    testWidgets('stacks under 520px and sits side by side above it', (
      tester,
    ) async {
      await pumpRecipe(tester, width: 400);
      final stackedSteps = tester.getTopLeft(find.text('Steps')).dy;
      final stackedIngredients = tester.getTopLeft(find.text('Ingredients')).dy;
      expect(stackedSteps, greaterThan(stackedIngredients + 20));

      await pumpRecipe(tester, width: 640);
      expect(
        (tester.getTopLeft(find.text('Steps')).dy -
                tester.getTopLeft(find.text('Ingredients')).dy)
            .abs(),
        lessThan(4),
      );
    });

    testWidgets('stays inside 320px at text scale 2', (tester) async {
      await pumpComponents(
        tester,
        [
          {
            'id': 'root',
            'component': 'RecipeCard',
            'title':
                'A very long recipe title that wraps onto more than one line',
            'ingredients': [
              'A long ingredient that should wrap rather than throw',
            ],
            'steps': ['A long step that should wrap rather than throw'],
          },
        ],
        width: 320,
        textScale: 2,
      );
      expect(tester.takeException(), isNull);
    });
  });

  group('dates as new Date reads them (ours)', () {
    test('words, slashes and a weekday in front, at local midnight', () {
      final day = DateTime(2026, 11, 14);
      for (final text in [
        'Nov 14 2026',
        'Nov 14, 2026',
        'November 14, 2026',
        'Sat, Nov 14, 2026',
        'Saturday, November 14, 2026',
        '14 Nov 2026',
        '11/14/2026',
        '2026/11/14',
      ]) {
        expect(domainParseDate(text), day, reason: text);
      }
    });

    test('a year and month is UTC, as JavaScript reads it', () {
      expect(domainParseDate('2026-11'), DateTime.utc(2026, 11).toLocal());
    });

    test('free text is null', () {
      expect(domainParseDate('Tomorrow evening'), isNull);
      expect(domainParseDate('Smarch 14 2026'), isNull);
    });
  });

  group('EventCard time line (ours)', () {
    testWidgets('wraps where venue and host stay on one line', (tester) async {
      const time = 'Doors at 6:30 PM, talks from 7 PM, drinks after 9 PM';
      await pumpComponents(tester, [
        {
          'id': 'root',
          'component': 'EventCard',
          'title': 'Long evening',
          'date': '2026-11-14',
          'time': time,
          'venue': 'The Foundry',
        },
      ], width: 320);
      final line = tester.widget<Text>(find.textContaining('Doors at 6:30 PM'));
      expect(line.maxLines, isNull);
      expect(tester.widget<Text>(find.text('The Foundry')).maxLines, 1);
    });
  });
}
