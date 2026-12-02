// A gallery of a2ui_kit surfaces, laid out like a2ui.open.bot/components:
// header, left component nav, preview, and right-hand look controls.

import 'package:a2ui_core/a2ui_core.dart';
import 'package:a2ui_flutter/a2ui_flutter.dart';
import 'package:a2ui_kit/a2ui_kit.dart';
import 'package:a2ui_kit_example/gallery_catalog.dart';
import 'package:a2ui_kit_example/gallery_marks.dart';
import 'package:a2ui_kit_example/replays.dart';
import 'package:a2ui_kit_example/samples.dart';
import 'package:flutter/material.dart';

/// The menu's entry for the replay [name].
String replayEntry(String name) => galleryReplayEntry(name);

void main() {
  final sample = Uri.base.queryParameters['sample'];
  runApp(GalleryApp(initialSample: sample));
}

class GalleryApp extends StatefulWidget {
  const GalleryApp({super.key, this.initialSample});

  /// The menu entry shown first: the first sample when null.
  final String? initialSample;

  @override
  State<GalleryApp> createState() => _GalleryAppState();
}

/// The looks the gallery shows: the two shipped ones and a Material
/// colour scheme mapped onto the tokens.
enum GalleryLook { playground, standard, material }

class _GalleryAppState extends State<GalleryApp> {
  final _messenger = GlobalKey<ScaffoldMessengerState>();
  final List<GalleryNavGroup> _navGroups = galleryNavGroups();
  Brightness _brightness = Brightness.light;
  GalleryLook _look = GalleryLook.playground;
  double _textScale = 1;
  late String _sample = widget.initialSample ?? gallerySamples.keys.first;

  /// Playground look with Geist / Geist Mono, matching a2ui.open.bot.
  static final A2uiKitTypography _geistType =
      const A2uiKitTypography.playground().copyWith(
        fontFamily: 'Geist',
        monoFontFamily: 'Geist Mono',
        monoFontFamilyFallback: const ['monospace'],
      );

  A2uiKitTheme get _kit => switch (_look) {
    GalleryLook.playground => A2uiKitTheme.playground(
      _brightness,
    ).copyWith(typography: _geistType),
    GalleryLook.standard => A2uiKitTheme.standard(_brightness),
    GalleryLook.material => A2uiKitTheme.fromColorScheme(
      ColorScheme.fromSeed(
        seedColor: const Color(0xff0b57d0),
        brightness: _brightness,
      ),
    ),
  };

  void _showAction(A2uiRendererAction action) {
    _messenger.currentState
      ?..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(content: Text('${action.name} ${action.context}')),
      );
  }

  void _select(String entry) {
    if (entry == _sample) return;
    setState(() => _sample = entry);
  }

  @override
  Widget build(BuildContext context) {
    final kit = _kit;
    final shell = _GalleryColors.forBrightness(_brightness);
    return MaterialApp(
      title: 'a2ui_kit gallery',
      scaffoldMessengerKey: _messenger,
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        brightness: _brightness,
        fontFamily: _look == GalleryLook.playground ? 'Geist' : null,
        scaffoldBackgroundColor: shell.canvas,
        extensions: [kit],
      ),
      home: LayoutBuilder(
        builder: (context, constraints) {
          // Official docs use ~960px; keep the three columns a bit earlier
          // so typical laptop widths still show nav + controls.
          final wide = constraints.maxWidth >= 1000;
          return Scaffold(
            backgroundColor: shell.canvas,
            drawer: wide
                ? null
                : Drawer(
                    backgroundColor: shell.canvas,
                    child: SafeArea(
                      child: Builder(
                        builder: (drawerContext) => _NavPane(
                          groups: _navGroups,
                          selected: _sample,
                          colors: shell,
                          onSelect: (entry) {
                            _select(entry);
                            Navigator.of(drawerContext).pop();
                          },
                        ),
                      ),
                    ),
                  ),
            body: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                _GalleryHeader(
                  colors: shell,
                  showMenu: !wide,
                  brightness: _brightness,
                  onToggleBrightness: () => setState(
                    () => _brightness = _brightness == Brightness.light
                        ? Brightness.dark
                        : Brightness.light,
                  ),
                ),
                Expanded(
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      if (wide)
                        SizedBox(
                          width: 220,
                          child: _NavPane(
                            groups: _navGroups,
                            selected: _sample,
                            colors: shell,
                            onSelect: _select,
                          ),
                        ),
                      Expanded(
                        child: _PreviewPane(
                          entry: _sample,
                          colors: shell,
                          textScale: _textScale,
                          surfaceColor: kit.color(A2uiColorToken.surface),
                          onAction: _showAction,
                        ),
                      ),
                      if (wide)
                        SizedBox(
                          width: 240,
                          child: _ControlsPane(
                            colors: shell,
                            textScale: _textScale,
                            look: _look,
                            brightness: _brightness,
                            onTextScale: (value) =>
                                setState(() => _textScale = value),
                            onLook: (look) => setState(() => _look = look),
                            onBrightness: (value) =>
                                setState(() => _brightness = value),
                          ),
                        ),
                    ],
                  ),
                ),
              ],
            ),
            endDrawer: wide
                ? null
                : Drawer(
                    backgroundColor: shell.canvas,
                    child: SafeArea(
                      child: _ControlsPane(
                        colors: shell,
                        textScale: _textScale,
                        look: _look,
                        brightness: _brightness,
                        onTextScale: (value) =>
                            setState(() => _textScale = value),
                        onLook: (look) => setState(() => _look = look),
                        onBrightness: (value) =>
                            setState(() => _brightness = value),
                      ),
                    ),
                  ),
            floatingActionButton: wide
                ? null
                : Builder(
                    builder: (fabContext) => FloatingActionButton.small(
                      tooltip: 'Look controls',
                      onPressed: () => Scaffold.of(fabContext).openEndDrawer(),
                      child: const Icon(Icons.tune),
                    ),
                  ),
          );
        },
      ),
    );
  }
}

/// Shell colours matched to a2ui.open.bot (Geist page chrome).
class _GalleryColors {
  const _GalleryColors({
    required this.canvas,
    required this.foreground,
    required this.muted,
    required this.border,
    required this.accent,
    required this.accentForeground,
  });

  factory _GalleryColors.forBrightness(Brightness brightness) {
    if (brightness == Brightness.dark) {
      return const _GalleryColors(
        canvas: Color(0xff0c0c0d),
        foreground: Color(0xfff5f5f5),
        muted: Color(0xffa1a1aa),
        border: Color(0x26ffffff),
        accent: Color(0xff27272a),
        accentForeground: Color(0xfffafafa),
      );
    }
    return const _GalleryColors(
      canvas: Color(0xfffafafa),
      foreground: Color(0xff111113),
      muted: Color(0xff71717a),
      border: Color(0x1a111113),
      accent: Color(0xffececef),
      accentForeground: Color(0xff111113),
    );
  }

  final Color canvas;
  final Color foreground;
  final Color muted;
  final Color border;
  final Color accent;
  final Color accentForeground;
}

class _GalleryHeader extends StatelessWidget {
  const _GalleryHeader({
    required this.colors,
    required this.showMenu,
    required this.brightness,
    required this.onToggleBrightness,
  });

  final _GalleryColors colors;
  final bool showMenu;
  final Brightness brightness;
  final VoidCallback onToggleBrightness;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: colors.canvas,
      child: Container(
        height: 64,
        padding: const EdgeInsets.symmetric(horizontal: 20),
        decoration: BoxDecoration(
          border: Border(bottom: BorderSide(color: colors.border)),
        ),
        child: Row(
          children: [
            if (showMenu)
              IconButton(
                tooltip: 'Open menu',
                onPressed: () => Scaffold.of(context).openDrawer(),
                icon: Icon(Icons.menu, color: colors.foreground),
              ),
            A2uiSiteMark(color: colors.foreground),
            const SizedBox(width: 10),
            Column(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'a2ui_kit',
                  style: TextStyle(
                    fontFamily: 'Geist',
                    fontSize: 15,
                    fontWeight: FontWeight.w600,
                    height: 1.2,
                    color: colors.foreground,
                  ),
                ),
                Text(
                  'component gallery',
                  style: TextStyle(
                    fontFamily: 'Geist',
                    fontSize: 11.5,
                    fontWeight: FontWeight.w400,
                    height: 1.2,
                    color: colors.muted,
                  ),
                ),
              ],
            ),
            const SizedBox(width: 12),
            const FlutterLogoMark(),
            const SizedBox(width: 16),
            Container(width: 1, height: 28, color: colors.border),
            const SizedBox(width: 16),
            Text(
              'Components',
              style: TextStyle(
                fontFamily: 'Geist',
                fontSize: 14,
                fontWeight: FontWeight.w500,
                color: colors.foreground,
              ),
            ),
            const Spacer(),
            IconButton(
              tooltip: 'Brightness',
              onPressed: onToggleBrightness,
              icon: Icon(
                brightness == Brightness.light
                    ? Icons.dark_mode_outlined
                    : Icons.light_mode_outlined,
                color: colors.foreground,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _NavPane extends StatelessWidget {
  const _NavPane({
    required this.groups,
    required this.selected,
    required this.colors,
    required this.onSelect,
  });

  final List<GalleryNavGroup> groups;
  final String selected;
  final _GalleryColors colors;
  final ValueChanged<String> onSelect;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        border: Border(right: BorderSide(color: colors.border)),
      ),
      child: ListView(
        padding: const EdgeInsets.fromLTRB(8, 24, 12, 32),
        children: [
          for (var i = 0; i < groups.length; i++) ...[
            if (i > 0) const SizedBox(height: 20),
            Padding(
              padding: const EdgeInsets.fromLTRB(8, 0, 8, 4),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      groups[i].title,
                      style: TextStyle(
                        fontFamily: 'Geist',
                        fontSize: 12.5,
                        fontWeight: FontWeight.w500,
                        color: colors.muted,
                      ),
                    ),
                  ),
                  Text(
                    '${groups[i].entries.length}',
                    style: TextStyle(
                      fontFamily: 'Geist',
                      fontSize: 12.5,
                      fontWeight: FontWeight.w500,
                      color: colors.muted,
                    ),
                  ),
                ],
              ),
            ),
            for (final entry in groups[i].entries)
              _NavLink(
                entry: entry,
                selected: entry.sampleKey == selected,
                colors: colors,
                onTap: entry.sampleKey == null
                    ? null
                    : () => onSelect(entry.sampleKey!),
              ),
          ],
        ],
      ),
    );
  }
}

class _NavLink extends StatelessWidget {
  const _NavLink({
    required this.entry,
    required this.selected,
    required this.colors,
    required this.onTap,
  });

  final GalleryNavEntry entry;
  final bool selected;
  final _GalleryColors colors;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final enabled = entry.supported;
    final labelColor = !enabled
        ? colors.muted.withValues(alpha: 0.55)
        : selected
        ? colors.accentForeground
        : colors.foreground.withValues(alpha: 0.7);
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 1),
      child: Material(
        color: selected && enabled ? colors.accent : Colors.transparent,
        borderRadius: BorderRadius.circular(8),
        child: InkWell(
          borderRadius: BorderRadius.circular(8),
          hoverColor: enabled ? colors.accent.withValues(alpha: 0.55) : null,
          onTap: onTap,
          child: Padding(
            padding: EdgeInsets.fromLTRB(8, 6, 8, enabled ? 6 : 8),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  entry.title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontFamily: 'Geist',
                    fontSize: 13.5,
                    fontWeight: FontWeight.w500,
                    color: labelColor,
                  ),
                ),
                if (!enabled) ...[
                  const SizedBox(height: 5),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 3,
                    ),
                    decoration: BoxDecoration(
                      border: Border.all(color: colors.border),
                      borderRadius: BorderRadius.circular(999),
                      color: colors.canvas,
                    ),
                    child: Text(
                      'Not supported yet',
                      style: TextStyle(
                        fontFamily: 'Geist',
                        fontSize: 10,
                        fontWeight: FontWeight.w500,
                        height: 1.2,
                        color: colors.muted,
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _PreviewPane extends StatelessWidget {
  const _PreviewPane({
    required this.entry,
    required this.colors,
    required this.textScale,
    required this.surfaceColor,
    required this.onAction,
  });

  final String entry;
  final _GalleryColors colors;
  final double textScale;
  final Color surfaceColor;
  final void Function(A2uiRendererAction action) onAction;

  @override
  Widget build(BuildContext context) {
    final category = galleryEntryCategory(entry);
    final title = galleryEntryTitle(entry);
    return ColoredBox(
      color: colors.canvas,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(28, 28, 28, 0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Components  /  $category',
                  style: TextStyle(
                    fontFamily: 'Geist',
                    fontSize: 13,
                    fontWeight: FontWeight.w400,
                    color: colors.muted,
                  ),
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Flexible(
                      child: Text(
                        title,
                        style: TextStyle(
                          fontFamily: 'Geist',
                          fontSize: 30,
                          fontWeight: FontWeight.w600,
                          height: 1.15,
                          letterSpacing: -0.4,
                          color: colors.foreground,
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 3,
                      ),
                      decoration: BoxDecoration(
                        border: Border.all(color: colors.border),
                        borderRadius: BorderRadius.circular(999),
                        color: colors.canvas,
                      ),
                      child: Text(
                        category,
                        style: TextStyle(
                          fontFamily: 'Geist',
                          fontSize: 11.5,
                          fontWeight: FontWeight.w500,
                          color: colors.muted,
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 20),
          Expanded(
            child: ColoredBox(
              color: surfaceColor,
              child: MediaQuery.withClampedTextScaling(
                minScaleFactor: textScale,
                maxScaleFactor: textScale,
                child: SingleChildScrollView(
                  padding: const EdgeInsets.fromLTRB(28, 8, 28, 40),
                  child: Center(
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 720),
                      child: switch (gallerySamples[entry]) {
                        final sample? => SampleSurface(
                          key: ValueKey(entry),
                          components: sample.components,
                          data: sample.data,
                          onAction: onAction,
                        ),
                        null => ReplayPage(
                          key: ValueKey(entry),
                          name: galleryReplayName(entry),
                          onAction: onAction,
                        ),
                      },
                    ),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _ControlsPane extends StatelessWidget {
  const _ControlsPane({
    required this.colors,
    required this.textScale,
    required this.look,
    required this.brightness,
    required this.onTextScale,
    required this.onLook,
    required this.onBrightness,
  });

  final _GalleryColors colors;
  final double textScale;
  final GalleryLook look;
  final Brightness brightness;
  final ValueChanged<double> onTextScale;
  final ValueChanged<GalleryLook> onLook;
  final ValueChanged<Brightness> onBrightness;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        border: Border(left: BorderSide(color: colors.border)),
      ),
      child: ListView(
        padding: const EdgeInsets.fromLTRB(16, 28, 16, 32),
        children: [
          Text(
            'Preview',
            style: TextStyle(
              fontFamily: 'Geist',
              fontSize: 12.5,
              fontWeight: FontWeight.w500,
              color: colors.muted,
            ),
          ),
          const SizedBox(height: 16),
          Text(
            'Font size',
            style: TextStyle(
              fontFamily: 'Geist',
              fontSize: 13.5,
              fontWeight: FontWeight.w500,
              color: colors.foreground,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            '${textScale.toStringAsFixed(2)}×',
            style: TextStyle(
              fontFamily: 'Geist',
              fontSize: 12.5,
              color: colors.muted,
            ),
          ),
          SliderTheme(
            data: SliderTheme.of(context).copyWith(
              activeTrackColor: colors.foreground,
              inactiveTrackColor: colors.border,
              thumbColor: colors.foreground,
              overlayColor: colors.foreground.withValues(alpha: 0.08),
            ),
            child: Slider(
              value: textScale,
              min: 1,
              max: 2,
              divisions: 4,
              label: 'Text scale $textScale',
              onChanged: onTextScale,
            ),
          ),
          const SizedBox(height: 20),
          Text(
            'Style',
            style: TextStyle(
              fontFamily: 'Geist',
              fontSize: 13.5,
              fontWeight: FontWeight.w500,
              color: colors.foreground,
            ),
          ),
          const SizedBox(height: 8),
          for (final option in GalleryLook.values)
            Padding(
              padding: const EdgeInsets.only(bottom: 4),
              child: _ControlChoice(
                label: switch (option) {
                  GalleryLook.playground => 'Playground',
                  GalleryLook.standard => 'Standard',
                  GalleryLook.material => 'Material',
                },
                selected: look == option,
                colors: colors,
                onTap: () => onLook(option),
              ),
            ),
          const SizedBox(height: 20),
          Text(
            'Theme',
            style: TextStyle(
              fontFamily: 'Geist',
              fontSize: 13.5,
              fontWeight: FontWeight.w500,
              color: colors.foreground,
            ),
          ),
          const SizedBox(height: 8),
          _ControlChoice(
            label: 'Light',
            selected: brightness == Brightness.light,
            colors: colors,
            onTap: () => onBrightness(Brightness.light),
          ),
          const SizedBox(height: 4),
          _ControlChoice(
            label: 'Dark',
            selected: brightness == Brightness.dark,
            colors: colors,
            onTap: () => onBrightness(Brightness.dark),
          ),
        ],
      ),
    );
  }
}

class _ControlChoice extends StatelessWidget {
  const _ControlChoice({
    required this.label,
    required this.selected,
    required this.colors,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final _GalleryColors colors;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: selected ? colors.accent : Colors.transparent,
      borderRadius: BorderRadius.circular(8),
      child: InkWell(
        borderRadius: BorderRadius.circular(8),
        onTap: onTap,
        child: SizedBox(
          height: 34,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 10),
            child: Row(
              children: [
                Icon(
                  selected
                      ? Icons.radio_button_checked
                      : Icons.radio_button_off,
                  size: 16,
                  color: selected ? colors.foreground : colors.muted,
                ),
                const SizedBox(width: 8),
                Text(
                  label,
                  style: TextStyle(
                    fontFamily: 'Geist',
                    fontSize: 13.5,
                    fontWeight: FontWeight.w500,
                    color: colors.foreground,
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

/// A surface of [components], with its own message processor. The agent's
/// messages go through an [A2uiIdNormalizer], as a playground agent's
/// must (its ids may hold hyphens), then an [A2uiUserOwnedData], so a
/// later agent write keeps what the user typed; [onAction] gets each
/// action with the agent's ids.
class SampleSurface extends StatefulWidget {
  const SampleSurface({
    required this.components,
    this.data,
    this.onAction,
    super.key,
  });

  final List<Map<String, Object?>> components;

  /// The surface data model, when the sample binds props with `{"@path"}`.
  final Map<String, Object?>? data;

  final void Function(A2uiRendererAction action)? onAction;

  @override
  State<SampleSurface> createState() => _SampleSurfaceState();
}

class _SampleSurfaceState extends State<SampleSurface> {
  final _processor = MessageProcessor<ComponentImplementation>(
    catalogs: [
      a2uiKitCatalog(options: const A2uiKitOptions(includeBlueprint: true)),
    ],
  );
  final _ids = A2uiIdNormalizer();
  late final _owned = A2uiUserOwnedData(_processor);
  SurfaceModel<ComponentImplementation>? _surface;

  /// The agent's [messages], as an app gives them to the processor.
  void _fromAgent(List<Object?> messages) => _processor.processMessages(
    _owned.filterMessages(_ids.normalizeMessages(messages)),
  );

  @override
  void initState() {
    super.initState();
    _processor.model.onSurfaceCreated.subscribe((s) => _surface = s);
    _processor.model.onAction.subscribe(
      (action) => widget.onAction?.call(_ids.outboundAction(action)),
    );
    _fromAgent([
      {
        'version': '1.0',
        'createSurface': {
          'surfaceId': 'sample',
          'catalogId': kA2uiPlaygroundCatalogId,
        },
      },
      if (widget.data != null)
        {
          'version': '1.0',
          'updateDataModel': {'surfaceId': 'sample', 'value': widget.data},
        },
      {
        'version': '1.0',
        'updateComponents': {
          'surfaceId': 'sample',
          'components': widget.components,
        },
      },
    ]);
  }

  @override
  void dispose() {
    _processor.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final surface = _surface;
    return surface == null
        ? const SizedBox.shrink()
        : A2uiSurface(surface: surface);
  }
}
