import 'package:flutter/material.dart';

class StudioMark extends StatelessWidget {
  const StudioMark({super.key, this.size = 42, this.simplified = false});

  final double size;
  final bool simplified;

  @override
  Widget build(BuildContext context) => Image.asset(
    simplified
        ? 'assets/branding/icons/snapstudio_icon_simplified.png'
        : 'assets/branding/icons/snapstudio_icon.png',
    width: size,
    height: size,
    fit: BoxFit.contain,
    semanticLabel: 'SNAPSTUDIO camera and ribbon mark',
  );
}
