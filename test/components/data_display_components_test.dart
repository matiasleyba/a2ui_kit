import 'package:a2ui_kit/a2ui_kit.dart';
import 'package:a2ui_kit/src/components/playground/data_display/radial_progress.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers/harness.dart';

final _light = A2uiKitTheme.playground(Brightness.light);

Map<String, Object?> _root(Map<String, Object?> props) => {
  'id': 'root',
  ...props,
};

void main() {
  group('Avatar', () {
    testWidgets('initials, subtitle and a status name', (tester) async {
      await pumpComponents(tester, theme: _light, [
        _root({
          'component': 'Avatar',
          'name': 'Ada Lovelace',
          'subtitle': 'Maintainer',
          'status': 'online',
        }),
      ]);
      expect(find.text('AL'), findsOneWidget);
      expect(find.text('Ada Lovelace'), findsOneWidget);
      expect(find.text('Maintainer'), findsOneWidget);
      expect(find.bySemanticsLabel('online'), findsOneWidget);
    });

    testWidgets('an empty name is Unknown and draws no text column', (
      tester,
    ) async {
      await pumpComponents(tester, theme: _light, [
        _root({'component': 'Avatar', 'name': ''}),
      ]);
      expect(find.text('U'), findsOneWidget);
      expect(find.text('Unknown'), findsNothing);
    });

    testWidgets('the disc grows with the text scale', (tester) async {
      Size sizeOf(double scale) {
        final box = tester.renderObject<RenderBox>(
          find
              .ancestor(of: find.text('AL'), matching: find.byType(SizedBox))
              .first,
        );
        return box.size;
      }

      await pumpComponents(tester, theme: _light, [
        _root({'component': 'Avatar', 'name': 'Ada Lovelace'}),
      ]);
      final normal = sizeOf(1);
      await pumpComponents(tester, theme: _light, textScale: 2, [
        _root({'component': 'Avatar', 'name': 'Ada Lovelace'}),
      ]);
      final large = sizeOf(2);
      expect(large.width, closeTo(normal.width * 2, 0.5));
      expect(large.height, closeTo(normal.height * 2, 0.5));
    });

    testWidgets('initials follow the theme brightness', (tester) async {
      Future<Color> fill(A2uiKitTheme theme) async {
        await pumpComponents(
          tester,
          theme: theme,
          brightness: theme.brightness,
          [
            _root({'component': 'Avatar', 'name': 'Ada Lovelace'}),
          ],
        );
        // MaterialApp animates a theme change; wait it out.
        await tester.pumpAndSettle();
        final box = tester.widget<DecoratedBox>(
          find
              .ancestor(
                of: find.text('AL'),
                matching: find.byType(DecoratedBox),
              )
              .first,
        );
        return (box.decoration as BoxDecoration).color!;
      }

      final light = await fill(_light);
      final dark = await fill(A2uiKitTheme.playground(Brightness.dark));
      expect(light, isNot(dark));
    });
  });

  group('AvatarGroup', () {
    testWidgets('shows max people, +N and the label', (tester) async {
      await pumpComponents(tester, theme: _light, [
        _root({
          'component': 'AvatarGroup',
          'max': 2,
          'label': 'Reviewers',
          'people': [
            {'name': 'Ada Lovelace'},
            {'name': 'Grace Hopper'},
            {'name': 'Alan Turing'},
          ],
        }),
      ]);
      expect(find.text('AL'), findsOneWidget);
      expect(find.text('GH'), findsOneWidget);
      expect(find.text('AT'), findsNothing);
      expect(find.text('+1'), findsOneWidget);
      expect(find.text('Reviewers'), findsOneWidget);
    });
  });

  group('DataTable', () {
    testWidgets('formats currency, badges and dates, and pages', (
      tester,
    ) async {
      await pumpComponents(tester, theme: _light, width: 640, [
        _root({
          'component': 'DataTable',
          'title': 'Accounts',
          'searchable': true,
          'pageSize': 1,
          'columns': [
            {'key': 'name', 'label': 'Name'},
            {'key': 'plan', 'label': 'Plan', 'format': 'badge'},
            {'key': 'mrr', 'label': 'MRR', 'format': 'currency'},
          ],
          'rows': [
            {'name': 'Northwind', 'plan': 'Active', 'mrr': 2400},
            {'name': 'Initech', 'plan': 'Trial', 'mrr': 12.5},
          ],
        }),
      ]);
      expect(find.text('Accounts'), findsOneWidget);
      expect(find.text('2 rows'), findsOneWidget);
      expect(find.text('Northwind'), findsOneWidget);
      expect(find.text('Active'), findsOneWidget);
      expect(find.text(r'$2,400'), findsOneWidget);
      expect(find.text('Initech'), findsNothing);
      expect(find.text('1-1 of 2'), findsOneWidget);

      await tester.tap(find.bySemanticsLabel('Next page'));
      await tester.pump();
      expect(find.text('Initech'), findsOneWidget);
      expect(find.text(r'$12.50'), findsOneWidget);

      await tester.enterText(find.byType(TextField), 'initech');
      await tester.pump();
      expect(find.text('Initech'), findsOneWidget);
      expect(find.text('Northwind'), findsNothing);
    });

    testWidgets('a header sorts, and a percent fraction is scaled', (
      tester,
    ) async {
      await pumpComponents(tester, theme: _light, width: 480, [
        _root({
          'component': 'DataTable',
          'columns': [
            {'key': 'name', 'label': 'Name'},
            {'key': 'share', 'label': 'Share', 'format': 'percent'},
          ],
          'rows': [
            {'name': 'B', 'share': 0.2},
            {'name': 'A', 'share': 0.5},
          ],
        }),
      ]);
      expect(find.text('20%'), findsOneWidget);
      expect(find.text('50%'), findsOneWidget);
      final b = tester.getTopLeft(find.text('B')).dy;
      final a = tester.getTopLeft(find.text('A')).dy;
      expect(b, lessThan(a));

      await tester.tap(find.text('Name'));
      await tester.pump();
      expect(
        tester.getTopLeft(find.text('A')).dy,
        lessThan(tester.getTopLeft(find.text('B')).dy),
      );
    });

    testWidgets('the search field is the playground h-7.5 height', (
      tester,
    ) async {
      await pumpComponents(tester, theme: _light, width: 640, [
        _root({
          'component': 'DataTable',
          'searchable': true,
          'columns': [
            {'key': 'name', 'label': 'Name'},
          ],
          'rows': [
            {'name': 'Ada'},
          ],
        }),
      ]);
      final field = tester.getSize(
        find.ancestor(
          of: find.byType(TextField),
          matching: find.byType(AnimatedContainer),
        ),
      );
      expect(field.height, closeTo(30, 0.5));
    });

    testWidgets('a badge stays as wide as its label', (tester) async {
      await pumpComponents(tester, theme: _light, width: 640, [
        _root({
          'component': 'DataTable',
          'columns': [
            {'key': 'plan', 'label': 'Plan', 'format': 'badge'},
            {'key': 'name', 'label': 'Name'},
          ],
          'rows': [
            {'plan': 'Active', 'name': 'Northwind'},
          ],
        }),
      ]);
      final badge = tester.getSize(find.text('Active'));
      final cell = tester.getSize(find.text('Northwind'));
      expect(badge.width, lessThan(cell.width));
    });

    testWidgets('a row grows with the text scale', (tester) async {
      Future<double> rowHeight(double scale) async {
        await pumpComponents(
          tester,
          theme: _light,
          width: 480,
          textScale: scale,
          [
            _root({
              'component': 'DataTable',
              'columns': [
                {'key': 'name', 'label': 'Name'},
              ],
              'rows': [
                {'name': 'Ada'},
              ],
            }),
          ],
        );
        return tester.getSize(find.text('Ada')).height;
      }

      final normal = await rowHeight(1);
      final large = await rowHeight(2);
      expect(large, greaterThan(normal));
    });

    testWidgets('an empty table says there are no rows', (tester) async {
      await pumpComponents(tester, theme: _light, [
        _root({
          'component': 'DataTable',
          'columns': [
            {'key': 'name', 'label': 'Name'},
          ],
          'rows': <Object?>[],
        }),
      ]);
      expect(find.text('No rows yet'), findsOneWidget);
    });
  });

  group('RadialProgress', () {
    testWidgets('centres the percent and says N of 100', (tester) async {
      await pumpComponents(tester, theme: _light, [
        _root({'component': 'RadialProgress', 'label': 'Score', 'value': 86.4}),
      ]);
      expect(find.text('86%'), findsOneWidget);
      expect(find.text('86 of 100'), findsOneWidget);
      expect(find.text('Score'), findsOneWidget);
    });

    testWidgets('display replaces the centre text', (tester) async {
      await pumpComponents(tester, theme: _light, [
        _root({'component': 'RadialProgress', 'value': 64, 'display': '64'}),
      ]);
      expect(find.text('64'), findsOneWidget);
      expect(find.text('64%'), findsNothing);
      expect(find.text('64 of 100'), findsOneWidget);
    });

    testWidgets('the ring uses the theme accent', (tester) async {
      const seed = Color(0xff00695c);
      final scheme = ColorScheme.fromSeed(seedColor: seed);
      await pumpComponents(
        tester,
        theme: A2uiKitTheme.fromColorScheme(scheme),
        [
          _root({'component': 'RadialProgress', 'value': 40}),
        ],
      );
      final ring = tester.widget<RadialProgressRing>(
        find.byType(RadialProgressRing),
      );
      expect(ring.color, scheme.primary);
      expect(
        ring.color,
        isNot(
          A2uiKitTheme.playground(
            Brightness.light,
          ).playground.toneColor(A2uiTone.accent),
        ),
      );
    });

    testWidgets('a positive tone uses that theme colour', (tester) async {
      final theme = A2uiKitTheme.playground(Brightness.light);
      await pumpComponents(tester, theme: theme, [
        _root({'component': 'RadialProgress', 'value': 10, 'tone': 'positive'}),
      ]);
      expect(
        tester
            .widget<RadialProgressRing>(find.byType(RadialProgressRing))
            .color,
        theme.playground.toneColor(A2uiTone.positive),
      );
    });
  });

  testWidgets('these components lay out inside a Grid', (tester) async {
    await pumpComponents(tester, theme: _light, width: 480, [
      _root({
        'component': 'Grid',
        'columns': 2,
        'children': ['a', 'b', 'c', 'd'],
      }),
      {'id': 'a', 'component': 'Avatar', 'name': 'Ada Lovelace'},
      {
        'id': 'b',
        'component': 'AvatarGroup',
        'people': [
          {'name': 'Ada Lovelace'},
        ],
      },
      {
        'id': 'c',
        'component': 'DataTable',
        'columns': [
          {'key': 'name', 'label': 'Name'},
        ],
        'rows': [
          {'name': 'Ada'},
        ],
      },
      {'id': 'd', 'component': 'RadialProgress', 'value': 50},
    ]);
    expect(find.text('Ada Lovelace'), findsWidgets);
    expect(find.text('50%'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
