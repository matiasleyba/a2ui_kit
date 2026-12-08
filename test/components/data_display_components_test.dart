import 'dart:math' as math;
import 'dart:ui' show PointerDeviceKind;

import 'package:a2ui_flutter/a2ui_flutter.dart';
import 'package:a2ui_kit/a2ui_kit.dart';
import 'package:a2ui_kit/src/components/playground/data_display/radial_progress.dart';
import 'package:a2ui_kit/src/components/playground/domain/domain_chrome.dart';
import 'package:a2ui_kit/src/components/standard/inputs/controls.dart'
    show Activatable;
import 'package:a2ui_kit/src/foundation/layout/html_table.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart' show RenderParagraph;
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers/harness.dart';
import '../helpers/paint_calls.dart';

final _light = A2uiKitTheme.playground(Brightness.light);
final _dark = A2uiKitTheme.playground(Brightness.dark);

// The playground look's colours as ARGB32 (light unless named): pinned as
// literals, so a token that changes fails here.
const _accent = Color(0xff7046cf); // --a2-accent, oklch(.52 .2 292)
const _muted = Color(0xff5a5a63); // the default tone, never the ring's
const _positive = Color(0xff007f4e);
const _lineStrong = Color(0x2618181e);
const _foreground = Color(0xff16161a);
const _mutedForeground = Color(0xff5a5a63);
const _outlineRing = Color(0x406b40c9); // ring-ring/50
const _input = Color(0x2618181e); // --input
const _ring = Color(0x806b40c9); // --ring
const _darkInput30 = Color(0x08ffffff); // dark:bg-input/30

Map<String, Object?> _root(Map<String, Object?> props) => {
  'id': 'root',
  ...props,
};

/// The playground's own samples (samples/data.ts:43-136, :230-241).
final _samples = <String, Map<String, Object?>>{
  'Avatar': {
    'component': 'Avatar',
    'name': 'Maya Okafor',
    'subtitle': 'Staff engineer, Platform',
    'size': 'lg',
    'status': 'online',
  },
  'AvatarGroup': {
    'component': 'AvatarGroup',
    'max': 5,
    'label': '9 reviewers on this PR',
    'people': [
      for (final name in [
        'Maya Okafor',
        'Leo Brandt',
        'Priya Raman',
        'Tomás Herrera',
        'Ines Duval',
        'Sam Whitaker',
        'Kenji Mori',
        'Ana Silva',
        'Ravi Patel',
      ])
        {'name': name},
    ],
  },
  'DataTable': _accounts,
  'RadialProgress': {
    'component': 'RadialProgress',
    'label': 'Sprint 42 completion',
    'value': 68,
    'display': '68%',
    'tone': 'positive',
  },
};

final Map<String, Object?> _accounts = {
  'component': 'DataTable',
  'title': 'Top accounts',
  'searchable': true,
  'pageSize': 5,
  'columns': [
    {'key': 'account', 'label': 'Account'},
    {'key': 'plan', 'label': 'Plan', 'format': 'badge'},
    {'key': 'status', 'label': 'Status', 'format': 'badge'},
    {'key': 'mrr', 'label': 'MRR', 'format': 'currency'},
    {'key': 'growth', 'label': 'Growth', 'format': 'percent'},
    {'key': 'seats', 'label': 'Seats', 'format': 'number'},
    {'key': 'renewal', 'label': 'Renewal', 'format': 'date'},
  ],
  'rows': [
    for (final (account, plan, status, mrr, growth, seats, renewal) in [
      (
        'Northwind Labs',
        'Enterprise',
        'Active',
        12400,
        18.2,
        240,
        '2027-02-14',
      ),
      ('Kestrel Robotics', 'Scale', 'Active', 6850, 9.4, 96, '2026-12-01'),
      ('Helix Health', 'Enterprise', 'Pending', 9800, 4.1, 180, '2026-11-20'),
      ('Lumen Studio', 'Pro', 'Active', 1240, 22.7, 18, '2027-01-09'),
      ('Orbit Freight', 'Scale', 'Overdue', 4300, -3.6, 64, '2026-10-30'),
      ('Kestrel AI', 'Pro', 'Trial', 890, 41.0, 12, '2026-11-05'),
      ('Bramble Foods', 'Starter', 'Active', 320, 6.5, 5, '2027-03-22'),
      (
        'Quarry Finance',
        'Enterprise',
        'Active',
        15100,
        11.8,
        310,
        '2027-05-01',
      ),
    ])
      {
        'account': account,
        'plan': plan,
        'status': status,
        'mrr': mrr,
        'growth': growth,
        'seats': seats,
        'renewal': renewal,
      },
  ],
};

/// [labels] found on screen, top to bottom.
List<String> _order(WidgetTester tester, List<String> labels) {
  final shown = [
    for (final label in labels)
      if (find.text(label).evaluate().isNotEmpty) label,
  ];
  return shown..sort(
    (a, b) => tester
        .getTopLeft(find.text(a))
        .dy
        .compareTo(tester.getTopLeft(find.text(b)).dy),
  );
}

RenderParagraph _paragraph(WidgetTester tester, String text) =>
    tester.renderObject<RenderParagraph>(find.text(text));

/// Whether [text] is drawn whole on one line: as wide as its words.
void _expectWhole(WidgetTester tester, String text) {
  final paragraph = _paragraph(tester, text);
  expect(
    paragraph.size.width,
    closeTo(paragraph.getMaxIntrinsicWidth(double.infinity), .01),
    reason: '"$text" is cut',
  );
}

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

    testWidgets('sm, md and lg: 24, 32 and 40px discs, 12, 12 and 14px '
        'initials, 8, 10 and 12px dots', (tester) async {
      await pumpComponents(tester, theme: _light, [
        _root({
          'component': 'Column',
          'children': ['sm', 'md', 'lg'],
        }),
        {
          'id': 'sm',
          'component': 'Avatar',
          'name': 'Ada Lovelace',
          'size': 'sm',
          'status': 'online',
        },
        {
          'id': 'md',
          'component': 'Avatar',
          'name': 'Grace Hopper',
          'status': 'away',
        },
        {
          'id': 'lg',
          'component': 'Avatar',
          'name': 'Alan Turing',
          'size': 'lg',
          'status': 'offline',
        },
      ]);
      Size disc(String initials) => tester.getSize(
        find
            .ancestor(of: find.text(initials), matching: find.byType(SizedBox))
            .first,
      );
      double initialsSize(String initials) =>
          _paragraph(tester, initials).text.style!.fontSize!;
      Size dot(String status) => tester.getSize(
        find.descendant(
          of: find.bySemanticsLabel(status),
          matching: find.byType(Container),
        ),
      );
      // `size-11` at lg loses to `data-[size=lg]:size-10`, and `text-[10px]`
      // at sm to `group-data-[size=sm]/avatar:text-xs`: a port of the
      // renderer's classes alone gives 44px and 10px.
      expect(disc('AL'), const Size(24, 24));
      expect(disc('GH'), const Size(32, 32));
      expect(disc('AT'), const Size(40, 40));
      expect(initialsSize('AL'), 12);
      expect(initialsSize('GH'), 12);
      expect(initialsSize('AT'), 14);
      expect(dot('online'), const Size(8, 8));
      expect(dot('away'), const Size(10, 10));
      expect(dot('offline'), const Size(12, 12));
    });

    testWidgets('the disc, its dot and the gap keep their pixel sizes at '
        'text scale 2', (tester) async {
      await pumpComponents(tester, theme: _light, textScale: 2, [
        _root({
          'component': 'Avatar',
          'name': 'Ada Lovelace',
          'status': 'online',
        }),
      ]);
      expect(tester.takeException(), isNull);
      final disc = find
          .ancestor(of: find.text('AL'), matching: find.byType(SizedBox))
          .first;
      expect(tester.getSize(disc), const Size(32, 32));
      expect(
        tester.getSize(
          find.descendant(
            of: find.bySemanticsLabel('online'),
            matching: find.byType(Container),
          ),
        ),
        const Size(10, 10),
      );
      // `gap-2.5`.
      expect(
        tester.getTopLeft(find.text('Ada Lovelace')).dx -
            tester.getTopRight(disc).dx,
        10,
      );
      // The text itself grows.
      expect(_paragraph(tester, 'AL').textScaler.scale(12), 24);
    });

    // AvatarFallback and AvatarGroupCount are `flex items-center
    // justify-center`: the text's own box sits in the middle of the disc,
    // and one too wide for it overflows both sides alike.
    for (final scale in [1.0, 3.0]) {
      testWidgets('the initials and +N sit centred in their discs at text '
          'scale $scale', (tester) async {
        await pumpComponents(tester, theme: _light, textScale: scale, [
          _root({
            'component': 'Column',
            'children': ['one', 'group'],
          }),
          {'id': 'one', 'component': 'Avatar', 'name': 'Ada Lovelace'},
          {
            'id': 'group',
            'component': 'AvatarGroup',
            'max': 1,
            'people': [
              {'name': 'Grace Hopper'},
              {'name': 'Alan Turing'},
            ],
          },
        ]);
        expect(tester.takeException(), isNull);
        for (final text in ['AL', 'GH', '+1']) {
          final label = find.text(text);
          final disc = find
              .ancestor(of: label, matching: find.byType(SizedBox))
              .first;
          // The paragraph keeps its own size, never the disc's: narrower
          // than the disc at scale 1, wider at scale 3.
          final paragraph = tester.renderObject<RenderParagraph>(label);
          expect(
            tester.getSize(label).width,
            paragraph.getMaxIntrinsicWidth(double.infinity),
            reason: text,
          );
          expect(
            tester.getSize(label).width,
            scale == 1
                ? lessThan(tester.getSize(disc).width)
                : greaterThan(tester.getSize(disc).width),
            reason: text,
          );
          expect(tester.getCenter(label), tester.getCenter(disc), reason: text);
        }
      });
    }

    testWidgets('a photo is the shared loader over the initials', (
      tester,
    ) async {
      await pumpComponents(tester, theme: _light, [
        _root({
          'component': 'Avatar',
          'name': 'Ada Lovelace',
          'image': 'https://example.com/ada.png',
        }),
      ]);
      final cover = find.byType(DomainCover);
      expect(cover, findsOneWidget);
      expect(
        tester.widget<DomainCover>(cover).src,
        'https://example.com/ada.png',
      );
      expect(tester.widget<DomainCover>(cover).alt, 'Ada Lovelace');
      // The whole disc, painted over the initials, which stay under it.
      expect(
        find.descendant(of: find.byType(ClipOval), matching: cover),
        findsOneWidget,
      );
      expect(tester.getSize(cover), const Size(32, 32));
      final layers = tester.widget<Stack>(
        find.ancestor(of: cover, matching: find.byType(Stack)).first,
      );
      expect(layers.children.last, isA<DomainCover>());
      expect(find.text('AL'), findsOneWidget);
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
      final dark = await fill(_dark);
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

    testWidgets('32px discs 26px apart at text scale 2', (tester) async {
      await pumpComponents(tester, theme: _light, textScale: 2, [
        _root({
          'component': 'AvatarGroup',
          'max': 2,
          'people': [
            {'name': 'Ada Lovelace'},
            {'name': 'Grace Hopper'},
            {'name': 'Alan Turing'},
          ],
        }),
      ]);
      expect(tester.takeException(), isNull);
      Rect disc(String initials) => tester.getRect(
        find
            .ancestor(of: find.text(initials), matching: find.byType(SizedBox))
            .first,
      );
      expect(disc('AL').size, const Size(32, 32));
      expect(disc('GH').left - disc('AL').left, 26);
      expect(disc('+1').left - disc('GH').left, 26);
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
      expect(_order(tester, ['A', 'B']), ['B', 'A']);

      await tester.tap(find.text('Name'));
      await tester.pump();
      expect(_order(tester, ['A', 'B']), ['A', 'B']);
    });

    testWidgets('a number column sorts down first, then up, then back; ties '
        'keep the data order and a missing value stays last', (tester) async {
      await pumpComponents(tester, theme: _light, width: 480, [
        _root({
          'component': 'DataTable',
          'columns': [
            {'key': 'id', 'label': 'Id'},
            {'key': 'mrr', 'label': 'MRR', 'format': 'currency'},
          ],
          'rows': [
            {'id': 'r1', 'mrr': 5},
            {'id': 'r2', 'mrr': 30},
            {'id': 'r3', 'mrr': 5},
            // Text that reads as a number sorts as one (data.tsx:460-463);
            // "n/a" keeps no digit and reads as Number("") = 0.
            {'id': 'r4', 'mrr': '12'},
            {'id': 'r5'},
            {'id': 'r6', 'mrr': 'n/a'},
          ],
        }),
      ]);
      const ids = ['r1', 'r2', 'r3', 'r4', 'r5', 'r6'];
      // An up-first sort (the old toggle) puts r6 first here.
      await tester.tap(find.text('MRR'));
      await tester.pump();
      expect(_order(tester, ids), ['r2', 'r4', 'r1', 'r3', 'r6', 'r5']);
      await tester.tap(find.text('MRR'));
      await tester.pump();
      expect(_order(tester, ids), ['r6', 'r1', 'r3', 'r4', 'r2', 'r5']);
      await tester.tap(find.text('MRR'));
      await tester.pump();
      expect(_order(tester, ids), ids);
    });

    testWidgets('text sorts as TanStack compares it: runs of digits by '
        'number, after letters, case aside', (tester) async {
      await pumpComponents(tester, theme: _light, width: 480, [
        _root({
          'component': 'DataTable',
          'pageSize': 20,
          'columns': [
            {'key': 'id', 'label': 'Id'},
            {'key': 'name', 'label': 'Name'},
          ],
          'rows': [
            {'id': 'r1', 'name': 'item10'},
            {'id': 'r2', 'name': 'item2'},
            {'id': 'r3', 'name': 'Item1'},
            {'id': 'r4', 'name': 'item02b'},
            {'id': 'r5', 'name': '10'},
            {'id': 'r6', 'name': 'a'},
            // A number is its text; anything else is "".
            {'id': 'r7', 'name': 7},
            {'id': 'r8', 'name': true},
            {'id': 'r9'},
          ],
        }),
      ]);
      const ids = ['r1', 'r2', 'r3', 'r4', 'r5', 'r6', 'r7', 'r8', 'r9'];
      // A string-only compare puts "10" first and "item10" before "item2".
      await tester.tap(find.text('Name'));
      await tester.pump();
      expect(_order(tester, ids), [
        'r8',
        'r6',
        'r3',
        'r2',
        'r4',
        'r1',
        'r7',
        'r5',
        'r9',
      ]);
      await tester.tap(find.text('Name'));
      await tester.pump();
      expect(_order(tester, ids), [
        'r5',
        'r7',
        'r1',
        'r4',
        'r2',
        'r3',
        'r6',
        'r8',
        'r9',
      ]);
    });

    testWidgets('a new sort goes back to the first page', (tester) async {
      await pumpComponents(tester, theme: _light, width: 480, [
        _root({
          'component': 'DataTable',
          'pageSize': 1,
          'columns': [
            {'key': 'name', 'label': 'Name'},
          ],
          'rows': [
            {'name': 'Cy'},
            {'name': 'Ada'},
            {'name': 'Bob'},
          ],
        }),
      ]);
      await tester.tap(find.bySemanticsLabel('Next page'));
      await tester.pump();
      expect(find.text('2 / 3'), findsOneWidget);
      await tester.tap(find.text('Name'));
      await tester.pump();
      expect(find.text('1 / 3'), findsOneWidget);
      expect(find.text('Ada'), findsOneWidget);
      expect(find.text('1-1 of 3'), findsOneWidget);
    });

    testWidgets('the search reads only the declared columns, their values '
        'as text, and the query as typed', (tester) async {
      await pumpComponents(tester, theme: _light, width: 480, [
        _root({
          'component': 'DataTable',
          'searchable': true,
          'columns': [
            {'key': 'name', 'label': 'Name'},
            {'key': 'mrr', 'label': 'MRR', 'format': 'currency'},
          ],
          'rows': [
            {'name': 'Northwind', 'mrr': 2400, 'secret': 'zebra'},
            {'name': 'Big north', 'mrr': 12},
          ],
        }),
      ]);
      Future<List<String>> search(String query) async {
        await tester.enterText(find.byType(TextField), query);
        await tester.pump();
        return _order(tester, ['Northwind', 'Big north']);
      }

      expect(await search('zebra'), isEmpty);
      expect(find.text('No rows match your search'), findsOneWidget);
      expect(await search('NORTH'), ['Northwind', 'Big north']);
      // Not trimmed: the space must be in the value.
      expect(await search(' north'), ['Big north']);
      // The column's value, not its formatted text.
      expect(await search('2400'), ['Northwind']);
      expect(await search(r'$2,400'), isEmpty);
    });

    testWidgets('pageSize is rounded and held to 1 or more', (tester) async {
      Future<void> pump(Object pageSize) =>
          pumpComponents(tester, theme: _light, width: 480, [
            _root({
              'component': 'DataTable',
              'pageSize': pageSize,
              'columns': [
                {'key': 'name', 'label': 'Name'},
              ],
              'rows': [
                for (final name in ['A', 'B', 'C', 'D']) {'name': name},
              ],
            }),
          ]);

      await pump(0);
      expect(find.text('1-1 of 4'), findsOneWidget);
      // Math.round(2.5) is 3.
      await pump(2.5);
      expect(find.text('1-3 of 4'), findsOneWidget);
      await pump(1e12);
      expect(tester.takeException(), isNull);
      expect(find.bySemanticsLabel('Next page'), findsNothing);
      expect(_order(tester, ['A', 'B', 'C', 'D']), ['A', 'B', 'C', 'D']);
    });

    testWidgets('the search goes under the title when both do not fit, and '
        'narrows below 224px', (tester) async {
      Map<String, Object?> table() => _root({
        'component': 'DataTable',
        'title': 'Top accounts',
        'searchable': true,
        'columns': [
          {'key': 'name', 'label': 'Name'},
        ],
        'rows': [
          {'name': 'Ada'},
        ],
      });
      Rect field() => tester.getRect(
        find.ancestor(
          of: find.byType(TextField),
          matching: find.byType(AnimatedContainer),
        ),
      );

      await pumpComponents(tester, theme: _light, width: 640, [table()]);
      final title = tester.getRect(find.text('Top accounts'));
      // One line: the search at the right (`justify-between`), 224 wide.
      expect(field().top, lessThan(title.bottom));
      expect(field().width, 224);
      expect(field().right, 640 - 1 - 16);

      await pumpComponents(tester, theme: _light, width: 320, [table()]);
      expect(tester.takeException(), isNull);
      expect(field().top, tester.getRect(find.text('Top accounts')).bottom + 8);
      expect(field().left, 1 + 16);
      expect(field().width, 224);

      await pumpComponents(tester, theme: _light, width: 200, [table()]);
      expect(tester.takeException(), isNull);
      expect(field().width, 200 - 2 - 32);
    });

    testWidgets('the columns share the card and scroll sideways when the '
        'text is wider; no header, cell or badge is cut', (tester) async {
      await pumpComponents(tester, theme: _light, width: 640, [
        _root({
          'component': 'DataTable',
          'columns': [
            {'key': 'name', 'label': 'Name'},
            {'key': 'mrr', 'label': 'MRR', 'format': 'currency'},
          ],
          'rows': [
            {'name': 'Ada', 'mrr': 5},
          ],
        }),
      ]);
      // `w-full`: the card's width inside its 1px border.
      expect(tester.getSize(find.byType(HtmlTable)).width, 638);

      await pumpComponents(tester, theme: _light, width: 320, [
        _root(_accounts),
      ]);
      expect(tester.takeException(), isNull);
      final table = tester.getSize(find.byType(HtmlTable));
      expect(table.width, greaterThan(318));
      // The nearest scroll view: the table's own.
      final scroll = tester.state<ScrollableState>(
        find
            .ancestor(
              of: find.byType(HtmlTable),
              matching: find.byType(Scrollable),
            )
            .first,
      );
      expect(scroll.position.axis, Axis.horizontal);
      expect(scroll.position.maxScrollExtent, table.width - 318);
      for (final text in [
        'Account',
        'Renewal',
        'Northwind Labs',
        'Overdue',
        'Pending',
        r'$12,400',
        'Feb 14, 2027',
      ]) {
        _expectWhole(tester, text);
      }
    });

    testWidgets('a badge is its label and 8px each side in a 1px border', (
      tester,
    ) async {
      await pumpComponents(tester, theme: _light, width: 320, [
        _root({
          'component': 'DataTable',
          'columns': [
            {'key': 'plan', 'label': 'Plan', 'format': 'badge'},
            {'key': 'name', 'label': 'Name'},
          ],
          'rows': [
            {'plan': 'Enterprise annual', 'name': 'Northwind Labs'},
          ],
        }),
      ]);
      final label = tester.getSize(find.text('Enterprise annual'));
      final badge = tester.getSize(
        find
            .ancestor(
              of: find.text('Enterprise annual'),
              matching: find.byType(Container),
            )
            .first,
      );
      // An ellipsized label leaves the badge narrower than its words.
      _expectWhole(tester, 'Enterprise annual');
      expect(badge.width, label.width + 8 * 2 + 2);
    });

    // toneFromText (data.tsx): same substring lists and order as CopilotKit.
    testWidgets(
      'badge tones follow toneFromText, with accent soft at 14%/26%',
      (tester) async {
        final tokens = _light.playground;
        Future<BoxDecoration> decorationOf(String label) async {
          await pumpComponents(tester, theme: _light, width: 320, [
            _root({
              'component': 'DataTable',
              'columns': [
                {'key': 'status', 'label': 'Status', 'format': 'badge'},
              ],
              'rows': [
                {'status': label},
              ],
            }),
          ]);
          return tester
                  .widget<Container>(
                    find
                        .ancestor(
                          of: find.text(label),
                          matching: find.byType(Container),
                        )
                        .first,
                  )
                  .decoration!
              as BoxDecoration;
        }

        final active = await decorationOf('Active');
        expect(
          active.color,
          tokens.toneColor(A2uiTone.positive).withValues(alpha: .13),
        );
        expect(
          active.border?.top.color,
          tokens.toneColor(A2uiTone.positive).withValues(alpha: .24),
        );

        final overdue = await decorationOf('Overdue');
        expect(
          overdue.color,
          tokens.toneColor(A2uiTone.negative).withValues(alpha: .13),
        );

        final pending = await decorationOf('Pending');
        expect(
          pending.color,
          tokens.toneColor(A2uiTone.warning).withValues(alpha: .13),
        );

        // "approved" contains "pro" but positive wins (PORT_PLAN quirk).
        final approved = await decorationOf('approved');
        expect(
          approved.color,
          tokens.toneColor(A2uiTone.positive).withValues(alpha: .13),
        );

        final enterprise = await decorationOf('Enterprise');
        expect(
          enterprise.color,
          tokens.toneColor(A2uiTone.accent).withValues(alpha: .14),
        );
        expect(
          enterprise.border?.top.color,
          tokens.toneColor(A2uiTone.accent).withValues(alpha: .26),
        );

        final starter = await decorationOf('Starter');
        expect(
          starter.color,
          tokens.toneColor(A2uiTone.info).withValues(alpha: .13),
        );

        final other = await decorationOf('Custom');
        expect(other.color, const Color(0xff000000).withValues(alpha: .06));
      },
    );

    testWidgets('the header is 36px and a row 40px, lines included; rows '
        'grow at text scale 2', (tester) async {
      Future<double> height(double scale) async {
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
                {'name': 'Bob'},
                {'name': 'Cy'},
              ],
            }),
          ],
        );
        return tester.getSize(find.byType(HtmlTable)).height;
      }

      // A min height that leaves the lines out gives 36 + 3 x 40 + 3.
      expect(await height(1), 36 + 3 * 40);
      expect(
        tester.getTopLeft(find.text('Bob')).dy -
            tester.getTopLeft(find.text('Ada')).dy,
        40,
      );
      expect(await height(2), greaterThan(36 + 3 * 40));
      expect(tester.takeException(), isNull);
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
      // `h-9` header, `h-20` row.
      expect(tester.getSize(find.byType(HtmlTable)).height, 36 + 80);
    });

    testWidgets('a hovered body row is tinted black at 2.5%, the header '
        'always at 1.5%', (tester) async {
      await pumpComponents(tester, theme: _light, width: 480, [
        _root({
          'component': 'DataTable',
          'columns': [
            {'key': 'name', 'label': 'Name'},
          ],
          'rows': [
            {'name': 'Ada'},
            {'name': 'Bob'},
          ],
        }),
      ]);
      final table = find.byType(HtmlTable);
      final width = tester.getSize(table).width;
      const hover = Color(0x06000000);
      expect(
        tester.renderObject(table),
        paints..something(
          paintedRect(
            rect: Rect.fromLTRB(0, 0, width, 36),
            color: const Color(0x04000000),
          ),
        ),
      );
      expect(
        tester.renderObject(table),
        isNot(paints..something(paintedRect(color: hover))),
      );
      final gesture = await tester.createGesture(kind: PointerDeviceKind.mouse);
      await gesture.addPointer(location: Offset.zero);
      addTearDown(gesture.removePointer);
      await gesture.moveTo(tester.getCenter(find.text('Bob')));
      await tester.pump();
      expect(
        tester.renderObject(table),
        paints..something(
          paintedRect(rect: Rect.fromLTRB(0, 76, width, 116), color: hover),
        ),
      );
      // The header row is `hover:bg-transparent`.
      await gesture.moveTo(tester.getCenter(find.text('Name')));
      await tester.pump();
      expect(
        tester.renderObject(table),
        isNot(paints..something(paintedRect(color: hover))),
      );
    });

    testWidgets('a hovered header turns to the foreground', (tester) async {
      await pumpComponents(tester, theme: _light, width: 480, [
        _root({
          'component': 'DataTable',
          'columns': [
            {'key': 'name', 'label': 'Name'},
          ],
          'rows': [
            {'name': 'Ada'},
          ],
        }),
      ]);
      Color color() => _paragraph(tester, 'Name').text.style!.color!;
      expect(color().toARGB32(), _mutedForeground.toARGB32());
      final gesture = await tester.createGesture(kind: PointerDeviceKind.mouse);
      await gesture.addPointer(location: Offset.zero);
      addTearDown(gesture.removePointer);
      await gesture.moveTo(tester.getCenter(find.text('Name')));
      await tester.pump();
      expect(color().toARGB32(), _foreground.toARGB32());
    });

    group('keyboard', () {
      Future<void> pump(WidgetTester tester) =>
          pumpComponents(tester, theme: _light, width: 480, [
            _root({
              'component': 'DataTable',
              'pageSize': 1,
              'columns': [
                {'key': 'name', 'label': 'Name'},
                {'key': 'mrr', 'label': 'MRR', 'format': 'currency'},
              ],
              'rows': [
                {'name': 'Cy', 'mrr': 1},
                {'name': 'Ada', 'mrr': 3},
                {'name': 'Bob', 'mrr': 2},
              ],
            }),
          ]);
      Finder header(String label) => find.ancestor(
        of: find.text(label),
        matching: find.byType(Activatable),
      );
      Finder pager(String label) => find.descendant(
        of: find.bySemanticsLabel(label),
        matching: find.byType(Activatable),
      );
      Object ringed() => paints..something(paintedRRect(color: _outlineRing));

      testWidgets('Tab reaches the headers and the enabled pager button, '
          'and Enter presses them', (tester) async {
        await pump(tester);
        await tester.sendKeyEvent(LogicalKeyboardKey.tab);
        await tester.pump();
        expect(tester.renderObject(header('Name')), ringed());
        await tester.sendKeyEvent(LogicalKeyboardKey.enter);
        await tester.pump();
        expect(find.text('Ada'), findsOneWidget);

        await tester.sendKeyEvent(LogicalKeyboardKey.tab);
        await tester.pump();
        expect(tester.renderObject(header('Name')), isNot(ringed()));
        expect(tester.renderObject(header('MRR')), ringed());

        // Previous page is disabled on the first page: Tab skips it.
        await tester.sendKeyEvent(LogicalKeyboardKey.tab);
        await tester.pump();
        expect(tester.renderObject(pager('Next page')), ringed());
        await tester.sendKeyEvent(LogicalKeyboardKey.enter);
        await tester.pump();
        expect(find.text('2 / 3'), findsOneWidget);

        await tester.sendKeyDownEvent(LogicalKeyboardKey.shiftLeft);
        await tester.sendKeyEvent(LogicalKeyboardKey.tab);
        await tester.sendKeyUpEvent(LogicalKeyboardKey.shiftLeft);
        await tester.pump();
        expect(tester.renderObject(pager('Previous page')), ringed());
        await tester.sendKeyEvent(LogicalKeyboardKey.space);
        await tester.pump();
        expect(find.text('1 / 3'), findsOneWidget);
      });

      testWidgets('a press sorts without showing the ring', (tester) async {
        await pump(tester);
        await tester.tap(find.text('MRR'));
        await tester.pump();
        // MRR down first: Ada (3) on the first page.
        expect(find.text('Ada'), findsOneWidget);
        expect(tester.renderObject(header('MRR')), isNot(ringed()));
      });

      testWidgets('a pager button keeps its place in the tree when it is '
          'disabled', (tester) async {
        await pump(tester);
        final next = tester.state(pager('Next page'));
        await tester.tap(find.bySemanticsLabel('Next page'));
        await tester.pump();
        await tester.tap(find.bySemanticsLabel('Next page'));
        await tester.pump();
        expect(find.text('3 / 3'), findsOneWidget);
        expect(tester.state(pager('Next page')), same(next));
        expect(
          tester.getSemantics(find.bySemanticsLabel('Next page')),
          matchesSemantics(
            label: 'Next page',
            isButton: true,
            hasEnabledState: true,
          ),
        );
      });
    });

    testWidgets('the search box: 10px corners in --input, no fill', (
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
      final halo = find
          .ancestor(
            of: find.byType(AnimatedContainer),
            matching: find.byType(DecoratedBox),
          )
          .first;
      final box = Offset.zero & tester.getSize(halo);
      expect(box.height, 30);
      expect(
        tester.renderObject(halo),
        paints..something(
          paintedDRRect(
            outer: box,
            inner: box.deflate(1),
            radius: 10,
            color: _input,
          ),
        ),
      );
      expect(
        tester.renderObject(halo),
        isNot(paints..something(paintedDRRect(color: _outlineRing))),
      );
      expect(
        tester.renderObject(halo),
        isNot(paints..something(paintedRRect())),
      );

      await tester.tap(find.byType(TextField));
      await tester.pumpAndSettle();
      // Focused: `border-ring` and a 3px `ring-ring/50` outside it.
      expect(
        tester.renderObject(halo),
        paints
          ..something(
            paintedDRRect(
              outer: box,
              inner: box.deflate(1),
              radius: 10,
              color: _ring,
            ),
          )
          ..something(
            paintedDRRect(
              outer: box.inflate(3),
              inner: box,
              radius: 13,
              color: _outlineRing,
            ),
          ),
      );
    });

    testWidgets('the search box in the dark: input/30 fill', (tester) async {
      await pumpComponents(
        tester,
        theme: _dark,
        brightness: Brightness.dark,
        width: 640,
        [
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
        ],
      );
      await tester.pumpAndSettle();
      final halo = find
          .ancestor(
            of: find.byType(AnimatedContainer),
            matching: find.byType(DecoratedBox),
          )
          .first;
      expect(
        tester.renderObject(halo),
        paints..something(paintedRRect(color: _darkInput30)),
      );
    });

    testWidgets('the search stays h-7.5 under a host InputDecorationTheme '
        'in a scrollable', (tester) async {
      final surfaces = TestSurfaces()
        ..create([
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
      addTearDown(surfaces.dispose);
      await tester.pumpWidget(
        MaterialApp(
          theme: ThemeData(
            extensions: [_light],
            // Material 3 hosts often set a 48–56px field; the search
            // must keep `h-7.5` anyway (common when the table sits in a
            // SingleChildScrollView outside the gallery).
            inputDecorationTheme: const InputDecorationTheme(
              isDense: false,
              contentPadding: EdgeInsets.symmetric(
                horizontal: 16,
                vertical: 20,
              ),
              constraints: BoxConstraints(minHeight: 56),
            ),
          ),
          home: MediaQuery.withClampedTextScaling(
            minScaleFactor: 1,
            maxScaleFactor: 1,
            child: Scaffold(
              body: SingleChildScrollView(
                child: Align(
                  alignment: Alignment.topLeft,
                  child: SizedBox(
                    width: 640,
                    child: A2uiSurface(surface: surfaces.surface),
                  ),
                ),
              ),
            ),
          ),
        ),
      );
      await tester.pump();
      expect(
        tester
            .getSize(
              find
                  .ancestor(
                    of: find.byType(TextField),
                    matching: find.byType(AnimatedContainer),
                  )
                  .first,
            )
            .height,
        30,
      );
    });

    testWidgets('the search grows with text scale, capped to the type size', (
      tester,
    ) async {
      await pumpComponents(tester, theme: _light, width: 640, textScale: 2, [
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
      expect(
        tester
            .getSize(
              find
                  .ancestor(
                    of: find.byType(TextField),
                    matching: find.byType(AnimatedContainer),
                  )
                  .first,
            )
            .height,
        // A 25px line, `py-1` and the 1px border on each side.
        12.5 * 2 + 8 + 2,
      );
      // The line itself is not squeezed inside the border.
      expect(tester.getSize(find.byType(EditableText)).height, 12.5 * 2);
    });

    testWidgets('the search works in an app that is not a MaterialApp', (
      tester,
    ) async {
      final surfaces = TestSurfaces()
        ..create([
          _root({
            'component': 'DataTable',
            'searchable': true,
            'columns': [
              {'key': 'name', 'label': 'Name'},
            ],
            'rows': [
              {'name': 'Northwind'},
              {'name': 'Initech'},
            ],
          }),
        ]);
      addTearDown(surfaces.dispose);
      await tester.pumpWidget(
        WidgetsApp(
          color: const Color(0xff000000),
          debugShowCheckedModeBanner: false,
          pageRouteBuilder: <T>(settings, builder) => PageRouteBuilder<T>(
            settings: settings,
            pageBuilder: (context, _, _) => builder(context),
          ),
          home: Align(
            alignment: Alignment.topLeft,
            child: SizedBox(
              width: 480,
              child: A2uiSurface(surface: surfaces.surface),
            ),
          ),
        ),
      );
      await tester.pump();
      expect(tester.takeException(), isNull);
      expect(find.byType(MaterialApp), findsNothing);
      await tester.tap(find.byType(TextField));
      await tester.pump();
      await tester.enterText(find.byType(TextField), 'init');
      await tester.pump();
      expect(tester.takeException(), isNull);
      expect(find.text('Initech'), findsOneWidget);
      expect(find.text('Northwind'), findsNothing);
    });
  });

  group('RadialProgress', () {
    // The arc of `value` percent from the top.
    PaintPatternPredicate arc(double value, Color color) => paintedArc(
      start: -math.pi / 2,
      sweep: math.pi * 2 * value / 100,
      color: color,
      strokeWidth: 7,
    );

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

    testWidgets('no tone, and the default tone, draw the accent over the '
        'strong line', (tester) async {
      for (final props in [
        {'component': 'RadialProgress', 'value': 40},
        {'component': 'RadialProgress', 'value': 40, 'tone': 'default'},
      ]) {
        await pumpComponents(tester, theme: _light, [_root(props)]);
        final ring = tester.renderObject(find.byType(RadialProgressRing));
        expect(
          ring,
          paints
            ..something(
              paintedArc(
                start: 0,
                sweep: math.pi * 2,
                color: _lineStrong,
                strokeWidth: 7,
              ),
            )
            ..something(arc(40, _accent)),
        );
        // `TONE.default.color` is the muted ink: never the ring's.
        expect(ring, isNot(paints..something(paintedArc(color: _muted))));
      }
    });

    testWidgets('the ring uses a host theme accent', (tester) async {
      const seed = Color(0xff00695c);
      final scheme = ColorScheme.fromSeed(seedColor: seed);
      await pumpComponents(
        tester,
        theme: A2uiKitTheme.fromColorScheme(scheme),
        [
          _root({'component': 'RadialProgress', 'value': 40}),
        ],
      );
      expect(scheme.primary.toARGB32(), isNot(_accent.toARGB32()));
      expect(
        tester.renderObject(find.byType(RadialProgressRing)),
        paints..something(arc(40, scheme.primary)),
      );
    });

    testWidgets('a positive tone draws that colour', (tester) async {
      await pumpComponents(tester, theme: _light, [
        _root({'component': 'RadialProgress', 'value': 10, 'tone': 'positive'}),
      ]);
      expect(
        tester.renderObject(find.byType(RadialProgressRing)),
        paints..something(arc(10, _positive)),
      );
    });
  });

  for (final MapEntry(key: name, value: props) in _samples.entries) {
    testWidgets('$name fits 320px at text scale 2 in both looks and the '
        'dark', (tester) async {
      for (final (theme, brightness) in [
        (A2uiKitTheme.standard(Brightness.light), Brightness.light),
        (_light, Brightness.light),
        (_dark, Brightness.dark),
      ]) {
        await pumpComponents(
          tester,
          width: 320,
          textScale: 2,
          theme: theme,
          brightness: brightness,
          [_root(props)],
        );
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
        // Every text outside a scroll box (the table's) and a disc (which
        // clips its initials) stays within the 320px.
        for (final element in find.byType(RichText).evaluate()) {
          final text = find.byElementPredicate((e) => e == element);
          bool inside(Type type) => find
              .ancestor(of: text, matching: find.byType(type))
              .evaluate()
              .isNotEmpty;
          if (inside(Scrollable) || inside(ClipOval)) continue;
          final rect = tester.getRect(text);
          expect(rect.left, greaterThanOrEqualTo(-.01));
          expect(rect.right, lessThanOrEqualTo(320.01));
        }
      }
    });
  }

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
