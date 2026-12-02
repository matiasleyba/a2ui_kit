import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter/painting.dart';
import 'package:flutter_map/flutter_map.dart';

/// A raster [TileProvider] that paints a solid colour and never hits the
/// network.
///
/// Prefer `A2uiMapTiles.offlineTiles` for the vector OpenFreeMap path;
/// this remains for apps that still plug a custom raster `TileLayer`.
class BlankTileProvider extends TileProvider {
  /// Tiles filled with a light grey 1×1 PNG (scaled by Flutter).
  BlankTileProvider();

  /// 1×1 opaque `#e8eef5` PNG.
  static final Uint8List _png = Uint8List.fromList(
    base64Decode(
      'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAYAAAAfFcSJAAAADUlEQVR42mP8'
      'z8BQDwAEhQGAhKmMIQAAAABJRU5ErkJggg==',
    ),
  );

  @override
  ImageProvider getImage(TileCoordinates coordinates, TileLayer options) =>
      MemoryImage(_png);
}

// PORT STATUS: confidence=high todos=0 upstream=none
