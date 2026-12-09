import 'dart:convert';
import 'dart:html' as html;
import 'dart:typed_data';

import 'package:flutter/widgets.dart';
import 'package:share_plus/share_plus.dart';

String _dataUri(Uint8List bytes, String fileName) {
  final mime = fileName.toLowerCase().endsWith('.png')
      ? 'image/png'
      : 'image/jpeg';
  return 'data:$mime;base64,${base64Encode(bytes)}';
}

Uint8List _decode(String reference) {
  final uri = Uri.parse(reference);
  if (uri.data == null) throw ArgumentError.value(reference, 'reference');
  return uri.data!.contentAsBytes();
}

Future<String> saveImageBytes(
  Uint8List bytes, {
  required String fileName,
  bool temporary = false,
}) async => _dataUri(bytes, fileName);

Future<Uint8List> readImageBytes(String reference) async => _decode(reference);

Future<void> deleteImage(String reference) async {}

Future<bool> imageExists(String reference) async =>
    reference.startsWith('data:image/');

ImageProvider<Object> imageProvider(String reference) =>
    MemoryImage(_decode(reference));

Future<void> shareImage(String reference, {String? title}) async {
  final bytes = _decode(reference);
  final mime = reference.startsWith('data:image/png')
      ? 'image/png'
      : 'image/jpeg';
  final extension = mime == 'image/png' ? 'png' : 'jpg';
  await SharePlus.instance.share(
    ShareParams(
      files: [
        XFile.fromData(bytes, mimeType: mime, name: 'snapstudio.$extension'),
      ],
      title: title,
    ),
  );
}

Future<void> saveImageToDevice(String reference) async {
  final anchor = html.AnchorElement(href: reference)
    ..download =
        'snapstudio.${reference.startsWith('data:image/png') ? 'png' : 'jpg'}'
    ..style.display = 'none';
  html.document.body?.children.add(anchor);
  anchor.click();
  anchor.remove();
}

bool get isBrowser => true;

bool get cameraIsSupported => true;

Future<void> requestCameraPermission() async {}

Future<bool> openCameraSettings() async => false;
