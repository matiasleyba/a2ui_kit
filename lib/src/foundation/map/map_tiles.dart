import 'package:flutter/foundation.dart';
import 'package:flutter/painting.dart';

/// Which basemap style a map canvas draws.
enum A2uiMapBasemap {
  /// Theme brightness → streets (light) or dark.
  auto,

  /// CARTO Dark Matter GL.
  dark,

  /// CARTO Voyager GL (street map).
  streets,

  /// OpenFreeMap Liberty.
  liberty,
}

/// Basemap styles and attribution for playground map components.
///
/// Defaults match CopilotKit's `geo.ts`: CARTO Voyager / Dark Matter GL for
/// streets and dark, OpenFreeMap Liberty for `liberty`. Tests set [offline].
@immutable
class A2uiMapTiles {
  /// Tile settings. Defaults match the playground.
  const A2uiMapTiles({
    this.lightStyleUri = _voyager,
    this.darkStyleUri = _darkMatter,
    this.streetsStyleUri = _voyager,
    this.libertyStyleUri = _liberty,
    // flutter_map's RichAttributionWidget shows OSM + "Made with flutter_map".
    this.attribution = 'OpenStreetMap contributors',
    this.offline = false,
    this.placeholderColor = const Color(0xfff2efe9),
    this.apiKey,
  });

  /// Playground defaults (CARTO GL + OpenFreeMap liberty).
  static const A2uiMapTiles openFreeMap = A2uiMapTiles();

  /// Alias kept for older call sites.
  static const A2uiMapTiles carto = openFreeMap;

  /// Blank basemap for widget tests (no network).
  static const A2uiMapTiles offlineTiles = A2uiMapTiles(offline: true);

  // CopilotKit geo.ts — vector GL styles (still keyless as of 2026-09).
  static const _voyager =
      'https://basemaps.cartocdn.com/gl/voyager-gl-style/style.json';
  static const _darkMatter =
      'https://basemaps.cartocdn.com/gl/dark-matter-gl-style/style.json';
  static const _liberty = 'https://tiles.openfreemap.org/styles/liberty';

  /// MapLibre style URL for light / auto-light maps.
  final String lightStyleUri;

  /// MapLibre style URL for dark / auto-dark maps.
  final String darkStyleUri;

  /// MapLibre style URL for [A2uiMapBasemap.streets].
  final String streetsStyleUri;

  /// MapLibre style URL for [A2uiMapBasemap.liberty].
  final String libertyStyleUri;

  /// Optional extra credit line. The canvas shows OSM via the (i) control.
  final String attribution;

  /// When true, the canvas paints [placeholderColor] and loads no tiles.
  final bool offline;

  /// Fill while a style loads, and the whole basemap when [offline].
  final Color placeholderColor;

  /// Optional `{key}` substitution for hosted styles that need one.
  final String? apiKey;

  /// The style URI for [basemap] at [dark] brightness.
  String styleUri({
    required bool dark,
    A2uiMapBasemap basemap = A2uiMapBasemap.auto,
  }) {
    return switch (basemap) {
      A2uiMapBasemap.dark => darkStyleUri,
      A2uiMapBasemap.streets => streetsStyleUri,
      A2uiMapBasemap.liberty => libertyStyleUri,
      // Official: unset basemap → streets in light, dark in dark.
      A2uiMapBasemap.auto => dark ? darkStyleUri : streetsStyleUri,
    };
  }
}

// PORT STATUS: confidence=high todos=0 upstream=examples/showcases/a2ui-playground/src/a2ui/catalog/renderers/map/geo.ts
