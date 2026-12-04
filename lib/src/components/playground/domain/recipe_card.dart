import 'package:a2ui_flutter/a2ui_flutter.dart';
import 'package:a2ui_kit/src/components/playground/common.dart';
import 'package:a2ui_kit/src/components/playground/domain/domain_chrome.dart';
import 'package:a2ui_kit/src/components/standard/inputs/controls.dart';
import 'package:a2ui_kit/src/document/props.g.dart';
import 'package:a2ui_kit/src/foundation/icons/lucide.dart';
import 'package:a2ui_kit/src/foundation/node_watch.dart';
import 'package:a2ui_kit/src/functions/calc.dart';
import 'package:a2ui_kit/src/theme/playground_tokens.dart';
import 'package:a2ui_kit/src/theme/tone_colors.dart';
import 'package:flutter/widgets.dart';

/// The playground `RecipeCard`: a title, meta, an ingredient checklist
/// and numbered steps.
///
/// Checked ingredients are kept on the card, as the playground's own
/// state, and survive a rebuild of the same node. The two columns appear
/// once the card is at least 520px wide. An image hides when it fails.
/// Props may be data bindings.
Widget buildRecipeCard(
  BuildContext context,
  KitNode node,
  ComponentProps props,
  ChildWidgetBuilder buildChild,
) {
  final view = RecipeCardProps(props);
  return _RecipeCard(key: ValueKey(node.componentId), view: view);
}

class _RecipeCard extends StatefulWidget {
  const _RecipeCard({required this.view, super.key});

  final RecipeCardProps view;

  @override
  State<_RecipeCard> createState() => _RecipeCardState();
}

class _RecipeCardState extends State<_RecipeCard> {
  final Set<int> _done = {};

  void _toggle(int index) {
    setState(() {
      if (!_done.add(index)) _done.remove(index);
    });
  }

  @override
  Widget build(BuildContext context) {
    final view = widget.view;
    final tokens = playgroundTokens(context);
    final dark = domainDark(context);
    final ingredients = domainStrings(view.ingredients);
    final steps = domainStrings(view.steps);
    final tags = domainStrings(view.tags);
    final meta = <(String, String)>[
      if (view.time case final String time when time.isNotEmpty)
        ('Clock', time),
      if (view.servings case final double servings)
        ('Users', '${jsNumberString(servings)} servings'),
      if (view.difficulty case final String difficulty
          when difficulty.isNotEmpty)
        ('ChefHat', difficulty),
    ];
    final image = view.image;
    final hasImage = image != null && image.isNotEmpty;
    final violetInk = playgroundShade(
      context,
      TailwindPalette.violet[dark ? 200 : 800]!,
    );
    final violet400 = playgroundShade(context, TailwindPalette.violet[400]!);
    final violet500 = playgroundShade(context, TailwindPalette.violet[500]!);
    return domainCard(
      tokens: tokens,
      child: LayoutBuilder(
        builder: (context, constraints) {
          final wide =
              !constraints.maxWidth.isFinite || constraints.maxWidth >= 520;
          return Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (hasImage)
                SizedBox(
                  height: 160,
                  child: ColoredBox(
                    color:
                        (dark
                                ? const Color(0xffffffff)
                                : const Color(0xff000000))
                            .withValues(alpha: .03),
                    child: Stack(
                      fit: StackFit.expand,
                      children: [
                        DomainCover(src: image, alt: view.title ?? ''),
                        DecoratedBox(
                          decoration: BoxDecoration(
                            gradient: LinearGradient(
                              begin: Alignment.bottomCenter,
                              end: Alignment.topCenter,
                              colors: [
                                tokens.surface,
                                tokens.surface.withValues(alpha: .45),
                                tokens.surface.withValues(alpha: .1),
                              ],
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              DomainPullUp(
                by: hasImage ? 40 : 0,
                child: Padding(
                  padding: EdgeInsets.fromLTRB(16, hasImage ? 0 : 16, 16, 0),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    spacing: 8,
                    children: [
                      Text(
                        view.title ?? '',
                        style: playgroundText(
                          16,
                          weight: FontWeight.w600,
                          height: 1.375,
                          trackingEm: -.025,
                          color: tokens.foreground,
                        ),
                      ),
                      if (meta.isNotEmpty || tags.isNotEmpty)
                        Wrap(
                          spacing: 6,
                          runSpacing: 6,
                          children: [
                            for (final (icon, text) in meta)
                              DomainChip(
                                text: text,
                                tokens: tokens,
                                icon: lucideImport(
                                  icon,
                                  LucideRelease.playground,
                                ),
                              ),
                            for (final tag in tags)
                              DomainChip(
                                text: tag,
                                tokens: tokens,
                                foreground: violetInk,
                                background: violet500.withValues(alpha: .1),
                                border: violet400.withValues(alpha: .2),
                              ),
                          ],
                        ),
                    ],
                  ),
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 14, 16, 16),
                child: wide
                    ? Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        spacing: 20,
                        children: [
                          Expanded(
                            flex: 9,
                            child: _Ingredients(
                              ingredients: ingredients,
                              done: _done,
                              onToggle: _toggle,
                              tokens: tokens,
                              dark: dark,
                              progress: violet400,
                            ),
                          ),
                          Expanded(
                            flex: 11,
                            child: _Steps(
                              steps: steps,
                              tokens: tokens,
                              ink: violetInk,
                              fill: violet500,
                              line: violet400,
                            ),
                          ),
                        ],
                      )
                    : Column(
                        spacing: 16,
                        children: [
                          _Ingredients(
                            ingredients: ingredients,
                            done: _done,
                            onToggle: _toggle,
                            tokens: tokens,
                            dark: dark,
                            progress: violet400,
                          ),
                          _Steps(
                            steps: steps,
                            tokens: tokens,
                            ink: violetInk,
                            fill: violet500,
                            line: violet400,
                          ),
                        ],
                      ),
              ),
            ],
          );
        },
      ),
    );
  }
}

class _Ingredients extends StatelessWidget {
  const _Ingredients({
    required this.ingredients,
    required this.done,
    required this.onToggle,
    required this.tokens,
    required this.dark,
    required this.progress,
  });

  final List<String> ingredients;
  final Set<int> done;
  final void Function(int index) onToggle;
  final A2uiPlaygroundTokens tokens;
  final bool dark;

  /// The progress bar: `violet-400`.
  final Color progress;

  @override
  Widget build(BuildContext context) {
    final fraction = ingredients.isEmpty
        ? 0.0
        : done.length / ingredients.length;
    final motion = !MediaQuery.disableAnimationsOf(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 8,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                'Ingredients',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: playgroundLabelStyle(tokens),
              ),
            ),
            Text(
              '${done.length}/${ingredients.length}',
              style: playgroundText(
                11,
                tabular: true,
                color: tokens.mutedForeground,
              ),
            ),
          ],
        ),
        SizedBox(
          height: 3,
          child: DecoratedBox(
            decoration: BoxDecoration(
              color: (dark ? const Color(0xffffffff) : const Color(0xff000000))
                  .withValues(alpha: .06),
              borderRadius: BorderRadius.circular(999),
            ),
            child: LayoutBuilder(
              builder: (context, constraints) {
                return Align(
                  alignment: Alignment.centerLeft,
                  child: AnimatedContainer(
                    duration: motion
                        ? const Duration(milliseconds: 300)
                        : Duration.zero,
                    curve: Curves.ease,
                    width: constraints.maxWidth * fraction,
                    height: 3,
                    decoration: BoxDecoration(
                      color: progress,
                      borderRadius: BorderRadius.circular(999),
                    ),
                  ),
                );
              },
            ),
          ),
        ),
        Column(
          children: [
            for (final (i, ingredient) in ingredients.indexed)
              _Ingredient(
                text: ingredient,
                checked: done.contains(i),
                onToggle: () => onToggle(i),
                tokens: tokens,
                dark: dark,
              ),
          ],
        ),
      ],
    );
  }
}

class _Ingredient extends StatefulWidget {
  const _Ingredient({
    required this.text,
    required this.checked,
    required this.onToggle,
    required this.tokens,
    required this.dark,
  });

  final String text;
  final bool checked;
  final VoidCallback onToggle;
  final A2uiPlaygroundTokens tokens;
  final bool dark;

  @override
  State<_Ingredient> createState() => _IngredientState();
}

class _IngredientState extends State<_Ingredient> {
  bool _hover = false;

  @override
  Widget build(BuildContext context) {
    final dark = widget.dark;
    final tokens = widget.tokens;
    final checked = widget.checked;
    final ink = dark ? const Color(0xffffffff) : const Color(0xff000000);
    // Official: `hover:bg-black/[0.03] dark:hover:bg-white/[0.03]`.
    return Semantics(
      checked: checked,
      onTap: widget.onToggle,
      child: MouseRegion(
        cursor: SystemMouseCursors.click,
        onEnter: (_) => setState(() => _hover = true),
        onExit: (_) => setState(() => _hover = false),
        child: Activatable(
          onActivate: widget.onToggle,
          borderRadius: BorderRadius.circular(6),
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 150),
            padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 6),
            decoration: BoxDecoration(
              color: _hover ? ink.withValues(alpha: .03) : null,
              borderRadius: BorderRadius.circular(6),
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              spacing: 10,
              children: [
                Padding(
                  padding: const EdgeInsets.only(top: 1),
                  child: DomainCheckbox(checked: checked, tokens: tokens),
                ),
                Expanded(
                  child: Text(
                    widget.text,
                    style:
                        playgroundText(
                          13,
                          height: 1.375,
                          color: checked
                              ? tokens.mutedForeground
                              : tokens.foreground,
                        ).copyWith(
                          decoration: checked
                              ? TextDecoration.lineThrough
                              : null,
                          decorationColor: ink.withValues(alpha: .3),
                        ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _Steps extends StatelessWidget {
  const _Steps({
    required this.steps,
    required this.tokens,
    required this.ink,
    required this.fill,
    required this.line,
  });

  final List<String> steps;
  final A2uiPlaygroundTokens tokens;
  final Color ink;

  /// The step number's dot: `violet-500/10` inside a `violet-400/30` ring.
  final Color fill;
  final Color line;

  @override
  Widget build(BuildContext context) {
    final textScale = MediaQuery.textScalerOf(context).scale(1);
    // Official: size-5. Scale the square with text so the number is not
    // clipped at large text scales.
    final chip = 20 * textScale;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 8,
      children: [
        Text('Steps', style: playgroundLabelStyle(tokens)),
        Column(
          spacing: 12,
          children: [
            for (final (i, step) in steps.indexed)
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                spacing: 10,
                children: [
                  Container(
                    width: chip,
                    height: chip,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: fill.withValues(alpha: .1),
                      border: Border.all(color: line.withValues(alpha: .3)),
                    ),
                    child: Text(
                      '${i + 1}',
                      style: playgroundText(
                        10.5,
                        weight: FontWeight.w600,
                        height: 1,
                        tabular: true,
                        color: ink,
                      ),
                    ),
                  ),
                  Expanded(
                    child: Text(
                      step,
                      style: playgroundText(
                        13,
                        height: 1.625,
                        color: tokens.foreground.withValues(alpha: .85),
                      ),
                    ),
                  ),
                ],
              ),
          ],
        ),
      ],
    );
  }
}

// PORT STATUS: confidence=high todos=0 upstream=examples/showcases/a2ui-playground/src/a2ui/catalog/renderers/domain.tsx
