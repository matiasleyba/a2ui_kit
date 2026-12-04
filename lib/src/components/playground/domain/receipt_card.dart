import 'package:a2ui_flutter/a2ui_flutter.dart';
import 'package:a2ui_kit/src/components/playground/common.dart';
import 'package:a2ui_kit/src/components/playground/domain/domain_chrome.dart';
import 'package:a2ui_kit/src/document/props.g.dart';
import 'package:a2ui_kit/src/foundation/icons/lucide.dart';
import 'package:a2ui_kit/src/foundation/node_watch.dart';
import 'package:a2ui_kit/src/functions/calc.dart';
import 'package:a2ui_kit/src/theme/tone_colors.dart';
import 'package:flutter/widgets.dart';

/// The playground `ReceiptCard`: a merchant, line items and a total.
///
/// The subtotal is each price times its quantity (1 when unset). The total
/// adds tax and shipping and subtracts the absolute discount. Shipping of
/// 0 reads "Free"; a tax or discount of 0 is left out. Money is en-US
/// currency (`currency`, else USD). The status is emerald, rose or amber
/// by its words. Props may be data bindings.
Widget buildReceiptCard(
  BuildContext context,
  KitNode node,
  ComponentProps props,
  ChildWidgetBuilder buildChild,
) {
  final view = ReceiptCardProps(props);
  final tokens = playgroundTokens(context);
  final dark = domainDark(context);
  final currency = view.currency ?? 'USD';
  final items = [
    for (final raw in view.items)
      if (_item(raw) case final _Item item) item,
  ];
  var subtotal = 0.0;
  for (final item in items) {
    subtotal += item.price * (item.qty ?? 1);
  }
  final tax = domainNum(view.tax) ?? 0;
  final shipping = domainNum(view.shipping) ?? 0;
  final discount = (domainNum(view.discount) ?? 0).abs();
  final total = subtotal + tax + shipping - discount;
  final status = domainStr(view.status);
  final rows = <_Row>[
    _Row('Subtotal', domainMoney(subtotal, currency)),
    if (shipping != 0)
      _Row('Shipping', domainMoney(shipping, currency))
    else if (domainNum(view.shipping) == 0)
      const _Row('Shipping', 'Free'),
    if (discount != 0)
      _Row('Discount', '-${domainMoney(discount, currency)}', positive: true),
    if (tax != 0) _Row('Tax', domainMoney(tax, currency)),
  ];
  final meta = [
    if (view.orderId case final String id when id.isNotEmpty) 'Order $id',
    if (view.date case final String date when date.isNotEmpty) date,
  ].join('  ·  ');
  return domainCard(
    tokens: tokens,
    child: Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          // Official: `px-4 pb-3 pt-4` + `justify-between gap-3`.
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 12),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            spacing: 12,
            children: [
              Expanded(
                child: Row(
                  spacing: 10,
                  children: [
                    Container(
                      width: 36,
                      height: 36,
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        border: Border.all(color: tokens.line),
                        color:
                            (dark
                                    ? const Color(0xffffffff)
                                    : const Color(0xff000000))
                                .withValues(alpha: .04),
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: LucideGlyph(
                        lucideImport('Receipt', LucideRelease.playground),
                        size: 16,
                        color: playgroundShade(
                          context,
                          TailwindPalette.violet[dark ? 300 : 600]!,
                        ),
                      ),
                    ),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            view.merchant ?? '',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: playgroundText(
                              14.5,
                              weight: FontWeight.w600,
                              trackingEm: -.025,
                              color: tokens.foreground,
                            ),
                          ),
                          Text(
                            meta,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: playgroundText(
                              11.5,
                              color: tokens.mutedForeground,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              // TODO(port): the status chip, a line's price and the total are
              // `shrink-0`: a 17-character status or a seven-figure total at
              // 320px and text scale 2 overflows its row (CSS lets it spill;
              // a RenderFlex reports it). These rows need CssFlex.
              if (status != null) _Status(status, dark: dark),
            ],
          ),
        ),
        ColoredBox(color: tokens.line, child: const SizedBox(height: 1)),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
          child: items.isEmpty
              ? const DomainShimmerBars()
              : Builder(
                  builder: (context) {
                    final textScale = MediaQuery.textScalerOf(context).scale(1);
                    return Column(
                      children: [
                        for (final item in items)
                          Padding(
                            padding: const EdgeInsets.symmetric(vertical: 8),
                            // Official: justify-between gap-3; qty/name gap-2.5.
                            child: Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              spacing: 12,
                              children: [
                                Expanded(
                                  child: Row(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    spacing: 10,
                                    children: [
                                      Padding(
                                        padding: const EdgeInsets.only(top: 1),
                                        child: Container(
                                          constraints: BoxConstraints(
                                            minHeight: 20 * textScale,
                                            minWidth: 20 * textScale,
                                          ),
                                          padding: EdgeInsets.symmetric(
                                            horizontal: 4 * textScale,
                                          ),
                                          alignment: Alignment.center,
                                          decoration: BoxDecoration(
                                            color:
                                                (dark
                                                        ? const Color(
                                                            0xffffffff,
                                                          )
                                                        : const Color(
                                                            0xff000000,
                                                          ))
                                                    .withValues(alpha: .06),
                                            borderRadius: BorderRadius.circular(
                                              6,
                                            ),
                                          ),
                                          child: Text(
                                            jsNumberString(item.qty ?? 1),
                                            style: playgroundText(
                                              10.5,
                                              weight: FontWeight.w600,
                                              height: 1.5,
                                              tabular: true,
                                              color: tokens.mutedForeground,
                                            ),
                                          ),
                                        ),
                                      ),
                                      Expanded(
                                        child: Column(
                                          crossAxisAlignment:
                                              CrossAxisAlignment.start,
                                          children: [
                                            Text(
                                              item.name,
                                              style: playgroundText(
                                                13,
                                                weight: FontWeight.w500,
                                                color: tokens.foreground,
                                              ),
                                            ),
                                            if (item.note case final String note
                                                when note.isNotEmpty)
                                              Text(
                                                note,
                                                style: playgroundText(
                                                  11.5,
                                                  color: tokens.mutedForeground,
                                                ),
                                              ),
                                          ],
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                Text(
                                  domainMoney(
                                    item.price * (item.qty ?? 1),
                                    currency,
                                  ),
                                  style: playgroundText(
                                    13,
                                    tabular: true,
                                    color: tokens.foreground,
                                  ),
                                ),
                              ],
                            ),
                          ),
                      ],
                    );
                  },
                ),
        ),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: DomainDashedRule(
            color: (dark ? const Color(0xffffffff) : const Color(0xff000000))
                .withValues(alpha: .12),
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
          child: Column(
            spacing: 6,
            children: [
              for (final row in rows)
                Row(
                  spacing: 12,
                  children: [
                    Expanded(
                      child: Text(
                        row.label,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: playgroundText(
                          12.5,
                          color: tokens.mutedForeground,
                        ),
                      ),
                    ),
                    Text(
                      row.value,
                      style: playgroundText(
                        12.5,
                        tabular: true,
                        color: row.positive
                            ? (dark
                                  ? TailwindPalette.emerald[300]
                                  : TailwindPalette.emerald[700])
                            : tokens.foreground,
                      ),
                    ),
                  ],
                ),
              Padding(
                padding: const EdgeInsets.only(top: 6),
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    border: Border(top: BorderSide(color: tokens.line)),
                  ),
                  child: Padding(
                    padding: const EdgeInsets.only(top: 10),
                    child: Row(
                      spacing: 12,
                      crossAxisAlignment: CrossAxisAlignment.baseline,
                      textBaseline: TextBaseline.alphabetic,
                      children: [
                        Expanded(
                          child: Text(
                            'Total',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: playgroundText(
                              13,
                              weight: FontWeight.w600,
                              color: tokens.foreground,
                            ),
                          ),
                        ),
                        // Intrinsic width so the amount sits on the right
                        // (official: `justify-between` + shrink-0 value).
                        Text(
                          domainMoney(total, currency),
                          maxLines: 1,
                          softWrap: false,
                          overflow: TextOverflow.ellipsis,
                          style: playgroundText(
                            18,
                            weight: FontWeight.w600,
                            trackingEm: -.025,
                            tabular: true,
                            color: tokens.foreground,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
        if (view.payment case final String payment when payment.isNotEmpty)
          DecoratedBox(
            decoration: BoxDecoration(
              color: (dark ? const Color(0xffffffff) : const Color(0xff000000))
                  .withValues(alpha: .015),
              border: Border(top: BorderSide(color: tokens.line)),
            ),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
              child: Row(
                spacing: 8,
                children: [
                  LucideGlyph(
                    lucideImport('CreditCard', LucideRelease.playground),
                    size: 14,
                    color: tokens.mutedForeground,
                  ),
                  Expanded(
                    child: Text(
                      payment,
                      style: playgroundText(12, color: tokens.mutedForeground),
                    ),
                  ),
                ],
              ),
            ),
          ),
      ],
    ),
  );
}

class _Item {
  const _Item(this.name, this.qty, this.price, this.note);

  final String name;
  final double? qty;
  final double price;
  final String? note;
}

_Item? _item(Object? raw) {
  final map = domainMap(raw);
  if (map == null) return null;
  final price = domainNum(map['price']);
  if (price == null) return null;
  return _Item(
    domainString(map['name']) ?? '',
    domainNum(map['qty']),
    price,
    domainString(map['note']),
  );
}

class _Row {
  const _Row(this.label, this.value, {this.positive = false});

  final String label;
  final String value;
  final bool positive;
}

class _Status extends StatelessWidget {
  const _Status(this.status, {required this.dark});

  final String status;
  final bool dark;

  @override
  Widget build(BuildContext context) {
    final textScale = MediaQuery.textScalerOf(context).scale(1);
    final (border, fill, ink) = _tone(status, dark: dark);
    // Official Badge: h-5 px-2 py-0.5 text-[11px] font-medium capitalize
    // shrink-0. minHeight (not fixed) so large text scales fit.
    return Container(
      constraints: BoxConstraints(minHeight: 20 * textScale),
      padding: EdgeInsets.symmetric(horizontal: 8 * textScale),
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: fill,
        border: Border.all(color: border),
        borderRadius: BorderRadius.circular(999),
      ),
      child: Text(
        domainCapitalize(status),
        maxLines: 1,
        softWrap: false,
        overflow: TextOverflow.ellipsis,
        style: playgroundText(
          11,
          weight: FontWeight.w500,
          height: 1.5,
          color: ink,
        ),
      ),
    );
  }
}

(Color, Color, Color) _tone(String status, {required bool dark}) {
  if (RegExp(
    'paid|complete|deliver|success|confirm',
    caseSensitive: false,
  ).hasMatch(status)) {
    final emerald = TailwindPalette.emerald;
    return (
      emerald[400]!.withValues(alpha: .25),
      emerald[400]!.withValues(alpha: .1),
      dark ? emerald[300]! : emerald[700]!,
    );
  }
  if (RegExp('refund|cancel|fail', caseSensitive: false).hasMatch(status)) {
    final rose = TailwindPalette.rose;
    return (
      rose[400]!.withValues(alpha: .25),
      rose[400]!.withValues(alpha: .1),
      dark ? rose[300]! : rose[700]!,
    );
  }
  final amber = TailwindPalette.amber;
  return (
    amber[300]!.withValues(alpha: .25),
    amber[300]!.withValues(alpha: .1),
    dark ? amber[200]! : amber[800]!,
  );
}

// PORT STATUS: confidence=high todos=1 upstream=examples/showcases/a2ui-playground/src/a2ui/catalog/renderers/domain.tsx
