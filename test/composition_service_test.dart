import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:image/image.dart' as img;
import 'package:snapstudio/core/models/studio_models.dart';
import 'package:snapstudio/core/services/composition_service.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('template library has stable ids and supported frame counts', () {
    final ids = BoothTemplate.all.map((template) => template.id).toSet();
    expect(ids.length, BoothTemplate.all.length);
    expect(
      BoothTemplate.all.every(
        (template) => [2, 3, 4, 6].contains(template.frameCount),
      ),
      isTrue,
    );
    expect(StudioFilter.all.length, 15);
  });

  test('filter presets change image pixels', () {
    final source = img.Image(width: 4, height: 4);
    img.fill(source, color: img.ColorRgb8(100, 120, 140));
    final result = CompositionService.applyFilter(
      source,
      StudioFilter.byName('Black & White'),
      1,
    );
    final pixel = result.getPixel(1, 1);
    expect((pixel.r - pixel.g).abs(), lessThan(1));
    expect((pixel.g - pixel.b).abs(), lessThan(1));
  });

  test('renders a high resolution strip from captured image files', () async {
    final directory = await Directory.systemTemp.createTemp('snapstudio_test_');
    addTearDown(() => directory.delete(recursive: true));
    final source = img.Image(width: 120, height: 160);
    img.fill(source, color: img.ColorRgb8(230, 140, 155));
    final photo = File('${directory.path}/frame.jpg')
      ..writeAsBytesSync(img.encodeJpg(source));
    final result = await CompositionService.render(
      photoPaths: [photo.path],
      template: BoothTemplate.byId('pink_4'),
      filter: StudioFilter.byName('Soft Pink'),
      intensity: .8,
      outputPath: '${directory.path}/strip.jpg',
      caption: 'Good day',
      stickers: ['heart'],
    );

    final decoded = img.decodeImage(await result.readAsBytes());
    expect(decoded, isNotNull);
    expect(decoded!.width, 900);
    expect(decoded.height, 1800);
    expect(decoded.getPixel(60, 1721).g, lessThan(210));
  });
}
