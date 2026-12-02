// The gallery header's mark: the Flutter logo. The gallery shows a2ui_kit,
// so it carries no other project's brand mark.

import 'package:flutter/material.dart';

/// The Flutter logo mark.
class FlutterLogoMark extends StatelessWidget {
  /// The Flutter logo at [size].
  const FlutterLogoMark({this.size = 18, super.key});

  /// Edge length.
  final double size;

  @override
  Widget build(BuildContext context) {
    return FlutterLogo(size: size);
  }
}
