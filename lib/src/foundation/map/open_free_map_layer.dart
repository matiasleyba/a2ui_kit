import 'package:a2ui_kit/src/foundation/map/map_tiles.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_map_vector_tiles/flutter_map_vector_tiles.dart' as vt;

// TODO(port): the style placeholder and the offline fill are cream in every
// look; upstream's background follows the chosen basemap (dark: #0e0e11).

/// Loads an OpenFreeMap / MapLibre style once and draws it as a flutter_map
/// layer. Styles are cached by URI for the process lifetime.
class OpenFreeMapLayer extends StatefulWidget {
  /// Builds a vector basemap for [styleUri].
  const OpenFreeMapLayer({
    required this.styleUri,
    required this.placeholderColor,
    super.key,
    this.apiKey,
  });

  /// MapLibre style document URL (`https://tiles.openfreemap.org/styles/…`).
  final String styleUri;

  /// Shown while the style loads, or if loading fails.
  final Color placeholderColor;

  /// Optional API key for styles that use `{key}` in their URLs.
  final String? apiKey;

  static final Map<String, Future<vt.Style>> _cache = {};

  /// Drops cached styles (tests).
  @visibleForTesting
  static void clearCache() => _cache.clear();

  static Future<vt.Style> _load(String uri, String? apiKey) {
    final key = '$uri|${apiKey ?? ''}';
    final existing = _cache[key];
    if (existing != null) return existing;
    late final Future<vt.Style> future;
    future = () async {
      try {
        return await vt.StyleReader(uri: uri, apiKey: apiKey).read();
      } catch (_) {
        if (identical(_cache[key], future)) {
          // Map.remove returns the cached Future; discard it on purpose.
          // ignore: unawaited_futures
          _cache.remove(key);
        }
        rethrow;
      }
    }();
    _cache[key] = future;
    return future;
  }

  @override
  State<OpenFreeMapLayer> createState() => _OpenFreeMapLayerState();
}

class _OpenFreeMapLayerState extends State<OpenFreeMapLayer> {
  late Future<vt.Style> _style;

  @override
  void initState() {
    super.initState();
    _style = OpenFreeMapLayer._load(widget.styleUri, widget.apiKey);
  }

  @override
  void didUpdateWidget(OpenFreeMapLayer oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.styleUri != widget.styleUri ||
        oldWidget.apiKey != widget.apiKey) {
      _style = OpenFreeMapLayer._load(widget.styleUri, widget.apiKey);
    }
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<vt.Style>(
      future: _style,
      builder: (context, snapshot) {
        final style = snapshot.data;
        if (style == null) {
          return ColoredBox(color: widget.placeholderColor);
        }
        return vt.VectorTileLayer(
          theme: style.theme,
          tileProviders: style.providers,
          rasterSources: style.rasterSources,
          sprites: style.sprites,
          glyphs: style.glyphs,
        );
      },
    );
  }
}

/// Basemap layer for [A2uiMapTiles]: offline solid fill, or OpenFreeMap.
Widget buildMapBasemap(
  A2uiMapTiles tiles, {
  required bool dark,
  required A2uiMapBasemap basemap,
}) {
  if (tiles.offline) {
    return ColoredBox(color: tiles.placeholderColor);
  }
  return OpenFreeMapLayer(
    styleUri: tiles.styleUri(dark: dark, basemap: basemap),
    placeholderColor: tiles.placeholderColor,
    apiKey: tiles.apiKey,
  );
}

// PORT STATUS: confidence=high todos=1 upstream=none
