// The kit's network pictures (foundation/media/network_image.dart): decoded
// no larger than they show, and a URL that failed lately is not fetched
// again.

import 'package:a2ui_kit/a2ui_kit.dart';
import 'package:a2ui_kit/src/foundation/media/network_image.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers/harness.dart';

/// The provider [kitNetworkImage] gives under a screen [size] wide at
/// [ratio] device pixels per logical pixel.
Future<ImageProvider> _providerUnder(
  WidgetTester tester, {
  required Size size,
  required double ratio,
  Size? box,
}) async {
  late ImageProvider provider;
  await tester.pumpWidget(
    MediaQuery(
      data: MediaQueryData(size: size, devicePixelRatio: ratio),
      child: Builder(
        builder: (context) {
          provider = kitNetworkImage(context, 'https://x.test/a.jpg', box: box);
          return const SizedBox();
        },
      ),
    ),
  );
  return provider;
}

/// The Image whose accessible name is [name].
Image _imageNamed(WidgetTester tester, String name) => tester.widget<Image>(
  find.byWidgetPredicate((w) => w is Image && w.semanticLabel == name),
);

void main() {
  group('kitNetworkImage', () {
    testWidgets('fits a fixed box into a square twice its size', (
      tester,
    ) async {
      final provider = await _providerUnder(
        tester,
        size: const Size(400, 800),
        ratio: 3,
        box: const Size.square(64),
      );
      expect(provider, isA<ResizeImage>());
      final resize = provider as ResizeImage;
      expect(resize.width, 384);
      expect(resize.height, 384);
      expect(resize.policy, ResizeImagePolicy.fit);
      expect(resize.allowUpscaling, isFalse);
      expect(
        (resize.imageProvider as NetworkImage).url,
        'https://x.test/a.jpg',
      );
    });

    testWidgets('never decodes a box wider than the screen', (tester) async {
      final provider = await _providerUnder(
        tester,
        size: const Size(400, 800),
        ratio: 3,
        box: const Size(900, 300),
      );
      final resize = provider as ResizeImage;
      // 1200 device pixels, rounded up to a multiple of 256.
      expect(resize.width, 1280);
      expect(resize.height, 1280);
    });

    testWidgets('without a box, caps only the width at the screen', (
      tester,
    ) async {
      final provider = await _providerUnder(
        tester,
        size: const Size(400, 800),
        ratio: 2,
      );
      final resize = provider as ResizeImage;
      // 800 device pixels, rounded up to a multiple of 256.
      expect(resize.width, 1024);
      expect(resize.height, isNull);
      expect(resize.policy, ResizeImagePolicy.fit);
    });

    testWidgets('a window resized within 256 device pixels keeps the '
        'same decode size, so its pictures are not decoded again', (
      tester,
    ) async {
      final sizes = <int?>[];
      for (final width in [1030.0, 1100.0, 1280.0]) {
        final provider = await _providerUnder(
          tester,
          size: Size(width, 800),
          ratio: 1,
        );
        sizes.add((provider as ResizeImage).width);
      }
      expect(sizes, [1280, 1280, 1280]);
      final wider = await _providerUnder(
        tester,
        size: const Size(1281, 800),
        ratio: 1,
      );
      expect((wider as ResizeImage).width, 1536);
    });
  });

  group('KitImageFailures', () {
    test('remembers a failure until retryAfter passes', () {
      var now = DateTime(2026, 12, 9, 12);
      KitImageFailures.now = () => now;
      expect(KitImageFailures.hasFailed('https://x.test/a.jpg'), isFalse);

      KitImageFailures.markFailed('https://x.test/a.jpg');
      expect(KitImageFailures.hasFailed('https://x.test/a.jpg'), isTrue);
      expect(KitImageFailures.hasFailed('https://x.test/b.jpg'), isFalse);

      now = now.add(KitImageFailures.retryAfter);
      expect(KitImageFailures.hasFailed('https://x.test/a.jpg'), isFalse);
    });

    test('forgets the oldest failure past its capacity', () {
      for (var i = 0; i <= KitImageFailures.capacity; i++) {
        KitImageFailures.markFailed('https://x.test/$i.jpg');
      }
      expect(KitImageFailures.hasFailed('https://x.test/0.jpg'), isFalse);
      expect(KitImageFailures.hasFailed('https://x.test/1.jpg'), isTrue);
      expect(
        KitImageFailures.hasFailed(
          'https://x.test/${KitImageFailures.capacity}.jpg',
        ),
        isTrue,
      );
    });
  });

  group('ProfileCard avatar', () {
    testWidgets('decodes the photo for its 64px circle', (tester) async {
      await pumpComponents(tester, [
        {
          'id': 'root',
          'component': 'ProfileCard',
          'name': 'Maya Chen',
          'avatar': 'https://x.test/maya.jpg',
        },
      ], catalog: a2uiKitCatalog());
      final image = _imageNamed(tester, 'Maya Chen');
      final ratio = MediaQuery.devicePixelRatioOf(
        tester.element(find.byWidget(image)),
      );
      final resize = image.image as ResizeImage;
      expect(resize.width, (64 * 2 * ratio).ceil());
      expect(resize.height, (64 * 2 * ratio).ceil());
    });

    testWidgets('a photo that failed lately is not fetched again', (
      tester,
    ) async {
      KitImageFailures.markFailed('https://x.test/maya.jpg');
      await pumpComponents(tester, [
        {
          'id': 'root',
          'component': 'ProfileCard',
          'name': 'Maya Chen',
          'avatar': 'https://x.test/maya.jpg',
        },
      ], catalog: a2uiKitCatalog());
      expect(find.byType(Image), findsNothing);
      // The initials stand in for the photo.
      expect(find.text('MC'), findsOneWidget);
    });
  });

  group('EntityCard image', () {
    testWidgets('a square thumbnail decodes for its 120px box', (tester) async {
      await pumpComponents(tester, [
        {
          'id': 'root',
          'component': 'EntityCard',
          'title': 'Road bike',
          'image': 'https://x.test/bike.jpg',
          'layout': 'horizontal',
        },
      ], catalog: a2uiKitCatalog());
      final image = _imageNamed(tester, 'Road bike');
      final ratio = MediaQuery.devicePixelRatioOf(
        tester.element(find.byWidget(image)),
      );
      final resize = image.image as ResizeImage;
      expect(resize.width, (120 * 2 * ratio).ceil());
    });

    testWidgets('an image that failed lately is not fetched again', (
      tester,
    ) async {
      KitImageFailures.markFailed('https://x.test/bike.jpg');
      await pumpComponents(tester, [
        {
          'id': 'root',
          'component': 'EntityCard',
          'title': 'Road bike',
          'image': 'https://x.test/bike.jpg',
        },
      ], catalog: a2uiKitCatalog());
      expect(find.byType(Image), findsNothing);
      expect(find.text('Road bike'), findsOneWidget);
    });

    testWidgets('a failed load is remembered', (tester) async {
      await pumpComponents(tester, [
        {
          'id': 'root',
          'component': 'EntityCard',
          'title': 'Road bike',
          'image': 'https://x.test/bike.jpg',
        },
      ], catalog: a2uiKitCatalog());
      // flutter_test answers every request with 400: the load fails.
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 100)),
      );
      await tester.pump();
      expect(KitImageFailures.hasFailed('https://x.test/bike.jpg'), isTrue);
    });
  });
}

// PORT STATUS: confidence=high todos=0 upstream=none
