import 'dart:io';
import 'dart:isolate';
import 'dart:math' as math;

import 'package:image/image.dart' as img;

import '../models/studio_models.dart';

class CompositionService {
  static Future<File> render({
    required List<String> photoPaths,
    required BoothTemplate template,
    required StudioFilter filter,
    required double intensity,
    required String outputPath,
    int quality = 95,
    String format = 'jpeg',
    String caption = '',
    List<String> stickers = const [],
  }) async {
    return Isolate.run(
      () => _renderSync(
        photoPaths: photoPaths,
        template: template,
        filter: filter,
        intensity: intensity,
        outputPath: outputPath,
        quality: quality,
        format: format,
        caption: caption,
        stickers: stickers,
      ),
    );
  }

  static Future<File> _renderSync({
    required List<String> photoPaths,
    required BoothTemplate template,
    required StudioFilter filter,
    required double intensity,
    required String outputPath,
    required int quality,
    required String format,
    required String caption,
    required List<String> stickers,
  }) async {
    if (photoPaths.isEmpty) {
      throw StateError('Add at least one photo before saving.');
    }
    final width = template.landscape ? 1400 : 900;
    final height = template.landscape ? 900 : 1800;
    final canvas = img.Image(width: width, height: height);
    img.fill(
      canvas,
      color: img.ColorRgb8(
        (template.background.r * 255).round(),
        (template.background.g * 255).round(),
        (template.background.b * 255).round(),
      ),
    );

    const outer = 42;
    const gap = 18;
    final innerWidth = width - outer * 2;
    final innerHeight = height - outer * 2 - 72;
    final count = template.frameCount;
    final columns = template.landscape ? 2 : 1;
    final rows = (count / columns).ceil();
    final frameWidth = (innerWidth - (columns - 1) * gap) ~/ columns;
    final frameHeight = (innerHeight - (rows - 1) * gap) ~/ rows;

    for (var index = 0; index < count; index++) {
      final source = img.decodeImage(
        await File(photoPaths[index % photoPaths.length]).readAsBytes(),
      );
      if (source == null) continue;
      final left = outer + (index % columns) * (frameWidth + gap);
      final top = outer + (index ~/ columns) * (frameHeight + gap);
      final adjusted = applyFilter(source, filter, intensity);
      img.compositeImage(
        canvas,
        _cover(adjusted, frameWidth, frameHeight),
        dstX: left,
        dstY: top,
      );
    }
    _drawDecorations(canvas, caption, stickers);
    final bytes = format == 'png'
        ? img.encodePng(canvas)
        : img.encodeJpg(canvas, quality: quality.clamp(70, 100));
    final file = File(outputPath);
    await file.parent.create(recursive: true);
    await file.writeAsBytes(bytes, flush: true);
    return file;
  }

  static void _drawDecorations(
    img.Image canvas,
    String caption,
    List<String> stickers,
  ) {
    final stickerColors = [
      img.ColorRgb8(243, 168, 187),
      img.ColorRgb8(200, 181, 245),
      img.ColorRgb8(255, 220, 203),
      img.ColorRgb8(173, 211, 185),
    ];
    for (var index = 0; index < stickers.length && index < 8; index++) {
      final x = 68 + (canvas.width - 136) * index ~/ 7;
      final y = canvas.height - 76;
      final color = stickerColors[index % stickerColors.length];
      switch (stickers[index]) {
        case 'heart':
          img.fillCircle(canvas, x: x - 8, y: y - 3, radius: 8, color: color);
          img.fillCircle(canvas, x: x + 8, y: y - 3, radius: 8, color: color);
          img.drawLine(
            canvas,
            x1: x - 14,
            y1: y,
            x2: x,
            y2: y + 18,
            color: color,
            thickness: 9,
          );
          img.drawLine(
            canvas,
            x1: x + 14,
            y1: y,
            x2: x,
            y2: y + 18,
            color: color,
            thickness: 9,
          );
        case 'flower':
          for (var petal = 0; petal < 5; petal++) {
            final angle = petal * 1.256637;
            img.fillCircle(
              canvas,
              x: x + (10 * math.cos(angle)).round(),
              y: y + (10 * math.sin(angle)).round(),
              radius: 6,
              color: color,
            );
          }
          img.fillCircle(
            canvas,
            x: x,
            y: y,
            radius: 4,
            color: img.ColorRgb8(255, 232, 166),
          );
        case 'sparkle':
          img.drawLine(
            canvas,
            x1: x,
            y1: y - 17,
            x2: x,
            y2: y + 17,
            color: color,
            thickness: 4,
          );
          img.drawLine(
            canvas,
            x1: x - 15,
            y1: y,
            x2: x + 15,
            y2: y,
            color: color,
            thickness: 4,
          );
          img.drawLine(
            canvas,
            x1: x - 10,
            y1: y - 10,
            x2: x + 10,
            y2: y + 10,
            color: color,
            thickness: 2,
          );
          img.drawLine(
            canvas,
            x1: x - 10,
            y1: y + 10,
            x2: x + 10,
            y2: y - 10,
            color: color,
            thickness: 2,
          );
        case 'bow':
          img.drawLine(
            canvas,
            x1: x,
            y1: y,
            x2: x - 17,
            y2: y - 12,
            color: color,
            thickness: 6,
          );
          img.drawLine(
            canvas,
            x1: x,
            y1: y,
            x2: x + 17,
            y2: y - 12,
            color: color,
            thickness: 6,
          );
          img.fillCircle(canvas, x: x, y: y, radius: 5, color: color);
        case 'cloud':
          img.fillCircle(canvas, x: x - 9, y: y + 3, radius: 8, color: color);
          img.fillCircle(canvas, x: x + 9, y: y + 3, radius: 8, color: color);
          img.fillCircle(canvas, x: x, y: y - 5, radius: 10, color: color);
        default:
          img.fillCircle(canvas, x: x, y: y, radius: 10, color: color);
          img.fillCircle(
            canvas,
            x: x,
            y: y,
            radius: 4,
            color: img.ColorRgb8(255, 255, 255),
          );
      }
    }
    final cleanCaption = caption.trim();
    if (cleanCaption.isNotEmpty) {
      img.drawString(
        canvas,
        cleanCaption.substring(0, math.min(cleanCaption.length, 32)),
        font: img.arial24,
        y: canvas.height - 44,
        color: img.ColorRgb8(55, 49, 58),
      );
    } else {
      img.drawString(
        canvas,
        'SNAPSTUDIO',
        font: img.arial14,
        y: canvas.height - 40,
        color: img.ColorRgb8(143, 132, 144),
      );
    }
  }

  static img.Image applyFilter(
    img.Image source,
    StudioFilter filter,
    double intensity,
  ) {
    if (intensity <= 0 || filter.name == 'Original') return source;
    final output = img.Image.from(source);
    final amount = intensity.clamp(0.0, 1.0);
    for (var y = 0; y < output.height; y++) {
      for (var x = 0; x < output.width; x++) {
        final pixel = source.getPixel(x, y);
        var r = pixel.r.toDouble();
        var g = pixel.g.toDouble();
        var b = pixel.b.toDouble();
        final luminance = .213 * r + .715 * g + .072 * b;
        final saturation = filter.mono
            ? 1 - amount
            : 1 + (filter.saturation - 1) * amount;
        r = luminance + (r - luminance) * saturation;
        g = luminance + (g - luminance) * saturation;
        b = luminance + (b - luminance) * saturation;
        final contrast = 1 + (filter.contrast - 1) * amount;
        final offset = 128 * (1 - contrast) + filter.brightness * 255 * amount;
        final warmth = filter.warmth * 35 * amount;
        r = r * contrast + offset + warmth;
        g = g * contrast + offset;
        b = b * contrast + offset - warmth;
        output.setPixelRgba(
          x,
          y,
          r.clamp(0, 255).round(),
          g.clamp(0, 255).round(),
          b.clamp(0, 255).round(),
          pixel.a.toInt(),
        );
      }
    }
    return output;
  }

  static img.Image _cover(img.Image source, int width, int height) {
    final targetRatio = width / height;
    final sourceRatio = source.width / source.height;
    final cropWidth = sourceRatio > targetRatio
        ? (source.height * targetRatio).round()
        : source.width;
    final cropHeight = sourceRatio > targetRatio
        ? source.height
        : (source.width / targetRatio).round();
    final cropped = img.copyCrop(
      source,
      x: math.max(0, (source.width - cropWidth) ~/ 2),
      y: math.max(0, (source.height - cropHeight) ~/ 2),
      width: cropWidth,
      height: cropHeight,
    );
    return img.copyResize(
      cropped,
      width: width,
      height: height,
      interpolation: img.Interpolation.average,
    );
  }
}
