import 'dart:async';
import 'dart:math' as math;
import 'dart:ui' show ImageFilter;

import 'package:a2ui_flutter/a2ui_flutter.dart';
import 'package:a2ui_kit/src/components/playground/common.dart';
import 'package:a2ui_kit/src/components/standard/inputs/controls.dart';
import 'package:a2ui_kit/src/foundation/css/css_color.dart';
import 'package:a2ui_kit/src/foundation/format/chart_format.dart';
import 'package:a2ui_kit/src/foundation/format/currency.dart';
import 'package:a2ui_kit/src/foundation/icons/lucide.dart';
import 'package:a2ui_kit/src/foundation/interaction/links.dart';
import 'package:a2ui_kit/src/foundation/media/network_image.dart';
import 'package:a2ui_kit/src/foundation/scope.dart';
import 'package:a2ui_kit/src/functions/calc.dart';
import 'package:a2ui_kit/src/functions/formatting.dart'
    show dateOf, formatDatePattern, jsLegacyDate;
import 'package:a2ui_kit/src/theme/playground_tokens.dart';
import 'package:a2ui_kit/src/theme/shadows.dart';
import 'package:a2ui_kit/src/theme/tone_colors.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/widgets.dart';

/// The playground's `.a2-card`, clipped to its radius.
///
/// Uses [Container] so the child is inset by the border (DecoratedBox would
/// let a full-bleed image paint over it). Clip radius is the CSS padding-box
/// curve: outer radius minus border width — same as chart_kit's figure.
Widget domainCard({
  required A2uiPlaygroundTokens tokens,
  required Widget child,
}) {
  final decoration = playgroundCardDecoration(tokens);
  final border = decoration.border?.top.width ?? 0;
  return Container(
    decoration: decoration,
    child: ClipRRect(
      borderRadius: BorderRadius.circular(math.max(0, tokens.radius - border)),
      child: child,
    ),
  );
}

/// A finite number, or null. CopilotKit's `num()`.
double? domainNum(Object? raw) {
  final value = ComponentProps.unwrap(raw);
  if (value is! num) return null;
  final n = value.toDouble();
  return n.isFinite ? n : null;
}

/// A string, or null. Empty strings stay (CopilotKit's JSX still shows them).
String? domainString(Object? raw) {
  final value = ComponentProps.unwrap(raw);
  return value is String ? value : null;
}

/// A trimmed non-empty string, or null. CopilotKit's `str()`.
String? domainStr(Object? raw) {
  final text = domainString(raw)?.trim();
  if (text == null || text.isEmpty) return null;
  return text;
}

/// A JSON object, or null.
Map<String, Object?>? domainMap(Object? raw) {
  final value = ComponentProps.unwrap(raw);
  if (value is! Map) return null;
  return {for (final entry in value.entries) '${entry.key}': entry.value};
}

/// The strings in [raw], dropping anything else (`typeof === "string"`).
List<String> domainStrings(Object? raw) {
  final value = ComponentProps.unwrap(raw);
  if (value is! List) return const [];
  return [
    for (final item in value)
      if (ComponentProps.unwrap(item) case final String text) text,
  ];
}

/// JavaScript's `Math.round`, as an int.
int domainRound(double value) => jsMathRound(value).toInt();

/// CopilotKit's `money`: en-US currency, or `CODE 1.23` when [currency]
/// is not a three-letter code.
String domainMoney(double value, String currency) {
  if (!isCurrencyCode(currency)) {
    return '$currency ${jsToFixed(value, 2)}';
  }
  return formatEnCurrency(value, currency);
}

/// A price with exactly two decimals (`minimumFractionDigits` and
/// `maximumFractionDigits` 2). A code that is not three letters is
/// `toFixed(2)` with no symbol, as the ticker's `fmt` does.
String domainPrice(double value, String currency) {
  if (!isCurrencyCode(currency)) return jsToFixed(value, 2);
  final sign = value.isNegative ? '-' : '';
  final number = formatEnNumber(
    value.abs(),
    maxFractionDigits: 2,
    minFractionDigits: 2,
  );
  return '$sign${englishCurrencyPrefix(currency.toUpperCase())}$number';
}

/// The first letters of the first two words, upper case.
String domainInitials(String? name) {
  final words = (name ?? '').split(RegExp(r'\s+')).where((w) => w.isNotEmpty);
  return words
      .take(2)
      .map((word) => word.characters.first.toUpperCase())
      .join();
}

/// Whether the playground look is dark.
bool domainDark(BuildContext context) =>
    A2uiKitScope.themeOf(context).brightness == Brightness.dark;

/// `--primary` and `--primary-foreground` (`globals.css`).
(Color, Color) domainPrimary(A2uiPlaygroundTokens tokens) {
  final fill = kitAccent(tokens);
  return (fill, kitAccentOn(fill));
}

/// `--input`: the ink at 15% in the light, white at 11% in the dark.
Color domainInputBorder(A2uiPlaygroundTokens tokens, {required bool dark}) =>
    tokens.ink.withValues(alpha: dark ? .11 : .15);

/// The playground's outline chip (`chip` in `domain.tsx`).
class DomainChip extends StatelessWidget {
  /// A chip of [text], with an optional leading [icon].
  const DomainChip({
    required this.text,
    required this.tokens,
    this.icon,
    this.foreground,
    this.background,
    this.border,
    super.key,
  });

  /// The label.
  final String text;

  /// The playground tokens.
  final A2uiPlaygroundTokens tokens;

  /// A 12px icon before the label.
  final LucideIconNode? icon;

  /// The text colour. The muted foreground when null.
  final Color? foreground;

  /// The fill. Black or white at 4% when null.
  final Color? background;

  /// The border. The card line when null.
  final Color? border;

  @override
  Widget build(BuildContext context) {
    final dark = domainDark(context);
    final ink = dark ? const Color(0xffffffff) : const Color(0xff000000);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
      decoration: BoxDecoration(
        color: background ?? ink.withValues(alpha: .04),
        border: Border.all(color: border ?? tokens.line),
        borderRadius: BorderRadius.circular(999),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        spacing: 4,
        children: [
          if (icon != null)
            LucideGlyph(
              icon!,
              size: 12,
              color: foreground ?? tokens.mutedForeground,
            ),
          Text(
            text,
            style: playgroundText(
              11,
              color: foreground ?? tokens.mutedForeground,
            ),
          ),
        ],
      ),
    );
  }
}

/// A cover image that disappears when it fails to load, as the playground's
/// `Img` does (`onError` hides that URL until `src` changes).
class DomainCover extends StatefulWidget {
  /// The image at [src], described by [alt].
  ///
  /// Loaded as the shared image loader loads one (`standard/media/image.dart`):
  /// a network image, relative URLs against the page on the web, and an
  /// `<img>` fallback there for an image without CORS headers. It is decoded
  /// no larger than it shows ([kitNetworkImage]): pass [decodeBox] when the
  /// cover's size is fixed, as an avatar's is.
  const DomainCover({
    required this.src,
    required this.alt,
    this.decodeBox,
    super.key,
  });

  /// The image's URL.
  final String src;

  /// The accessible name.
  final String alt;

  /// The cover's size in logical pixels, when it is fixed.
  final Size? decodeBox;

  @override
  State<DomainCover> createState() => _DomainCoverState();
}

class _DomainCoverState extends State<DomainCover> {
  String? _failed;

  void _markFailed(String src) {
    KitImageFailures.markFailed(src);
    if (_failed != src) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted && _failed != src) setState(() => _failed = src);
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    if (widget.src.isEmpty ||
        _failed == widget.src ||
        KitImageFailures.hasFailed(widget.src)) {
      return const SizedBox.shrink();
    }
    Widget onError(BuildContext context, Object error, StackTrace? stack) {
      _markFailed(widget.src);
      return const SizedBox.shrink();
    }

    return Image(
      image: kitNetworkImage(context, widget.src, box: widget.decodeBox),
      fit: BoxFit.cover,
      width: double.infinity,
      height: double.infinity,
      semanticLabel: widget.alt,
      errorBuilder: onError,
    );
  }
}

/// The playground's shadcn `Button` (`variant` default, `size` sm) with the
/// EventCard's `h-8 px-4 text-[12.5px]`.
class DomainPrimaryButton extends StatelessWidget {
  /// A button labelled [label].
  const DomainPrimaryButton({
    required this.label,
    required this.onPressed,
    super.key,
  });

  /// The text.
  final String label;

  /// Called on a click, Enter or Space.
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final tokens = playgroundTokens(context);
    final (fill, ink) = domainPrimary(tokens);
    const radius = BorderRadius.all(Radius.circular(8));
    return Semantics(
      button: true,
      container: true,
      child: Activatable(
        onActivate: onPressed,
        borderRadius: radius,
        child: Container(
          height: 32,
          padding: const EdgeInsets.symmetric(horizontal: 16),
          alignment: Alignment.center,
          decoration: BoxDecoration(color: fill, borderRadius: radius),
          child: Text(
            label,
            maxLines: 1,
            softWrap: false,
            style: playgroundText(12.5, weight: FontWeight.w500, color: ink),
          ),
        ),
      ),
    );
  }
}

/// The playground's shadcn checkbox: a 16px box, primary when checked.
class DomainCheckbox extends StatelessWidget {
  /// A box that is [checked].
  const DomainCheckbox({
    required this.checked,
    required this.tokens,
    super.key,
  });

  /// Whether the box is checked.
  final bool checked;

  /// The playground tokens.
  final A2uiPlaygroundTokens tokens;

  @override
  Widget build(BuildContext context) {
    final dark = domainDark(context);
    final (fill, ink) = domainPrimary(tokens);
    return Container(
      width: 16,
      height: 16,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: checked
            ? fill
            : (dark ? tokens.ink.withValues(alpha: .3) : null),
        border: Border.all(
          color: checked ? fill : domainInputBorder(tokens, dark: dark),
        ),
        borderRadius: BorderRadius.circular(4),
      ),
      child: checked
          ? LucideGlyph(
              lucideImport('Check', LucideRelease.playground),
              size: 14,
              color: ink,
            )
          : null,
    );
  }
}

/// Opens a contact row's [href] (http, https, mailto, or the `tel:` the
/// card writes from a phone number) through links.dart's [openContactUrl].
Future<void> domainOpen(BuildContext context, String href) =>
    openContactUrl(context, href);

/// A 1px dashed rule, dashes three times the width, as a CSS dashed border.
class DomainDashedRule extends StatelessWidget {
  /// A rule in [color].
  const DomainDashedRule({required this.color, super.key});

  /// The dash colour.
  final Color color;

  @override
  Widget build(BuildContext context) => SizedBox(
    height: 1,
    width: double.infinity,
    child: CustomPaint(painter: _DashPainter(color)),
  );
}

class _DashPainter extends CustomPainter {
  _DashPainter(this.color);

  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..strokeWidth = 1;
    for (var x = 0.0; x < size.width; x += 6) {
      canvas.drawLine(
        Offset(x, 0),
        Offset(math.min(x + 3, size.width), 0),
        paint,
      );
    }
  }

  @override
  bool shouldRepaint(covariant _DashPainter oldDelegate) =>
      oldDelegate.color != color;
}

/// Two empty receipt rows: `.a2-shimmer`, 32px, pulsing 1s unless motion
/// is reduced (`motion.css`).
class DomainShimmerBars extends StatefulWidget {
  /// Two pulsing bars.
  const DomainShimmerBars({super.key});

  @override
  State<DomainShimmerBars> createState() => _DomainShimmerBarsState();
}

class _DomainShimmerBarsState extends State<DomainShimmerBars>
    with SingleTickerProviderStateMixin {
  late final AnimationController _clock = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1000),
  );

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (MediaQuery.disableAnimationsOf(context)) {
      _clock
        ..stop()
        ..value = 0;
    } else if (!_clock.isAnimating) {
      _clock.repeat(reverse: true);
    }
  }

  @override
  void dispose() {
    _clock.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final dark = domainDark(context);
    final color = (dark ? const Color(0xffa3a3a3) : const Color(0xff6c6c6c))
        .withValues(alpha: .12);
    return FadeTransition(
      opacity: Tween<double>(
        begin: 1,
        end: .5,
      ).animate(CurvedAnimation(parent: _clock, curve: Curves.easeInOut)),
      child: Column(
        children: [
          for (var i = 0; i < 2; i++)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 6),
              child: DecoratedBox(
                decoration: BoxDecoration(
                  color: color,
                  borderRadius: BorderRadius.circular(6),
                ),
                child: const SizedBox(height: 32, width: double.infinity),
              ),
            ),
        ],
      ),
    );
  }
}

/// CSS `linear-gradient([degrees]deg, ...)`: 0° is up, clockwise.
(Alignment, Alignment) domainGradientAngle(double degrees) {
  final rad = degrees * math.pi / 180;
  final x = math.sin(rad);
  final y = -math.cos(rad);
  return (Alignment(-x, -y), Alignment(x, y));
}

/// A soft disc, `filter: blur(64px)` (`blur-3xl`). The padding keeps the
/// blur, which [ImageFiltered] would otherwise clip to the disc.
class DomainGlow extends StatelessWidget {
  /// A [color] disc.
  const DomainGlow({required this.color, super.key});

  /// The disc colour, alpha included.
  final Color color;

  @override
  Widget build(BuildContext context) {
    return ImageFiltered(
      imageFilter: ImageFilter.blur(sigmaX: 64, sigmaY: 64),
      child: Padding(
        padding: const EdgeInsets.all(128),
        child: Container(
          width: 256,
          height: 256,
          decoration: BoxDecoration(shape: BoxShape.circle, color: color),
        ),
      ),
    );
  }
}

/// The hero icon's CSS `drop-shadow`, a blurred copy offset down.
class DomainIconShadow extends StatelessWidget {
  /// [child] with a drop shadow.
  const DomainIconShadow({required this.child, required this.dark, super.key});

  /// The icon.
  final Widget child;

  /// The dark playground look.
  final bool dark;

  @override
  Widget build(BuildContext context) {
    final shadow = dark
        ? cssShadow(0, 6, 24, const Color(0xff000000).withValues(alpha: .35))
        : cssShadow(0, 6, 18, oklch(.21, .012, 285, .14));
    final sigma = shadow.blurRadius * 0.57735 + 0.5;
    return Stack(
      alignment: Alignment.topCenter,
      clipBehavior: Clip.none,
      children: [
        Transform.translate(
          offset: shadow.offset,
          child: ImageFiltered(
            imageFilter: ImageFilter.blur(sigmaX: sigma, sigmaY: sigma),
            child: ColorFiltered(
              colorFilter: ColorFilter.mode(shadow.color, BlendMode.srcIn),
              child: child,
            ),
          ),
        ),
        child,
      ],
    );
  }
}

/// The weather icon key (`weatherKey` in `domain.tsx`).
String domainWeatherKey(String? icon, [String? condition]) {
  const keys = {
    'sun',
    'cloud-sun',
    'cloud',
    'fog',
    'drizzle',
    'rain',
    'snow',
    'storm',
  };
  final k = (icon ?? '').toLowerCase().trim();
  if (keys.contains(k)) return k;
  final text = '$k ${condition ?? ''}'.toLowerCase();
  if (RegExp('thunder|storm|lightning').hasMatch(text)) return 'storm';
  if (RegExp('snow|sleet|flurr').hasMatch(text)) return 'snow';
  if (RegExp('drizzle|shower').hasMatch(text)) return 'drizzle';
  if (text.contains('rain')) return 'rain';
  if (RegExp('fog|mist|haze|smoke').hasMatch(text)) return 'fog';
  if (RegExp('partly|mostly sunny|cloud-sun|few clouds').hasMatch(text)) {
    return 'cloud-sun';
  }
  if (RegExp('cloud|overcast').hasMatch(text)) return 'cloud';
  return 'sun';
}

/// Lucide's icon for a weather [key].
LucideIconNode domainWeatherIcon(String key) => lucideImport(switch (key) {
  'cloud-sun' => 'CloudSun',
  'cloud' => 'Cloud',
  'fog' => 'CloudFog',
  'drizzle' => 'CloudDrizzle',
  'rain' => 'CloudRain',
  'snow' => 'CloudSnow',
  'storm' => 'CloudLightning',
  _ => 'Sun',
}, LucideRelease.playground);

/// The glow and the icon colour of a weather [key] (`weatherTint`).
({Color glow, Color icon}) domainWeatherTint(String key, {required bool dark}) {
  Color iconOf(Map<int, Color> palette, int light, int night) =>
      palette[dark ? night : light]!;
  return switch (key) {
    'cloud-sun' => (
      glow: oklch(.83, .12, 78, .15),
      icon: iconOf(TailwindPalette.amber, 500, 200),
    ),
    'cloud' => (
      glow: oklch(.75, .03, 260, .14),
      icon: iconOf(TailwindPalette.slate, 400, 300),
    ),
    'fog' => (
      glow: oklch(.75, .02, 260, .12),
      icon: iconOf(TailwindPalette.slate, 400, 300),
    ),
    'drizzle' => (
      glow: oklch(.76, .12, 225, .16),
      icon: iconOf(TailwindPalette.sky, 500, 300),
    ),
    'rain' => (
      glow: oklch(.7, .14, 240, .2),
      icon: iconOf(TailwindPalette.sky, 500, 300),
    ),
    'snow' => (
      glow: oklch(.9, .04, 230, .16),
      icon: iconOf(TailwindPalette.sky, 400, 100),
    ),
    'storm' => (
      glow: oklch(.65, .17, 292, .22),
      icon: iconOf(TailwindPalette.violet, 500, 300),
    ),
    _ => (
      glow: oklch(.83, .14, 78, .22),
      icon: iconOf(TailwindPalette.amber, 500, 300),
    ),
  };
}

/// A weather glyph at [size], stroke 1.75.
class DomainWeatherIcon extends StatelessWidget {
  /// The icon for [icon], guessed when it is not a known key.
  const DomainWeatherIcon({required this.icon, required this.size, super.key});

  /// An icon key or free text. The condition is not read here: the hourly
  /// and daily strips pass only `icon` (`weatherKey(h.icon)`).
  final String? icon;

  /// The box in pixels.
  final double size;

  @override
  Widget build(BuildContext context) {
    final key = domainWeatherKey(icon);
    final tint = domainWeatherTint(key, dark: domainDark(context));
    return LucideGlyph(
      domainWeatherIcon(key),
      size: size,
      color: tint.icon,
      strokeWidth: 1.75,
    );
  }
}

/// CopilotKit's `parseDate`: `YYYY-MM-DD` is local midnight (the month and
/// day overflow as `Date` does); anything else is `new Date(input)`: ISO
/// forms through [dateOf], dates in words or with slashes through
/// [jsLegacyDate]. Free text is null.
DateTime? domainParseDate(String? input) {
  if (input == null) return null;
  final text = input.trim();
  if (text.isEmpty) return null;
  final day = RegExp(r'^(\d{4})-(\d{2})-(\d{2})$').firstMatch(text);
  if (day != null) {
    return DateTime(int.parse(day[1]!), int.parse(day[2]!), int.parse(day[3]!));
  }
  try {
    return dateOf(text);
  } on Object {
    return jsLegacyDate(text);
  }
}

/// `toLocaleDateString("en-US", {month: "short"})`.
String domainMonth(DateTime date) => formatDatePattern(date, 'MMM', 'en_US');

/// `toLocaleDateString("en-US", {weekday: "short"})`.
String domainWeekday(DateTime date) => formatDatePattern(date, 'EEE', 'en_US');

/// CSS `text-transform: capitalize`: the first letter of each word, the
/// rest unchanged.
String domainCapitalize(String text) => text.replaceAllMapped(
  RegExp(r'(^|\s)(\S)'),
  (m) => '${m[1]}${m[2]!.toUpperCase()}',
);

/// A negative top margin: [child] is painted [by] pixels higher and the
/// box is that much shorter, so what follows moves up with it.
class DomainPullUp extends SingleChildRenderObjectWidget {
  /// Pulls [child] up by [by] pixels.
  const DomainPullUp({required this.by, required super.child, super.key});

  /// How far the child moves up.
  final double by;

  @override
  RenderDomainPullUp createRenderObject(BuildContext context) =>
      RenderDomainPullUp(by);

  @override
  void updateRenderObject(
    BuildContext context,
    RenderDomainPullUp renderObject,
  ) {
    renderObject.by = by;
  }
}

/// Paints [DomainPullUp]'s child above the box by [by].
class RenderDomainPullUp extends RenderProxyBox {
  /// A pull-up of [by] pixels.
  RenderDomainPullUp(this._by);

  double _by;

  /// How far the child is painted above the box.
  double get by => _by;
  set by(double value) {
    if (value == _by) return;
    _by = value;
    markNeedsLayout();
  }

  Size _sizeOf(Size childSize, BoxConstraints constraints) => constraints
      .constrain(Size(childSize.width, math.max(0, childSize.height - by)));

  @override
  Size computeDryLayout(BoxConstraints constraints) {
    final child = this.child;
    if (child == null) return constraints.smallest;
    return _sizeOf(child.getDryLayout(constraints), constraints);
  }

  // The box is the child's height less [by], so its intrinsic heights and
  // baselines are too (RULEBOOK section 2: a RenderBox of ours answers the
  // baseline its layout has, else its bottom edge).
  @override
  double computeMinIntrinsicHeight(double width) =>
      math.max(0, super.computeMinIntrinsicHeight(width) - by);

  @override
  double computeMaxIntrinsicHeight(double width) =>
      math.max(0, super.computeMaxIntrinsicHeight(width) - by);

  @override
  double? computeDistanceToActualBaseline(TextBaseline baseline) {
    final distance = super.computeDistanceToActualBaseline(baseline);
    return distance == null ? null : distance - by;
  }

  @override
  double? computeDryBaseline(
    BoxConstraints constraints,
    TextBaseline baseline,
  ) {
    final distance = child?.getDryBaseline(constraints, baseline);
    return distance == null
        ? computeDryLayout(constraints).height
        : distance - by;
  }

  @override
  void performLayout() {
    final child = this.child;
    if (child == null) {
      size = constraints.smallest;
      return;
    }
    child.layout(constraints, parentUsesSize: true);
    size = _sizeOf(child.size, constraints);
  }

  @override
  void paint(PaintingContext context, Offset offset) {
    final child = this.child;
    if (child != null) context.paintChild(child, offset - Offset(0, by));
  }

  @override
  void applyPaintTransform(RenderObject child, Matrix4 transform) {
    transform.translateByDouble(0, -by, 0, 1);
  }

  @override
  bool hitTestChildren(BoxHitTestResult result, {required Offset position}) {
    final child = this.child;
    if (child == null) return false;
    return result.addWithPaintOffset(
      offset: Offset(0, -by),
      position: position,
      hitTest: (result, transformed) =>
          child.hitTest(result, position: transformed),
    );
  }
}

// PORT STATUS: confidence=high todos=0 upstream=examples/showcases/a2ui-playground/src/a2ui/catalog/renderers/domain.tsx
