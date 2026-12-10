import 'dart:math' as math;

import 'package:flutter/widgets.dart';

/// A network image the kit draws, decoded no larger than it shows.
///
/// A bare `NetworkImage` decodes the file at its full size: a 1920×1192 PNG
/// costs about 9 MB of memory even in a 64px avatar, and a chat with a few
/// cards of photos fills Flutter's image cache, so scrolling decodes them
/// again and again. This provider shrinks the decode, never the picture's
/// shape:
///
/// - With a known [box] (an avatar, a square thumbnail), the image is fit
///   into a square of twice the box's longer side, in device pixels. A cover
///   crop of a photo up to 2:1 still has a pixel for every device pixel.
/// - Without one, the decode is at most the screen's width in device pixels,
///   so an image wider than the screen keeps its aspect ratio and still
///   fills the widest box it can be drawn in.
///
/// An image already smaller than that is decoded as it is. On the web, an
/// image without CORS headers falls back to an `<img>` element, as before.
///
/// The screen's width counts in steps of 256 device pixels, so resizing a
/// window rarely changes the provider; the kit's pictures also keep their
/// old frame while a new one decodes (`gaplessPlayback`).
ImageProvider kitNetworkImage(BuildContext context, String url, {Size? box}) {
  final ImageProvider provider = NetworkImage(
    url,
    webHtmlElementStrategy: WebHtmlElementStrategy.fallback,
  );
  // Only the size and the pixel ratio: a keyboard's insets change neither.
  final size = MediaQuery.maybeSizeOf(context);
  final ratio = MediaQuery.maybeDevicePixelRatioOf(context);
  if (size == null || ratio == null) return provider;
  // Rounded up to a multiple of [_screenStep]: the decode size is part of
  // the image's cache key, so a window dragged wider on the web or a
  // desktop decodes each picture again only every 256 device pixels, not
  // on every frame of the drag.
  final screenWidth = (size.width * ratio / _screenStep).ceil() * _screenStep;
  if (box != null && box.isFinite && !box.isEmpty) {
    final side = math.min(
      (box.longestSide * 2 * ratio).ceil(),
      math.max(screenWidth, 1),
    );
    return ResizeImage(
      provider,
      width: side,
      height: side,
      policy: ResizeImagePolicy.fit,
    );
  }
  if (screenWidth <= 0) return provider;
  return ResizeImage(
    provider,
    width: screenWidth,
    policy: ResizeImagePolicy.fit,
  );
}

/// The step, in device pixels, the screen's width is rounded up to.
const int _screenStep = 256;

/// The image URLs that failed to load in the last [retryAfter].
///
/// Flutter does not cache a failed load: each rebuild of a widget with a
/// broken URL fetches it again, and a chat redraws its cards often. A card
/// that finds its URL here draws its failure state at once and fetches
/// nothing. After [retryAfter] the URL is tried again, so a dropped
/// connection does not hide an image for the rest of the session.
abstract final class KitImageFailures {
  /// How long a failed URL is skipped.
  static const Duration retryAfter = Duration(minutes: 5);

  /// The most URLs remembered; the oldest go first.
  static const int capacity = 256;

  static final Map<String, DateTime> _failed = <String, DateTime>{};

  /// The clock; tests replace it.
  @visibleForTesting
  static DateTime Function() now = DateTime.now;

  /// Whether [url] failed in the last [retryAfter].
  static bool hasFailed(String url) {
    final at = _failed[url];
    if (at == null) return false;
    if (now().difference(at) < retryAfter) return true;
    _failed.remove(url);
    return false;
  }

  /// Remembers that [url] failed to load.
  static void markFailed(String url) {
    _failed.remove(url);
    _failed[url] = now();
    while (_failed.length > capacity) {
      _failed.remove(_failed.keys.first);
    }
  }

  /// Forgets every failure.
  @visibleForTesting
  static void reset() {
    _failed.clear();
    now = DateTime.now;
  }
}

// PORT STATUS: confidence=high todos=0 upstream=none
