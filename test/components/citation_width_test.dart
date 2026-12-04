import 'package:flutter/gestures.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers/parity.dart';

void main() {
  testWidgets('Citation card shrinks to short content', (tester) async {
    await renderStandard(tester, [
      {
        'id': 'root',
        'component': 'Citation',
        'index': 1,
        'title': 'Hi',
        'snippet': 'Yo',
      },
    ]);
    final gesture = await tester.createGesture(kind: PointerDeviceKind.mouse);
    await gesture.addPointer(location: Offset.zero);
    addTearDown(gesture.removePointer);
    await gesture.moveTo(tester.getCenter(find.bySemanticsLabel('Source 1')));
    await tester.pump();

    final size = tester.getSize(
      find.byKey(const ValueKey('a2ui Citation card')),
    );
    expect(size.width, lessThan(120));
    expect(size.width, greaterThan(20));
  });

  testWidgets('Citation card caps long content at 280', (tester) async {
    await renderStandard(tester, [
      {
        'id': 'root',
        'component': 'Citation',
        'index': 1,
        'title': 'A very long title that should wrap inside the citation card',
        'url': 'https://en.wikipedia.org/wiki/Vienna',
        'snippet':
            'A long snippet that exceeds the two-hundred-eighty pixel width '
            'cap used by the standard Citation card.',
      },
    ]);
    final gesture = await tester.createGesture(kind: PointerDeviceKind.mouse);
    await gesture.addPointer(location: Offset.zero);
    addTearDown(gesture.removePointer);
    await gesture.moveTo(tester.getCenter(find.bySemanticsLabel('Source 1')));
    await tester.pump();

    expect(
      tester.getSize(find.byKey(const ValueKey('a2ui Citation card'))).width,
      280,
    );
  });
}
