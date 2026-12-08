// The playground's DataTable (data.tsx:432-662, its `pageSize` at :923).
// Its sorting, search and pages are TanStack Table's, ported from the
// published dist/ of @tanstack/table-core 9.3.1 (MIT, (c) Tanner Linsley),
// the version the playground's lockfile pins:
// - features/row-sorting/sortFns.js: `sortFn_alphanumeric` (:52-55),
//   `sortFn_basic` and `compareBasic` (:97-100), `toString` (:104-111),
//   `compareAlphanumeric` (:112-136) and its helpers `isDigit`,
//   `findChunkEnd`, `compareStringChunks`, `compareNumericChunks`,
//   `parseSmallInt` and `countRemainingChunks` (:137-193);
// - features/row-sorting/createSortedRowModel.js: `compareRows` (:54-80),
//   and the page reset after a new sort (:27);
// - features/row-sorting/rowSortingFeature.utils.js:
//   `column_getAutoSortDir` (:121-129), `column_getFirstSortDir`
//   (:217-219), `column_getNextSortingOrder` (:231-237) and
//   `column_toggleSorting` (:162-205), for one column;
// - features/column-filtering/createFilteredRowModel.js (:37-112), with
//   filterFns.js `filterFn_includesString` (:77-82) and
//   features/global-filtering/globalFilteringFeature.utils.js
//   `column_getCanGlobalFilter` (:16-18): the search, and the page reset
//   after it (:33);
// - features/row-pagination/rowPaginationFeature.utils.js:
//   `table_autoResetPageIndex` (:35-40).

import 'dart:math' as math;

import 'package:a2ui_flutter/a2ui_flutter.dart';
import 'package:a2ui_kit/src/components/playground/common.dart';
import 'package:a2ui_kit/src/components/playground/domain/domain_chrome.dart';
import 'package:a2ui_kit/src/components/standard/inputs/controls.dart';
import 'package:a2ui_kit/src/components/standard/layout/focusable_scroll_box.dart';
import 'package:a2ui_kit/src/document/props.g.dart';
import 'package:a2ui_kit/src/foundation/css/css_length.dart';
import 'package:a2ui_kit/src/foundation/format/chart_format.dart';
import 'package:a2ui_kit/src/foundation/icons/lucide.dart';
import 'package:a2ui_kit/src/foundation/layout/box_style.dart';
import 'package:a2ui_kit/src/foundation/layout/html_table.dart';
import 'package:a2ui_kit/src/foundation/layout/render_css_flex.dart';
import 'package:a2ui_kit/src/foundation/node_watch.dart';
import 'package:a2ui_kit/src/foundation/scope.dart';
import 'package:a2ui_kit/src/functions/calc.dart';
import 'package:a2ui_kit/src/functions/validators.dart';
import 'package:a2ui_kit/src/theme/playground_tokens.dart';
import 'package:a2ui_kit/src/theme/tokens.dart';
import 'package:flutter/material.dart';
import 'package:flutter/semantics.dart';
import 'package:intl/intl.dart';

/// The playground `DataTable`: a card of rows you can sort, search and page.
///
/// Columns are `{key, label, format?, align?}`. A number, currency or
/// percent column (or `align: "right"`) sits on the right. A percent column
/// whose numbers are all within -1..1 is read as a fraction. The table is
/// an HTML table in a box that scrolls sideways: no cell wraps or cuts its
/// text, and the columns share the width as a browser shares it.
///
/// As TanStack Table does: a header sorts text columns up first and others
/// down first, then the other way, then not at all; the search keeps rows
/// where a declared column's value, as text, holds the query (case aside,
/// not trimmed); a new sort or search goes back to the first page. The
/// pager shows when there are more rows than [DataTableProps.pageSize]
/// (8 when unset, at least 1). Colours follow the theme.
Widget buildDataTable(
  BuildContext context,
  KitNode node,
  ComponentProps props,
  ChildWidgetBuilder buildChild,
) {
  final view = DataTableProps(props);
  final columns = <_Column>[
    for (final raw in view.columns)
      if (raw is Map && raw['key'] is String)
        _Column(
          key: raw['key'] as String,
          label: _label(raw['label'], raw['key'] as String),
          format: raw['format'] is String ? raw['format'] as String : null,
          align: raw['align'] is String ? raw['align'] as String : null,
        ),
  ];
  final rows = <Map<String, Object?>>[
    for (final raw in view.rows)
      if (raw is Map)
        {
          for (final entry in raw.entries)
            if (entry.key is String) entry.key! as String: entry.value,
        },
  ];
  final pageSize = _pageSize(view.pageSize);
  return _Table(
    title: view.title,
    columns: columns,
    rows: rows,
    searchable: view.searchable ?? false,
    pageSize: pageSize,
  );
}

String _label(Object? label, String key) {
  final text = playgroundString(label);
  return text.isEmpty ? key : text;
}

/// `Math.max(1, Math.round(props.pageSize ?? 8))` (data.tsx:923), held to
/// 2^30 so a page's first row stays an integer (a larger page shows every
/// row as upstream's does). NaN, which no JSON value gives, is 8.
int _pageSize(double? pageSize) {
  if (pageSize == null || pageSize.isNaN) return 8;
  return jsMathRound(pageSize.clamp(1, 1 << 30).toDouble()).toInt();
}

const _numeric = {'number', 'currency', 'percent'};

class _Column {
  const _Column({
    required this.key,
    required this.label,
    required this.format,
    required this.align,
  });

  final String key;
  final String label;
  final String? format;
  final String? align;

  bool get numeric => _numeric.contains(format);

  bool get right => align == 'right' || (align == null && numeric);
}

/// JavaScript's `undefined`: a row without the column's key.
class _Undefined {
  const _Undefined();
}

const _undefined = _Undefined();

bool _nullish(Object? value) => value == null || identical(value, _undefined);

/// The column's `accessorFn` (data.tsx:458-466): a number column's text as
/// its number when it reads as one, a date column's time (or its text, ""
/// for none), else the value itself ([_undefined] when the key is missing).
Object? _accessor(Map<String, Object?> row, _Column column) {
  final value = row.containsKey(column.key) ? row[column.key] : _undefined;
  if (column.numeric && value is String) {
    final number = _num(value);
    return number.isFinite ? number : value;
  }
  if (column.format == 'date') {
    // `str(v)` (data.tsx:195-197): "" for a missing key too.
    return _date(value)?.millisecondsSinceEpoch ?? playgroundString(value);
  }
  return value;
}

/// `num(v, NaN)` for text (data.tsx:199-207): `Number` of what is left
/// after dropping all but digits, `.`, `+` and `-` ("" is 0).
double _num(String value) =>
    jsNumberOf(value.replaceAll(RegExp('[^0-9.+-]'), ''));

class _Table extends StatefulWidget {
  const _Table({
    required this.title,
    required this.columns,
    required this.rows,
    required this.searchable,
    required this.pageSize,
  });

  final String? title;
  final List<_Column> columns;
  final List<Map<String, Object?>> rows;
  final bool searchable;
  final int pageSize;

  @override
  State<_Table> createState() => _TableState();
}

class _TableState extends State<_Table> {
  final _search = TextEditingController();
  final _searchFocus = FocusNode();
  final GlobalKey _tableKey = GlobalKey();

  /// TanStack's `sorting` state, one column: its key and direction.
  ({String id, bool desc})? _sorting;
  int _page = 0;

  /// The hovered body row, on this page.
  int? _hovered;

  @override
  void dispose() {
    _search.dispose();
    _searchFocus.dispose();
    super.dispose();
  }

  _Column? _columnOf(String key) {
    for (final column in widget.columns) {
      if (column.key == key) return column;
    }
    return null;
  }

  /// The rows the search keeps, by index (`createFilteredRowModel`,
  /// :37-112). The query is the field's text as typed; with none, or no
  /// column to search (`globallyFilterableColumns`, :67-68), every row
  /// stays. Otherwise a row stays when a declared column's value holds the
  /// query (`filterFn_includesString`: `String(value).toLowerCase()`, a
  /// null or missing value never).
  List<int> _filtered() {
    final rows = widget.rows;
    final query = _search.text;
    final all = [for (var i = 0; i < rows.length; i++) i];
    if (query.isEmpty || widget.columns.isEmpty) return all;
    final needle = query.toLowerCase();
    bool holds(Map<String, Object?> row) {
      for (final column in widget.columns) {
        final value = _accessor(row, column);
        if (_nullish(value)) continue;
        if (jsText(value).toLowerCase().contains(needle)) return true;
      }
      return false;
    }

    return [
      for (final i in all)
        if (holds(rows[i])) i,
    ];
  }

  /// [filtered] in the sort's order (`compareRows`,
  /// createSortedRowModel.js:54-80): a missing value last whatever the
  /// direction (`sortUndefined: "last"`, :60-71, `undefined` only), then the
  /// column's sort function (`basic` for a number or date column, else
  /// `alphanumeric`, data.tsx:470), turned for `desc`, then the rows' first
  /// order.
  List<int> _sorted(List<int> filtered) {
    final sorting = _sorting;
    if (sorting == null || filtered.isEmpty) return filtered;
    // `availableSorting` (:36-40): a sort on a column gone is none.
    final column = _columnOf(sorting.id);
    if (column == null) return filtered;
    final basic = column.numeric || column.format == 'date';
    final raw = {
      for (final i in filtered) i: _accessor(widget.rows[i], column),
    };
    // `sortFn_alphanumeric`'s `resolveDataValue` (sortFns.js:53).
    final text = basic
        ? const <int, String>{}
        : {for (final i in filtered) i: _sortText(raw[i]).toLowerCase()};
    int compare(int a, int b) {
      final x = raw[a];
      final y = raw[b];
      final xMissing = identical(x, _undefined);
      final yMissing = identical(y, _undefined);
      if (!(xMissing && yMissing)) {
        if (xMissing || yMissing) return xMissing ? 1 : -1;
        final order = basic
            ? _compareBasic(x, y)
            : _compareAlphanumeric(text[a]!, text[b]!);
        if (order != 0) return sorting.desc ? -order : order;
      }
      return a - b;
    }

    return _mergeSort(filtered, compare);
  }

  /// `column_getAutoSortDir` (rowSortingFeature.utils.js:121-129): the
  /// first of the first 10 searched rows whose value is not null or missing
  /// decides, text sorting up first and anything else down; with none, down.
  bool _descFirst(_Column column, List<int> filtered) {
    for (final i in filtered.take(10)) {
      final value = _accessor(widget.rows[i], column);
      if (_nullish(value)) continue;
      return value is! String;
    }
    return true;
  }

  /// A header press: `column_toggleSorting` (:162-205) for one column, with
  /// `column_getNextSortingOrder` (:231-237): unsorted, the first
  /// direction; in the first direction, the other; in the other, unsorted.
  void _toggle(_Column column) {
    final descFirst = _descFirst(column, _filtered());
    final sorting = _sorting;
    final bool? desc;
    if (sorting == null || sorting.id != column.key) {
      desc = descFirst;
    } else if (sorting.desc != descFirst) {
      desc = null;
    } else {
      desc = !sorting.desc;
    }
    setState(() {
      _sorting = desc == null ? null : (id: column.key, desc: desc);
      // The sorted rows changed (createSortedRowModel.js:27).
      _page = 0;
    });
  }

  void _hover(Offset position, int count) {
    final table = _tableKey.currentContext?.findRenderObject();
    final row = table is RenderHtmlTable ? table.rowAt(position) : null;
    // Row 0 is the header and the empty row has no hover
    // (`hover:bg-transparent`).
    final body = (row == null || row < 1 || row > count) ? null : row - 1;
    if (body != _hovered) setState(() => _hovered = body);
  }

  @override
  Widget build(BuildContext context) {
    final tokens = playgroundTokens(context);
    final dark = A2uiKitScope.themeOf(context).brightness == Brightness.dark;
    final size = widget.pageSize;
    final sorted = _sorted(_filtered());
    final count = sorted.length;
    // `getPageCount` (rowPaginationFeature.utils.js:282-289), at least 1.
    final pages = math.max(1, (count + size - 1) ~/ size);
    final page = _page.clamp(0, pages - 1);
    final start = page * size;
    final visible = sorted.sublist(
      math.min(start, count),
      math.min(start + size, count),
    );
    final title = widget.title;
    final hasTitle = title != null && title.isNotEmpty;
    final showHeader = hasTitle || widget.searchable;
    final showPager = widget.rows.length > size;
    final from = count == 0 ? 0 : start + 1;
    final to = math.min(count, start + size);
    final fractions = {
      for (final column in widget.columns)
        if (column.format == 'percent' && _isFraction(column, widget.rows))
          column.key,
    };
    final muted = playgroundText(
      11,
      color: tokens.mutedForeground,
      tabular: true,
    );
    final line = BorderSide(color: tokens.line);
    return InlineSizeContainer(
      inset: 2,
      child: Container(
        decoration: playgroundCardDecoration(tokens),
        clipBehavior: Clip.antiAlias,
        child: DefaultTextStyle.merge(
          style: playgroundText(13, color: tokens.foreground),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (showHeader)
                // `flex min-w-0 flex-wrap items-center justify-between
                // gap-x-3 gap-y-2 px-4 pt-3.5 pb-3` (data.tsx:500): the
                // search goes under the title when both don't fit.
                CssFlex(
                  flex: const A2uiFlexStyle(
                    direction: Axis.horizontal,
                    wrap: A2uiWrap.wrap,
                    justify: A2uiJustify.spaceBetween,
                    align: A2uiAlign.center,
                    columnGap: 12,
                    rowGap: 8,
                  ),
                  box: const A2uiBoxStyle(
                    padding: EdgeInsets.fromLTRB(16, 14, 16, 12),
                  ),
                  children: [
                    // `flex min-w-0 items-baseline gap-2`.
                    CssFlexItem(
                      style: const A2uiFlexItemStyle(minWidth: A2uiLength.zero),
                      child: CssFlex(
                        flex: const A2uiFlexStyle(
                          direction: Axis.horizontal,
                          align: A2uiAlign.baseline,
                          columnGap: 8,
                        ),
                        box: const A2uiBoxStyle(fill: false),
                        children: [
                          if (hasTitle)
                            // `truncate`: no minimum width, one line.
                            CssFlexItem(
                              style: const A2uiFlexItemStyle(
                                minWidth: A2uiLength.zero,
                              ),
                              child: Text(
                                title,
                                maxLines: 1,
                                softWrap: false,
                                overflow: TextOverflow.ellipsis,
                                style: playgroundText(
                                  13,
                                  weight: FontWeight.w600,
                                  trackingEm: -0.025,
                                  color: tokens.foreground,
                                ),
                              ),
                            ),
                          Text('${widget.rows.length} rows', style: muted),
                        ],
                      ),
                    ),
                    if (widget.searchable)
                      // `relative w-full max-w-56 min-w-0` (data.tsx:512).
                      // alignSelf keeps `h-7.5` when a scrollable or
                      // stretched parent would otherwise inflate the field.
                      CssFlexItem(
                        style: const A2uiFlexItemStyle(
                          width: A2uiLength.percent(1),
                          maxWidth: A2uiLength.px(224),
                          minWidth: A2uiLength.zero,
                          alignSelf: A2uiAlign.center,
                        ),
                        child: _Search(
                          controller: _search,
                          focus: _searchFocus,
                          tokens: tokens,
                          onChanged: (_) => setState(() {
                            // The searched rows changed
                            // (createFilteredRowModel.js:33).
                            _page = 0;
                          }),
                        ),
                      ),
                  ],
                ),
              Container(
                decoration: BoxDecoration(
                  border: showHeader ? Border(top: line) : null,
                ),
                child: _table(
                  tokens: tokens,
                  dark: dark,
                  visible: visible,
                  fractions: fractions,
                ),
              ),
              if (showPager)
                // `flex items-center justify-between gap-3 border-t px-4
                // py-2` (data.tsx:624).
                Container(
                  decoration: BoxDecoration(border: Border(top: line)),
                  child: CssFlex(
                    flex: const A2uiFlexStyle(
                      direction: Axis.horizontal,
                      justify: A2uiJustify.spaceBetween,
                      align: A2uiAlign.center,
                      columnGap: 12,
                    ),
                    box: const A2uiBoxStyle(
                      padding: EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 8,
                      ),
                    ),
                    children: [
                      Text('$from-$to of $count', style: muted),
                      // `flex items-center gap-1`.
                      CssFlex(
                        flex: const A2uiFlexStyle(
                          direction: Axis.horizontal,
                          align: A2uiAlign.center,
                          columnGap: 4,
                        ),
                        box: const A2uiBoxStyle(fill: false),
                        children: [
                          CssFlexItem(
                            style: const A2uiFlexItemStyle(shrink: 0),
                            child: _Pager(
                              label: 'Previous page',
                              icon: 'chevron-left',
                              enabled: page > 0,
                              tokens: tokens,
                              onPressed: () => setState(() => _page = page - 1),
                            ),
                          ),
                          // `min-w-12 text-center`.
                          CssFlexItem(
                            style: const A2uiFlexItemStyle(
                              minWidth: A2uiLength.px(48),
                            ),
                            child: Text(
                              '${page + 1} / $pages',
                              textAlign: TextAlign.center,
                              style: muted,
                            ),
                          ),
                          CssFlexItem(
                            style: const A2uiFlexItemStyle(shrink: 0),
                            child: _Pager(
                              label: 'Next page',
                              icon: 'chevron-right',
                              enabled: page < pages - 1,
                              tokens: tokens,
                              onPressed: () => setState(() => _page = page + 1),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }

  /// The shadcn `Table` (ui/table.tsx): an HTML table as wide as the card
  /// or its cells' text, whichever is wider, in a box that scrolls sideways
  /// (`relative w-full overflow-x-auto`), every cell `whitespace-nowrap`.
  Widget _table({
    required A2uiPlaygroundTokens tokens,
    required bool dark,
    required List<int> visible,
    required Set<String> fractions,
  }) {
    final columns = widget.columns;
    final ink = dark ? const Color(0xffffffff) : const Color(0xff000000);
    final hovered = _hovered != null && _hovered! < visible.length
        ? _hovered
        : null;
    final none = visible.isEmpty;
    final cells = <Widget>[
      // `h-9 px-4` header cells over `bg-black/[0.015]`, a 1px line under.
      for (var c = 0; c < columns.length; c++)
        _slot(
          key: ValueKey(('header', c)),
          row: 0,
          role: SemanticsRole.columnHeader,
          minHeight: 36 - .5,
          padding: const EdgeInsets.symmetric(horizontal: 16),
          divider: true,
          alignment: columns[c].right
              ? Alignment.centerRight
              : Alignment.centerLeft,
          child: _SortHeader(
            column: columns[c],
            sorted: _sorting?.id == columns[c].key
                ? (_sorting!.desc ? 'desc' : 'asc')
                : null,
            tokens: tokens,
            onTap: () => _toggle(columns[c]),
          ),
        ),
      // `h-10 px-4 py-2` body cells, a line under every row but the last.
      for (var r = 0; r < visible.length; r++)
        for (var c = 0; c < columns.length; c++)
          _slot(
            key: ValueKey(('cell', visible[r], c)),
            row: r + 1,
            role: SemanticsRole.cell,
            minHeight: 40 - .5 - (r < visible.length - 1 ? .5 : 0),
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            divider: r < visible.length - 1,
            alignment: columns[c].right
                ? Alignment.centerRight
                : Alignment.centerLeft,
            child: _cell(
              tokens,
              columns[c],
              widget.rows[visible[r]],
              fractions,
              first: c == 0,
            ),
          ),
      if (none)
        // `h-20 text-center text-[12.5px] text-muted-foreground`, `p-2`.
        _slot(
          key: const ValueKey('empty'),
          row: 1,
          colSpan: math.max(1, columns.length),
          role: SemanticsRole.cell,
          minHeight: 80 - .5,
          padding: const EdgeInsets.all(8),
          divider: false,
          alignment: Alignment.center,
          child: Text(
            widget.rows.isEmpty ? 'No rows yet' : 'No rows match your search',
            style: playgroundText(12.5, color: tokens.mutedForeground),
          ),
        ),
    ];
    final table = MouseRegion(
      onEnter: (event) => _hover(event.localPosition, visible.length),
      onHover: (event) => _hover(event.localPosition, visible.length),
      onExit: (_) {
        if (_hovered != null) setState(() => _hovered = null);
      },
      child: HtmlTable(
        key: _tableKey,
        rows: [
          HtmlTableRow(group: 0, background: ink.withValues(alpha: .015)),
          for (var r = 0; r < visible.length; r++)
            HtmlTableRow(
              group: 1,
              background: r == hovered ? ink.withValues(alpha: .025) : null,
            ),
          if (none) const HtmlTableRow(group: 1),
        ],
        dividerColor: tokens.line,
        children: cells,
      ),
    );
    return FocusableScrollBox(
      keyboardScroller: true,
      child: HtmlTableWidth(
        child: FocusableScrollBox.scrollView(
          axis: Axis.horizontal,
          child: table,
        ),
      ),
    );
  }

  /// A cell of row [row]: [minHeight] tall at least (its `h-*` less its
  /// half of the lines above and below it, as a collapsed border shares
  /// them), [child] on one line at [alignment] inside [padding].
  Widget _slot({
    required Key key,
    required int row,
    required SemanticsRole role,
    required double minHeight,
    required EdgeInsets padding,
    required bool divider,
    required Alignment alignment,
    required Widget child,
    int colSpan = 1,
  }) {
    return KeyedSubtree(
      key: key,
      child: HtmlTableCell(
        style: HtmlTableCellStyle(
          row: row,
          colSpan: colSpan,
          inlinePadding: padding.horizontal,
          vAlign: .5,
          divider: divider,
        ),
        child: Semantics(
          tagForChildren: HtmlTableRowTag(row),
          child: Semantics(
            container: true,
            role: role,
            child: HtmlTableCellBox(
              bottomPadding: padding.bottom,
              child: ConstrainedBox(
                constraints: BoxConstraints(minHeight: minHeight),
                child: Padding(
                  padding: padding,
                  child: Align(
                    alignment: alignment,
                    // `whitespace-nowrap`: the cell is as wide as its text.
                    child: IntrinsicWidth(
                      child: DefaultTextStyle.merge(
                        softWrap: false,
                        child: child,
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// [items] sorted by [compare] with a merge sort, which ends whatever
/// [compare] answers (TanStack's `compareBasic` is not consistent over
/// values JavaScript can't order, where `Array.prototype.sort`'s order is
/// implementation-defined, ECMA-262 section 23.1.3.30).
List<int> _mergeSort(List<int> items, int Function(int a, int b) compare) {
  if (items.length < 2) return items;
  final middle = items.length ~/ 2;
  final left = _mergeSort(items.sublist(0, middle), compare);
  final right = _mergeSort(items.sublist(middle), compare);
  final out = <int>[];
  var i = 0;
  var j = 0;
  while (i < left.length && j < right.length) {
    out.add(compare(left[i], right[j]) <= 0 ? left[i++] : right[j++]);
  }
  out
    ..addAll(left.skip(i))
    ..addAll(right.skip(j));
  return out;
}

/// `compareBasic` (sortFns.js:98-100): `a === b ? 0 : a > b ? 1 : -1`.
int _compareBasic(Object? a, Object? b) {
  if (_strictEquals(a, b)) return 0;
  return _jsGreater(a, b) ? 1 : -1;
}

/// JavaScript's `a === b` for the values a row holds: numbers by value
/// (NaN equal to nothing), objects and arrays by identity.
bool _strictEquals(Object? a, Object? b) {
  if (a is num && b is num) return a == b;
  if (a is Map || a is List) return identical(a, b);
  return a.runtimeType == b.runtimeType && a == b;
}

/// JavaScript's `a > b` (ECMA-262 IsLessThan(b, a), section 7.2.13): both
/// as primitives (an object `[object Object]`, an array its joined items);
/// two strings by UTF-16 code units, else both as numbers, false when
/// either is NaN.
bool _jsGreater(Object? a, Object? b) {
  final x = _jsPrimitive(a);
  final y = _jsPrimitive(b);
  // `String.compareTo` compares UTF-16 code units, as JavaScript does.
  if (x is String && y is String) return x.compareTo(y) > 0;
  final nx = _jsNumber(x);
  final ny = _jsNumber(y);
  if (nx.isNaN || ny.isNaN) return false;
  return nx > ny;
}

Object? _jsPrimitive(Object? value) =>
    value is Map || value is List ? jsText(value) : value;

double _jsNumber(Object? value) => switch (value) {
  null => 0,
  final num n => n.toDouble(),
  final bool b => b ? 1 : 0,
  final String s => jsNumberOf(s),
  _ => double.nan,
};

/// TanStack's `toString` (sortFns.js:104-111): a finite number as
/// JavaScript writes it, text as it is, anything else "".
String _sortText(Object? value) => switch (value) {
  final num n when n.isFinite => jsNumberString(n),
  final String s => s,
  _ => '',
};

/// `compareAlphanumeric` (sortFns.js:112-136): runs of digits and of other
/// characters, a digit run after any other run, other runs by UTF-16 code
/// unit, digit runs by their numbers, then the count of runs left.
int _compareAlphanumeric(String a, String b) {
  var ai = 0;
  var bi = 0;
  while (ai < a.length && bi < b.length) {
    final aNumeric = _isDigit(a.codeUnitAt(ai));
    final bNumeric = _isDigit(b.codeUnitAt(bi));
    final aEnd = _chunkEnd(a, ai, aNumeric);
    final bEnd = _chunkEnd(b, bi, bNumeric);
    if (!aNumeric && !bNumeric) {
      final order = _compareStringChunks(a, ai, aEnd, b, bi, bEnd);
      if (order != 0) return order;
      ai = aEnd;
      bi = bEnd;
      continue;
    }
    if (aNumeric != bNumeric) return aNumeric ? 1 : -1;
    final order = _compareNumericChunks(a, ai, aEnd, b, bi, bEnd);
    if (order != 0) return order;
    ai = aEnd;
    bi = bEnd;
  }
  return _remainingChunks(a, ai) - _remainingChunks(b, bi);
}

/// `isDigit` (:137-139).
bool _isDigit(int code) => code >= 48 && code <= 57;

/// `findChunkEnd` (:140-144).
int _chunkEnd(String text, int start, bool numeric) {
  var end = start + 1;
  while (end < text.length && _isDigit(text.codeUnitAt(end)) == numeric) {
    end++;
  }
  return end;
}

/// `compareStringChunks` (:145-158).
int _compareStringChunks(
  String a,
  int aStart,
  int aEnd,
  String b,
  int bStart,
  int bEnd,
) {
  final aLength = aEnd - aStart;
  final bLength = bEnd - bStart;
  final length = math.min(aLength, bLength);
  for (var i = 0; i < length; i++) {
    final aCode = a.codeUnitAt(aStart + i);
    final bCode = b.codeUnitAt(bStart + i);
    if (aCode > bCode) return 1;
    if (bCode > aCode) return -1;
  }
  if (aLength > bLength) return 1;
  if (bLength > aLength) return -1;
  return 0;
}

/// `compareNumericChunks` (:159-179): leading zeros dropped, up to 15
/// digits read exactly (`parseSmallInt`, :180-184), longer runs as
/// `parseInt` reads them (a double).
int _compareNumericChunks(
  String a,
  int aStart,
  int aEnd,
  String b,
  int bStart,
  int bEnd,
) {
  var aSignificant = aStart;
  while (aSignificant < aEnd && a.codeUnitAt(aSignificant) == 48) {
    aSignificant++;
  }
  var bSignificant = bStart;
  while (bSignificant < bEnd && b.codeUnitAt(bSignificant) == 48) {
    bSignificant++;
  }
  final aLength = aEnd - aSignificant;
  final bLength = bEnd - bSignificant;
  if (aLength == 0 && bLength == 0) return 0;
  final num an;
  final num bn;
  if (aLength <= 15 && bLength <= 15) {
    an = _parseSmallInt(a, aSignificant, aEnd);
    bn = _parseSmallInt(b, bSignificant, bEnd);
  } else {
    an = double.parse(a.substring(aStart, aEnd));
    bn = double.parse(b.substring(bStart, bEnd));
  }
  if (an > bn) return 1;
  if (bn > an) return -1;
  return 0;
}

/// `parseSmallInt` (:180-184).
int _parseSmallInt(String text, int start, int end) {
  var result = 0;
  for (var i = start; i < end; i++) {
    result = result * 10 + text.codeUnitAt(i) - 48;
  }
  return result;
}

/// `countRemainingChunks` (:185-193).
int _remainingChunks(String text, int start) {
  var count = 0;
  var index = start;
  while (index < text.length) {
    count++;
    index = _chunkEnd(text, index, _isDigit(text.codeUnitAt(index)));
  }
  return count;
}

bool _isFraction(_Column column, List<Map<String, Object?>> rows) {
  final numbers = [
    for (final row in rows)
      if (row[column.key] is num) (row[column.key]! as num).toDouble(),
  ];
  return numbers.isNotEmpty && numbers.every((value) => value.abs() <= 1);
}

double? _loose(String value) {
  final cleaned = value.replaceAll(RegExp('[^0-9.+-]'), '');
  if (cleaned.isEmpty) return 0;
  return double.tryParse(cleaned);
}

DateTime? _date(Object? value) {
  if (value is! String && value is! num) return null;
  final text = '$value';
  if (RegExp(r'^\d{4}-\d{2}-\d{2}$').hasMatch(text)) {
    return DateTime.tryParse('${text}T00:00:00');
  }
  return DateTime.tryParse(text);
}

final _dateFormat = DateFormat('MMM d, y', 'en_US');

Widget _cell(
  A2uiPlaygroundTokens tokens,
  _Column column,
  Map<String, Object?> row,
  Set<String> fractions, {
  required bool first,
}) {
  final value = row[column.key];
  final empty = value == null || value == '';
  final child = empty
      ? Text(
          '-',
          style: playgroundText(
            13,
            color: tokens.mutedForeground.withValues(
              alpha: tokens.mutedForeground.a * .5,
            ),
          ),
        )
      : _formatted(tokens, value, column, fractions.contains(column.key));
  return DefaultTextStyle.merge(
    style: playgroundText(
      13,
      weight: first ? FontWeight.w500 : null,
      color: first
          ? tokens.foreground
          : tokens.foreground.withValues(alpha: tokens.foreground.a * .9),
      tabular: true,
    ),
    child: child,
  );
}

Widget _formatted(
  A2uiPlaygroundTokens tokens,
  Object? value,
  _Column column,
  bool fraction,
) {
  switch (column.format) {
    case 'number':
      return Text(_numberText(value));
    case 'currency':
      return Text(
        value is num
            ? formatPlaygroundValue(value, format: A2uiValueFormat.currency)
            : playgroundString(value),
      );
    case 'percent':
      final shown = value is num ? (fraction ? value * 100 : value) : value;
      return Text(
        value is num
            ? formatPlaygroundValue(shown, format: A2uiValueFormat.percent)
            : playgroundString(value),
      );
    case 'date':
      final date = _date(value);
      return Text(
        date == null ? playgroundString(value) : _dateFormat.format(date),
      );
    case 'badge':
      final text = playgroundString(value);
      return _Badge(text: text, tone: _toneFromText(text), tokens: tokens);
    default:
      return Text(playgroundString(value));
  }
}

String _numberText(Object? value) {
  if (value is num) {
    return formatPlaygroundValue(value);
  }
  final loose = value is String ? _loose(value) : null;
  if (loose == null) return playgroundString(value);
  return formatPlaygroundValue(loose);
}

/// CopilotKit's `toneFromText` (data.tsx): substring matches, in this order.
/// "approved" contains "pro" but positive wins first; "pro" alone is accent.
A2uiTone _toneFromText(String text) {
  final lower = text.toLowerCase();
  if (RegExp(
    '(paid|active|done|complete|success|healthy|online|approved|'
    'shipped|live|won|pass)',
  ).hasMatch(lower)) {
    return A2uiTone.positive;
  }
  if (RegExp(
    '(fail|overdue|error|declined|cancel|churn|lost|blocked|down|critical)',
  ).hasMatch(lower)) {
    return A2uiTone.negative;
  }
  if (RegExp(
    '(pending|trial|review|waiting|draft|at risk|due|paused|late)',
  ).hasMatch(lower)) {
    return A2uiTone.warning;
  }
  if (RegExp('(enterprise|pro|scale|premium)').hasMatch(lower)) {
    return A2uiTone.accent;
  }
  if (RegExp('(new|info|beta|starter)').hasMatch(lower)) {
    return A2uiTone.info;
  }
  return A2uiTone.default_;
}

/// Soft chip colours for a tone (`TONE[tone].soft` in data.tsx): 13% fill /
/// 24% border, accent 14%/26%; default is black/white at 6%/8%.
(Color fill, Color foreground, Color border) _badgeSoft(
  A2uiPlaygroundTokens tokens,
  A2uiTone tone, {
  required bool dark,
}) {
  if (tone == A2uiTone.default_) {
    final ink = dark ? const Color(0xffffffff) : const Color(0xff000000);
    return (
      ink.withValues(alpha: .06),
      tokens.foreground.withValues(alpha: tokens.foreground.a * .85),
      ink.withValues(alpha: .08),
    );
  }
  final color = tokens.toneColor(tone);
  final fillAlpha = tone == A2uiTone.accent ? .14 : .13;
  final borderAlpha = tone == A2uiTone.accent ? .26 : .24;
  return (
    color.withValues(alpha: fillAlpha),
    color,
    color.withValues(alpha: borderAlpha),
  );
}

class _Badge extends StatelessWidget {
  const _Badge({required this.text, required this.tone, required this.tokens});

  final String text;
  final A2uiTone tone;
  final A2uiPlaygroundTokens tokens;

  @override
  Widget build(BuildContext context) {
    final dark = A2uiKitScope.themeOf(context).brightness == Brightness.dark;
    final (fill, foreground, border) = _badgeSoft(tokens, tone, dark: dark);
    final scale = MediaQuery.textScalerOf(context).scale(1);
    // `w-fit`: no `alignment` on the Container (that expands to the cell).
    return Container(
      height: 20 * scale,
      padding: const EdgeInsets.symmetric(horizontal: 8),
      decoration: BoxDecoration(
        color: fill,
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: border),
      ),
      child: Center(
        widthFactor: 1,
        heightFactor: 1,
        // `whitespace-nowrap`, and the cell is as wide as the badge: the
        // label is never cut.
        child: Text(
          text,
          maxLines: 1,
          softWrap: false,
          style: playgroundText(11, weight: FontWeight.w500, color: foreground),
        ),
      ),
    );
  }
}

/// The search (data.tsx:512-521): a shadcn `Input` (ui/input.tsx:10),
/// `h-7.5 rounded-lg pl-8 text-[12.5px]`, with the search icon at
/// `left-2.5`. An `<input>` in a positioned box, not a flex box: a plain
/// [Row] lays it out.
class _Search extends StatefulWidget {
  const _Search({
    required this.controller,
    required this.focus,
    required this.tokens,
    required this.onChanged,
  });

  final TextEditingController controller;
  final FocusNode focus;
  final A2uiPlaygroundTokens tokens;
  final ValueChanged<String> onChanged;

  @override
  State<_Search> createState() => _SearchState();
}

class _SearchState extends State<_Search> {
  @override
  void initState() {
    super.initState();
    widget.focus.addListener(_onFocus);
  }

  @override
  void didUpdateWidget(covariant _Search oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.focus != widget.focus) {
      oldWidget.focus.removeListener(_onFocus);
      widget.focus.addListener(_onFocus);
    }
  }

  @override
  void dispose() {
    widget.focus.removeListener(_onFocus);
    super.dispose();
  }

  void _onFocus() => setState(() {});

  @override
  Widget build(BuildContext context) {
    final icon = lucideIcon('search', release: LucideRelease.playground);
    final tokens = widget.tokens;
    final dark = A2uiKitScope.themeOf(context).brightness == Brightness.dark;
    // A text field always matches `:focus-visible` when focused.
    final focused = widget.focus.hasFocus;
    final (primary, _) = playgroundPrimary(context, dark: dark);
    // `--ring` is `--primary` at 50% (60% dark, globals.css:76, :114);
    // `ring-ring/50` halves it again.
    final ring = primary.withValues(alpha: primary.a * (dark ? .6 : .5));
    final halo = ring.withValues(alpha: ring.a * .5);
    final input = domainInputBorder(tokens, dark: dark);
    final radius = BorderRadius.circular(10);
    // `h-7.5` (30px, border box): fixed in CSS. Grow with the text scale so
    // scaled type still fits (the 1px border and `py-1` round a line of
    // 1em), but never stretch with a tall parent (scrollables / Expanded
    // that tighten height).
    final fontSize = MediaQuery.textScalerOf(context).scale(12.5);
    final height = math.max(30, fontSize + 2 + 8).toDouble();
    final field = TextField(
      controller: widget.controller,
      focusNode: widget.focus,
      onChanged: widget.onChanged,
      style: playgroundText(12.5, height: 1, color: tokens.foreground),
      cursorColor: tokens.foreground,
      decoration: InputDecoration.collapsed(
        hintText: 'Search rows',
        hintStyle: playgroundText(
          12.5,
          height: 1,
          color: tokens.mutedForeground,
        ),
        // Ignore a host InputDecorationTheme's min size (Material 3
        // fields are often 48–56px tall). Non-null so the theme's
        // constraints do not apply; mins stay at their defaults (0).
        constraints: const BoxConstraints(),
      ),
    );
    // `focus-visible:ring-3 ring-ring/50`: a 3px ring round the border box,
    // drawn at once (`transition-colors` leaves box-shadow alone). Always
    // here, so the field keeps one tree shape (RULEBOOK section 2).
    // heightFactor keeps the box content-tall when a parent stretches it.
    return Align(
      alignment: Alignment.centerLeft,
      heightFactor: 1,
      child: DecoratedBox(
        position: DecorationPosition.foreground,
        decoration: focused
            ? BoxDecoration(
                borderRadius: radius,
                border: Border.all(
                  width: 3,
                  color: halo,
                  strokeAlign: BorderSide.strokeAlignOutside,
                ),
              )
            : const BoxDecoration(),
        // `border-input`, `bg-transparent dark:bg-input/30`,
        // `focus-visible:border-ring`, `transition-colors` (150ms).
        child: AnimatedContainer(
          duration: MediaQuery.disableAnimationsOf(context)
              ? Duration.zero
              : const Duration(milliseconds: 150),
          curve: const Cubic(.4, 0, .2, 1),
          height: height,
          padding: const EdgeInsets.symmetric(vertical: 4),
          decoration: BoxDecoration(
            color: dark ? input.withValues(alpha: input.a * .3) : null,
            borderRadius: radius,
            border: Border.all(color: focused ? ring : input),
          ),
          child: Row(
            children: [
              // The icon at 10px from the border box's edge, the text at
              // `pl-8` (32px) inside the 1px border, `pr-2.5` on the right.
              const SizedBox(width: 9),
              if (icon != null)
                LucideGlyph(icon, size: 14, color: tokens.mutedForeground)
              else
                const SizedBox(width: 14),
              const SizedBox(width: 9),
              Expanded(
                child: withMaterialLocalizations(
                  context,
                  Material(type: MaterialType.transparency, child: field),
                ),
              ),
              const SizedBox(width: 10),
            ],
          ),
        ),
      ),
    );
  }
}

/// A header's sort button (data.tsx:552-575): `inline-flex items-center
/// gap-1 rounded-sm`, muted until hovered or sorted, its icon shown at 90%
/// when sorted and 50% on hover, `flex-row-reverse` on the right, and a 2px
/// `ring-ring/50` round it while its focus is visible.
class _SortHeader extends StatefulWidget {
  const _SortHeader({
    required this.column,
    required this.sorted,
    required this.tokens,
    required this.onTap,
  });

  final _Column column;
  final String? sorted;
  final A2uiPlaygroundTokens tokens;
  final VoidCallback onTap;

  @override
  State<_SortHeader> createState() => _SortHeaderState();
}

class _SortHeaderState extends State<_SortHeader> {
  bool _hover = false;

  @override
  Widget build(BuildContext context) {
    final sorted = widget.sorted;
    final iconName = switch (sorted) {
      'asc' => 'arrow-up',
      'desc' => 'arrow-down',
      _ => 'chevrons-up-down',
    };
    final icon = lucideIcon(iconName, release: LucideRelease.playground);
    // `hover:text-foreground`, and `text-foreground` when sorted.
    final color = sorted != null || _hover
        ? widget.tokens.foreground
        : widget.tokens.mutedForeground;
    final label = Text(
      widget.column.label,
      maxLines: 1,
      softWrap: false,
      style: playgroundText(11.5, weight: FontWeight.w500, color: color),
    );
    final mark = CssFlexItem(
      style: const A2uiFlexItemStyle(shrink: 0),
      child: Opacity(
        opacity: sorted != null ? .9 : (_hover ? .5 : 0),
        child: icon == null
            ? const SizedBox(width: 12, height: 12)
            : LucideGlyph(icon, size: 12, color: color),
      ),
    );
    return MouseRegion(
      onEnter: (_) => setState(() => _hover = true),
      onExit: (_) => setState(() => _hover = false),
      child: Semantics(
        button: true,
        container: true,
        child: Activatable(
          onActivate: widget.onTap,
          // `rounded-sm` (`--radius` x 0.6) and `focus-visible:ring-2
          // ring-ring/50`, just outside the button.
          borderRadius: BorderRadius.circular(6),
          ringColor: A2uiColorToken.outlineRing,
          ringOffset: 0,
          child: CssFlex(
            flex: const A2uiFlexStyle(
              direction: Axis.horizontal,
              align: A2uiAlign.center,
              columnGap: 4,
            ),
            box: const A2uiBoxStyle(fill: false),
            children: widget.column.right ? [mark, label] : [label, mark],
          ),
        ),
      ),
    );
  }
}

/// A pager button (data.tsx:628-650), a ghost `icon-xs` shadcn Button: a
/// tab stop that Enter and Space press while enabled; a disabled one takes
/// no focus or pointer, in the same tree.
class _Pager extends StatelessWidget {
  const _Pager({
    required this.label,
    required this.icon,
    required this.enabled,
    required this.tokens,
    required this.onPressed,
  });

  final String label;
  final String icon;
  final bool enabled;
  final A2uiPlaygroundTokens tokens;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final glyph = lucideIcon(icon, release: LucideRelease.playground);
    return Semantics(
      button: true,
      enabled: enabled,
      label: label,
      onTap: enabled ? onPressed : null,
      child: ExcludeSemantics(
        child: IgnorePointer(
          ignoring: !enabled,
          child: ExcludeFocus(
            excluding: !enabled,
            child: Activatable(
              onActivate: () {
                if (enabled) onPressed();
              },
              // `rounded-[min(var(--radius-md),10px)]`.
              borderRadius: BorderRadius.circular(8),
              ringColor: A2uiColorToken.outlineRing,
              ringOffset: 0,
              child: SizedBox(
                width: 24,
                height: 24,
                child: Center(
                  child: glyph == null
                      ? const SizedBox.shrink()
                      : LucideGlyph(
                          glyph,
                          size: 16,
                          color: enabled
                              ? tokens.foreground
                              : tokens.mutedForeground.withValues(
                                  alpha: tokens.mutedForeground.a * .4,
                                ),
                        ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

// PORT STATUS: confidence=high todos=0 upstream=examples/showcases/a2ui-playground/src/a2ui/catalog/renderers/data.tsx
