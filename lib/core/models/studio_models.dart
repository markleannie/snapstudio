import 'package:flutter/material.dart';

class BoothTemplate {
  const BoothTemplate({
    required this.id,
    required this.name,
    required this.subtitle,
    required this.frameCount,
    required this.background,
    this.landscape = false,
  });
  final String id;
  final String name;
  final String subtitle;
  final int frameCount;
  final Color background;
  final bool landscape;

  BoothTemplate withFrameCount(int count) => BoothTemplate(
    id: id,
    name: name,
    subtitle: subtitle,
    frameCount: count,
    background: background,
    landscape: landscape && count <= 4,
  );

  static const all = <BoothTemplate>[
    BoothTemplate(
      id: 'classic_4',
      name: 'Classic four-cut',
      subtitle: 'The little timeless one',
      frameCount: 4,
      background: Color(0xFFFFFFFF),
    ),
    BoothTemplate(
      id: 'pink_4',
      name: 'Pink studio',
      subtitle: 'A rosy Seoul moment',
      frameCount: 4,
      background: Color(0xFFFFF0F3),
    ),
    BoothTemplate(
      id: 'cream_3',
      name: 'Cream story',
      subtitle: 'Soft, warm & minimal',
      frameCount: 3,
      background: Color(0xFFFFF5E9),
    ),
    BoothTemplate(
      id: 'lavender_4',
      name: 'Lavender day',
      subtitle: 'A dreamy little strip',
      frameCount: 4,
      background: Color(0xFFF2EDFF),
    ),
    BoothTemplate(
      id: 'besties_2x2',
      name: 'Bestie grid',
      subtitle: 'Four frames, side by side',
      frameCount: 4,
      background: Color(0xFFFFF0F3),
      landscape: true,
    ),
    BoothTemplate(
      id: 'memory_6',
      name: 'Memory lane',
      subtitle: 'Six tiny chapters',
      frameCount: 6,
      background: Color(0xFFFFF9F2),
    ),
    BoothTemplate(
      id: 'classic_2',
      name: 'Two-photo strip',
      subtitle: 'Just the two of us',
      frameCount: 2,
      background: Color(0xFFFFFFFF),
    ),
    BoothTemplate(
      id: 'classic_3',
      name: 'Three-photo strip',
      subtitle: 'Three little chapters',
      frameCount: 3,
      background: Color(0xFFFFFFFF),
    ),
    BoothTemplate(
      id: 'classic_6',
      name: 'Six-photo strip',
      subtitle: 'A whole lot of memories',
      frameCount: 6,
      background: Color(0xFFFFFFFF),
    ),
    BoothTemplate(
      id: 'grid_2x2',
      name: 'Two-by-two grid',
      subtitle: 'A square little story',
      frameCount: 4,
      background: Color(0xFFFFFFFF),
      landscape: true,
    ),
    BoothTemplate(
      id: 'birthday_4',
      name: 'Birthday wishes',
      subtitle: 'A frame for your day',
      frameCount: 4,
      background: Color(0xFFFFEAF0),
    ),
    BoothTemplate(
      id: 'couple_3',
      name: 'Little love story',
      subtitle: 'A sweet date keepsake',
      frameCount: 3,
      background: Color(0xFFFFF0F3),
    ),
    BoothTemplate(
      id: 'seasonal_4',
      name: 'Sunday in bloom',
      subtitle: 'Pastel garden notes',
      frameCount: 4,
      background: Color(0xFFF5F5E9),
    ),
    BoothTemplate(
      id: 'editorial_2',
      name: 'Minimal editorial',
      subtitle: 'Clean and camera-ready',
      frameCount: 2,
      background: Color(0xFFF5F1EA),
      landscape: true,
    ),
    BoothTemplate(
      id: 'friends_4',
      name: 'Best friends',
      subtitle: 'Your favorite people',
      frameCount: 4,
      background: Color(0xFFEEE8FF),
    ),
  ];

  static BoothTemplate byId(String id) =>
      all.firstWhere((item) => item.id == id, orElse: () => all.first);
}

class StudioFilter {
  const StudioFilter(
    this.name,
    this.tone, {
    this.warmth = 0,
    this.saturation = 1,
    this.contrast = 1,
    this.brightness = 0,
    this.mono = false,
  });
  final String name;
  final Color tone;
  final double warmth;
  final double saturation;
  final double contrast;
  final double brightness;
  final bool mono;

  static const all = <StudioFilter>[
    StudioFilter('Original', Color(0xFFF6E8E7)),
    StudioFilter('Soft Pink', Color(0xFFF5C5D0), warmth: .04, saturation: .9),
    StudioFilter(
      'Korean Film',
      Color(0xFFEFD6BD),
      warmth: .12,
      saturation: .86,
      contrast: .91,
      brightness: .035,
    ),
    StudioFilter(
      'Vintage',
      Color(0xFFD9B797),
      warmth: .16,
      saturation: .72,
      contrast: .88,
    ),
    StudioFilter(
      'Warm Cream',
      Color(0xFFFFE4C6),
      warmth: .2,
      saturation: .78,
      brightness: .035,
    ),
    StudioFilter('Cool Blue', Color(0xFFC7DBEE), warmth: -.14, saturation: .83),
    StudioFilter(
      'Dreamy Glow',
      Color(0xFFF8D7EC),
      warmth: .05,
      saturation: .86,
      contrast: .88,
      brightness: .08,
    ),
    StudioFilter(
      'Pastel',
      Color(0xFFE6D9F4),
      saturation: .7,
      contrast: .84,
      brightness: .05,
    ),
    StudioFilter(
      'Retro',
      Color(0xFFDEC7A8),
      warmth: .14,
      saturation: .8,
      contrast: .92,
    ),
    StudioFilter(
      'Black & White',
      Color(0xFFD9D9D9),
      mono: true,
      contrast: 1.08,
    ),
    StudioFilter(
      'Sepia',
      Color(0xFFE6C9A0),
      warmth: .18,
      saturation: .58,
      contrast: .92,
    ),
    StudioFilter(
      'Soft Contrast',
      Color(0xFFEADCE4),
      contrast: .82,
      saturation: .9,
      brightness: .025,
    ),
    StudioFilter(
      'Faded Film',
      Color(0xFFE4D7C8),
      warmth: .08,
      saturation: .78,
      contrast: .78,
      brightness: .055,
    ),
    StudioFilter(
      'Cinematic',
      Color(0xFFD4D8E8),
      warmth: -.04,
      saturation: .9,
      contrast: 1.12,
    ),
    StudioFilter(
      'Natural Beauty',
      Color(0xFFF4DEC9),
      warmth: .06,
      saturation: .94,
      contrast: .94,
      brightness: .025,
    ),
  ];

  static StudioFilter byName(String name) =>
      all.firstWhere((item) => item.name == name, orElse: () => all.first);
}

class CaptureFrame {
  const CaptureFrame({required this.path, required this.createdAt});
  final String path;
  final DateTime createdAt;
}
