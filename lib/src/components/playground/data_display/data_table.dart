import 'package:a2ui_flutter/a2ui_flutter.dart';
import 'package:a2ui_kit/src/components/playground/common.dart';
import 'package:a2ui_kit/src/components/standard/inputs/controls.dart';
import 'package:a2ui_kit/src/document/props.g.dart';
import 'package:a2ui_kit/src/foundation/format/chart_format.dart';
import 'package:a2ui_kit/src/foundation/icons/lucide.dart';
import 'package:a2ui_kit/src/foundation/node_watch.dart';
import 'package:a2ui_kit/src/foundation/scope.dart';
import 'package:a2ui_kit/src/theme/playground_tokens.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:intl/intl.dart';

/// The playground `DataTable`: a card of rows you can sort, search and page.
///
/// Columns are `{key, label, format?, align?}`. A number, currency or
/// percent column (or `align: "right"`) sits on the right. A percent column
/// whose numbers are all within -1..1 is read as a fraction. Search matches
/// any cell, case-insensitively. The pager shows when there are more rows
/// than [DataTableProps.pageSize] (8 when unset). Colours follow the theme.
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

int _pageSize(double? pageSize) {
  if (pageSize == null || !pageSize.isFinite) return 8;
  final rounded = pageSize.round();
  return rounded < 1 ? 1 : rounded;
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

  bool get right =>
      align == 'right' || (align == null && _numeric.contains(format));
}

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
  String? _sortKey;
  bool _ascending = true;
  int _page = 0;

  @override
  void dispose() {
    _search.dispose();
    _searchFocus.dispose();
    super.dispose();
  }

  void _toggle(_Column column) {
    setState(() {
      if (_sortKey != column.key) {
        _sortKey = column.key;
        _ascending = true;
      } else if (_ascending) {
        _ascending = false;
      } else {
        _sortKey = null;
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final tokens = playgroundTokens(context);
    final dark = A2uiKitScope.themeOf(context).brightness == Brightness.dark;
    final query = _search.text.trim().toLowerCase();
    final filtered = [
      for (final row in widget.rows)
        if (query.isEmpty || _matches(row, query)) row,
    ];
    final sorted = _sorted(filtered);
    final pages = _pages(sorted.length, widget.pageSize);
    final page = _page.clamp(0, pages - 1);
    final start = page * widget.pageSize;
    final visible = sorted.skip(start).take(widget.pageSize).toList();
    final showHeader =
        (widget.title != null && widget.title!.isNotEmpty) || widget.searchable;
    final showPager = widget.rows.length > widget.pageSize;
    final from = sorted.isEmpty ? 0 : start + 1;
    final to = sorted.length < start + widget.pageSize
        ? sorted.length
        : start + widget.pageSize;
    final fractions = {
      for (final column in widget.columns)
        if (column.format == 'percent' && _isFraction(column, widget.rows))
          column.key,
    };
    final ink = dark ? const Color(0xffffffff) : const Color(0xff000000);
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
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 14, 16, 12),
                  child: Row(
                    children: [
                      Expanded(
                        child: Row(
                          children: [
                            if (widget.title != null &&
                                widget.title!.isNotEmpty)
                              Flexible(
                                child: Text(
                                  widget.title!,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: playgroundText(
                                    13,
                                    weight: FontWeight.w600,
                                    trackingEm: -0.025,
                                    color: tokens.foreground,
                                  ),
                                ),
                              ),
                            if (widget.title != null &&
                                widget.title!.isNotEmpty)
                              const SizedBox(width: 8),
                            Text(
                              '${widget.rows.length} rows',
                              style: playgroundText(
                                11,
                                color: tokens.mutedForeground,
                                tabular: true,
                              ),
                            ),
                          ],
                        ),
                      ),
                      if (widget.searchable) ...[
                        const SizedBox(width: 12),
                        _Search(
                          controller: _search,
                          focus: _searchFocus,
                          tokens: tokens,
                          onChanged: (_) => setState(() => _page = 0),
                        ),
                      ],
                    ],
                  ),
                ),
              if (showHeader)
                DecoratedBox(
                  decoration: BoxDecoration(
                    border: Border(top: BorderSide(color: tokens.line)),
                  ),
                  child: _grid(tokens, ink, visible, fractions, sorted.isEmpty),
                )
              else
                _grid(tokens, ink, visible, fractions, sorted.isEmpty),
              if (showPager)
                DecoratedBox(
                  decoration: BoxDecoration(
                    border: Border(top: BorderSide(color: tokens.line)),
                  ),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 8,
                    ),
                    child: Row(
                      children: [
                        Text(
                          '$from-$to of ${sorted.length}',
                          style: playgroundText(
                            11,
                            color: tokens.mutedForeground,
                            tabular: true,
                          ),
                        ),
                        const Spacer(),
                        _Pager(
                          label: 'Previous page',
                          icon: 'chevron-left',
                          enabled: page > 0,
                          tokens: tokens,
                          onPressed: () => setState(() => _page = page - 1),
                        ),
                        SizedBox(
                          width: 48,
                          child: Text(
                            '${page + 1} / $pages',
                            textAlign: TextAlign.center,
                            style: playgroundText(
                              11,
                              color: tokens.mutedForeground,
                              tabular: true,
                            ),
                          ),
                        ),
                        _Pager(
                          label: 'Next page',
                          icon: 'chevron-right',
                          enabled: page < pages - 1,
                          tokens: tokens,
                          onPressed: () => setState(() => _page = page + 1),
                        ),
                      ],
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _grid(
    A2uiPlaygroundTokens tokens,
    Color ink,
    List<Map<String, Object?>> visible,
    Set<String> fractions,
    bool none,
  ) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        DecoratedBox(
          decoration: BoxDecoration(
            color: ink.withValues(alpha: .015),
            border: Border(bottom: BorderSide(color: tokens.line)),
          ),
          child: _line(
            minHeight: 36,
            cells: [
              for (final column in widget.columns)
                _SortHeader(
                  column: column,
                  sorted: _sortKey == column.key
                      ? (_ascending ? 'asc' : 'desc')
                      : null,
                  tokens: tokens,
                  onTap: () => _toggle(column),
                ),
            ],
          ),
        ),
        if (none)
          SizedBox(
            height: 80 * MediaQuery.textScalerOf(context).scale(1),
            child: Center(
              child: Text(
                widget.rows.isEmpty
                    ? 'No rows yet'
                    : 'No rows match your search',
                style: playgroundText(12.5, color: tokens.mutedForeground),
              ),
            ),
          )
        else
          for (var i = 0; i < visible.length; i++)
            _HoverRow(
              tokens: tokens,
              ink: ink,
              last: i == visible.length - 1,
              child: _line(
                minHeight: 40,
                cells: [
                  for (var c = 0; c < widget.columns.length; c++)
                    _cell(
                      tokens,
                      widget.columns[c],
                      visible[i],
                      fractions,
                      first: c == 0,
                    ),
                ],
              ),
            ),
      ],
    );
  }

  /// A table band: at least [minHeight] (the playground's `h-9` / `h-10`),
  /// taller when the text scale needs more room so cells are not clipped.
  Widget _line({required double minHeight, required List<Widget> cells}) {
    final scale = MediaQuery.textScalerOf(context).scale(1);
    final height = minHeight * scale;
    if (cells.isEmpty) return SizedBox(height: height);
    return ConstrainedBox(
      constraints: BoxConstraints(minHeight: height),
      child: IntrinsicHeight(
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [for (final cell in cells) Expanded(child: cell)],
        ),
      ),
    );
  }

  List<Map<String, Object?>> _sorted(List<Map<String, Object?>> rows) {
    final key = _sortKey;
    if (key == null) return rows;
    final column = widget.columns.where((column) => column.key == key);
    if (column.isEmpty) return rows;
    final format = column.first.format;
    final copy = [...rows]
      ..sort((a, b) {
        final left = a[key];
        final right = b[key];
        // `sortUndefined: "last"` keeps missing values last either way.
        if (left == null && right == null) return 0;
        if (left == null) return 1;
        if (right == null) return -1;
        final order = _compare(left, right, format);
        return _ascending ? order : -order;
      });
    return copy;
  }
}

bool _matches(Map<String, Object?> row, String query) {
  for (final value in row.values) {
    if (playgroundString(value).toLowerCase().contains(query)) return true;
  }
  return false;
}

int _pages(int count, int size) {
  if (count <= 0) return 1;
  return (count + size - 1) ~/ size;
}

bool _isFraction(_Column column, List<Map<String, Object?>> rows) {
  final numbers = [
    for (final row in rows)
      if (row[column.key] is num) (row[column.key]! as num).toDouble(),
  ];
  return numbers.isNotEmpty && numbers.every((value) => value.abs() <= 1);
}

/// `sortUndefined: "last"`, then a number or date compare, else alphanumeric.
int _compare(Object? a, Object? b, String? format) {
  if (a == null && b == null) return 0;
  if (a == null) return 1;
  if (b == null) return -1;
  final left = _sortValue(a, format);
  final right = _sortValue(b, format);
  if (left is num && right is num) return left.compareTo(right);
  return _alphanumeric('$left'.toLowerCase(), '$right'.toLowerCase());
}

Object? _sortValue(Object? value, String? format) {
  if (_numeric.contains(format) && value is String) {
    final number = _loose(value);
    return number ?? value;
  }
  if (format == 'date') {
    return _date(value)?.millisecondsSinceEpoch ?? playgroundString(value);
  }
  return value;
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

int _alphanumeric(String a, String b) {
  // TanStack's `compareAlphanumeric` keeps digit runs as their own chunks.
  final as = _chunks(a);
  final bs = _chunks(b);
  final n = as.length < bs.length ? as.length : bs.length;
  for (var i = 0; i < n; i++) {
    final ai = int.tryParse(as[i]);
    final bi = int.tryParse(bs[i]);
    final order = (ai != null && bi != null)
        ? ai.compareTo(bi)
        : as[i].compareTo(bs[i]);
    if (order != 0) return order;
  }
  return as.length.compareTo(bs.length);
}

List<String> _chunks(String value) {
  final parts = <String>[];
  final pattern = RegExp('[0-9]+|[^0-9]+');
  for (final match in pattern.allMatches(value)) {
    parts.add(match.group(0)!);
  }
  return parts;
}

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
  return Padding(
    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
    child: Align(
      alignment: column.right ? Alignment.centerRight : Alignment.centerLeft,
      child: DefaultTextStyle.merge(
        style: playgroundText(
          13,
          weight: first ? FontWeight.w500 : null,
          color: first
              ? tokens.foreground
              : tokens.foreground.withValues(alpha: tokens.foreground.a * .9),
          tabular: true,
        ),
        child: child,
      ),
    ),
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

A2uiTone _toneFromText(String text) {
  final lower = text.toLowerCase();
  if (RegExp(
    'paid|active|done|complete|success|healthy|online|approved|'
    'shipped|live|won|pass',
  ).hasMatch(lower)) {
    return A2uiTone.positive;
  }
  if (RegExp(
    'fail|overdue|error|declined|cancel|churn|lost|blocked|down|critical',
  ).hasMatch(lower)) {
    return A2uiTone.negative;
  }
  if (RegExp(
    'pending|trial|review|waiting|draft|at risk|due|paused|late',
  ).hasMatch(lower)) {
    return A2uiTone.warning;
  }
  if (RegExp('enterprise|pro|scale|premium').hasMatch(lower)) {
    return A2uiTone.accent;
  }
  if (RegExp('new|info|beta|starter').hasMatch(lower)) return A2uiTone.info;
  return A2uiTone.default_;
}

class _Badge extends StatelessWidget {
  const _Badge({required this.text, required this.tone, required this.tokens});

  final String text;
  final A2uiTone tone;
  final A2uiPlaygroundTokens tokens;

  @override
  Widget build(BuildContext context) {
    final dark = A2uiKitScope.themeOf(context).brightness == Brightness.dark;
    final ink = dark ? const Color(0xffffffff) : const Color(0xff000000);
    final Color fill;
    final Color foreground;
    final Color border;
    if (tone == A2uiTone.default_) {
      fill = ink.withValues(alpha: .06);
      foreground = tokens.foreground.withValues(
        alpha: tokens.foreground.a * .85,
      );
      border = ink.withValues(alpha: .08);
    } else {
      final color = tokens.toneColor(tone);
      fill = color.withValues(alpha: .13);
      foreground = color;
      border = color.withValues(alpha: .24);
    }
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
        child: Text(
          text,
          maxLines: 1,
          softWrap: false,
          overflow: TextOverflow.ellipsis,
          style: playgroundText(11, weight: FontWeight.w500, color: foreground),
        ),
      ),
    );
  }
}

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
    final scale = MediaQuery.textScalerOf(context).scale(1);
    final tokens = widget.tokens;
    final focused = widget.focus.hasFocus;
    // Exact `h-7.5` (30px) box: Material's outlined InputDecorator ignores a
    // parent height and paints taller than the playground Input.
    return AnimatedContainer(
      duration: const Duration(milliseconds: 120),
      width: 224 * scale,
      height: 30 * scale,
      decoration: BoxDecoration(
        color: tokens.surface,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: focused ? tokens.lineStrong : tokens.line),
      ),
      child: Row(
        children: [
          SizedBox(width: 10 * scale),
          if (icon != null)
            LucideGlyph(icon, size: 14, color: tokens.mutedForeground),
          if (icon != null) SizedBox(width: 8 * scale),
          Expanded(
            child: TextField(
              controller: widget.controller,
              focusNode: widget.focus,
              onChanged: widget.onChanged,
              style: playgroundText(12.5, color: tokens.foreground),
              cursorColor: tokens.foreground,
              decoration: InputDecoration.collapsed(
                hintText: 'Search rows',
                hintStyle: playgroundText(12.5, color: tokens.mutedForeground),
              ),
            ),
          ),
          SizedBox(width: 8 * scale),
        ],
      ),
    );
  }
}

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
  bool _focus = false;

  @override
  Widget build(BuildContext context) {
    final sorted = widget.sorted;
    final iconName = switch (sorted) {
      'asc' => 'arrow-up',
      'desc' => 'arrow-down',
      _ => 'chevrons-up-down',
    };
    final icon = lucideIcon(iconName, release: LucideRelease.playground);
    final color = sorted == null
        ? widget.tokens.mutedForeground
        : widget.tokens.foreground;
    final label = Text(
      widget.column.label,
      maxLines: 1,
      overflow: TextOverflow.ellipsis,
      style: playgroundText(11.5, weight: FontWeight.w500, color: color),
    );
    final mark = Opacity(
      opacity: sorted != null ? .9 : (_hover ? .5 : 0),
      child: icon == null
          ? const SizedBox(width: 12, height: 12)
          : LucideGlyph(icon, size: 12, color: color),
    );
    return MouseRegion(
      onEnter: (_) => setState(() => _hover = true),
      onExit: (_) => setState(() => _hover = false),
      child: Semantics(
        button: true,
        label: widget.column.label,
        child: GestureDetector(
          onTap: widget.onTap,
          child: Focus(
            onFocusChange: (focused) => setState(() => _focus = focused),
            onKeyEvent: (node, event) {
              if (event is! KeyDownEvent) return KeyEventResult.ignored;
              if (event.logicalKey == LogicalKeyboardKey.enter ||
                  event.logicalKey == LogicalKeyboardKey.space) {
                widget.onTap();
                return KeyEventResult.handled;
              }
              return KeyEventResult.ignored;
            },
            child: FocusRing(
              visible:
                  _focus &&
                  FocusManager.instance.highlightMode ==
                      FocusHighlightMode.traditional,
              borderRadius: BorderRadius.circular(2),
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: Align(
                  alignment: widget.column.right
                      ? Alignment.centerRight
                      : Alignment.centerLeft,
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: widget.column.right
                        ? [
                            mark,
                            const SizedBox(width: 4),
                            Flexible(child: label),
                          ]
                        : [
                            Flexible(child: label),
                            const SizedBox(width: 4),
                            mark,
                          ],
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

class _HoverRow extends StatefulWidget {
  const _HoverRow({
    required this.tokens,
    required this.ink,
    required this.last,
    required this.child,
  });

  final A2uiPlaygroundTokens tokens;
  final Color ink;
  final bool last;
  final Widget child;

  @override
  State<_HoverRow> createState() => _HoverRowState();
}

class _HoverRowState extends State<_HoverRow> {
  bool _hover = false;

  @override
  Widget build(BuildContext context) {
    return MouseRegion(
      onEnter: (_) => setState(() => _hover = true),
      onExit: (_) => setState(() => _hover = false),
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: _hover ? widget.ink.withValues(alpha: .025) : null,
          border: widget.last
              ? null
              : Border(bottom: BorderSide(color: widget.tokens.line)),
        ),
        child: widget.child,
      ),
    );
  }
}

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
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: enabled ? onPressed : null,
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
    );
  }
}

// PORT STATUS: confidence=high todos=0 upstream=examples/showcases/a2ui-playground/src/a2ui/catalog/renderers/data.tsx
