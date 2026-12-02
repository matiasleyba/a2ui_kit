import 'package:a2ui_flutter/a2ui_flutter.dart';
import 'package:a2ui_kit/src/components/playground/common.dart';
import 'package:latlong2/latlong.dart';

/// A place / marker row from MapView, PlaceList or LocationCard props.
class A2uiMapPlace {
  /// Parsed place.
  const A2uiMapPlace({
    required this.name,
    required this.lat,
    required this.lon,
    this.id,
    this.description,
    this.category,
    this.address,
    this.distanceKm,
    this.rating,
  });

  /// Optional id.
  final String? id;

  /// Display name.
  final String name;

  /// Latitude.
  final double lat;

  /// Longitude.
  final double lon;

  /// Optional description.
  final String? description;

  /// Optional category.
  final String? category;

  /// Optional address.
  final String? address;

  /// Optional distance in kilometres.
  final double? distanceKm;

  /// Optional rating.
  final double? rating;

  /// Geographic point.
  LatLng get point => LatLng(lat, lon);
}

/// Parses [raw] as a map of string keys.
Map<String, Object?>? mapObject(Object? raw) {
  final value = ComponentProps.unwrap(raw);
  if (value is! Map) return null;
  return {for (final entry in value.entries) '${entry.key}': entry.value};
}

/// Parses [raw] as a list.
List<Object?> listObject(Object? raw) {
  final value = ComponentProps.unwrap(raw);
  return value is List ? value : const [];
}

/// Parses playground marker / place objects that have `name`, `lat`, `lon`.
List<A2uiMapPlace> parsePlaces(List<Object?> raw) {
  final out = <A2uiMapPlace>[];
  for (final item in raw) {
    final map = mapObject(item);
    if (map == null) continue;
    // Official validPoints: keep any object with finite lon/lat; name may be "".
    final lat = _number(map['lat']);
    final lon = _number(map['lon']);
    if (lat == null || lon == null || !_isLngLat(lon, lat)) continue;
    out.add(
      A2uiMapPlace(
        id: _optionalString(map['id']),
        name: playgroundString(map['name']),
        lat: lat,
        lon: lon,
        description: _optionalString(map['description']),
        category: _optionalString(map['category']),
        address: _optionalString(map['address']),
        distanceKm: _number(map['distanceKm']),
        rating: _number(map['rating']),
      ),
    );
  }
  return out;
}

/// Route coordinates as `[lon, lat]` pairs → [LatLng] list.
List<LatLng> parseRouteCoordinates(List<Object?> raw) {
  final out = <LatLng>[];
  for (final item in raw) {
    final value = ComponentProps.unwrap(item);
    if (value is! List || value.length < 2) continue;
    // geo.ts `validPath`: a pair out of range (lon and lat swapped) is
    // dropped, as LatLngBounds asserts on it.
    final lon = _number(value[0]);
    final lat = _number(value[1]);
    if (lat == null || lon == null || !_isLngLat(lon, lat)) continue;
    out.add(LatLng(lat, lon));
  }
  return out;
}

/// Clamps a map height: default [fallback], between [min] and [max].
double clampMapHeight(
  double? height, {
  double fallback = 340,
  double min = 160,
  double max = 640,
}) {
  final h = height != null && height.isFinite ? height : fallback;
  if (h < min) return min;
  if (h > max) return max;
  return h;
}

String? _optionalString(Object? raw) {
  final text = playgroundString(raw);
  return text.isEmpty ? null : text;
}

/// geo.ts `finite`: a number, and finite. A string is not one.
double? _number(Object? raw) => switch (ComponentProps.unwrap(raw)) {
  final num n when n.isFinite => n.toDouble(),
  _ => null,
};

/// geo.ts `isLngLat`: both finite and in range.
bool _isLngLat(double lon, double lat) =>
    lat >= -90 && lat <= 90 && lon >= -180 && lon <= 180;

// PORT STATUS: confidence=high todos=0 upstream=examples/showcases/a2ui-playground/src/a2ui/catalog/definitions/maps.ts
